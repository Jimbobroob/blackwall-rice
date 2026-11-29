import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Deck that slides up from the bottom edge of the side monitor: clock, weather, CPU / GPU / RAM, network and
// now playing in one row. Hover the bottom-centre strip to open it, leave to close; Super+Shift+W (or
// `qs ipc call side deck`) pins it open. Read-only apart from the player buttons.
Scope {
    id: root
    required property var screen

    readonly property bool want: UiState.deckPinned || zoneHover.hovered || panelHover.hovered
    property bool open: false
    property real p: open ? 1 : 0
    Behavior on p { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

    onWantChanged: {
        if (want) { closeTimer.stop(); open = true }
        else closeTimer.restart()
    }
    // grace period so crossing the gap between strip and panel doesn't close it
    Timer { id: closeTimer; interval: 350; onTriggered: root.open = false }

    // hover strip at the bottom edge
    PanelWindow {
        screen: root.screen
        anchors { bottom: true }
        implicitWidth: 720; implicitHeight: 3
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "rice-deck-zone"
        HoverHandler { id: zoneHover }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    PanelWindow {
        id: win
        screen: root.screen
        anchors { bottom: true }
        implicitWidth: 1500; implicitHeight: 260
        visible: root.p > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "rice-deck"
        // only the panel takes input; the rest of the window is click-through
        mask: Region { item: panel }

        // one stat: big percent, small label, thin bar
        component Stat: Column {
            property string label: ""
            property real value: 0
            property string detail: ""
            width: 64; spacing: 3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.round(parent.value) + "%"
                color: Theme.text
                font.family: "Rajdhani"; font.pixelSize: 26; font.bold: true
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 48; height: 4; radius: 2; color: Theme.overlay
                Rectangle { width: parent.width * Math.min(1, parent.parent.value / 100); height: 4; radius: 2; color: parent.parent.value > 90 ? Theme.warning : Theme.red }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.label
                color: Theme.muted
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.detail
                color: Theme.muted
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
            }
        }
        component Divider: Rectangle { width: 1; height: 96; color: Settings.borderColor }
        component Label: Text {
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 2
        }
        component Ctl: Text {
            signal clicked()
            color: ma.containsMouse ? Theme.red : Theme.text
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 22
            MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
        }

        Item {
            id: panel
            readonly property int pad: Settings.pad
            x: (win.width - width) / 2
            y: win.height - height * root.p
            opacity: root.p
            width: row.width + pad * 2
            height: row.height + pad * 2

            HoverHandler { id: panelHover }

            // hangs from the bottom edge: bottom corners / border sit off-screen
            Rectangle {
                width: parent.width; height: parent.height + radius
                radius: Settings.radius
                color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Settings.panelAlpha)
                border.width: 1; border.color: Settings.borderColor
            }

            Row {
                id: row
                x: panel.pad; y: panel.pad
                spacing: 24

                // clock + date
                Column {
                    width: 170; spacing: 2
                    anchors.verticalCenter: undefined
                    Label { text: Qt.locale("en_US").dayName(clock.date.getDay()).toUpperCase() }
                    Text {
                        text: Qt.formatTime(clock.date, Settings.clock.format === "12h" ? "h:mm" : "HH:mm")
                        color: Theme.text
                        font.family: "Rajdhani"; font.pixelSize: 56; font.weight: Font.DemiBold
                    }
                    Text {
                        text: Qt.locale("en_US").toString(clock.date, "d MMMM")
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                    }
                }
                Divider {}
                // weather
                Column {
                    width: 150; spacing: 2
                    Label { width: parent.width; elide: Text.ElideRight; text: Weather.ok ? Weather.label.toUpperCase() : "WEATHER" }
                    Row {
                        spacing: 10
                        Text { text: Weather.icon; color: Theme.red; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 36; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: Weather.ok ? Math.round(Weather.temp) + "°" : "--"; color: Theme.text; font.family: "Rajdhani"; font.pixelSize: 48; font.weight: Font.DemiBold }
                    }
                    Text {
                        visible: Weather.ok
                        text: "feels " + Math.round(Weather.feels) + "° · wind " + Math.round(Weather.wind)
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                    }
                }
                Divider {}
                // CPU / GPU / RAM
                Row {
                    spacing: 6
                    Stat { label: "CPU"; value: SysStats.cpu; detail: Math.round(SysStats.cpuTemp) + "°C" }
                    Stat { label: "GPU"; value: SysStats.gpu; detail: Math.round(SysStats.gpuTemp) + "°C" }
                    Stat { label: "RAM"; value: SysStats.ram; detail: SysStats.ramUsedGb.toFixed(1) + " G" }
                }
                Divider {}
                // network
                Column {
                    width: 120; spacing: 8
                    Label { text: "NETWORK" }
                    Column {
                        spacing: 0
                        Text { text: "󰁅  " + SysStats.fmtRate(SysStats.rxRate); color: Theme.text; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                        Text { text: "󰁝  " + SysStats.fmtRate(SysStats.txRate); color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                    }
                    Text { text: "up " + SysStats.fmtUptime(SysStats.uptime); color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                }
                Divider {}
                // now playing
                Column {
                    id: np
                    width: 230; spacing: 4
                    readonly property var pl: Players.player
                    Label { width: parent.width; elide: Text.ElideRight; text: np.pl ? Players.nameOf(np.pl).toUpperCase() : "NOW PLAYING" }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: np.pl && np.pl.trackTitle !== "" ? np.pl.trackTitle : "Nothing playing"
                        color: Theme.text
                        font.family: "Rajdhani"; font.pixelSize: 24; font.bold: true
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: np.pl ? np.pl.trackArtist : ""
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                    }
                    Row {
                        spacing: 22; topPadding: 6
                        Ctl { text: "󰒮"; onClicked: if (np.pl) np.pl.previous() }
                        Ctl { text: np.pl && np.pl.isPlaying ? "󰏤" : "󰐊"; onClicked: if (np.pl) np.pl.togglePlaying() }
                        Ctl { text: "󰒭"; onClicked: if (np.pl) np.pl.next() }
                    }
                }
            }
        }
    }
}
