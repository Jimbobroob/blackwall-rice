import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"

// Window style label: shown on the monitor whose workspace changed style (Super+Ctrl+Space,
// hypr/modules/layouts.lua -> `qs ipc call layout pop <name> <monitor>`). One instance, moves between screens.
PanelWindow {
    id: win

    property string name: ""
    property bool shown: false
    readonly property var icons: ({ dwindle: "󰕰", master: "󰕬", scrolling: "󱂬", monocle: "󰊓" })

    visible: shown || box.opacity > 0
    anchors { bottom: true }
    margins.bottom: 48
    implicitWidth: 200
    implicitHeight: 30
    color: "transparent"
    mask: Region {}       // click-through
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-layout-osd"

    Timer { id: hide; interval: Settings.data.osd.timeout_ms; onTriggered: win.shown = false }

    IpcHandler {
        target: "layout"
        function pop(name: string, monitor: string): void {
            const s = Quickshell.screens.find(s => s.name === monitor)
            if (s) win.screen = s
            win.name = name
            win.shown = true
            hide.restart()
        }
    }

    Rectangle {
        id: box
        anchors.fill: parent
        radius: height / 2
        color: Theme.base
        border.width: 1
        border.color: Theme.red
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 70 } }

        Row {
            anchors.centerIn: parent
            spacing: 8
            Text {
                text: win.icons[win.name] || ""
                color: Theme.red
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
            }
            Text {
                text: win.name.toUpperCase()
                color: Theme.text
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.letterSpacing: 2
            }
        }
    }
}
