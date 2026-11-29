import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import "../theme"
import "../services"
import "../fx"

// Wi-Fi + Bluetooth popup on the side monitor, next to the side bar (bar buttons, or `qs ipc call side net`).
// Each pill toggles its radio; the arrow (or the bar button) unfolds the list below:
//   Wi-Fi: click a network to connect / disconnect, a new secured one asks for the password, right-click forgets a saved one.
//   Bluetooth: click a paired device to connect / disconnect, an unknown one pairs, right-click forgets.
// Scanning only runs while a list is open. Esc or a click outside closes.
PanelWindow {
    id: win

    readonly property bool shown: UiState.netOpen
    visible: shown || card.opacity > 0
    anchors { left: true; bottom: true }
    margins { left: 50; bottom: 6 }
    implicitWidth: 360
    implicitHeight: col.implicitHeight + 28
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-netmenu"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: UiState.netOpen = false
    }

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) : null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    readonly property string kind: UiState.netList
    readonly property bool isWifi: kind === "wifi"
    readonly property bool listOn: isWifi ? Networking.wifiEnabled : (bt ? bt.enabled : false)

    property var ask: null     // network waiting for a password
    property string err: ""
    onKindChanged: { ask = null; err = "" }
    onShownChanged: if (shown) { pop.play(0); keys.forceActiveFocus() } else { ask = null; err = "" }

    // scan only while a list is open
    Binding { when: win.shown && win.isWifi && win.listOn && win.wifi !== null; target: win.wifi; property: "scannerEnabled"; value: true }
    Binding { when: win.shown && win.kind === "bt" && win.listOn && win.bt !== null; target: win.bt; property: "discovering"; value: true }

    // connected first, then saved, then by signal; named devices only (nameless ones are just air noise)
    readonly property var nets: !isWifi || !wifi ? [] : wifi.networks.values.filter(n => n.name)
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 6)
    readonly property var devs: kind !== "bt" || !bt ? [] : bt.devices.values.filter(d => d.paired || d.deviceName)
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired).slice(0, 6)
    readonly property var rows: !listOn ? [] : ask ? [ask] : isWifi ? nets : devs

    function bars(n) {
        const lock = n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe
        const i = Math.min(3, Math.floor(n.signalStrength * 4))
        return (lock ? ["󰤡", "󰤤", "󰤧", "󰤪"] : ["󰤟", "󰤢", "󰤥", "󰤨"])[i]
    }
    function btIcon(i) {
        return /audio|head/.test(i) ? "󰋋" : /mouse/.test(i) ? "󰍽" : /keyboard/.test(i) ? "󰌌" : /phone/.test(i) ? "󰏲" : "󰂯"
    }
    function tap(o) {
        err = ""
        if (!isWifi) {
            if (o.pairing) return o.cancelPair()
            if (!o.paired) { o.trusted = true; return o.pair() }
            return o.connected ? o.disconnect() : o.connect()
        }
        if (o.connected) return o.disconnect()
        if (o.known || o.security === WifiSecurityType.Open || o.security === WifiSecurityType.Owe) return o.connect()
        ask = o
    }

    GlitchIn { id: pop; target: card; z: 1 }

    Rectangle {
        id: card
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
        border { width: 1; color: Settings.popBorder }
        radius: Settings.radius
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 100 } }
        Rectangle { visible: Settings.tick; x: Settings.radius; width: 28; height: 3; color: Theme.red; z: 5 }
        Scanlines {}

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: { if (win.ask) win.ask = null; else UiState.netOpen = false }
        }

        Column {
            id: col
            x: 14; y: 14
            width: parent.width - 28
            spacing: 10

            // the two radio pills
            Row {
                width: parent.width
                spacing: 8
                Repeater {
                    model: ["wifi", "bt"]
                    Rectangle {
                        id: pill
                        required property string modelData
                        readonly property bool w: modelData === "wifi"
                        readonly property bool on: w ? Networking.wifiEnabled : (win.bt ? win.bt.enabled : false)
                        readonly property bool open: UiState.netList === modelData
                        width: (col.width - 8) / 2; height: 60
                        radius: Settings.radiusSmall
                        color: on ? Theme.red : "transparent"
                        border { width: 1; color: on ? Theme.red : (open ? Theme.muted : Theme.overlay) }
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Column {
                            anchors { left: parent.left; leftMargin: 14; right: arrow.left; verticalCenter: parent.verticalCenter }
                            spacing: 1
                            Row {
                                spacing: 8
                                Text {
                                    text: pill.w ? (pill.on ? "󰤨" : "󰤭") : (pill.on ? "󰂯" : "󰂲")
                                    color: pill.on ? Theme.base : Theme.text
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16
                                }
                                Text {
                                    text: pill.w ? "Wi-Fi" : "Bluetooth"
                                    color: pill.on ? Theme.base : Theme.text
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true
                                }
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: !pill.on ? "off"
                                    : pill.w ? (win.wifi === null ? "no adapter" : win.net ? win.net.name : "no network")
                                    : (win.bt === null ? "no adapter" : win.btDev ? win.btDev.name : "on")
                                color: pill.on ? Theme.base : Theme.muted
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                            }
                        }
                        Text {
                            id: arrow
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            text: pill.open ? "󰅃" : "󰅀"
                            color: pill.on ? Theme.base : Theme.muted
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16
                            TapHandler { onTapped: UiState.netList = pill.open ? "" : pill.modelData }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                        TapHandler {
                            onTapped: {
                                if (pill.w) Networking.wifiEnabled = !Networking.wifiEnabled
                                else if (win.bt) win.bt.enabled = !win.bt.enabled
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }

            // list under the pills
            Column {
                visible: win.kind !== ""
                width: parent.width
                spacing: 2

                Item {
                    width: parent.width; height: 22
                    Text {
                        x: 4; anchors.verticalCenter: parent.verticalCenter
                        text: !win.listOn ? (win.isWifi ? "wi-fi" : "bluetooth") + " · off"
                            : win.ask ? "password"
                            : win.isWifi ? "networks · " + win.nets.length
                            : "devices · " + (win.bt && win.bt.discovering ? "searching" : win.devs.length)
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5; font.capitalization: Font.AllUppercase
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        width: Math.min(implicitWidth, parent.width * 0.6)
                        elide: Text.ElideRight
                        visible: !!win.err || !!win.ask
                        text: win.err || "cancel"
                        color: Theme.red
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                        TapHandler { onTapped: { win.err = ""; win.ask = null } }
                    }
                }

                Repeater {
                    model: win.rows
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property var o: modelData
                        readonly property bool on: o.connected
                        readonly property bool busy: win.isWifi ? o.stateChanging : (o.pairing || o.state === BluetoothDeviceState.Connecting || o.state === BluetoothDeviceState.Disconnecting)
                        width: parent.width; height: 44
                        radius: Settings.radiusSmall
                        color: hov.hovered ? Theme.overlay : "transparent"

                        Text {
                            id: ic
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            text: win.isWifi ? win.bars(row.o) : win.btIcon(row.o.icon)
                            color: row.on ? Theme.red : Theme.text
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                            SequentialAnimation on opacity {
                                running: row.busy
                                loops: Animation.Infinite
                                onRunningChanged: if (!running) ic.opacity = 1
                                NumberAnimation { to: 0.25; duration: 450 }
                                NumberAnimation { to: 1; duration: 450 }
                            }
                        }
                        Column {
                            anchors { left: ic.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: row.o.name || row.o.address
                                color: row.on ? Theme.text : Theme.muted
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: row.on
                            }
                            Text {
                                text: win.isWifi
                                    ? (row.on ? "connected" : row.busy ? "connecting" : row.o.known ? "saved" : WifiSecurityType.toString(row.o.security).toLowerCase()) + " · " + Math.round(row.o.signalStrength * 100) + "%"
                                    : (row.o.pairing ? "pairing" : row.o.state === BluetoothDeviceState.Connecting ? "connecting" : row.o.state === BluetoothDeviceState.Disconnecting ? "disconnecting"
                                       : row.on ? "connected" : row.o.paired ? "paired" : "pair") + (row.o.batteryAvailable ? " · " + Math.round(row.o.battery * 100) + "%" : "")
                                color: Theme.muted
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                            }
                        }
                        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: win.tap(row.o) }
                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: if (row.o.known || row.o.paired) row.o.forget() }
                        // no password yet, or a wrong one: the password row comes back
                        Connections {
                            target: win.isWifi ? row.o : null
                            ignoreUnknownSignals: true
                            function onConnectionFailed(r) {
                                if (r === ConnectionFailReason.NoSecrets) win.ask = row.o
                                else win.err = ConnectionFailReason.toString(r)
                            }
                        }
                    }
                }

                // password row for a new secured network
                Rectangle {
                    visible: !!win.ask
                    width: parent.width; height: 44
                    radius: Settings.radiusSmall
                    color: Theme.base
                    border { width: 1; color: Theme.overlay }
                    onVisibleChanged: if (visible) pw.forceActiveFocus()
                    TextInput {
                        id: pw
                        anchors { left: parent.left; leftMargin: 14; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: Theme.text
                        selectionColor: Theme.red; selectedTextColor: Theme.base
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
                        clip: true
                        onAccepted: if (text) go.send()
                        Keys.onEscapePressed: win.ask = null
                        Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: "enter password"; color: Theme.muted; font: pw.font }
                    }
                    Rectangle {
                        id: go
                        function send() { win.ask.connectWithPsk(pw.text); pw.text = ""; win.ask = null }
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 32; height: 32
                        radius: Settings.radiusSmall
                        color: pw.text ? Theme.red : Theme.overlay
                        Text { anchors.centerIn: parent; text: "󰁔"; color: pw.text ? Theme.base : Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                        TapHandler { onTapped: if (pw.text) go.send() }
                    }
                }

                Text {
                    visible: win.listOn && !win.ask && win.rows.length === 0
                    x: 4; topPadding: 4; bottomPadding: 4
                    text: win.isWifi ? (win.wifi === null ? "no wi-fi adapter" : "scanning…") : (win.bt === null ? "no bluetooth adapter" : "nothing nearby")
                    color: Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                }
            }
        }
    }
}
