import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../services"
import "../fx"

// Shared shell for the centred pickers (charms, clipboard, settings): a card like the launcher's,
// translucent surface, red border, glitch pop-in. Content goes straight inside; the panel closes on
// Esc (handled by the content) or a click outside.
PanelWindow {
    id: win

    default property alias content: card.data
    property bool shown: false
    property real cardWidth: 760
    property real cardHeight: 520
    signal closeRequested()
    signal opened()

    visible: shown || card.opacity > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    implicitWidth: cardWidth
    implicitHeight: cardHeight

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: win.closeRequested()
    }

    onShownChanged: if (shown) { pop.play(0); opened() }

    GlitchIn { id: pop; target: card; z: 1 }

    Rectangle {
        id: card
        anchors.fill: parent
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
        border.width: 1
        border.color: Settings.popBorder
        radius: Settings.radius
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        // red corner tick, same as the launcher
        Rectangle { visible: Settings.tick; x: Settings.radius; width: 28; height: 3; color: Theme.red; z: 5 }
        Scanlines {}
    }
}
