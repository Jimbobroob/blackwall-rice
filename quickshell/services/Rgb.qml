pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard and mouse lighting for the settings panel, through tools/rgb.py. The devices hold the state, not
// settings.json: refresh() reads it, set() shows the change at once and sends it a moment later.
// The keyboard is told to remember its lighting only once you stop changing things (spares its flash memory).
Singleton {
    id: root

    // keyboard effects 1-18, in the firmware's order
    readonly property var effects: ["wave", "colour cloud", "vortex", "mix colour", "breathe", "solid", "slowly off", "stone", "laser",
        "starry", "flowers", "traverse", "wave bar", "meteor", "rain", "scan", "trigger", "center spread"]

    property var kbd: null     // { on, effect, brightness, speed, h, s } or null when not connected
    property var mouse: null   // { mode, brightness, h, s } or null
    property bool loaded: false
    property string error: ""
    readonly property bool busy: sendT.running || saveT.running || run.running

    property var dirty: ({})   // devices with a change that hasn't been sent yet
    property bool needSave: false

    function refresh() { if (!busy && !read.running) read.running = true }

    function value(path) {
        const [dev, key] = path.split(".")
        const d = dev === "kbd" ? kbd : mouse
        return d ? d[key] : undefined
    }
    function set(path, v) {
        const [dev, key] = path.split(".")
        put(dev, { [key]: v })
    }
    // "rice red" on LEDs: the theme's #FF0033 has a little blue that LEDs overdo, so it looks pink. Pure red looks right.
    readonly property var ledRed: ({ h: 0, s: 1 })
    function matchRice(dev) { put(dev, ledRed) }

    function put(dev, values) {
        const cur = dev === "kbd" ? kbd : mouse
        if (!cur) return
        const next = Object.assign({}, cur, values)
        if (dev === "kbd") {
            if ("effect" in values) next.on = true
            kbd = next
            needSave = true
        } else {
            // picking a colour means you want to see it: off and cycle have none
            if ("h" in values && (next.mode === "off" || next.mode === "cycle")) next.mode = "on"
            mouse = next
        }
        dirty = Object.assign({}, dirty, { [dev]: true })
        saveT.stop()
        if (!sendT.running) sendT.start()
    }

    function send() {
        if (run.running) return    // onExited comes back here
        const tool = ["python3", Quickshell.env("HOME") + "/.config/quickshell/../tools/rgb.py"]
        const d = Object.assign({}, dirty)
        if (d.kbd) {
            delete d.kbd
            dirty = d
            run.exec(tool.concat(["kbd", "effect=" + (kbd.on ? kbd.effect : 0), "brightness=" + kbd.brightness,
                "speed=" + kbd.speed, "h=" + kbd.h, "s=" + kbd.s]))
        } else if (d.mouse) {
            delete d.mouse
            dirty = d
            run.exec(tool.concat(["mouse", "mode=" + mouse.mode, "brightness=" + mouse.brightness, "h=" + mouse.h, "s=" + mouse.s]))
        } else if (needSave && !saveT.running) saveT.restart()
    }

    Timer { id: sendT; interval: 120; onTriggered: root.send() }
    Timer {
        id: saveT
        interval: 1500
        onTriggered: {
            root.needSave = false
            run.exec(["python3", Quickshell.env("HOME") + "/.config/quickshell/../tools/rgb.py", "kbd", "save"])
        }
    }
    Process {
        id: run
        stderr: StdioCollector { id: runErr }
        onExited: code => {
            root.error = code === 0 ? "" : (runErr.text.trim() || "lighting command failed")
            if (code !== 0) { root.dirty = ({}); root.needSave = false; root.refreshSoon() }
            else if (!sendT.running) root.send()
        }
    }
    function refreshSoon() { againT.restart() }
    Timer { id: againT; interval: 200; onTriggered: root.refresh() }

    Process {
        id: read
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/../tools/rgb.py", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.busy) return   // a change made meanwhile wins
                let d
                try { d = JSON.parse(text) } catch (e) { console.warn("rgb.py:", e); return }
                // while off, the device doesn't say what it was: keep the last known, else a default
                root.kbd = d.kbd ? Object.assign({}, d.kbd, { on: d.kbd.effect > 0, effect: d.kbd.effect || (root.kbd ? root.kbd.effect : 6) }) : null
                root.mouse = d.mouse ? Object.assign({ brightness: 255 }, root.ledRed, root.mouse || {}, d.mouse) : null
                root.loaded = true
            }
        }
    }

    // qs ipc call rgb status | set kbd.effect 6 | match kbd
    IpcHandler {
        target: "rgb"
        function status(): string { return JSON.stringify({ kbd: root.kbd, mouse: root.mouse, busy: root.busy, error: root.error }) }
        function refresh(): void { root.refresh() }
        function set(path: string, value: string): void { root.set(path, JSON.parse(value)) }
        function match(dev: string): void { root.matchRice(dev) }
    }
}
