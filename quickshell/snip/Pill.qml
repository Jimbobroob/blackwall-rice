import QtQuick
import "../theme"
import "../services"

// Toolbar strip over the frozen frame: card surface with the resting red border, content in a centred row.
// Swallows clicks so they don't reach the selection underneath.
Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing
    property real pad: 8

    width: row.width + pad * 2
    height: 44
    radius: Settings.radius
    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
    border.width: 1
    border.color: Settings.borderColor

    MouseArea { anchors.fill: parent }
    Row { id: row; anchors.centerIn: parent }
    // red corner tick, same as the pickers
    Rectangle { visible: Settings.tick; x: Settings.radius; width: 22; height: 2; color: Theme.red }
}
