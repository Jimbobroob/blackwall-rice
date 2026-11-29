import QtQuick
import "../theme"
import "../services"
import "../services/calendar-logic.js" as L

// Hour timeline for one day or a week: work-day tag (office / home / off) by each date, all-day events and holidays on top, timed events as blocks (overlaps sit side by side).
// Drag on empty space to create an event (15 minute snap); click an event to open it.
Item {
    id: g

    property var days: []            // ["YYYY-MM-DD", ...]
    property real hourH: 48
    readonly property int gutter: 54
    readonly property real colW: (width - gutter) / Math.max(1, days.length)
    property string today: L.ds(new Date())
    property real nowMin: new Date().getHours() * 60 + new Date().getMinutes()
    signal createRequested(string date, int startMin, int endMin)
    signal openEvent(var occ)

    Timer {
        interval: 30000; repeat: true; running: true
        onTriggered: { const n = new Date(); g.today = L.ds(n); g.nowMin = n.getHours() * 60 + n.getMinutes() }
    }

    // your work day as a small dot + word (office / home / off)
    component DayTag: Row {
        property string date: ""
        readonly property var st: Calendar.status(date)
        spacing: 4
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: Calendar.statusColor(parent.st.status) }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.st.status
            color: parent.st.status === "off" && parent.st.why === "weekend" ? Theme.muted : Calendar.statusColor(parent.st.status)
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.letterSpacing: 1
        }
    }

    // tallest all-day stack among the visible days
    readonly property int allDayRows: { let m = 0; for (const d of days) m = Math.max(m, Calendar.allDay(d).length); return m }

    // header: weekday + date, then all-day chips
    Item {
        id: head
        width: parent.width
        height: 34 + (g.allDayRows ? g.allDayRows * 22 + 6 : 0)
        Repeater {
            model: g.days
            Item {
                id: hd
                required property string modelData
                required property int index
                x: g.gutter + index * g.colW; width: g.colW; height: head.height
                readonly property bool isToday: modelData === g.today
                Text {
                    x: 6; y: 4
                    text: Qt.locale("en_US").dayName((L.weekday(hd.modelData) + 1) % 7, Locale.ShortFormat).toUpperCase()
                    color: hd.isToday ? Theme.red : Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5
                }
                DayTag { anchors.right: parent.right; anchors.rightMargin: 6; y: 4; date: hd.modelData }
                Text {
                    x: 6; y: 15
                    text: Number(hd.modelData.slice(8))
                    color: hd.isToday ? Theme.red : Theme.text
                    font.family: "Rajdhani"; font.pixelSize: 20; font.bold: true
                }
                Column {
                    x: 2; y: 38; width: parent.width - 6; spacing: 2
                    Repeater {
                        model: Calendar.allDay(hd.modelData)
                        Rectangle {
                            required property var modelData
                            width: parent.width; height: 20; radius: 4
                            color: Qt.rgba(Calendar.colorOf(modelData.color).r, Calendar.colorOf(modelData.color).g, Calendar.colorOf(modelData.color).b, 0.28)
                            Text {
                                x: 6; width: parent.width - 10; anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight; text: modelData.title
                                color: Theme.text
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                            }
                            TapHandler { onTapped: g.openEvent(modelData) }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: fl
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom }
        contentHeight: 24 * g.hourH
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Component.onCompleted: contentY = Math.max(0, Math.min(contentHeight - height, (new Date().getHours() - 1) * g.hourH))

        Item {
            id: tl
            width: fl.width; height: 24 * g.hourH

            // hour lines and labels
            Repeater {
                model: 24
                Item {
                    required property int index
                    y: index * g.hourH; width: tl.width; height: g.hourH
                    Text {
                        x: 0; width: g.gutter - 8; y: -7
                        horizontalAlignment: Text.AlignRight
                        visible: index > 0
                        text: L.pad(index) + ":00"
                        color: Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                    }
                    Rectangle { x: g.gutter; width: parent.width - g.gutter; height: 1; color: Settings.borderColor }
                    Rectangle { x: g.gutter; y: g.hourH / 2; width: parent.width - g.gutter; height: 1; color: Settings.borderColor; opacity: 0.35 }
                }
            }
            // column dividers
            Repeater {
                model: g.days.length
                Rectangle { required property int index; x: g.gutter + index * g.colW; width: 1; height: tl.height; color: Settings.borderColor }
            }

            // drag to create
            MouseArea {
                id: drag
                x: g.gutter; width: tl.width - g.gutter; height: tl.height
                property int dayIdx: -1
                property real y0: 0
                property real y1: 0
                property bool active: false
                function snap(y) { return Math.max(0, Math.min(1440, Math.round(y / g.hourH * 4) * 15)) }
                onPressed: m => { dayIdx = Math.max(0, Math.min(g.days.length - 1, Math.floor(m.x / g.colW))); y0 = m.y; y1 = m.y; active = true }
                onPositionChanged: m => { if (active) y1 = m.y }
                onReleased: {
                    if (!active) return
                    active = false
                    let a = snap(Math.min(y0, y1)), b = snap(Math.max(y0, y1))
                    if (Math.abs(y1 - y0) < 8) { a = Math.floor(y0 / g.hourH * 2) * 30; b = a + 60 }   // plain click: one hour from the half hour
                    if (b - a < 15) b = a + 15
                    g.createRequested(g.days[dayIdx], a, Math.min(b, 1439))
                }
                onCanceled: active = false
            }
            Rectangle {
                visible: drag.active && Math.abs(drag.y1 - drag.y0) >= 8
                x: g.gutter + drag.dayIdx * g.colW + 2; width: g.colW - 4
                y: drag.snap(Math.min(drag.y0, drag.y1)) * g.hourH / 60
                height: Math.max(8, (drag.snap(Math.max(drag.y0, drag.y1)) - drag.snap(Math.min(drag.y0, drag.y1))) * g.hourH / 60)
                radius: 4; color: Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.25)
                border { width: 1; color: Theme.red }
            }

            // events
            Repeater {
                model: g.days.length
                Item {
                    id: col
                    required property int index
                    x: g.gutter + index * g.colW; width: g.colW; height: tl.height
                    Repeater {
                        model: Calendar.timed(g.days[col.index])
                        Rectangle {
                            id: ev
                            required property var modelData
                            readonly property color c: Calendar.colorOf(modelData.color)
                            readonly property real s: L.mins(modelData.start)
                            readonly property real e: modelData.end ? L.mins(modelData.end) : s + 60
                            x: 2 + modelData.col * (col.width - 4) / modelData.cols
                            width: (col.width - 4) / modelData.cols - 2
                            y: s * g.hourH / 60 + 1
                            height: Math.max(18, (e - s) * g.hourH / 60 - 2)
                            radius: 6
                            color: Qt.rgba(c.r, c.g, c.b, 0.26)
                            clip: true
                            Rectangle { width: 3; height: parent.height; color: ev.c }
                            Column {
                                x: 9; y: 3; width: parent.width - 12
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    text: ev.modelData.title + (ev.modelData.recurring ? "  󰑖" : "")
                                    color: Theme.text
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                                }
                                Text {
                                    visible: ev.height > 34
                                    text: ev.modelData.start + (ev.modelData.end ? " – " + ev.modelData.end : "")
                                    color: Theme.muted
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                                }
                            }
                            TapHandler { onTapped: g.openEvent(ev.modelData) }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
            }

            // now
            Rectangle {
                visible: g.days.indexOf(g.today) >= 0
                x: g.gutter + Math.max(0, g.days.indexOf(g.today)) * g.colW; width: g.colW
                y: g.nowMin * g.hourH / 60 - 1; height: 2; color: Theme.red
                Rectangle { x: -4; y: -3; width: 8; height: 8; radius: 4; color: Theme.red }
            }
        }
    }
}
