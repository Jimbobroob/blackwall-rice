import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../theme"
import "../services"
import "../fx"

// Quick panel on the right edge of the main monitor: Super+A (`qs ipc call picker quick`).
// Clock, Wi-Fi / Bluetooth (same pills and lists as the side bar popup), volume and mic sliders, mini player.
// Esc or a click outside closes. No hover trigger: the right edge of the main monitor is where the mouse
// ends up while gaming.
PanelWindow {
    id: win

    readonly property bool shown: PickerState.quickOpen
    visible: shown || card.opacity > 0
    anchors { right: true; bottom: true }
    margins { right: 14; bottom: 14 }
    implicitWidth: 400
    implicitHeight: col.implicitHeight + 36
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-quick"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: PickerState.quickOpen = false
    }
    onShownChanged: if (shown) { pop.play(0); keys.forceActiveFocus() }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [win.sink, win.source] }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    GlitchIn { id: pop; target: card; z: 1 }

    // slider row: icon button (mute) + track + percent
    component SliderRow: Item {
        id: sr
        property string icon: ""
        property bool muted: false
        property real value: 0      // 0..1
        signal moved(real v)
        signal toggled()
        width: parent.width; height: 34
        Text {
            id: ic
            x: 4; anchors.verticalCenter: parent.verticalCenter
            width: 24
            text: sr.icon
            color: sr.muted ? Theme.red : Theme.text
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
            TapHandler { onTapped: sr.toggled() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Rectangle {
            id: track
            anchors { left: ic.right; leftMargin: 12; right: pct.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 4; radius: 2; color: Theme.overlay
            Rectangle { width: parent.width * Math.max(0, Math.min(1, sr.value)); height: 4; radius: 2; color: sr.muted ? Theme.muted : Theme.red }
            Rectangle { x: parent.width * Math.max(0, Math.min(1, sr.value)) - 6; y: -4; width: 12; height: 12; radius: 6; color: sr.muted ? Theme.muted : Theme.red }
            MouseArea {
                anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                cursorShape: Qt.PointingHandCursor
                onPressed: m => sr.moved(Math.max(0, Math.min(1, m.x / width)))
                onPositionChanged: m => { if (pressed) sr.moved(Math.max(0, Math.min(1, m.x / width))) }
            }
        }
        Text {
            id: pct
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            width: 40; horizontalAlignment: Text.AlignRight
            text: Math.round(sr.value * 100) + "%"
            color: Theme.text
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
        }
    }
    component RoundBtn: Rectangle {
        property string icon: ""
        signal clicked()
        width: 32; height: 32; radius: Settings.radiusSmall
        color: ma.containsMouse ? Theme.overlay : "transparent"
        border { width: 1; color: Theme.overlay }
        Text { anchors.centerIn: parent; text: parent.icon; color: Theme.text; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
        border { width: 1; color: Settings.popBorder }
        radius: Settings.radius
        opacity: win.shown ? 1 : 0
        x: win.shown ? 0 : 16
        Behavior on opacity { NumberAnimation { duration: 100 } }
        Behavior on x { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
        Rectangle { visible: Settings.tick; x: Settings.radius; width: 28; height: 3; color: Theme.red; z: 5 }
        Scanlines {}

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: { if (net.ask) net.ask = null; else PickerState.quickOpen = false }
        }

        Column {
            id: col
            x: 18; y: 18
            width: parent.width - 36
            spacing: 14

            // clock + date, settings and lock buttons
            Item {
                width: parent.width; height: 52
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: Qt.formatTime(clock.date, Settings.clock.format === "12h" ? "h:mm" : "HH:mm")
                        color: Theme.text
                        font.family: "Rajdhani"; font.pixelSize: 40; font.weight: Font.DemiBold
                    }
                    Text {
                        text: Qt.locale("en_US").toString(clock.date, "dddd d MMMM").toUpperCase()
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    RoundBtn { icon: "󰒓"; onClicked: { PickerState.quickOpen = false; PickerState.toggle("prefs") } }
                    RoundBtn { icon: "󰌾"; onClicked: { PickerState.quickOpen = false; Quickshell.execDetached(["hyprlock"]) } }
                }
            }

            NetPanel { id: net; width: parent.width; active: win.shown }

            Rectangle { width: parent.width; height: 1; color: Settings.borderColor }

            SliderRow {
                readonly property var au: win.sink ? win.sink.audio : null
                icon: au && au.muted ? "󰝟" : "󰕾"
                muted: au ? au.muted : false
                value: au ? au.volume : 0
                onMoved: v => { if (au) au.volume = v }
                onToggled: if (au) au.muted = !au.muted
            }
            SliderRow {
                readonly property var au: win.source ? win.source.audio : null
                icon: au && au.muted ? "󰍭" : "󰍬"
                muted: au ? au.muted : false
                value: au ? au.volume : 0
                onMoved: v => { if (au) au.volume = v }
                onToggled: if (au) au.muted = !au.muted
            }

            Rectangle { width: parent.width; height: 1; color: Settings.borderColor }

            // mini player
            Item {
                id: np
                width: parent.width; height: 52
                readonly property var pl: Players.player
                Column {
                    anchors { left: parent.left; right: ctl.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: np.pl && np.pl.trackTitle !== "" ? np.pl.trackTitle : "Nothing playing"
                        color: Theme.text
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: np.pl ? np.pl.trackArtist : ""
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                    }
                }
                Row {
                    id: ctl
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    RoundBtn { icon: "󰒮"; onClicked: if (np.pl) np.pl.previous() }
                    RoundBtn { icon: np.pl && np.pl.isPlaying ? "󰏤" : "󰐊"; onClicked: if (np.pl) np.pl.togglePlaying() }
                    RoundBtn { icon: "󰒭"; onClicked: if (np.pl) np.pl.next() }
                }
            }
        }
    }
}
