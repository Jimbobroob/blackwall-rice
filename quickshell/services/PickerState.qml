pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which centred picker is open on the main monitor ("", "charms", "clip", "prefs"), and the
// calendar panel next to the side bar clock. Binds call: qs ipc call picker charms|clip|prefs
Singleton {
    id: root
    property string open: ""
    property bool calOpen: false

    function toggle(name) { calOpen = false; open = open === name ? "" : name }
    function close() { open = "" }
    function toggleCal() { open = ""; calOpen = !calOpen }

    IpcHandler {
        target: "picker"
        function charms(): void { root.toggle("charms") }
        function clip(): void { root.toggle("clip") }
        function prefs(): void { root.toggle("prefs") }
        function cal(): void { root.toggleCal() }
        function close(): void { root.close(); root.calOpen = false }
    }
}
