pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Snip toolbar state + the screen recorder. Binds call `qs ipc call snip open`: opens the toolbar,
// or stops a running recording. The bar shows a red REC while `recording`.
Singleton {
    id: root
    signal openRequested()
    signal editRequested(string path) // "" = the last shot
    readonly property bool recording: rec.running
    property string recFile: ""
    // desktop audio: the monitor of the default output at the moment recording starts
    property bool recAudio: true

    function open() { if (recording) stop(); else openRequested() }
    function stop() { rec.signal(2) } // SIGINT: wf-recorder finishes the file cleanly

    // geo: "x,y wxh" (layout pixels) or "" for the whole output `out`
    function record(geo, out, delay) {
        if (rec.running) return
        recFile = `${Quickshell.env("HOME")}/Videos/rec-${Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh-mm-ss")}.mp4`
        rec.exec(["sh", "-c", 'mkdir -p "${1%/*}"; sleep "$2"; a=; [ "$5" = 1 ] && a="--audio=$(pactl get-default-sink).monitor"
            if [ -n "$3" ]; then exec wf-recorder -y $a -g "$3" -f "$1"; else exec wf-recorder -y $a -o "$4" -f "$1"; fi',
                  "sh", recFile, String(delay), geo, out, recAudio ? "1" : "0"])
    }

    Process {
        id: rec
        onExited: Quickshell.execDetached(["sh", "-c", '[ -s "$1" ] && notify-send -a snip "Recording saved" "$1"', "sh", root.recFile])
    }

    IpcHandler {
        target: "snip"
        function open(): void { root.open() }
        function stop(): void { root.stop() }
        function edit(path: string): void { root.editRequested(path) }
    }
}
