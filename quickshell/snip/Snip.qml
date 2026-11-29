import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"

// Snipping tool (Print / Super+Shift+S -> `qs ipc call snip open`), on the focused monitor.
// The screen freezes (grim to a file shown under the overlay) and dims; a toolbar at the bottom picks
// region / window / screen / record and a timer. A loupe by the cursor shows the zoomed pixels and the colour.
// Capturing flashes the frame red, saves to ~/Pictures/Screenshots, copies it, and slides a thumbnail card
// into the corner; clicking the card opens the editor. Layout adapted from glyph-rice's Shot.
Scope {
    id: root

    readonly property var modes: ["region", "window", "screen", "record"]
    readonly property var delays: [0, 3, 10]
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    property int mode: 0
    property int delay: 0
    property string frozen: ""
    property var scr: null
    // all rects below are in the overlay's logical pixels; frame pixels = x k
    property var wins: []                    // windows on the monitor's workspace: { x, y, w, h }
    property rect drag: Qt.rect(0, 0, 0, 0)  // width 0 = nothing selected
    property real mx: 0
    property real my: 0
    readonly property var hover: wins.find(w => mx >= w.x && mx < w.x + w.w && my >= w.y && my < w.y + w.h) ?? null
    readonly property rect sel: mode === 2 ? Qt.rect(0, 0, stage.width, stage.height)
        : mode === 1 ? (hover ? Qt.rect(hover.x, hover.y, hover.w, hover.h) : Qt.rect(0, 0, 0, 0))
        : drag
    readonly property real k: frozenImg.sourceSize.width / Math.max(1, stage.width)

    // last capture, for the flash and the card
    property string shot: ""
    property string shotWhat: ""
    property rect shotRect
    property bool shotRec: false

    function open() {
        if (aim.visible) return
        const mon = Hyprland.focusedMonitor
        scr = Quickshell.screens.find(s => s.name === mon?.name) ?? Quickshell.screens[0]
        Hyprland.refreshToplevels()
        picker.unloadImage(frozenImg.source)
        // ppm: no compression, grim writes it in a fraction of the png time
        freeze.next = `${run}/rice-snip-${Date.now()}.ppm`
        freeze.exec(["sh", "-c", 'rm -f "$3"/rice-snip-*.ppm; grim -t ppm -o "$1" "$2" && echo ok', "sh", scr.name, freeze.next, run])
    }
    function close() { aim.shown = false }

    function fire() {
        const r = sel.width > 2 && sel.height > 2 ? sel : Qt.rect(0, 0, stage.width, stage.height)
        const full = r.width === stage.width && r.height === stage.height
        const w = Math.round(r.width), h = Math.round(r.height)
        const x = Math.round(scr.x + r.x), y = Math.round(scr.y + r.y)
        shotRect = r
        shotRec = mode === 3
        shotWhat = `${full && !shotRec ? "screen" : modes[mode]} · ${Math.round(r.width * k)}×${Math.round(r.height * k)}`
        aim.shown = false
        if (shotRec) {
            SnipState.record(full ? "" : `${x},${y} ${w}x${h}`, scr.name, root.delays[delay])
            return fx.restart()
        }
        // no timer: crop the frozen frame (what you saw is what you get); with a timer: grab the live screen
        const cx = Math.round(r.x * k), cy = Math.round(r.y * k)
        const crop = `${Math.round(r.width * k)}x${Math.round(r.height * k)}+${cx}+${cy}`
        take.exec(["sh", "-c", `d="$(xdg-user-dir PICTURES)/Screenshots"; mkdir -p "$d"; f="$d/shot-$(date +%F_%H-%M-%S).png"
            if [ "$1" = 0 ]; then magick "$4" -crop "$2" +repage "$f"; else sleep "$1"; grim -g "$3" "$f"; fi \
                && wl-copy -t image/png < "$f" && printf '%s' "$f"`,
            "sh", String(root.delays[delay]), crop, `${x},${y} ${w}x${h}`, frozen])
    }

    Connections {
        target: SnipState
        function onOpenRequested() { root.open() }
        function onEditRequested(path) {
            const mon = Hyprland.focusedMonitor
            editor.open(path || root.shot, Quickshell.screens.find(s => s.name === mon?.name) ?? Quickshell.screens[0])
        }
    }

    Process {
        id: freeze
        property string next
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) return
                root.frozen = freeze.next // only now: the file is complete
                root.mode = 0
                root.drag = Qt.rect(0, 0, 0, 0)
                const ws = Hyprland.focusedMonitor?.activeWorkspace?.id
                root.wins = Hyprland.toplevels.values
                    .filter(t => t.workspace?.id === ws && t.lastIpcObject?.size)
                    .sort((a, b) => (b.lastIpcObject.floating ?? false) - (a.lastIpcObject.floating ?? false)) // floating on top
                    .map(t => ({ x: t.lastIpcObject.at[0] - root.scr.x, y: t.lastIpcObject.at[1] - root.scr.y,
                                 w: t.lastIpcObject.size[0], h: t.lastIpcObject.size[1] }))
                aim.shown = true
                stage.forceActiveFocus()
            }
        }
    }
    Process {
        id: take
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return
                root.shot = text
                fx.restart()
            }
        }
    }

    SnipEditor { id: editor }

    // ============ selection overlay ============
    PanelWindow {
        id: aim
        property bool shown: false

        screen: root.scr
        visible: shown
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "rice-snip"

        Item {
            id: stage
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.close()
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire()
                else if (e.key === Qt.Key_Space) root.mode = 1
                else if (e.key === Qt.Key_Tab) root.mode = (root.mode + 1) % 4
                else if (e.key === Qt.Key_Backtab) root.mode = (root.mode + 3) % 4
                else if (e.key === Qt.Key_T) root.delay = (root.delay + 1) % 3
                else if (e.key === Qt.Key_A) SnipState.recAudio = !SnipState.recAudio
                else return
                e.accepted = true
            }

            Image {
                id: frozenImg
                anchors.fill: parent
                source: root.frozen ? "file://" + root.frozen : ""
                cache: false
            }

            // everything outside the selection dims; lightly while nothing is selected
            Item {
                anchors.fill: parent
                readonly property color c: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, root.sel.width ? 0.72 : 0.35)
                readonly property rect r: root.sel.width ? root.sel : Qt.rect(0, 0, 0, 0)
                Rectangle { width: parent.width; height: parent.r.y; color: parent.c }
                Rectangle { y: parent.r.y + parent.r.height; width: parent.width; height: parent.height - y; color: parent.c }
                Rectangle { y: parent.r.y; width: parent.r.x; height: parent.r.height; color: parent.c }
                Rectangle { x: parent.r.x + parent.r.width; y: parent.r.y; width: parent.width - x; height: parent.r.height; color: parent.c }
            }

            // crosshair through the whole screen
            Rectangle { y: Math.round(root.my); width: parent.width; height: 1; color: Theme.red_dim }
            Rectangle { x: Math.round(root.mx); width: 1; height: parent.height; color: Theme.red_dim }

            // frame: 1px red, rule-of-thirds guides, corner brackets; mode and size above it
            Item {
                id: vf
                visible: root.sel.width > 0
                x: root.sel.x
                y: root.sel.y
                width: root.sel.width
                height: root.sel.height

                Rectangle { anchors.fill: parent; color: "transparent"; border { width: 1; color: Theme.red } }
                Repeater {
                    model: 2
                    Item {
                        required property int index
                        anchors.fill: parent
                        Rectangle { x: parent.width * (index + 1) / 3; width: 1; height: parent.height; color: Theme.red_dim; opacity: 0.6 }
                        Rectangle { y: parent.height * (index + 1) / 3; width: parent.width; height: 1; color: Theme.red_dim; opacity: 0.6 }
                    }
                }
                Repeater {
                    model: 4
                    Item {
                        required property int index
                        readonly property bool r: index % 2
                        readonly property bool b: index > 1
                        x: r ? vf.width - 18 + 3 : -3
                        y: b ? vf.height - 18 + 3 : -3
                        width: 18; height: 18
                        Rectangle { y: parent.b ? 15 : 0; width: 18; height: 3; color: Theme.red }
                        Rectangle { x: parent.r ? 15 : 0; width: 3; height: 18; color: Theme.red }
                    }
                }

                // above the frame; inside it near the top edge
                Item {
                    y: vf.y > 40 ? -height - 10 : 10
                    width: parent.width
                    height: 18
                    Row {
                        x: 2
                        spacing: 8
                        Rectangle { visible: root.mode === 3; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Theme.red }
                        Lbl { text: root.modes[root.mode] + (root.delay ? ` · ${root.delays[root.delay]}s` : ""); color: Theme.text }
                    }
                    Lbl {
                        anchors.right: parent.right
                        text: `${Math.round(root.sel.width * root.k)}×${Math.round(root.sel.height * root.k)}`
                        color: Theme.red
                    }
                }
            }

            // loupe: pixels under the cursor x10, centre pixel boxed; coordinates and colour below
            Item {
                id: loupe
                readonly property int px: Math.floor(root.mx * root.k)
                readonly property int py: Math.floor(root.my * root.k)
                readonly property int zoom: 10
                x: root.mx + 24 + width > stage.width ? root.mx - 24 - width : root.mx + 24
                y: root.my + 24 + height > stage.height ? root.my - 24 - height : root.my + 24
                width: 150
                height: 186

                // colour of the pixel: drawn into a 1x1 canvas hidden under the loupe
                Canvas {
                    id: picker
                    property string hex: "#000000"
                    x: 75; y: 75; width: 1; height: 1
                    onImageLoaded: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), src = frozenImg.source.toString()
                        if (!src) return
                        if (!isImageLoaded(src)) return loadImage(src)
                        g.drawImage(src, loupe.px, loupe.py, 1, 1, 0, 0, 1, 1)
                        const d = g.getImageData(0, 0, 1, 1).data
                        hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("").toUpperCase()
                    }
                    Connections { target: loupe; function onPxChanged() { picker.requestPaint() } function onPyChanged() { picker.requestPaint() } }
                }

                Rectangle {
                    width: 150; height: 150
                    color: Theme.base
                    border { width: 1; color: Theme.red_dim }
                    clip: true
                    Image {
                        source: frozenImg.source
                        cache: false
                        smooth: false
                        width: frozenImg.sourceSize.width * loupe.zoom
                        height: frozenImg.sourceSize.height * loupe.zoom
                        x: (7 - loupe.px) * loupe.zoom - 5
                        y: (7 - loupe.py) * loupe.zoom - 5
                    }
                    Rectangle { x: 70; y: 70; width: 10; height: 10; color: "transparent"; border { width: 1; color: Theme.red } }
                }
                Rectangle {
                    y: 156
                    x: (150 - width) / 2
                    width: info.width + 20; height: 30
                    radius: Settings.radiusSmall
                    color: Theme.surface
                    border { width: 1; color: Theme.red_dim }
                    Row {
                        id: info
                        anchors.centerIn: parent
                        spacing: 8
                        Lbl { anchors.verticalCenter: parent.verticalCenter; text: `${loupe.px},${loupe.py}`; color: Theme.text }
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; color: picker.hex; border { width: 1; color: Theme.muted } }
                        Lbl { anchors.verticalCenter: parent.verticalCenter; text: picker.hex }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.CrossCursor
                property point from
                onPositionChanged: e => {
                    root.mx = e.x
                    root.my = e.y
                    if (pressed && (root.mode === 0 || root.mode === 3))
                        root.drag = Qt.rect(Math.min(from.x, e.x), Math.min(from.y, e.y), Math.abs(e.x - from.x), Math.abs(e.y - from.y))
                }
                onPressed: e => {
                    if (root.mode === 1 || root.mode === 2) return root.fire() // window or screen: one click
                    from = Qt.point(e.x, e.y)
                    root.drag = Qt.rect(e.x, e.y, 0, 0)
                }
                // region: let go to capture; record waits for Enter so you can adjust first
                onReleased: if (root.mode === 0 && root.drag.width > 2 && root.drag.height > 2) root.fire()
            }

            // modes + timer, key hints underneath
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                spacing: 8
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Repeater {
                        model: root.modes
                        Chip {
                            required property string modelData
                            required property int index
                            text: modelData
                            on: index === root.mode
                            onClicked: root.mode = index
                        }
                    }
                    Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.red_dim }
                    Chip {
                        text: root.delay ? `${root.delays[root.delay]}s` : "timer"
                        on: root.delay > 0
                        onClicked: root.delay = (root.delay + 1) % 3
                    }
                    // desktop audio in recordings; only matters in record mode
                    Chip {
                        visible: root.mode === 3
                        text: SnipState.recAudio ? "sound" : "muted"
                        on: SnipState.recAudio
                        onClicked: SnipState.recAudio = !SnipState.recAudio
                    }
                }
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 28
                    pad: 16
                    spacing: 22
                    Repeater {
                        model: root.mode === 3 ? ["drag area", "tab mode", "t timer", "a sound", "↵ record", "esc cancel"]
                                              : ["drag region", "space window", "tab mode", "t timer", "↵ capture", "esc cancel"]
                        Lbl { required property string modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.pixelSize: 10 }
                    }
                }
            }
        }
    }

    // ============ after the shot: the frame flashes, a thumbnail card slides into the bottom-right ============
    PanelWindow {
        id: fired
        screen: root.scr
        visible: false
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: root.shotRec ? null : card } // clicks pass through everywhere but the card
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "rice-snip"

        Item {
            id: fstage
            anchors.fill: parent

            // recording: red frame just outside the area so it never ends up in the video
            Rectangle {
                id: flash
                readonly property real o: root.shotRec ? 4 : 0
                x: root.shotRect.x - o
                y: root.shotRect.y - o
                width: root.shotRect.width + o * 2
                height: root.shotRect.height + o * 2
                color: root.shotRec ? "transparent" : Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.15)
                border { width: 2; color: Theme.red }
            }

            Rectangle {
                id: card
                property real t: 0
                visible: !root.shotRec
                x: fstage.width - 24 - width + 48 * (1 - t)
                y: fstage.height - 24 - height
                opacity: t
                width: 320
                height: col.height + 24
                radius: Settings.radius
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(1, Settings.panelAlpha + 0.25))
                border { width: 1; color: Theme.red_dim }

                Column {
                    id: col
                    x: 12; y: 12
                    width: parent.width - 24
                    spacing: 10
                    Rectangle {
                        width: parent.width; height: 164
                        color: Theme.base
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: root.shot ? "file://" + root.shot : ""
                            sourceSize: Qt.size(296, 164)
                            fillMode: Image.PreserveAspectCrop
                            cache: false // the editor saves over the same path
                        }
                    }
                    Lbl { text: root.shotWhat; color: Theme.text }
                    Lbl { text: "copied · click to edit"; font.pixelSize: 10 }
                }
                Rectangle { visible: Settings.tick; x: Settings.radius; width: 22; height: 2; color: Theme.red }

                TapHandler { onTapped: { fx.stop(); fired.visible = false; editor.open(root.shot, root.scr) } }
                HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: hovered ? fx.pause() : fx.resume() } // stays while hovered
            }
        }

        // flash fades in 0.7s while the card slides in; the card stays ~2.5s and slides out
        SequentialAnimation {
            id: fx
            PropertyAction { target: fired; property: "visible"; value: true }
            ParallelAnimation {
                NumberAnimation { target: flash; property: "opacity"; from: 1; to: 0; duration: 700; easing.type: Easing.OutQuad }
                NumberAnimation { target: card; property: "t"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
            }
            PauseAnimation { duration: 2500 }
            NumberAnimation { target: card; property: "t"; to: 0; duration: 180; easing.type: Easing.InCubic }
            PropertyAction { target: fired; property: "visible"; value: false }
        }
    }

    component Lbl: Text {
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
        font.capitalization: Font.AllUppercase; font.letterSpacing: 1.2
        color: Theme.muted
    }
}
