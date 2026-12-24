import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Io
import Quickshell.Bluetooth
import "../theme"
import "../services"
import "../widgets"

// Vertical bar on the left edge of the side monitor: a docked strip flush with the screen edge.
// launcher | ws 6-10 | window title | clock | GPU temp | updates | tray | mic | volume | network | bell | power
PanelWindow {
    id: win

    anchors { left: true; top: true; bottom: true }
    implicitWidth: 44
    color: "transparent"
    WlrLayershell.namespace: "rice-sidebar"

    readonly property var mon: Hyprland.monitorFor(screen)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [win.sink, win.source] }

    readonly property var top: ToplevelManager.activeToplevel
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property bool h12: Settings.clock.format === "12h"

    // docked strip, same translucent style as the cards, thin red line on the inner side; wheel over it steps through the side workspaces
    Rectangle {
        id: pill
        x: 0; y: 0
        width: parent.width; height: parent.height
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Settings.panelAlpha)
        Rectangle {
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: 1
            color: Settings.borderColor
        }
        WheelHandler {
            onWheel: e => {
                const ids = Settings.monitors.side.workspaces
                const i = ids.indexOf(win.mon && win.mon.activeWorkspace ? win.mon.activeWorkspace.id : ids[0])
                const n = Math.max(0, Math.min(ids.length - 1, i + (e.angleDelta.y > 0 ? -1 : 1)))
                if (n !== i) Hypr.gotoWorkspace(ids[n])
            }
        }
    }

    // focused window's app and title, written upwards between the workspaces and the clock
    Item {
        x: pill.x; width: pill.width
        y: topCol.y + topCol.height + 10
        height: Math.max(0, clk.y - 10 - y)
        clip: true
        visible: height > 40 && (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.toplevels.values.length > 0)
        Text {
            x: (parent.width - width) / 2 + 1
            y: (parent.height - height) / 2
            width: parent.height
            rotation: 90
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: win.top ? (win.top.appId.split(".").pop() + " · " + win.top.title) : ""
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
        }
    }

    // clock in the middle: hour over minute
    Column {
        id: clk
        x: pill.x; width: pill.width
        y: (win.height - height) / 2
        TapHandler { onTapped: PickerState.toggleCal() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, win.h12 ? "h" : "HH")
            color: Theme.magenta
            font.family: "Rajdhani"; font.pixelSize: 24; font.bold: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "mm")
            color: Theme.magenta
            font.family: "Rajdhani"; font.pixelSize: 24; font.bold: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 2
            text: Qt.locale("en_US").toString(clock.date, "ddd d").toUpperCase()
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8
        }
    }

    readonly property var activeIds: Hyprland.monitors.values.map(m => m.activeWorkspace ? m.activeWorkspace.id : -1)
    readonly property int focusedId: Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace ? Hyprland.focusedMonitor.activeWorkspace.id : -1

    // one monitor's workspaces as numbered squares
    component WsGroup: Column {
        id: grp
        property var ids: []
        width: parent.width
        spacing: 3
        WheelHandler {
            onWheel: e => {
                const act = win.activeIds.find(id => grp.ids.includes(id)) ?? grp.ids[0]
                const i = grp.ids.indexOf(act)
                const n = Math.max(0, Math.min(grp.ids.length - 1, i + (e.angleDelta.y > 0 ? -1 : 1)))
                if (n !== i) Hypr.gotoWorkspace(grp.ids[n])
            }
        }
        Repeater {
            model: grp.ids
            delegate: Rectangle {
                id: ws
                required property int modelData
                readonly property var hw: Hyprland.workspaces.values.find(w => w.id === modelData)
                readonly property bool here: win.focusedId === modelData
                readonly property bool active: win.activeIds.includes(modelData)
                readonly property bool occupied: !!(hw && hw.toplevels && hw.toplevels.values.length > 0)
                x: 10
                width: 22; height: 22
                radius: Settings.radiusSmall
                color: here ? Theme.red : (wsHover.hovered ? Theme.overlay : "transparent")
                border.width: here ? 0 : 1
                border.color: active ? Theme.red : (occupied ? Theme.red_dim : Theme.overlay)
                Behavior on color { ColorAnimation { duration: 80 } }
                Text {
                    anchors.centerIn: parent
                    text: ws.modelData
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: Settings.bar.font_size - 1
                    font.bold: ws.active
                    color: ws.here ? Theme.base : (ws.active ? Theme.red : (ws.occupied ? Theme.text : Theme.muted))
                }
                HoverHandler { id: wsHover }
                TapHandler { onTapped: Hypr.gotoWorkspace(ws.modelData) }
            }
        }
    }

    // top: launcher + workspaces
    Column {
        id: topCol
        anchors { top: pill.top; topMargin: 6; left: pill.left; right: pill.right; rightMargin: 1 }
        spacing: 4

        BarButton {
            width: parent.width
            icon: "󰀻"
            iconColor: Theme.red
            onClicked: LauncherState.toggle()
        }

        BarButton {
            width: parent.width
            icon: "󰕮"
            iconColor: UiState.drawerPinned ? Theme.red : Theme.text
            onClicked: UiState.toggleDrawer()
        }

        BarDivider { width: parent.width }

        // workspaces: 1-5 main monitor, divider, 6-10 side monitor. Solid red = active on the monitor you are on,
        // red outline = active on the other one. The wheel steps through the group under the pointer.
        WsGroup { ids: Settings.monitors.main.workspaces }
        BarDivider { width: parent.width; implicitHeight: 7 }
        WsGroup { ids: Settings.monitors.side.workspaces }
    }

    // bottom: status + system buttons
    Column {
        anchors { bottom: pill.bottom; bottomMargin: 6; left: pill.left; right: pill.right; rightMargin: 1 }
        spacing: 2

        // screen recording (snip toolbar): lit while recording, click stops it
        BarButton {
            visible: SnipState.recording
            width: parent.width
            icon: "󰑋"
            label: "REC"
            lit: true
            onClicked: SnipState.stop()
        }

        // GPU temp
        BarButton {
            width: parent.width
            icon: "󰢮"
            label: Math.round(SysStats.gpuTemp) + "°"
            labelSize: 12
            iconColor: SysStats.gpuTemp >= 80 ? Theme.warning : Theme.red
            labelColor: SysStats.gpuTemp >= 80 ? Theme.warning : Theme.text
        }

        // dnf updates
        BarButton {
            width: parent.width
            icon: "󰚰"
            label: Updates.checking && Updates.count === 0 ? "…" : String(Updates.count)
            // magenta: updates pending, grey: up to date, plain: unknown (check failed)
            iconColor: Updates.count > 0 ? Theme.magenta : Updates.upToDate ? Theme.muted : Theme.text
            labelColor: Updates.count > 0 ? Theme.magenta : Updates.upToDate ? Theme.muted : Theme.text
            onClicked: Updates.runUpdate()
        }

        BarDivider { width: parent.width }

        // system tray
        Repeater {
            model: SystemTray.items
            delegate: Item {
                id: trayItem
                required property var modelData
                width: parent.width; height: 32
                Rectangle { anchors.fill: parent; radius: Settings.radiusSmall; color: trayHover.hovered ? Theme.overlay : "transparent" }
                Image {
                    id: trayImg
                    anchors.centerIn: parent
                    width: 18; height: 18
                    visible: false
                    sourceSize: Qt.size(36, 36)
                    // Vesktop's tray icon is its own logo; show Discord's real one instead
                    readonly property bool isDiscord: /vesktop|discord|vencord/i.test((trayItem.modelData.id || "") + (trayItem.modelData.title || ""))
                    source: isDiscord ? Quickshell.iconPath("discord", trayItem.modelData.icon) : trayItem.modelData.icon
                }
                // app icons are forced into the palette: light grey, red on hover
                MultiEffect {
                    anchors.fill: trayImg
                    source: trayImg
                    colorization: 1.0
                    colorizationColor: trayHover.hovered ? Theme.red : Theme.text
                    Behavior on colorizationColor { ColorAnimation { duration: 80 } }
                }
                HoverHandler { id: trayHover }
                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: trayItem.modelData.hasMenu && trayItem.modelData.onlyMenu ? menu.open() : trayItem.modelData.activate()
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: if (trayItem.modelData.hasMenu) menu.open()
                }
                // middle-click quits the app (Spotify's tray menu has no Quit)
                TapHandler {
                    acceptedButtons: Qt.MiddleButton
                    onTapped: {
                        const id = ((trayItem.modelData.id || "") + (trayItem.modelData.title || "")).toLowerCase();
                        if (id.includes("spotify")) Quickshell.execDetached(["flatpak", "kill", "com.spotify.Client"]);
                    }
                }
                QsMenuAnchor {
                    id: menu
                    menu: trayItem.modelData.menu
                    anchor.window: win
                    anchor.rect.x: pill.x + pill.width + 6
                    anchor.rect.y: trayItem.mapToItem(null, 0, 0).y
                    anchor.rect.width: 1
                    anchor.rect.height: trayItem.height
                }
            }
        }

        BarDivider { width: parent.width; visible: SystemTray.items.values.length > 0 }

        // mic mute (red when muted)
        BarButton {
            width: parent.width
            readonly property bool muted: win.source && win.source.audio ? win.source.audio.muted : false
            icon: muted ? "󰍭" : "󰍬"
            lit: muted
            onClicked: if (win.source && win.source.audio) win.source.audio.muted = !win.source.audio.muted
        }

        // volume
        BarButton {
            id: vol
            width: parent.width
            readonly property var audio: win.sink ? win.sink.audio : null
            readonly property int pct: audio ? Math.round(audio.volume * 100) : 0
            readonly property bool muted: audio ? audio.muted : false
            icon: muted ? "󰝟" : (pct > 60 ? "󰕾" : pct > 20 ? "󰖀" : "󰕿")
            label: pct + "%"
            iconColor: muted ? Theme.red : Theme.text
            onClicked: if (audio) audio.muted = !audio.muted
            onScrolled: dir => { if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + dir * 0.05)) }
        }

        // network
        BarButton {
            id: net
            width: parent.width
            property string kind: ""
            icon: kind === "ethernet" ? "󰈀" : kind === "wifi" ? "󰖩" : "󰖪"
            iconColor: kind === "" ? Theme.red : Theme.text
            lit: UiState.netOpen && UiState.netList === "wifi"
            onClicked: UiState.toggleNet("wifi")

            Process {
                id: poll
                command: ["nmcli", "-t", "-f", "TYPE,STATE", "device", "status"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        let kind = ""
                        for (const line of text.split("\n")) {
                            const f = line.split(":")
                            if (f[1] === "connected" && (f[0] === "ethernet" || f[0] === "wifi")) {
                                kind = f[0]
                                if (kind === "ethernet") break
                            }
                        }
                        net.kind = kind
                    }
                }
            }
            Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }
        }

        // bluetooth: opens the Wi-Fi / Bluetooth popup on its device list
        BarButton {
            width: parent.width
            readonly property bool on: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
            readonly property bool linked: Bluetooth.devices.values.some(d => d.connected)
            icon: on ? "󰂯" : "󰂲"
            iconColor: linked ? Theme.red : Theme.text
            lit: UiState.netOpen && UiState.netList === "bt"
            onClicked: UiState.toggleNet("bt")
        }

        BarDivider { width: parent.width }

        // notification bell: history panel
        BarButton {
            width: parent.width
            icon: Notifs.history.length > 0 ? "󰂚" : "󰂜"
            label: Notifs.history.length > 0 ? String(Notifs.history.length) : ""
            iconColor: Notifs.history.length > 0 ? Theme.magenta : Theme.text
            labelColor: Theme.magenta
            lit: UiState.historyOpen
            onClicked: UiState.toggleHistory()
        }

        // power menu
        BarButton {
            width: parent.width
            icon: "󰐥"
            iconColor: Theme.red
            lit: UiState.powerOpen
            onClicked: UiState.togglePower()
        }
    }
}
