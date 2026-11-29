import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../services/calendar-logic.js" as L
import "../fx"

// Calendar on the side monitor, opened by clicking the side bar clock (`qs ipc call picker cal`).
// Left: month overview, the timer (shared with the drawer's Timer card) and what is coming up.
// Right: Day / Week / Month view with an hour timeline; drag on empty space or press N to add an event, click one to edit it.
// Events (with repeats and alerts) are saved to ~/.local/state/rice/calendar.json, see services/Calendar.qml.
// Keys: ←/→ previous/next, T today, D/W/M view, N new event, Space timer start/pause, Esc closes.
PanelWindow {
    id: win

    readonly property bool shown: PickerState.calOpen
    visible: shown || card.opacity > 0
    anchors { left: true }
    margins { left: 50 }
    implicitWidth: 1220
    implicitHeight: 800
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
    readonly property string today: L.ds(clock.date)
    property string sel: today
    property string view: "week"          // day | week | month
    property var editing: null            // { occ, date, start, end } while the editor is open

    onShownChanged: if (shown) { sel = today; editing = null; pop.play(0); keys.forceActiveFocus() }

    readonly property var days: view === "day" ? [sel] : view === "week" ? Array.from({ length: 7 }, (_, i) => L.addDays(L.weekStart(sel), i)) : []
    readonly property string title: {
        const d = L.parse(sel), en = Qt.locale("en_US")
        if (view === "day") return en.toString(d, "dddd d MMMM yyyy")
        if (view === "month") return en.toString(d, "MMMM yyyy")
        const a = L.parse(days[0]), b = L.parse(days[6])
        return a.getMonth() === b.getMonth() ? a.getDate() + " – " + en.toString(b, "d MMMM yyyy") : en.toString(a, "d MMM") + " – " + en.toString(b, "d MMM yyyy")
    }
    function shift(n) {
        const d = L.parse(sel)
        if (view === "month") { d.setDate(1); d.setMonth(d.getMonth() + n); sel = L.ds(d) }
        else sel = L.addDays(sel, n * (view === "week" ? 7 : 1))
    }
    function addEvent(date, a, b) { editing = { occ: null, date: date || sel, start: a === undefined ? 9 * 60 : a, end: b === undefined ? 10 * 60 : b } }
    function openOcc(o) { if (!o.holiday) editing = { occ: o, date: o.date, start: 0, end: 0 } }   // holidays are read-only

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
                if (win.editing) return
                if (e.key === Qt.Key_Escape) PickerState.calOpen = false
                else if (e.key === Qt.Key_Left) win.shift(-1)
                else if (e.key === Qt.Key_Right) win.shift(1)
                else if (e.key === Qt.Key_T) win.sel = win.today
                else if (e.key === Qt.Key_D) win.view = "day"
                else if (e.key === Qt.Key_W) win.view = "week"
                else if (e.key === Qt.Key_M) win.view = "month"
                else if (e.key === Qt.Key_N) win.addEvent()
                else if (e.key === Qt.Key_Space) Timers.toggleTimer()
                else return
                e.accepted = true
            }
        }

        component Btn: Rectangle {
            property string label: ""
            property bool on: false
            property bool accent: false
            signal clicked()
            height: 30; width: bt.width + 24; radius: Settings.radiusSmall
            color: on || accent ? Theme.red : "transparent"
            border { width: 1; color: on || accent ? Theme.red : Theme.overlay }
            Text { id: bt; anchors.centerIn: parent; text: parent.label; color: parent.on || parent.accent ? Theme.base : Theme.text; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: parent.accent }
            TapHandler { onTapped: parent.clicked() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }

        // ---------------- left column ----------------
        Item {
            id: left
            x: 18; y: 18; width: 280; height: parent.height - 36

            // mini month
            Item {
                id: mini
                width: parent.width; height: 270
                readonly property var d: L.parse(win.sel)
                readonly property string start: L.weekStart(L.ds(new Date(d.getFullYear(), d.getMonth(), 1)))
                Text {
                    x: 4; y: 4
                    text: Qt.locale("en_US").toString(mini.d, "MMMM yyyy").toUpperCase()
                    color: Theme.text
                    font.family: "Rajdhani"; font.pixelSize: 20; font.weight: Font.DemiBold; font.letterSpacing: 2
                }
                Text {
                    anchors { right: next.left; rightMargin: 14; verticalCenter: next.verticalCenter }
                    text: "󰅁"; color: Theme.red; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { const d = L.parse(win.sel); d.setDate(1); d.setMonth(d.getMonth() - 1); win.sel = L.ds(d) } }
                }
                Text {
                    id: next
                    anchors { right: parent.right; rightMargin: 4; top: parent.top; topMargin: 4 }
                    text: "󰅂"; color: Theme.red; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: { const d = L.parse(win.sel); d.setDate(1); d.setMonth(d.getMonth() + 1); win.sel = L.ds(d) } }
                }
                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    Text {
                        required property string modelData
                        required property int index
                        x: index * 40; y: 36; width: 40; horizontalAlignment: Text.AlignHCenter
                        text: modelData; color: Theme.red_dim
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                    }
                }
                Repeater {
                    model: 42
                    Rectangle {
                        id: mc
                        required property int index
                        readonly property string date: L.addDays(mini.start, index)
                        readonly property bool inMonth: date.slice(0, 7) === win.sel.slice(0, 7)
                        readonly property bool isToday: date === win.today
                        readonly property bool isSel: date === win.sel
                        // tint days that aren't the usual: home, or off on a work day (holiday, time off)
                        readonly property var st: Calendar.status(date)
                        readonly property color tint: Calendar.statusColor(st.status)
                        x: (index % 7) * 40 + 2; y: 54 + Math.floor(index / 7) * 36; width: 36; height: 32; radius: Settings.radiusSmall
                        color: isToday ? Theme.red : inMonth && (st.status === "home" || (st.status === "off" && st.why !== "weekend")) ? Qt.rgba(tint.r, tint.g, tint.b, 0.2) : "transparent"
                        border { width: isSel && !isToday ? 1 : 0; color: Theme.red }
                        Text {
                            anchors.centerIn: parent; anchors.verticalCenterOffset: -2
                            text: Number(mc.date.slice(8))
                            color: mc.isToday ? Theme.base : (mc.inMonth ? Theme.text : Theme.muted)
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: mc.isToday
                        }
                        Rectangle {
                            visible: Calendar.count(mc.date) > 0
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                            width: 4; height: 4; radius: 2; color: mc.isToday ? Theme.base : Theme.red
                        }
                        TapHandler { onTapped: win.sel = mc.date; onDoubleTapped: { win.sel = mc.date; win.view = "day" } }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
            }

            Rectangle { y: mini.height + 4; width: parent.width; height: 1; color: Settings.borderColor }

            // timer
            Column {
                id: timerBox
                y: mini.height + 16; width: parent.width; spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Timers.fmt(Timers.timerLeft)
                    color: Timers.timerRunning ? Theme.red : Theme.text
                    font.family: "Rajdhani"; font.pixelSize: 38; font.bold: true
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    Repeater {
                        model: [5, 10, 25, 45]
                        Rectangle {
                            required property int modelData
                            width: 48; height: 26; radius: Settings.radiusSmall; color: "transparent"
                            border { width: 1; color: Timers.set === modelData * 60 ? Theme.red : Theme.overlay }
                            Text { anchors.centerIn: parent; text: parent.modelData + "m"; color: Timers.set === parent.modelData * 60 ? Theme.red : Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                            TapHandler { onTapped: Timers.preset(parent.modelData) }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Btn { label: Timers.timerRunning ? "pause" : "start"; accent: !Timers.timerRunning; onClicked: Timers.toggleTimer() }
                    Btn { label: "reset"; onClicked: Timers.resetTimer() }
                }
            }

            Rectangle { y: timerBox.y + timerBox.height + 12; width: parent.width; height: 1; color: Settings.borderColor }

            // coming up
            Column {
                id: upBox
                y: timerBox.y + timerBox.height + 24; width: parent.width; spacing: 4
                Text { text: "COMING UP"; color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5 }
                Repeater {
                    model: Calendar.upcoming(7)
                    Rectangle {
                        required property var modelData
                        width: upBox.width; height: 38; radius: Settings.radiusSmall
                        color: hov.hovered ? Theme.overlay : "transparent"
                        Rectangle { x: 6; y: 8; width: 3; height: 22; radius: 1; color: Calendar.colorOf(modelData.color) }
                        Column {
                            x: 18; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 26
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.title; color: Theme.text; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                            Text {
                                text: (modelData.date === win.today ? "today" : modelData.date === L.addDays(win.today, 1) ? "tomorrow" : Qt.locale("en_US").toString(L.parse(modelData.date), "ddd d MMM"))
                                    + (modelData.span > 0 ? " · " + (modelData.span + 1) + " days" : modelData.allDay || !modelData.start ? " · all day" : " · " + modelData.start)
                                color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                            }
                        }
                        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: { win.sel = modelData.date; win.openOcc(modelData) } }
                    }
                }
                Text { visible: Calendar.upcoming(1).length === 0; text: "nothing planned"; color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
            }
        }

        Rectangle { x: left.x + left.width + 12; y: 18; width: 1; height: parent.height - 36; color: Settings.borderColor }

        // ---------------- right: header + view ----------------
        Item {
            id: right
            x: left.x + left.width + 26; y: 18
            width: parent.width - x - 18; height: parent.height - 36

            Item {
                id: header
                width: parent.width; height: 44
                Row {
                    spacing: 6; anchors.verticalCenter: parent.verticalCenter
                    Btn { label: "today"; onClicked: win.sel = win.today }
                    Btn { label: "‹"; onClicked: win.shift(-1) }
                    Btn { label: "›"; onClicked: win.shift(1) }
                }
                Text {
                    anchors.centerIn: parent
                    text: win.title
                    color: Theme.text
                    font.family: "Rajdhani"; font.pixelSize: 26; font.bold: true
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Btn { label: "day"; on: win.view === "day"; onClicked: win.view = "day" }
                    Btn { label: "week"; on: win.view === "week"; onClicked: win.view = "week" }
                    Btn { label: "month"; on: win.view === "month"; onClicked: win.view = "month" }
                    Btn { label: "+ new"; accent: true; onClicked: win.addEvent() }
                }
            }

            CalGrid {
                visible: win.view !== "month"
                y: header.height + 6; width: parent.width; height: parent.height - header.height - 6
                days: win.days
                onCreateRequested: (date, a, b) => win.addEvent(date, a, b)
                onOpenEvent: occ => win.openOcc(occ)
            }
            CalMonth {
                visible: win.view === "month"
                y: header.height + 6; width: parent.width; height: parent.height - header.height - 6
                sel: win.sel
                onPicked: date => win.sel = date
                onOpened: date => { win.sel = date; win.view = "day" }
                onOpenEvent: occ => win.openOcc(occ)
            }

            // editor floats over the view
            Loader {
                id: editor
                active: win.editing !== null
                anchors { right: parent.right; top: parent.top; topMargin: header.height + 6; bottom: parent.bottom }
                width: 460
                sourceComponent: CalEdit {
                    occ: win.editing ? win.editing.occ : null
                    initDate: win.editing ? win.editing.date : win.today
                    initStart: win.editing ? win.editing.start : 540
                    initEnd: win.editing ? win.editing.end : 600
                    onDone: { win.editing = null; keys.forceActiveFocus() }
                }
            }
        }
    }
}
