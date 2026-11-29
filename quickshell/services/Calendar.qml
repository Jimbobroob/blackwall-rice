pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "calendar-logic.js" as L

// Local calendar: events (with repeats) saved to ~/.local/state/rice/calendar.json, alerts as notifications.
// Pure logic (recurrence, layout, alert times) is in calendar-logic.js; this file holds the state and the file.
// Views read it through occ(date) / upcoming(): both read `events`, so bindings refresh when it changes.
Singleton {
    id: root
    property var events: []
    property real lastCheck: Date.now()   // alerts up to here have fired
    property bool loaded: false

    readonly property var colorNames: ["red", "magenta", "cyan", "green", "blue", "warning"]
    function colorOf(name) {
        return name === "magenta" ? Theme.magenta : name === "cyan" ? Theme.cyan : name === "green" ? Theme.green
             : name === "blue" ? Theme.blue : name === "warning" ? Theme.warning : Theme.red
    }

    // ---- reading ----
    function occ(date) { return L.occurrences(events, date) }
    function timed(date) { return L.layoutDay(L.occurrences(events, date)) }
    function allDay(date) { return L.occurrences(events, date).filter(o => o.allDay || !o.start) }
    function count(date) { return L.occurrences(events, date).length }
    function upcoming(limit) {
        const now = new Date()
        return L.upcoming(events, L.ds(now), now.getHours() * 60 + now.getMinutes(), limit, 30)
    }
    function find(id) { return events.find(e => e.id === id) || null }

    // ---- writing ----
    function newId() { return Date.now().toString(36) + Math.random().toString(36).slice(2, 6) }
    function add(ev) {
        ev = Object.assign({ title: "(no title)", allDay: false, color: "red", notes: "", alert: 10, repeat: { freq: "none" } }, ev, { id: newId() })
        events = [...events, ev]
        save()
        return ev.id
    }
    function update(id, fields) {
        events = events.map(e => e.id === id ? Object.assign({}, e, fields) : e)
        save()
    }
    function remove(id) { events = events.filter(e => e.id !== id); save() }
    // one date of a repeating event: hide it / change it (title, times, colour, notes, alert) just there
    function removeOne(id, date) {
        const e = find(id)
        if (!e) return
        if (!e.repeat || e.repeat.freq === "none") return remove(id)
        update(id, { exceptions: [...(e.exceptions || []), date] })
    }
    function updateOne(id, date, fields) {
        const e = find(id)
        if (!e) return
        const ov = Object.assign({}, e.overrides || {})
        ov[date] = Object.assign({}, ov[date] || {}, fields)
        update(id, { overrides: ov })
    }

    // ---- alerts ----
    function fireAlerts() {
        const now = Date.now()
        for (const a of L.alertsBetween(events, lastCheck, now)) {
            const o = a.occ
            const late = now - a.at > 5 * 60000 ? "  (missed)" : ""
            const when = o.alert > 0 ? "in " + o.alert + " min · " + o.start : "now · " + o.start
            Quickshell.execDetached(["notify-send", "-a", "Calendar", "-u", "critical", "󰃭  " + o.title, when + late])
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/message.oga"])
        }
        lastCheck = now
        save()
    }
    Timer { interval: 20000; repeat: true; running: root.loaded; onTriggered: root.fireAlerts() }

    // ---- file ----
    function save() { file.setText(JSON.stringify({ events: events, lastCheck: lastCheck }, null, 1)) }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/rice/calendar.json"
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text())
                root.events = (j.events || []).filter(e => e && e.id && e.date)
                // alerts that came due while the shell was off fire now, but nothing older than 6 hours
                root.lastCheck = Math.max(j.lastCheck || Date.now(), Date.now() - 6 * 3600000)
            } catch (e) { root.events = [] }
            root.loaded = true
            root.fireAlerts()
        }
        onLoadFailed: root.loaded = true
    }
}
