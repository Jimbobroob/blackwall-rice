import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "charms.js" as Data

// Emoji, kaomoji and symbols picker. Super+. -> `qs ipc call picker charms`.
// Type to search, Tab switches section, arrows move, Enter copies (you paste with Ctrl+V), Esc closes.
PickerPanel {
    id: root

    cardWidth: 800
    cardHeight: 500
    shown: PickerState.open === "charms"
    onCloseRequested: PickerState.close()
    WlrLayershell.namespace: "rice-charms"

    readonly property var tabs: ["kaomoji", "emoji", "symbols"]
    readonly property var cols: [2, 8, 8]
    property int tab: 1
    property int sel: 0
    readonly property string query: input.text.toLowerCase().replace(/ё/g, "е")
    readonly property var lists: [Data.KAOMOJI, Data.EMOJI, Data.SYMBOLS]
    // words in charms.js are already lower case; a symbol itself also matches
    readonly property var view: query ? lists[tab].filter(e => e[1].includes(query) || e[0].toLowerCase().includes(query)) : lists[tab]
    readonly property var cur: view[sel] ?? null

    function go(i) { if (view.length) sel = Math.max(0, Math.min(i, view.length - 1)) }
    function fire() {
        if (!cur) return
        Quickshell.execDetached(["wl-copy", "--", cur[0]])
        PickerState.close()
    }
    onOpened: { input.text = ""; sel = 0; input.forceActiveFocus() }
    onQueryChanged: sel = 0
    onTabChanged: { sel = 0; grids.itemAt(tab)?.positionViewAtBeginning() }
    onSelChanged: grids.itemAt(tab)?.positionViewAtIndex(sel, GridView.Contain)

    // search box with the section chips on the right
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
            // arrows walk the grid, not the text: queries are one word
            Keys.onPressed: e => {
                const n = root.cols[root.tab]
                if (e.key === Qt.Key_Escape) PickerState.close()
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire()
                else if (e.key === Qt.Key_Tab) root.tab = (root.tab + 1) % 3
                else if (e.key === Qt.Key_Backtab) root.tab = (root.tab + 2) % 3
                else if (e.key === Qt.Key_Left) root.go(root.sel - 1)
                else if (e.key === Qt.Key_Right) root.go(root.sel + 1)
                else if (e.key === Qt.Key_Up) root.go(root.sel - n)
                else if (e.key === Qt.Key_Down) root.go(root.sel + n)
                else return
                e.accepted = true
            }
        }
        Row {
            id: chips
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater {
                model: root.tabs
                Rectangle {
                    required property string modelData
                    required property int index
                    width: chipText.width + 20; height: 28
                    radius: Settings.radiusSmall
                    color: root.tab === index ? Theme.red : "transparent"
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: root.tab === parent.index ? Theme.base : Theme.muted
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                    }
                    TapHandler { onTapped: { root.tab = parent.index; input.forceActiveFocus() } }
                }
            }
        }
    }

    // one grid per section, all kept alive so Tab only hides/shows them
    Item {
        id: grid
        anchors { left: parent.left; leftMargin: 12; top: search.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: 30 }
        width: 480

        Repeater {
            id: grids
            model: 3
            GridView {
                id: g
                required property int index
                anchors.fill: parent
                visible: root.tab === index
                clip: true
                cellWidth: width / root.cols[index]
                cellHeight: index === 0 ? 44 : cellWidth
                model: root.query && root.tab === index ? root.view : root.lists[index]
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: d
                    required property var modelData
                    required property int index
                    readonly property bool on: root.sel === index
                    width: g.cellWidth; height: g.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: 2 }
                        radius: Settings.radiusSmall
                        color: d.on ? Theme.overlay : "transparent"
                        border { width: 1; color: d.on ? Theme.red : "transparent" }
                        // Fit: long kaomoji and ZWJ emoji would otherwise spill out of the cell
                        Text {
                            anchors { fill: parent; margins: 4 }
                            text: d.modelData[0]
                            textFormat: Text.PlainText
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            fontSizeMode: g.index === 0 || d.modelData[0].includes("‍") ? Text.Fit : Text.FixedSize
                            minimumPixelSize: 6
                            font { family: "JetBrainsMono Nerd Font"; pixelSize: g.index === 0 ? 14 : 24 }
                            color: Theme.text
                        }
                    }
                    // click selects, clicking the selected one copies it
                    TapHandler { onTapped: d.on ? root.fire() : root.sel = d.index }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }

    // selected item, big
    Rectangle {
        anchors { left: grid.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: grid.top; bottom: grid.bottom }
        radius: Settings.radiusSmall
        color: Theme.base
        border { width: 1; color: Theme.overlay }

        Text {
            x: 14; y: 12
            text: root.cur ? (root.sel + 1) + " / " + root.view.length : ""
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
        }
        Text {
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: keys.top; margins: 30 }
            text: root.cur ? root.cur[0] : ""
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            fontSizeMode: Text.Fit
            minimumPixelSize: 8
            font { family: "JetBrainsMono Nerd Font"; pixelSize: 96 }
            color: Theme.text
        }
        Text {
            id: keys
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
            elide: Text.ElideRight
            text: root.cur ? root.cur[1] : ""
            color: Theme.muted
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
        }
        Text { anchors.centerIn: parent; visible: !root.cur; text: "no matches"; color: Theme.muted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
        text: "←↑↓→ select    ↵ copy    tab section    esc close"
        color: Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
    }
}
