import QtQuick
import "../theme"
import "../services"
import "../services/calendar-logic.js" as L

// Event editor (new or existing). Fields: title, date, start / end (or all day, optionally to a later date), "my day"
// (what it does to your work day: no change / off / office / home), repeat (every N days / weeks on chosen
// days / months / years, optional end date), alert, colour, notes. For a repeating event you pick whether a change or a
// delete hits this event only or all of them. New events get two shortcuts: birthday (yearly, all day, work day unchanged)
// and time off (all day, off). Tab walks the text fields, Enter saves, Esc cancels.
Rectangle {
    id: ed

    property var occ: null            // existing occurrence, or null for a new event
    property string initDate: L.ds(new Date())
    property int initStart: 9 * 60
    property int initEnd: 10 * 60
    signal done()

    readonly property bool isNew: occ === null
    readonly property bool recurring: occ !== null && occ.recurring
    property string scope: "all"      // recurring edits: "one" | "all"

    property string fDate: ""
    property bool fAll: false
    property string fColor: "red"
    property int fAlert: 10
    property string fFreq: "none"
    property int fInterval: 1
    property var fDays: []
    property string fDay: ""
    readonly property var alertOpts: [[-1, "none"], [0, "at start"], [5, "5 min"], [10, "10 min"], [30, "30 min"], [60, "1 hour"], [1440, "1 day"]]
    readonly property var dayOpts: [["", "no change"], ["off", "off"], ["office", "office"], ["home", "home"]]
    readonly property var freqOpts: [["none", "never"], ["daily", "daily"], ["weekly", "weekly"], ["monthly", "monthly"], ["yearly", "yearly"]]

    readonly property bool repeatEditable: !recurring || scope === "all"
    readonly property bool dateOk: L.validDate(fDate)
    readonly property bool startOk: fAll || L.validTime(tStart.text)
    readonly property bool endOk: fAll || (L.validTime(tEnd.text) && L.mins(tEnd.text) > L.mins(tStart.text))
    readonly property bool untilOk: tUntil.text === "" || L.validDate(tUntil.text)
    readonly property bool toOk: !fAll || tTo.text === "" || (L.validDate(tTo.text) && dateOk && tTo.text >= fDate)
    readonly property int span: fAll && dateOk && tTo.text !== "" && L.validDate(tTo.text) ? Math.max(0, L.dayDiff(fDate, tTo.text)) : 0
    readonly property bool valid: dateOk && startOk && endOk && untilOk && toOk

    Component.onCompleted: {
        if (occ) {
            tTitle.text = occ.title || ""
            fDate = occ.date
            fAll = !!occ.allDay
            tStart.text = occ.start || "09:00"
            tEnd.text = occ.end || "10:00"
            fColor = occ.color || "red"
            fAlert = occ.alert === undefined ? 10 : occ.alert
            tNotes.text = occ.notes || ""
            fDay = occ.day || ""
            tTo.text = occ.span > 0 ? L.addDays(occ.date, occ.span) : ""
            const base = Calendar.find(occ.id)
            const r = (base && base.repeat) || { freq: "none" }
            fFreq = r.freq || "none"; fInterval = r.interval || 1
            fDays = r.days && r.days.length ? r.days.slice() : [L.weekday(occ.baseDate)]
            tUntil.text = r.until || ""
            scope = "all"
        } else {
            fDate = initDate
            tStart.text = L.hhmm(initStart); tEnd.text = L.hhmm(initEnd)
            fDays = [L.weekday(initDate)]
        }
        tTitle.forceActiveFocus()
    }

    function fields() {
        const f = { title: tTitle.text.trim() || "(no title)", allDay: fAll, color: fColor, notes: tNotes.text, alert: fAlert, day: fDay, span: span }
        if (fAll) { f.start = undefined; f.end = undefined } else { f.start = tStart.text; f.end = tEnd.text }
        return f
    }
    function repeatRule() {
        if (fFreq === "none") return { freq: "none" }
        const r = { freq: fFreq, interval: Math.max(1, fInterval), until: tUntil.text }
        if (fFreq === "weekly") r.days = fDays.slice().sort()
        return r
    }
    function save() {
        if (!valid) return
        const f = fields()
        if (isNew) {
            Calendar.add(Object.assign(f, { date: fDate, repeat: repeatRule() }))
        } else if (!recurring) {
            Calendar.update(occ.id, Object.assign(f, { date: fDate, repeat: repeatRule(), overrides: undefined }))
        } else if (scope === "all") {
            const base = Calendar.find(occ.id)
            const shift = L.dayDiff(occ.date, fDate)
            Calendar.update(occ.id, Object.assign(f, { date: L.addDays(base.date, shift), repeat: repeatRule() }))
        } else if (fDate === occ.date) {
            Calendar.updateOne(occ.id, occ.date, f)
        } else {     // moved to another day: that one drops out of the series and becomes its own event
            Calendar.removeOne(occ.id, occ.date)
            Calendar.add(Object.assign(f, { date: fDate, repeat: { freq: "none" } }))
        }
        done()
    }
    function preset(kind) {
        fAll = true; fAlert = -1; tTo.text = ""
        if (kind === "birthday") { fFreq = "yearly"; fInterval = 1; tUntil.text = ""; fDay = ""; fColor = "magenta" }
        else { fFreq = "none"; fDay = "off"; fColor = "green" }
        if (!tTitle.text.trim()) tTitle.text = kind === "birthday" ? "Birthday" : "Time off"
    }
    function del() {
        if (isNew) return done()
        if (recurring && scope === "one") Calendar.removeOne(occ.id, occ.date)
        else Calendar.remove(occ.id)
        done()
    }

    color: Theme.surface
    radius: Settings.radius
    border { width: 1; color: Settings.borderColor }
    MouseArea { anchors.fill: parent }   // clicks don't fall through to the views
    Keys.onEscapePressed: ed.done()

    component Lbl: Text {
        color: Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5; font.capitalization: Font.AllUppercase
    }
    component Field: Rectangle {
        property alias text: ti.text
        property alias input: ti
        property bool bad: false
        property string hint: ""
        height: 34; radius: Settings.radiusSmall
        color: Theme.base
        border { width: 1; color: bad ? Theme.red : (ti.activeFocus ? Theme.muted : Theme.overlay) }
        TextInput {
            id: ti
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text; clip: true
            selectionColor: Theme.red; selectedTextColor: Theme.base
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
            Keys.onReturnPressed: ed.save()
            Keys.onEnterPressed: ed.save()
            Text { visible: !ti.text; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hint; color: Theme.muted; font: ti.font }
        }
    }
    component Chip: Rectangle {
        property string label: ""
        property bool on: false
        signal clicked()
        height: 28; width: ct.width + 22; radius: Settings.radiusSmall
        color: on ? Theme.red : "transparent"
        border { width: 1; color: on ? Theme.red : Theme.overlay }
        Text { id: ct; anchors.centerIn: parent; text: parent.label; color: parent.on ? Theme.base : Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
        TapHandler { onTapped: parent.clicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    Flickable {
        anchors { fill: parent; margins: 20; bottomMargin: 74 }
        contentHeight: form.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: form
            width: parent.width
            spacing: 12

            Text {
                text: ed.isNew ? "New event" : "Edit event"
                color: Theme.text
                font.family: "Rajdhani"; font.pixelSize: 24; font.bold: true
            }

            // recurring: this event or all of them
            Row {
                visible: ed.recurring
                spacing: 6
                Lbl { anchors.verticalCenter: parent.verticalCenter; text: "applies to"; rightPadding: 6 }
                Chip { label: "this event"; on: ed.scope === "one"; onClicked: ed.scope = "one" }
                Chip { label: "all events"; on: ed.scope === "all"; onClicked: ed.scope = "all" }
            }

            Row {
                visible: ed.isNew
                spacing: 6
                Lbl { anchors.verticalCenter: parent.verticalCenter; text: "quick"; rightPadding: 6 }
                Chip { label: "birthday"; onClicked: ed.preset("birthday") }
                Chip { label: "time off"; onClicked: ed.preset("off") }
            }

            Field { id: tTitle; width: parent.width; hint: "Title"; input.font.pixelSize: 16; height: 40 }

            Row {
                spacing: 10
                Column {
                    spacing: 4
                    Lbl { text: "date  (yyyy-mm-dd)" }
                    Field { width: 150; text: ed.fDate; bad: !ed.dateOk; input.onTextEdited: ed.fDate = text }
                }
                Column {
                    spacing: 4; visible: !ed.fAll
                    Lbl { text: "start" }
                    Field { id: tStart; width: 80; bad: !ed.startOk }
                }
                Column {
                    spacing: 4; visible: !ed.fAll
                    Lbl { text: "end" }
                    Field { id: tEnd; width: 80; bad: !ed.endOk }
                }
                Column {
                    spacing: 4; visible: ed.fAll
                    Lbl { text: "to" }
                    Field { id: tTo; width: 130; hint: "same day"; bad: !ed.toOk }
                }
                Column {
                    spacing: 4
                    Lbl { text: "all day" }
                    Chip { label: ed.fAll ? "yes" : "no"; on: ed.fAll; onClicked: ed.fAll = !ed.fAll }
                }
            }

            Column {
                visible: ed.repeatEditable
                spacing: 6
                Lbl { text: "repeat" }
                Row {
                    spacing: 6
                    Repeater {
                        model: ed.freqOpts
                        Chip { required property var modelData; label: modelData[1]; on: ed.fFreq === modelData[0]; onClicked: ed.fFreq = modelData[0] }
                    }
                }
                Row {
                    visible: ed.fFreq !== "none"
                    spacing: 8
                    Lbl { anchors.verticalCenter: parent.verticalCenter; text: "every" }
                    Chip { label: "−"; onClicked: ed.fInterval = Math.max(1, ed.fInterval - 1) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ed.fInterval + " " + ({ daily: "day", weekly: "week", monthly: "month", yearly: "year" })[ed.fFreq] + (ed.fInterval > 1 ? "s" : "")
                        color: Theme.text; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
                    }
                    Chip { label: "+"; onClicked: ed.fInterval++ }
                    Lbl { anchors.verticalCenter: parent.verticalCenter; text: "until"; leftPadding: 8 }
                    Field { id: tUntil; width: 130; hint: "forever"; bad: !ed.untilOk }
                }
                Row {
                    visible: ed.fFreq === "weekly"
                    spacing: 4
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        Chip {
                            required property string modelData
                            required property int index
                            label: modelData; on: ed.fDays.includes(index)
                            onClicked: ed.fDays = ed.fDays.includes(index) ? (ed.fDays.length > 1 ? ed.fDays.filter(d => d !== index) : ed.fDays) : [...ed.fDays, index]
                        }
                    }
                }
            }
            Column {
                spacing: 6
                Lbl { text: "my day" }
                Row {
                    spacing: 6
                    Repeater {
                        model: ed.dayOpts
                        Chip { required property var modelData; label: modelData[1]; on: ed.fDay === modelData[0]; onClicked: ed.fDay = modelData[0] }
                    }
                }
            }
            Column {
                spacing: 6
                Lbl { text: "alert" }
                Row {
                    spacing: 6
                    Repeater {
                        model: ed.alertOpts
                        Chip { required property var modelData; label: modelData[1]; on: ed.fAlert === modelData[0]; onClicked: ed.fAlert = modelData[0] }
                    }
                }
            }

            Column {
                spacing: 6
                Lbl { text: "colour" }
                Row {
                    spacing: 8
                    Repeater {
                        model: Calendar.colorNames
                        Rectangle {
                            required property string modelData
                            width: 26; height: 26; radius: 13
                            color: Calendar.colorOf(modelData)
                            border { width: 2; color: ed.fColor === modelData ? Theme.text : "transparent" }
                            TapHandler { onTapped: ed.fColor = parent.modelData }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
            }

            Column {
                width: parent.width; spacing: 4
                Lbl { text: "notes" }
                Field { id: tNotes; width: parent.width }
            }
        }
    }

    // buttons
    Row {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 20 }
        spacing: 8
        Rectangle {
            width: 110; height: 36; radius: Settings.radiusSmall
            color: ed.valid ? Theme.red : "transparent"
            border { width: 1; color: ed.valid ? Theme.red : Theme.overlay }
            Text { anchors.centerIn: parent; text: "save"; color: ed.valid ? Theme.base : Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true }
            TapHandler { onTapped: ed.save() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Rectangle {
            width: 90; height: 36; radius: Settings.radiusSmall; color: "transparent"
            border { width: 1; color: Theme.overlay }
            Text { anchors.centerIn: parent; text: "cancel"; color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
            TapHandler { onTapped: ed.done() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Item { width: 1; height: 1 }
        Rectangle {
            visible: !ed.isNew
            width: 90; height: 36; radius: Settings.radiusSmall; color: "transparent"
            border { width: 1; color: Theme.red_dim }
            Text { anchors.centerIn: parent; text: "delete"; color: Theme.red; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
            TapHandler { onTapped: ed.del() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
