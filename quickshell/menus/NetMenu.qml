import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import "../theme"
import "../services"
import "../fx"

// Wi-Fi + Bluetooth popup on the side monitor, next to the side bar (bar buttons, or `qs ipc call side net`).
// Each pill toggles its radio; the arrow (or the bar button) unfolds the list below:
//   Wi-Fi: click a network to connect / disconnect, a new secured one asks for the password, right-click forgets a saved one.
//   Bluetooth: click a paired device to connect / disconnect, an unknown one pairs, right-click forgets.
// Scanning only runs while a list is open. Esc or a click outside closes.
PanelWindow {
    id: win

    readonly property bool shown: UiState.netOpen
    visible: shown || card.opacity > 0
    anchors { left: true; bottom: true }
    margins { left: 50; bottom: 6 }
    implicitWidth: 360
    implicitHeight: panel.implicitHeight + 28
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-netmenu"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: UiState.netOpen = false
    }

    onShownChanged: if (shown) { pop.play(0); keys.forceActiveFocus() }

    GlitchIn { id: pop; target: card; z: 1 }

    Rectangle {
        id: card
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
        border { width: 1; color: Settings.popBorder }
        radius: Settings.radius
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 100 } }
        Rectangle { visible: Settings.tick; x: Settings.radius; width: 28; height: 3; color: Theme.red; z: 5 }
        Scanlines {}

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: { if (panel.ask) panel.ask = null; else UiState.netOpen = false }
        }

        NetPanel {
            id: panel
            x: 14; y: 14
            width: parent.width - 28
            active: win.shown
        }
    }
}
