import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"

// Settings panel: Super+I -> `qs ipc call picker prefs`. Sections on the left (↑↓ or click), options on the right
// (click or drag). A change is written to settings.json by tools/set.py, which rebuilds the generated files and
// reloads Hyprland about half a second after the last tweak; Quickshell picks the new values up by itself.
PickerPanel {
    id: root

    cardWidth: 720
    cardHeight: 440
    shown: PickerState.open === "prefs"
    onCloseRequested: PickerState.close()
    WlrLayershell.namespace: "rice-prefs"

    property int sec: 0
    // kind: pick (opts are JSON values, labels optional) | slider (from/to/step, unit) | toggle
    readonly property var sections: [
        { name: "look", items: [
            { label: "panel style", kind: "pick", path: "look.style", opts: ["classic", "polished"] },
            { label: "glitch effects", kind: "pick", path: "glitch_level", opts: ["subtle", "medium", "heavy"] },
            { label: "card + bar opacity", kind: "slider", path: "@card_opacity", from: 0.3, to: 1, step: 0.05, digits: 2 },
            { label: "terminal opacity", kind: "slider", path: "look.glass.terminal_opacity", from: 0.3, to: 1, step: 0.02, digits: 2 },
            { label: "panel corner radius", kind: "slider", path: "@radius", from: 0, to: 44, step: 2, digits: 0 },
            { label: "neovim transparent", kind: "toggle", path: "look.nvim_transparent" } ] },
        { name: "bar", items: [
            { label: "main monitor bar", kind: "toggle", path: "bar.main_enabled" },
            { label: "main bar auto-hides", kind: "toggle", path: "bar.main_autohide" },
            { label: "bar font size", kind: "slider", path: "bar.font_size", from: 10, to: 16, step: 1, digits: 0 } ] },
        { name: "clock", items: [
            { label: "format", kind: "pick", path: "clock.format", opts: ["24h", "12h"] } ] },
        { name: "lock", items: [
            { label: "lock after idle (min)", kind: "slider", path: "lock.idle_minutes", from: 5, to: 120, step: 5, digits: 0 } ] }
    ]

    // local values shown while a change is on its way to disk; cleared when Settings reloads
    property var pending: ({})
    // "@name" = the value of the active panel style (polished keeps its own; classic is the plain look.* values)
    function real(path) {
        if (!path.startsWith("@")) return path
        const polished = lookup("look.style") === "polished"
        const n = path.slice(1)
        return polished ? "look.styles.polished." + n : (n === "card_opacity" ? "look.glass.card_opacity" : "look." + n)
    }
    function lookup(path) {
        path = real(path)
        if (path in pending) return pending[path]
        let n = Settings.data
        for (const k of path.split(".")) { if (n === undefined || n === null) return undefined; n = n[k] }
        return n
    }
    function change(path, v) {
        path = real(path)
        const p = Object.assign({}, pending)
        p[path] = v
        pending = p
        apply.restart()
    }
    Connections { target: Settings; function onDataChanged() { if (!apply.running && !run.running) root.pending = ({}) } }
    Timer {
        id: apply
        interval: 500
        onTriggered: {
            const args = Object.keys(root.pending).map(k => k + "=" + JSON.stringify(root.pending[k]))
            if (args.length) run.exec(["python3", Quickshell.env("HOME") + "/.config/quickshell/../tools/set.py"].concat(args))
        }
    }
    Process { id: run; onExited: statusT.restart() }
    Timer { id: statusT; interval: 1500 }

    onOpened: { sec = 0; pending = ({}); keys.forceActiveFocus() }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) PickerState.close()
            else if (e.key === Qt.Key_Down) root.sec = (root.sec + 1) % root.sections.length
            else if (e.key === Qt.Key_Up) root.sec = (root.sec + root.sections.length - 1) % root.sections.length
            else return
            e.accepted = true
        }
    }

    // section list
    Column {
        id: nav
        x: 12; y: 12
        width: 150
        spacing: 4
        Repeater {
            model: root.sections
            Rectangle {
                required property var modelData
                required property int index
                width: nav.width; height: 38
                radius: Settings.radiusSmall
                color: root.sec === index ? Theme.overlay : "transparent"
                Rectangle { visible: root.sec === index; x: 3; y: 9; width: 2; height: 20; radius: 1; color: Theme.red }
                Text {
                    x: 18; anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.name
                    color: root.sec === parent.index ? Theme.text : Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                }
                TapHandler { onTapped: root.sec = parent.index }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
    Rectangle { x: nav.x + nav.width + 10; y: 12; width: 1; height: parent.height - 24 - 24; color: Theme.red_dim }

    // options of the selected section
    Column {
        x: nav.x + nav.width + 30; y: 16
        width: parent.width - x - 20
        spacing: 22

        Repeater {
            model: root.sections[root.sec].items
            Item {
                id: opt
                required property var modelData
                width: parent.width; height: 44
                readonly property var val: root.lookup(modelData.path)

                Text {
                    text: opt.modelData.label
                    color: Theme.muted
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.capitalization: Font.AllUppercase; font.letterSpacing: 1.5
                }

                Loader {
                    y: 20
                    sourceComponent: opt.modelData.kind === "pick" ? pickC : opt.modelData.kind === "slider" ? sliderC : toggleC
                }

                Component {
                    id: pickC
                    Row {
                        spacing: 6
                        Repeater {
                            model: opt.modelData.opts
                            Rectangle {
                                required property string modelData
                                width: t.width + 28; height: 26
                                radius: Settings.radiusSmall
                                color: opt.val === modelData ? Theme.red : "transparent"
                                border { width: 1; color: opt.val === modelData ? Theme.red : Theme.overlay }
                                Text {
                                    id: t
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    color: opt.val === parent.modelData ? Theme.base : Theme.muted
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                                }
                                TapHandler { onTapped: root.change(opt.modelData.path, parent.modelData) }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                            }
                        }
                    }
                }

                Component {
                    id: toggleC
                    Rectangle {
                        width: 52; height: 26
                        radius: 13
                        color: opt.val ? Theme.red : "transparent"
                        border { width: 1; color: opt.val ? Theme.red : Theme.overlay }
                        Rectangle {
                            y: 4; width: 18; height: 18; radius: 9
                            x: opt.val ? parent.width - width - 4 : 4
                            color: opt.val ? Theme.base : Theme.muted
                            Behavior on x { NumberAnimation { duration: 90 } }
                        }
                        TapHandler { onTapped: root.change(opt.modelData.path, !opt.val) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }

                Component {
                    id: sliderC
                    Item {
                        id: sl
                        width: opt.width
                        height: 26
                        readonly property real from: opt.modelData.from
                        readonly property real to: opt.modelData.to
                        readonly property real frac: Math.max(0, Math.min(1, ((opt.val ?? from) - from) / (to - from)))
                        function setFrom(x) {
                            const f = Math.max(0, Math.min(1, (x - track.x) / track.width))
                            const step = opt.modelData.step
                            const v = Math.round((from + f * (to - from)) / step) * step
                            root.change(opt.modelData.path, Number(v.toFixed(3)))
                        }
                        Rectangle {
                            id: track
                            x: 0; width: parent.width - 70; height: 4; radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.overlay
                            Rectangle { width: parent.width * sl.frac; height: parent.height; radius: 2; color: Theme.red }
                            Rectangle {
                                x: parent.width * sl.frac - 6; y: -4; width: 12; height: 12; radius: 6
                                color: Theme.red
                            }
                        }
                        Text {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            text: opt.val === undefined ? "" : Number(opt.val).toFixed(opt.modelData.digits)
                            color: Theme.text
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13
                        }
                        MouseArea {
                            anchors { fill: track; topMargin: -10; bottomMargin: -10 }
                            cursorShape: Qt.PointingHandCursor
                            onPressed: m => sl.setFrom(m.x + track.x)
                            onPositionChanged: m => { if (pressed) sl.setFrom(m.x + track.x) }
                        }
                    }
                }
            }
        }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
        text: (apply.running || run.running) ? "saving…" : statusT.running ? "saved" : "↑↓ section    click / drag to change    esc close"
        color: (apply.running || run.running || statusT.running) ? Theme.red : Theme.muted
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
    }
}
