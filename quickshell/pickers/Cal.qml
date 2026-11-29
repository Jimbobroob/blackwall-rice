import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../fx"

// Calendar and timer on the side monitor, opened by clicking the side bar clock (`qs ipc call picker cal`).
// Month grid (weeks start Monday): ←/→ or the arrows change month, clicking the title jumps back to today.
// The timer is the same one as the drawer's Timer card (services/Timers.qml). Esc or a click outside closes.
PanelWindow {
    id: win

    readonly property bool shown: PickerState.calOpen
    visible: shown || card.opacity > 0
    anchors { left: true }
    margins { left: 50 }
    implicitWidth: 340
    implicitHeight: col.implicitHeight + 28
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-cal"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: PickerState.calOpen = false
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int shift: 0  // months away from the current one
    readonly property date base: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
    readonly property int year: base.getFullYear()
    readonly property int month: base.getMonth()
    readonly property int daysInMonth: new Date(year, month + 1, 0).getDate()
    readonly property int offset: (base.getDay() + 6) % 7
    onShownChanged: if (shown) { shift = 0; pop.play(0); keys.forceActiveFocus() }

    GlitchIn { id: pop; target: card; z: 1 }

    Rectangle {
        id: card
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
        border { width: 1; color: Settings.popBorder }
        radius: Settings.radius
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        Rectangle { visible: Settings.tick; x: Settings.radius; width: 28; height: 3; color: Theme.red; z: 5 }
        Scanlines {}

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) PickerState.calOpen = false
                else if (e.key === Qt.Key_Left) win.shift--
                else if (e.key === Qt.Key_Right) win.shift++
                else if (e.key === Qt.Key_Space) Timers.toggleTimer()
                else return
                e.accepted = true
            }
        }

        Column {
            id: col
            x: 14; y: 14
            width: parent.width - 28
            spacing: 12

            // month title with arrows
            Item {
                width: parent.width; height: 30
                Text {
                    x: 6; anchors.verticalCenter: parent.verticalCenter
                    text: "󰅁"; color: Theme.red
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                    TapHandler { onTapped: win.shift-- }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
                Text {
                    anchors.centerIn: parent
                    text: Qt.locale().monthName(win.month, Locale.LongFormat).toUpperCase() + " " + win.year
                    color: Theme.text
                    font.family: "Rajdhani"; font.pixelSize: 22; font.weight: Font.DemiBold; font.letterSpacing: 2
                    TapHandler { onTapped: win.shift = 0 }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: "󰅂"; color: Theme.red
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                    TapHandler { onTapped: win.shift++ }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }

            Grid {
                columns: 7
                anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    delegate: Text {
                        required property string modelData
                        width: 44; height: 22
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData; color: Theme.red_dim
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                    }
                }
                Repeater {
                    model: 42
                    delegate: Rectangle {
                        required property int index
                        readonly property int day: index - win.offset + 1
                        readonly property bool valid: day >= 1 && day <= win.daysInMonth
                        readonly property bool isToday: valid && win.shift === 0 && day === clock.date.getDate()
                        width: 44; height: 32
                        radius: Settings.radiusSmall
                        color: isToday ? Theme.red : "transparent"
                        visible: index < win.offset + win.daysInMonth || index < 35
                        Text {
                            anchors.centerIn: parent
                            text: parent.valid ? parent.day : ""
                            color: parent.isToday ? Theme.base : (parent.index % 7 >= 5 ? Theme.red : Theme.text)
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: parent.isToday
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.red_dim }

            // timer: big time, presets, start/pause and reset
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Timers.fmt(Timers.timerLeft)
                color: Timers.timerRunning ? Theme.red : Theme.text
                font.family: "Rajdhani"; font.pixelSize: 44; font.bold: true
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: [5, 10, 25, 45]
                    Rectangle {
                        required property int modelData
                        width: 56; height: 28
                        radius: Settings.radiusSmall
                        color: "transparent"
                        border { width: 1; color: Timers.set === modelData * 60 ? Theme.red : Theme.overlay }
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData + "m"
                            color: Timers.set === parent.modelData * 60 ? Theme.red : Theme.muted
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                        }
                        TapHandler { onTapped: Timers.preset(parent.modelData) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Rectangle {
                    width: 120; height: 32
                    radius: Settings.radiusSmall
                    color: Timers.timerRunning ? "transparent" : Theme.red
                    border { width: 1; color: Theme.red }
                    Text {
                        anchors.centerIn: parent
                        text: Timers.timerRunning ? "pause" : "start"
                        color: Timers.timerRunning ? Theme.red : Theme.base
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true
                    }
                    TapHandler { onTapped: Timers.toggleTimer() }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
                Rectangle {
                    width: 80; height: 32
                    radius: Settings.radiusSmall
                    color: "transparent"
                    border { width: 1; color: Theme.overlay }
                    Text {
                        anchors.centerIn: parent
                        text: "reset"; color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
                    }
                    TapHandler { onTapped: Timers.resetTimer() }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }
}
