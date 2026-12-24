pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Real (hardware) brightness of the main monitor over DDC/CI, through ddcutil. The monitor holds the value, not
// settings.json. Found by the model name at the end of monitors.main.desc, so the port doesn't matter.
// Sent only once the slider rests for a moment: each command takes a while and monitors dislike floods.
Singleton {
    id: root

    property var main: null      // { brightness } in percent, or null when the monitor doesn't answer
    property int max: 100        // the monitor's own maximum
    property bool loaded: false
    property bool dirty: false
    property string error: ""
    readonly property bool busy: sendT.running || run.running
    readonly property string model: (Settings.monitors.main.desc || "").trim().split(/\s+/).pop()

    function refresh() { if (!busy && !read.running) { error = ""; read.exec(["ddcutil", "--model", model, "--brief", "getvcp", "10"]) } }
    function setBrightness(v) {
        if (!main) return
        main = { brightness: Math.max(0, Math.min(100, Math.round(v))) }
        dirty = true
        sendT.restart()
    }
    function send() {
        if (run.running || !main) return    // onExited comes back here
        dirty = false
        run.exec(["ddcutil", "--model", model, "setvcp", "10", String(Math.round(main.brightness * max / 100))])
    }

    Timer { id: sendT; interval: 200; onTriggered: root.send() }
    Process {
        id: run
        stderr: StdioCollector { id: runErr }
        stdout: StdioCollector { id: runOut }
        onExited: code => {
            if (code !== 0) {
                root.dirty = false
                root.refresh()
                root.error = (runErr.text.trim() || runOut.text.trim() || "the monitor refused").split("\n")[0]
            } else {
                root.error = ""
                if (root.dirty && !sendT.running) root.send()
            }
        }
    }
    Process {
        id: read
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.busy) return   // a change made meanwhile wins
                const m = text.match(/VCP 10 C (\d+) (\d+)/)    // "VCP 10 C <now> <max>"
                if (m) root.max = Number(m[2]) || 100
                root.main = m ? { brightness: Math.round(Number(m[1]) * 100 / root.max) } : null
                root.loaded = true
            }
        }
    }

    // qs ipc call display status | brightness 70
    IpcHandler {
        target: "display"
        function status(): string { return JSON.stringify({ main: root.main, model: root.model, busy: root.busy, error: root.error }) }
        function refresh(): void { root.refresh() }
        function brightness(percent: int): void { root.setBrightness(percent) }
    }
}
