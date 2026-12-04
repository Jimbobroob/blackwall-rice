import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Quick notes, like sticky notes that close with the panel. Super+N -> `qs ipc call picker notes`.
// Grid of notes (newest edit first): arrows move, Enter opens, Ctrl+N new, Delete asks then removes,
// Esc closes. In a note: just type (saved as you go), Esc back to the grid. An emptied note is dropped.
PickerPanel {
    id: root

    cardWidth: 900
    cardHeight: 560
    shown: PickerState.open === "notes"
    onCloseRequested: { leave(); PickerState.close() }
    WlrLayershell.namespace: "rice-notes"

    readonly property var view: QuickNotes.items
    property int sel: 0
    property string editing: ""   // id of the open note, "" = grid
    property bool confirm: false  // "delete?" showing on the selected card
    readonly property var cur: view[sel] ?? null

    function go(i) { confirm = false; sel = Math.max(0, Math.min(i, view.length)) } // view.length = the "+" card
    function open(id) {
        confirm = false
        editing = id
        editor.text = QuickNotes.find(id)?.text ?? ""
        editor.cursorPosition = editor.length
        editor.forceActiveFocus()
    }
    function create() { leave(); open(QuickNotes.add("")) }
    function leave() {
        if (!editing) return
        QuickNotes.dropIfEmpty(editing)
        const i = view.findIndex(n => n.id === editing)
        editing = ""
        sel = Math.max(0, i)
        grid.forceActiveFocus()
    }

    onOpened: { editing = ""; confirm = false; sel = 0; grid.forceActiveFocus() }
    onSelChanged: grid.positionViewAtIndex(sel, GridView.Contain)

    Text {
        x: 20; y: 16
        text: "󰎞  notes"
        color: Settings.titleColor
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
    }
    Text {
        anchors { right: parent.right; rightMargin: 20 }
        y: 16
        text: root.view.length + (root.view.length === 1 ? " note" : " notes")
        color: Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
    }

    // ---- grid ----
    GridView {
        id: grid
        visible: !root.editing
        anchors { fill: parent; topMargin: 44; leftMargin: 14; rightMargin: 14; bottomMargin: 30 }
        cellWidth: Math.floor(width / 4); cellHeight: 156
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.view.length + 1
        currentIndex: root.sel

        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier
            if (ctrl && e.key === Qt.Key_N) root.create()
            else if (e.key === Qt.Key_Escape) { if (root.confirm) root.confirm = false; else PickerState.close() }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                if (root.confirm) { QuickNotes.remove(root.cur.id); root.confirm = false; root.go(root.sel) }
                else if (root.cur) root.open(root.cur.id)
                else root.create()
            }
            else if (e.key === Qt.Key_Delete || (ctrl && e.key === Qt.Key_Backspace)) { if (root.cur) root.confirm = true }
            else if (e.key === Qt.Key_Left) root.go(root.sel - 1)
            else if (e.key === Qt.Key_Right) root.go(root.sel + 1)
            else if (e.key === Qt.Key_Up) root.go(root.sel - 4)
            else if (e.key === Qt.Key_Down) root.go(root.sel + 4)
            else return
            e.accepted = true
        }

        delegate: Item {
            id: cell
            required property int index
            readonly property var note: root.view[index] ?? null
            readonly property bool on: root.sel === index
            width: grid.cellWidth; height: grid.cellHeight

            Rectangle {
                anchors { fill: parent; margins: 6 }
                radius: Settings.radiusSmall
                color: cell.on ? Theme.overlay : Theme.base
                border { width: 1; color: cell.on ? Theme.red : Theme.overlay }

                // new note card
                Text {
                    visible: !cell.note
                    anchors.centerIn: parent
                    text: "+"
                    color: cell.on ? Theme.red : Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 34
                }
                Text {
                    visible: !!cell.note && !(cell.on && root.confirm)
                    anchors { fill: parent; margins: 12; bottomMargin: 28 }
                    text: cell.note ? cell.note.text : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: 6
                    color: cell.on ? Theme.text : Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                }
                Text {
                    visible: !!cell.note && !(cell.on && root.confirm)
                    anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 8 }
                    text: cell.note ? QuickNotes.ago(cell.note.updated) : ""
                    color: Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                }
                Text {
                    visible: cell.on && root.confirm
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: "delete?\n↵ yes   esc no"
                    color: Theme.red
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (!cell.note) root.create()
                        else if (cell.on && !root.confirm) root.open(cell.note.id)
                        else root.go(cell.index)
                        if (!root.editing) grid.forceActiveFocus()
                    }
                }
            }
        }
    }

    // ---- one note ----
    Rectangle {
        visible: !!root.editing
        anchors { fill: parent; topMargin: 44; leftMargin: 20; rightMargin: 20; bottomMargin: 30 }
        radius: Settings.radiusSmall
        color: Theme.base
        border { width: 1; color: Theme.overlay }

        Flickable {
            id: flick
            anchors { fill: parent; margins: 16 }
            contentWidth: width; contentHeight: editor.contentHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            function follow(r) {
                if (r.y < contentY) contentY = r.y
                else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height
            }

            TextEdit {
                id: editor
                width: flick.width
                height: Math.max(flick.height, contentHeight)
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                color: Theme.text
                selectionColor: Theme.red; selectedTextColor: Theme.base
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
                onTextChanged: if (root.editing) QuickNotes.edit(root.editing, text)
                onCursorRectangleChanged: flick.follow(cursorRectangle)
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape) root.leave()
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_N) root.create()
                    else return
                    e.accepted = true
                }
            }
            Text {
                visible: !editor.text
                text: "type a note…"
                color: Theme.muted
                font: editor.font
            }
        }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
        text: root.editing ? "saved as you type    ctrl+n new    esc back"
                           : "←↑↓→ select    ↵ open    ctrl+n new    del remove    esc close"
        color: Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
    }
}
