pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which centred picker is open on the main monitor ("", "charms", "clip", "prefs", "notes"), and the
// calendar panel next to the side bar clock. Binds call: qs ipc call picker charms|clip|prefs|notes
Singleton {
    id: root
    property string open: ""
    property bool calOpen: false
    // quick panel on the right of the main monitor (Super+A)
    property bool quickOpen: false
    function toggleQuick() { open = ""; calOpen = false; quickOpen = !quickOpen }

    function toggle(name) { calOpen = false; quickOpen = false; open = open === name ? "" : name }
    function close() { open = "" }
    function toggleCal() { open = ""; calOpen = !calOpen }

    IpcHandler {
        target: "picker"
        function charms(): void { root.toggle("charms") }
        function clip(): void { root.toggle("clip") }
        function prefs(): void { root.toggle("prefs") }
        function notes(): void { root.toggle("notes") }
        function cal(): void { root.toggleCal() }
        function quick(): void { root.toggleQuick() }
        function close(): void { root.close(); root.calOpen = false; root.quickOpen = false }
    }
}
