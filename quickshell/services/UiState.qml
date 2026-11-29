pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Open/closed state of the side-monitor popups (power menu, notification history).
Singleton {
    id: root
    property bool powerOpen: false
    property bool historyOpen: false
    // top drawer on the side monitor (hover the top edge): pinned keeps it open, tab = shown group
    property bool drawerPinned: false
    property int drawerTab: 0
    // bottom deck on the side monitor (hover the bottom edge): pinned keeps it open
    property bool deckPinned: false
    // Wi-Fi / Bluetooth popup next to the side bar: netList = which list is unfolded ("" none, "wifi", "bt")
    property bool netOpen: false
    property string netList: ""

    function togglePower() { historyOpen = false; netOpen = false; powerOpen = !powerOpen }
    function toggleHistory() { powerOpen = false; netOpen = false; historyOpen = !historyOpen }
    // a bar button opens the popup with its list unfolded; pressing it again closes
    function toggleNet(kind) {
        if (netOpen && netList === kind) { netOpen = false; return }
        powerOpen = false; historyOpen = false
        netList = kind; netOpen = true
    }
    function toggleDeck() { deckPinned = !deckPinned }
    function toggleDrawer() { drawerPinned = !drawerPinned }
    function closeAll() { powerOpen = false; historyOpen = false; netOpen = false }

    IpcHandler {
        target: "side"
        function power(): void { root.togglePower() }
        function history(): void { root.toggleHistory() }
        function widgets(): void { root.toggleDrawer() }
        function deck(): void { root.toggleDeck() }
        function net(kind: string): void { root.toggleNet(kind === "bt" ? "bt" : "wifi") }
        function close(): void { root.closeAll() }
    }
}
