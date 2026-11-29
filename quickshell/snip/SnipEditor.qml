import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// Snip editor: the shot centred on a near-black screen, tools in a toolbar below.
// Marks live in the shot's pixels; Enter / Ctrl+S bakes them into the file (grabToImage at native size)
// and copies it. Replaces swappy. Adapted from glyph-rice's shot editor.
Scope {
    id: root

    readonly property var tools: ["pen", "arrow", "rect", "blur", "text"]
    readonly property var hotkeys: [Qt.Key_P, Qt.Key_A, Qt.Key_R, Qt.Key_B, Qt.Key_T]
    // inks are baked into the image, so they are content, not UI: red, white, black, yellow
    readonly property var inks: [Theme.red, "white", "black", Theme.warning]
    readonly property var sizes: [3, 6, 12]

    property string shot: ""
    property var scr: null
    property int tool: 0
    property int ink: 0
    property int size: 1
    property var marks: []  // { k: "pen", c, w, pts } · { k: "arrow" | "rect" | "blur", c, w, x1, y1, x2, y2 } · { k: "text", c, s, x, y, t }
    property var live: null // the mark being dragged right now
    readonly property real w: sizes[size]

    function open(path, screen) {
        shot = path
        scr = screen
        marks = []
        live = null
        typing.visible = false
        win.shown = true
        st.forceActiveFocus()
    }
    function close() { win.shown = false }

    function commitWord() {
        if (!typing.visible) return
        if (typing.text.trim())
            marks = marks.concat([{ k: "text", c: inks[ink], s: typing.font.pixelSize, x: typing.x, y: typing.y, t: typing.text }])
        typing.visible = false
        st.forceActiveFocus()
    }

    function save() {
        commitWord()
        // overwrites the shot in place
        canvas.grabToImage(r => {
            if (!r.saveToFile(root.shot)) return
            Quickshell.execDetached(["sh", "-c", 'wl-copy -t image/png < "$1"', "sh", root.shot])
            root.close()
        }, Qt.size(img.implicitWidth, img.implicitHeight))
    }

    PanelWindow {
        id: win
        property bool shown: false

        screen: root.scr
        visible: shown
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "rice-snip-edit"

        Rectangle { anchors.fill: parent; color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.95) }

        Item {
            id: st
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                const t = root.hotkeys.indexOf(e.key)
                if (e.key === Qt.Key_Escape) root.close()
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || (e.key === Qt.Key_S && e.modifiers & Qt.ControlModifier)) root.save()
                else if (e.key === Qt.Key_Z && e.modifiers & Qt.ControlModifier) root.marks = root.marks.slice(0, -1)
                else if (t >= 0) root.tool = t
                else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_4) root.ink = e.key - Qt.Key_1
                else if (e.key === Qt.Key_BracketLeft) root.size = Math.max(0, root.size - 1)
                else if (e.key === Qt.Key_BracketRight) root.size = Math.min(2, root.size + 1)
                else return
                e.accepted = true
            }

            // the shot fits between the caption and the toolbar, never larger than 1:1
            Item {
                id: frame
                readonly property real fit: Math.min(1, (st.width - 160) / Math.max(1, img.implicitWidth),
                                                     (st.height - 90 - 160) / Math.max(1, img.implicitHeight))
                width: img.implicitWidth * fit
                height: img.implicitHeight * fit
                x: (st.width - width) / 2
                y: 90 + (st.height - 90 - 160 - height) / 2

                Item {
                    id: canvas
                    width: img.implicitWidth
                    height: img.implicitHeight
                    scale: frame.fit
                    transformOrigin: Item.TopLeft

                    Image {
                        id: img
                        source: root.shot ? "file://" + root.shot : ""
                        cache: false // same path after saving: re-read
                        smooth: true
                        mipmap: true
                    }
                    Repeater {
                        model: root.marks
                        Mark { required property var modelData; m: modelData; src: img }
                    }
                    // the live mark last; only its delegate is rebuilt on every mouse step
                    Repeater {
                        model: root.live ? [root.live] : []
                        Mark { required property var modelData; m: modelData; src: img }
                    }

                    TextInput {
                        id: typing
                        visible: false
                        font { family: "JetBrainsMono Nerd Font"; pixelSize: root.w * 6; bold: true }
                        color: root.inks[root.ink]
                        selectionColor: Theme.red_dim
                        cursorDelegate: Rectangle { width: 2; color: Theme.red }
                        onAccepted: root.commitWord()
                        Keys.onEscapePressed: { visible = false; st.forceActiveFocus() }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.tool === 4 ? Qt.IBeamCursor : Qt.CrossCursor
                        onPressed: e => {
                            root.commitWord()
                            const c = root.inks[root.ink]
                            if (root.tool === 0) root.live = { k: "pen", c, w: root.w, pts: [Qt.point(e.x, e.y)] }
                            else if (root.tool === 4) {
                                typing.text = ""
                                typing.x = e.x
                                typing.y = e.y - typing.height / 2
                                typing.visible = true
                                typing.forceActiveFocus()
                            } else root.live = { k: root.tools[root.tool], c, w: root.w, x1: e.x, y1: e.y, x2: e.x, y2: e.y }
                        }
                        onPositionChanged: e => {
                            const l = root.live
                            if (!l) return
                            if (l.k === "pen") root.live = Object.assign({}, l, { pts: l.pts.concat([Qt.point(e.x, e.y)]) })
                            else root.live = Object.assign({}, l, { x2: e.x, y2: e.y })
                        }
                        onReleased: {
                            const l = root.live
                            root.live = null
                            if (l && (l.k === "pen" ? l.pts.length > 1 : Math.hypot(l.x2 - l.x1, l.y2 - l.y1) > 4))
                                root.marks = root.marks.concat([l])
                        }
                    }
                }

                Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border { width: 1; color: Theme.red_dim } }
                Repeater {
                    model: 4
                    Item {
                        required property int index
                        readonly property bool r: index % 2
                        readonly property bool b: index > 1
                        x: r ? frame.width - 18 + 3 : -3
                        y: b ? frame.height - 18 + 3 : -3
                        width: 18; height: 18
                        Rectangle { y: parent.b ? 15 : 0; width: 18; height: 3; color: Theme.red }
                        Rectangle { x: parent.r ? 15 : 0; width: 3; height: 18; color: Theme.red }
                    }
                }
                Item {
                    y: -height - 12
                    width: parent.width
                    height: 16
                    Lbl { text: `edit · ${root.tools[root.tool]}`; color: Theme.text }
                    Lbl {
                        anchors.right: parent.right
                        text: `${root.marks.length} ${root.marks.length === 1 ? "mark" : "marks"} · ${img.implicitWidth}×${img.implicitHeight}`
                        color: Theme.red
                    }
                }
            }

            // tools, then inks, then stroke sizes
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                spacing: 8
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Repeater {
                        model: root.tools
                        Chip {
                            required property string modelData
                            required property int index
                            text: modelData
                            on: index === root.tool
                            onClicked: { root.commitWord(); root.tool = index }
                        }
                    }
                    Sep {}
                    Repeater {
                        model: root.inks
                        Item {
                            required property color modelData
                            required property int index
                            width: 28; height: 30
                            Rectangle {
                                anchors.centerIn: parent
                                width: 22; height: 22
                                color: "transparent"
                                border { width: 1.5; color: index === root.ink ? Theme.red : "transparent" }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 14; height: 14
                                color: modelData
                                border { width: 1; color: Theme.muted }
                            }
                            TapHandler { onTapped: root.ink = index }
                        }
                    }
                    Sep {}
                    Repeater {
                        model: root.sizes
                        Item {
                            required property int modelData
                            required property int index
                            width: 24; height: 30
                            Rectangle {
                                anchors.centerIn: parent
                                width: modelData + 4; height: width
                                radius: width / 2
                                color: index === root.size ? Theme.red : Theme.muted
                            }
                            TapHandler { onTapped: root.size = index }
                        }
                    }
                    Item { width: 4; height: 30 }
                }
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 28
                    pad: 16
                    spacing: 22
                    Repeater {
                        model: ["p a r b t tool", "1–4 ink", "[ ] size", "ctrl+z undo", "↵ save · copy", "esc close"]
                        Lbl { required property string modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.pixelSize: 10 }
                    }
                }
            }
        }
    }

    component Sep: Rectangle { width: 1; height: 20; anchors.verticalCenter: parent ? parent.verticalCenter : undefined; color: Theme.red_dim }

    component Lbl: Text {
        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
        font.capitalization: Font.AllUppercase; font.letterSpacing: 1.2
        color: Theme.muted
    }

    // one mark, in the shot's pixels
    component Mark: Item {
        id: mk
        property var m
        property Item src // the shot, for blur
        readonly property real x0: Math.min(m.x1, m.x2)
        readonly property real y0: Math.min(m.y1, m.y2)
        readonly property real w0: Math.abs(m.x2 - m.x1)
        readonly property real h0: Math.abs(m.y2 - m.y1)

        Loader {
            sourceComponent: ({ pen: pen, arrow: arrow, rect: rectC, blur: blur, text: word })[mk.m.k]
        }

        Component {
            id: pen
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: mk.m.c
                    strokeWidth: mk.m.w
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: mk.m.pts }
                }
            }
        }
        Component {
            id: arrow
            Shape {
                id: ar
                // head: triangle 4 strokes long, shaft stops at its base
                readonly property real a: Math.atan2(mk.m.y2 - mk.m.y1, mk.m.x2 - mk.m.x1)
                readonly property real hl: mk.m.w * 4
                readonly property point base: Qt.point(mk.m.x2 - Math.cos(a) * hl * 0.8, mk.m.y2 - Math.sin(a) * hl * 0.8)
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: mk.m.c
                    strokeWidth: mk.m.w
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathPolyline { path: [Qt.point(mk.m.x1, mk.m.y1), ar.base] }
                }
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: mk.m.c
                    PathPolyline {
                        path: [Qt.point(mk.m.x2, mk.m.y2),
                               Qt.point(mk.m.x2 - Math.cos(ar.a - 0.45) * ar.hl, mk.m.y2 - Math.sin(ar.a - 0.45) * ar.hl),
                               Qt.point(mk.m.x2 - Math.cos(ar.a + 0.45) * ar.hl, mk.m.y2 - Math.sin(ar.a + 0.45) * ar.hl),
                               Qt.point(mk.m.x2, mk.m.y2)]
                    }
                }
            }
        }
        Component {
            id: rectC
            Rectangle {
                x: mk.x0 - mk.m.w / 2
                y: mk.y0 - mk.m.w / 2
                width: mk.w0 + mk.m.w
                height: mk.h0 + mk.m.w
                color: "transparent"
                border { width: mk.m.w; color: mk.m.c }
            }
        }
        // blur: that patch of the shot as big pixels (passwords, names, faces)
        Component {
            id: blur
            ShaderEffectSource {
                readonly property real px: mk.m.w * 3
                x: mk.x0
                y: mk.y0
                width: mk.w0
                height: mk.h0
                sourceItem: mk.src
                sourceRect: Qt.rect(mk.x0, mk.y0, mk.w0, mk.h0)
                textureSize: Qt.size(Math.max(1, Math.ceil(mk.w0 / px)), Math.max(1, Math.ceil(mk.h0 / px)))
                smooth: false
            }
        }
        Component {
            id: word
            Text {
                x: mk.m.x
                y: mk.m.y
                text: mk.m.t
                font { family: "JetBrainsMono Nerd Font"; pixelSize: mk.m.s; bold: true }
                color: mk.m.c
                style: Text.Outline
                styleColor: Qt.colorEqual(mk.m.c, "black") ? "white" : "black"
            }
        }
    }
}
