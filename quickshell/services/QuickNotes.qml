pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Quick notes for the Super+N popup (pickers/Notes.qml). Plain text, newest edit first, saved to
// ~/.local/state/rice/notes.json shortly after each change. `qs ipc call notes add|list|clear`.
Singleton {
    id: root
    property var items: []   // [{ id, text, updated (ms) }], most recently edited first

    function add(text) {
        const n = { id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6), text: text || "", updated: Date.now() }
        items = [n, ...items]
        saveSoon()
        return n.id
    }
    function find(id) { return items.find(n => n.id === id) ?? null }
    function edit(id, text) {
        const n = find(id)
        if (!n || n.text === text) return
        items = [{ id, text, updated: Date.now() }, ...items.filter(x => x.id !== id)]
        saveSoon()
    }
    function remove(id) { items = items.filter(n => n.id !== id); saveSoon() }
    // leaving a note with nothing in it throws it away
    function dropIfEmpty(id) { const n = find(id); if (n && !n.text.trim()) remove(id) }

    function ago(ms) {
        const m = Math.floor((Date.now() - ms) / 60000)
        if (m < 1) return "now"
        if (m < 60) return m + " min"
        if (m < 1440) return Math.floor(m / 60) + " h"
        return new Date(ms).toLocaleDateString(Qt.locale(), "d MMM")
    }

    function saveSoon() { saver.restart() }
    Timer { id: saver; interval: 400; onTriggered: file.setText(JSON.stringify(root.items)) }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/rice/notes.json"
        printErrors: false
        onLoaded: {
            try { root.items = JSON.parse(text()).filter(n => n && n.id && typeof n.text === "string") } catch (e) { root.items = [] }
        }
    }

    IpcHandler {
        target: "notes"
        function add(text: string): string { return root.add(text) }
        function list(): string { return root.items.map(n => n.text.split("\n")[0]).join("\n") }
        function clear(): void { root.items = []; root.saveSoon() }
    }
}
