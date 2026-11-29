import QtQuick
import "../theme"
import "../services"
import "../fx"

// Framed panel used by the side-monitor widgets: surface fill, thin red-dim border,
// small techy title, angled (cut) top-right corner marker.
Rectangle {
    id: root
    property string title: ""
    default property alias content: holder.data
    property int pad: Settings.pad
    // true: the widget takes mouse input (WidgetHost drops its click-through mask)
    property bool interactive: false
    // no panel at all: just the content floating on the wallpaper
    property bool bare: false

    implicitWidth: holder.childrenRect.width + pad * 2
    implicitHeight: holder.childrenRect.height + pad * 2 + (title !== "" ? 22 : 0)
    // plain translucent panel; opacity is settings.json -> look.glass.card_opacity
    color: bare ? "transparent" : Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Settings.panelAlpha)
    border.width: bare ? 0 : 1
    border.color: Settings.borderColor
    radius: Settings.radius

    Rectangle { visible: !root.bare && Settings.tick; x: Settings.radius; width: 28; height: 2; color: Theme.red }
    Text {
        visible: root.title !== ""
        x: root.pad; y: 12
        text: root.title.toUpperCase()
        color: Settings.titleColor
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 2
    }
    Scanlines { visible: !root.bare }
    Item {
        id: holder
        x: root.pad
        y: root.pad + (root.title !== "" ? 22 : 0)
    }
}
