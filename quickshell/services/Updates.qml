pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Pending dnf updates. `dnf check-update` exits 100 when there are some, 0 when there are none.
Singleton {
    id: root
    property int count: 0
    property bool checking: false
    property bool ok: false          // last check worked (no network error etc.)
    property bool again: false       // asked to check while a check was running
    readonly property bool upToDate: ok && !checking && count === 0

    function refresh() {
        if (check.running) { again = true; return }
        checking = true; check.running = true
    }

    // click on the bar: update in a terminal; look again as soon as it's closed
    function runUpdate() {
        if (!launch.running) launch.running = true
    }

    Process {
        id: launch
        command: ["kitty", "--title", "dnf update", "sh", "-c",
            "sudo dnf upgrade; echo; echo 'Done. Press Enter to close.'; read _"]
        onExited: root.refresh()
    }

    Process {
        id: check
        command: ["dnf", "check-update", "-q"]
        stdout: StdioCollector {
            onStreamFinished: {
                // package lines look like: name.arch  version  repo
                root.count = text.split("\n").filter(l => /^\S+\.\S+\s+\S+\s+\S+\s*$/.test(l)).length
            }
        }
        onExited: code => {
            root.ok = code === 0 || code === 100
            root.checking = false
            if (root.again) { root.again = false; root.refresh() }
        }
    }

    // any dnf/rpm run (from the bar or typed in a terminal) writes the rpm database:
    // look again once it has been quiet for a few seconds
    Process {
        running: true
        command: ["inotifywait", "-mq", "-e", "modify,close_write", "/usr/lib/sysimage/rpm"]
        stdout: SplitParser { onRead: settle.restart() }
    }
    Timer { id: settle; interval: 5000; onTriggered: root.refresh() }

    Timer { interval: 30 * 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
