import QtQuick
import "../theme"
import "../services"

// Toolbar button: selected = solid red with dark text, otherwise muted text that lights up on hover.
Rectangle {
    property alias text: lb.text
    property bool on
    signal clicked

    width: lb.implicitWidth + 28
    height: 30
    radius: Settings.radiusSmall
    color: on ? Theme.red : (hv.hovered ? Theme.overlay : "transparent")
    Behavior on color { ColorAnimation { duration: 80 } }

    Text {
        id: lb
        anchors.centerIn: parent
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: parent.on
        font.capitalization: Font.AllUppercase; font.letterSpacing: 1.5
        color: parent.on ? Theme.base : (hv.hovered ? Theme.text : Theme.muted)
    }
    HoverHandler { id: hv; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: parent.clicked() }
}
