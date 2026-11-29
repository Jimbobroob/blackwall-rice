pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
import "calendar-logic.js" as L

// Local calendar: events (with repeats) saved to ~/.local/state/rice/calendar.json, alerts as notifications.
// Pure logic (recurrence, layout, alert times) is in calendar-logic.js; this file holds the state and the file.
// Views read it through occ(date) / upcoming(): both read `events`, so bindings refresh when it changes.
// Public holidays (settings.json -> calendar.holidays) come from the rules in calendar-logic.js, or from the gov.uk list
// (fetched weekly, cached in ~/.local/state/rice/bank-holidays.json) for the years it covers. status(date) is your work
// day: office / home / off (calendar.work_days, holidays, and events whose "my day" is set).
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

    // ---- public holidays + your work day ----
    readonly property var cfg: Settings.data.calendar || ({})
    readonly property string region: cfg.holidays === undefined ? "england-and-wales" : cfg.holidays
    readonly property var workDays: cfg.work_days || [0, 1, 2, 3, 4]
    property var gov: null              // parsed gov.uk bank-holidays.json, null until fetched or loaded
    property real govFetched: 0
    property int govRev: 0              // bumped when gov changes, part of the cache key
    property var holCache: ({})         // "region|rev|year" -> { date: title }; filled in place, never reassigned
    function holMap(y) {
        const k = region + "|" + govRev + "|" + y
        if (!holCache[k]) {
            const m = {}
            for (const h of L.holidays(y, region, gov)) m[h.date] = h.title
            holCache[k] = m
        }
        return holCache[k]
    }
    function holiday(date) { const t = holMap(Number(date.slice(0, 4)))[date]; return t ? { date: date, title: t } : null }
    function holidayOcc(date) {
        const h = holiday(date)
        return h ? [{ id: "hol:" + date, key: "hol:" + date, holiday: true, title: h.title, allDay: true, color: "green", date: date, on: date, span: 0, recurring: false }] : []
    }
    function status(date) { return L.dayStatus(L.occurrences(events, date), date, holiday(date), workDays) }
    function statusColor(s) { return s === "office" ? Theme.red : s === "home" ? Theme.cyan : Theme.green }

    // ---- reading ----
    function occ(date) { return L.occurrences(events, date, holidayOcc(date)) }
    function timed(date) { return L.layoutDay(L.occurrences(events, date)) }
    function allDay(date) { return occ(date).filter(o => o.allDay || !o.start) }
    function count(date) { return occ(date).length }
    function upcoming(limit) {
        const now = new Date()
        return L.upcoming(events, L.ds(now), now.getHours() * 60 + now.getMinutes(), limit, 30, d => root.holidayOcc(d))
    }
    function find(id) { return events.find(e => e.id === id) || null }

    // ---- writing ----
    function newId() { return Date.now().toString(36) + Math.random().toString(36).slice(2, 6) }
    function add(ev) {
        ev = Object.assign({ title: "(no title)", allDay: false, color: "red", notes: "", alert: 10, repeat: { freq: "none" }, span: 0, day: "" }, ev, { id: newId() })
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

    // ---- gov.uk holiday list ----
    function maybeFetch() {
        if (region !== "none" && Date.now() - govFetched > 7 * 86400000 && !govFetch.running) govFetch.running = true
    }
    Process {
        id: govFetch
        command: ["curl", "-sf", "--max-time", "20", "https://www.gov.uk/bank-holidays.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    if (!d["england-and-wales"] || !d["england-and-wales"].events) return
                    root.gov = d; root.govFetched = Date.now(); root.govRev++
                    govFile.setText(JSON.stringify({ fetched: root.govFetched, data: d }))
                } catch (e) {}       // offline or a bad reply: the rules carry on, try again later
            }
        }
    }
    Timer { interval: 6 * 3600000; repeat: true; running: true; onTriggered: root.maybeFetch() }
    FileView {
        id: govFile
        path: Quickshell.env("HOME") + "/.local/state/rice/bank-holidays.json"
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text())
                if (j.data && j.data["england-and-wales"]) { root.gov = j.data; root.govFetched = j.fetched || 0; root.govRev++ }
            } catch (e) {}
            root.maybeFetch()
        }
        onLoadFailed: root.maybeFetch()
    }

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
