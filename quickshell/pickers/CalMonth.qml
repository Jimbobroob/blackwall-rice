import QtQuick
import "../theme"
import "../services"
import "../services/calendar-logic.js" as L

// Month grid, weeks start Monday: day number, work-day tag (office / home / off), events and holidays as coloured chips, "+N more".
// Click a day to select it, double-click to open its day view, click a chip to open the event.
Item {
    id: m

    property string sel: L.ds(new Date())
    readonly property string today: L.ds(new Date())
    readonly property var first: { const d = L.parse(sel); return new Date(d.getFullYear(), d.getMonth(), 1) }
    readonly property string gridStart: L.weekStart(L.ds(first))
    signal picked(string date)
    signal opened(string date)
    signal openEvent(var occ)

    readonly property real headH: 24
    readonly property real cellW: width / 7
    readonly property real cellH: (height - headH) / 6

    Repeater {
        model: ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
        Text {
            required property string modelData
            required property int index
            x: index * m.cellW + 8; y: 4
            text: modelData
            color: index >= 5 ? Theme.red_dim : Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5
        }
    }

    Repeater {
        model: 42
        Rectangle {
            id: cell
            required property int index
            readonly property string date: L.addDays(m.gridStart, index)
            readonly property bool inMonth: date.slice(0, 7) === m.sel.slice(0, 7)
            readonly property bool isToday: date === m.today
            readonly property bool isSel: date === m.sel
            readonly property var occs: Calendar.occ(date)
            x: (index % 7) * m.cellW; y: m.headH + Math.floor(index / 7) * m.cellH
            width: m.cellW; height: m.cellH
            color: isSel ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.08) : "transparent"
            border { width: 1; color: Settings.borderColor }

            Rectangle {
                x: 6; y: 5; width: 24; height: 24; radius: 12
                color: cell.isToday ? Theme.red : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: Number(cell.date.slice(8))
                    color: cell.isToday ? Theme.base : (cell.inMonth ? Theme.text : Theme.muted)
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: cell.isToday || cell.isSel
                }
            }
            Row {
                readonly property var st: Calendar.status(cell.date)
                visible: cell.inMonth
                anchors { right: parent.right; rightMargin: 8 }
                y: 12; spacing: 4
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: Calendar.statusColor(parent.st.status) }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.st.status
                    color: parent.st.status === "off" && parent.st.why === "weekend" ? Theme.muted : Calendar.statusColor(parent.st.status)
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.letterSpacing: 1
                }
            }
            TapHandler { onTapped: m.picked(cell.date); onDoubleTapped: m.opened(cell.date) }

            Column {
                x: 4; y: 34; width: parent.width - 8; spacing: 2
                Repeater {
                    model: cell.occs.slice(0, Math.max(0, Math.floor((cell.height - 40) / 20) - (cell.occs.length > Math.floor((cell.height - 40) / 20) ? 1 : 0)))
                    Rectangle {
                        required property var modelData
                        readonly property color c: Calendar.colorOf(modelData.color)
                        width: parent.width; height: 18; radius: 4
                        color: Qt.rgba(c.r, c.g, c.b, 0.26)
                        Text {
                            x: 6; width: parent.width - 10; anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: (modelData.allDay || !modelData.start ? "" : modelData.start + " ") + modelData.title
                            color: Theme.text
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                        }
                        TapHandler { onTapped: m.openEvent(modelData) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
                Text {
                    readonly property int fit: Math.max(0, Math.floor((cell.height - 40) / 20))
                    visible: cell.occs.length > fit
                    x: 4
                    text: "+" + (cell.occs.length - Math.max(0, fit - 1)) + " more"
                    color: Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                }
            }
        }
    }
}
