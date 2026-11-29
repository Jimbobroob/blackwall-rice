import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../theme"
import "../services"

// Clipboard history (cliphist): list on the left, the selected entry in full on the right.
// Super+Shift+V -> `qs ipc call picker clip`. Type to search, Tab cycles all/text/links/images,
// arrows move, Enter copies and pastes into the window you came from, Delete drops the entry, Esc closes.
PickerPanel {
    id: root

    cardWidth: 900
    cardHeight: 520
    shown: PickerState.open === "clip"
    onCloseRequested: PickerState.close()
    WlrLayershell.namespace: "rice-clip"

    readonly property var filters: ["all", "text", "links", "images"]
    property int filter: 0
    property int sel: 0
    property var entries: []
    readonly property string query: input.text.toLowerCase()
    readonly property string cache: Quickshell.cachePath("clip-preview") + "/"

    function kind(t) {
        if (t.startsWith("[[ binary data")) return "images"
        if (/^https?:\/\/\S+$/.test(t.trim())) return "links"
        return "text"
    }
    readonly property var view: entries.filter(e => (filter === 0 || e.type === filters[filter]) && (!query || e.text.toLowerCase().includes(query)))
    readonly property var cur: view[sel] ?? null

    function go(i) { if (view.length) sel = Math.max(0, Math.min(i, view.length - 1)) }
    function fire() {
        if (!cur) return
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/clippaste.sh", cur.id + "\t" + cur.text])
        PickerState.close()
    }
    function drop() {
        if (!cur) return
        del.exec(["sh", "-c", 'printf "%s\\t%s" "$1" "$2" | cliphist delete', "sh", cur.id, cur.text])
    }

    onOpened: { input.text = ""; sel = 0; filter = 0; full = ""; list.running = true; input.forceActiveFocus() }
    onQueryChanged: sel = 0
    onFilterChanged: sel = 0
    onViewChanged: sel = Math.max(0, Math.min(sel, view.length - 1))
    onSelChanged: rows.positionViewAtIndex(sel, ListView.Contain)
    onCurChanged: if (cur) decode.restart()

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const t = l.slice(l.indexOf("\t") + 1)
                    return { id: l.slice(0, l.indexOf("\t")), text: t, type: root.kind(t) }
                })
            }
        }
    }
    Process { id: del; onExited: list.running = true }

    // preview: text is decoded (first 4000 chars), images go to a cache file the Image reads
    property string full: ""
    property string imageSrc: ""
    Process {
        id: dec
        stdout: StdioCollector { onStreamFinished: root.full = text }
    }
    Process {
        id: img
        onExited: root.imageSrc = "file://" + root.cache + root.imgId
    }
    property string imgId: ""
    Timer {
        id: decode
        interval: 80 // holding an arrow key shouldn't hit cliphist on every row
        onTriggered: {
            if (!root.cur) return
            if (root.cur.type === "images") {
                root.imageSrc = ""
                root.imgId = root.cur.id
                img.exec(["sh", "-c", 'mkdir -p "$1" && f="$1$2" && { [ -s "$f" ] || { cliphist decode "$2" > "$f.$$" && mv "$f.$$" "$f"; }; }', "sh", root.cache, root.cur.id])
            } else {
                dec.exec(["sh", "-c", 'cliphist decode "$1" | head -c 4000', "sh", root.cur.id])
            }
        }
    }

    Rectangle {
        id: search
        x: 12; y: 12
        width: parent.width - 24; height: 40
        radius: Settings.radiusSmall
        color: Theme.base
        border { width: 1; color: Theme.overlay }

        Text {
            id: lens
            x: 12; anchors.verticalCenter: parent.verticalCenter
            text: "󰍉"; color: Theme.red
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16
        }
        TextInput {
            id: input
            anchors { left: lens.right; leftMargin: 10; right: chips.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            color: Theme.text
            selectionColor: Theme.red; selectedTextColor: Theme.base
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
            clip: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) PickerState.close()
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire()
                else if (e.key === Qt.Key_Tab) root.filter = (root.filter + 1) % 4
                else if (e.key === Qt.Key_Backtab) root.filter = (root.filter + 3) % 4
                else if (e.key === Qt.Key_Up) root.go(root.sel - 1)
                else if (e.key === Qt.Key_Down) root.go(root.sel + 1)
                else if (e.key === Qt.Key_Delete) root.drop()
                else return
                e.accepted = true
            }
        }
        Row {
            id: chips
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater {
                model: root.filters
                Rectangle {
                    required property string modelData
                    required property int index
                    width: chipText.width + 20; height: 28
                    radius: Settings.radiusSmall
                    color: root.filter === index ? Theme.red : "transparent"
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: root.filter === parent.index ? Theme.base : Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                    }
                    TapHandler { onTapped: { root.filter = parent.index; input.forceActiveFocus() } }
                }
            }
        }
    }

    ListView {
        id: rows
        anchors { left: parent.left; leftMargin: 12; top: search.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: 30 }
        width: 420
        clip: true
        spacing: 2
        model: root.view
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool on: root.sel === index
            width: rows.width; height: 32
            radius: Settings.radiusSmall
            color: on ? Theme.overlay : "transparent"
            Rectangle { visible: row.on; x: 3; y: 7; width: 2; height: parent.height - 14; radius: 1; color: Theme.red }
            Text {
                x: 14; width: 24; anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.type === "images" ? "󰋩" : row.modelData.type === "links" ? "󰌷" : "󰦨"
                color: row.on ? Theme.red : Theme.muted
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
            }
            Text {
                x: 44; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.text.replace(/\s+/g, " ")
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: row.on ? Theme.text : Theme.muted
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: row.on ? root.fire() : root.sel = row.index }
        }
    }

    Rectangle {
        anchors { left: rows.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: rows.top; bottom: rows.bottom }
        radius: Settings.radiusSmall
        color: Theme.base
        border { width: 1; color: Theme.overlay }
        clip: true

        Text {
            x: 14; y: 12
            text: root.cur ? (root.sel + 1) + " / " + root.view.length + "  ·  " + root.cur.type : ""
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
        }
        Text {
            visible: root.cur && root.cur.type !== "images"
            anchors { fill: parent; topMargin: 36; margins: 14 }
            text: root.full
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            color: root.cur && root.cur.type === "links" ? Theme.magenta : Theme.text
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
        }
        Image {
            visible: root.cur && root.cur.type === "images"
            anchors { fill: parent; topMargin: 36; margins: 14 }
            source: root.imageSrc
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        Text { anchors.centerIn: parent; visible: !root.cur; text: "nothing copied yet"; color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
        text: "↑↓ select    ↵ paste    del remove    tab filter    esc close"
        color: Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
    }
}
