.pragma library

// Pure calendar logic (no QML): dates are "YYYY-MM-DD" strings, times "HH:MM" strings (local time).
// An event: { id, title, date, start, end, allDay, color, notes, alert (minutes before, -1 = none),
//   repeat: { freq: "none|daily|weekly|monthly|yearly", interval, days: [0..6, Mon = 0] (weekly), until: "YYYY-MM-DD" | "", count: 0 },
//   exceptions: [dates removed], overrides: { date: { title, start, end, ... } } }.
// Tested with node (see docs/progress.md R-calendar).

function pad(n) { return (n < 10 ? "0" : "") + n }
function ds(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
function parse(s) { const p = s.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2]) }
function validDate(s) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(s || "")) return false
    const d = parse(s)
    return ds(d) === s
}
function validTime(t) { return /^([01]\d|2[0-3]):[0-5]\d$/.test(t || "") }
function addDays(s, n) { const d = parse(s); d.setDate(d.getDate() + n); return ds(d) }
function dayDiff(a, b) {
    const x = a.split("-").map(Number), y = b.split("-").map(Number)
    return Math.round((Date.UTC(y[0], y[1] - 1, y[2]) - Date.UTC(x[0], x[1] - 1, x[2])) / 86400000)
}
function weekday(s) { return (parse(s).getDay() + 6) % 7 }   // Monday = 0
function weekStart(s) { return addDays(s, -weekday(s)) }
function mins(t) { return Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5)) }
function hhmm(m) { m = Math.max(0, Math.min(1439, Math.round(m))); return pad(Math.floor(m / 60)) + ":" + pad(m % 60) }
function daysInMonth(y, m) { return new Date(y, m, 0).getDate() }   // m = 1..12

// the repeat rule alone: does `date` fall on the pattern (ignores until, count, exceptions)?
function matches(ev, date) {
    if (date < ev.date) return false
    const r = ev.repeat
    if (!r || r.freq === "none" || !r.freq) return date === ev.date
    const iv = Math.max(1, Math.floor(r.interval || 1))
    const a = ev.date.split("-").map(Number), b = date.split("-").map(Number)
    switch (r.freq) {
    case "daily": return dayDiff(ev.date, date) % iv === 0
    case "weekly": {
        const days = r.days && r.days.length ? r.days : [weekday(ev.date)]
        const weeks = dayDiff(weekStart(ev.date), weekStart(date)) / 7
        return weeks % iv === 0 && days.includes(weekday(date))
    }
    case "monthly": return ((b[0] - a[0]) * 12 + (b[1] - a[1])) % iv === 0 && b[2] === a[2]
    case "yearly": return (b[0] - a[0]) % iv === 0 && b[1] === a[1] && b[2] === a[2]
    }
    return false
}

function occursOn(ev, date) {
    if (!matches(ev, date)) return false
    if (ev.exceptions && ev.exceptions.indexOf(date) >= 0) return false
    const r = ev.repeat
    if (!r || !r.freq || r.freq === "none") return true
    if (r.until && date > r.until) return false
    if (r.count > 0) {
        let n = 0
        for (let d = ev.date, i = 0; d <= date && i < 20000; d = addDays(d, 1), i++) if (matches(ev, d)) n++
        if (n > r.count) return false
    }
    return true
}

// every occurrence on one date: all-day first, then by start time
function occurrences(events, date) {
    const out = []
    for (const ev of events) {
        if (!occursOn(ev, date)) continue
        const o = Object.assign({}, ev, (ev.overrides && ev.overrides[date]) || {})
        o.date = date; o.baseDate = ev.date; o.id = ev.id
        o.recurring = !!(ev.repeat && ev.repeat.freq && ev.repeat.freq !== "none")
        o.key = ev.id + "|" + date
        out.push(o)
    }
    out.sort((x, y) => (y.allDay ? 1 : 0) - (x.allDay ? 1 : 0) || (x.start || "").localeCompare(y.start || "") || (x.title || "").localeCompare(y.title || ""))
    return out
}

// side-by-side columns for overlapping timed events: adds col and cols to each. Events that overlap form a cluster
// and share its column count
function layoutDay(occs) {
    const t = occs.filter(o => !o.allDay && o.start).map(o => Object.assign({}, o))
    t.sort((a, b) => a.start.localeCompare(b.start) || (b.end || "").localeCompare(a.end || ""))
    const endOf = o => Math.max(mins(o.start) + 15, o.end ? mins(o.end) : mins(o.start) + 60)
    let cluster = [], clusterEnd = -1, colEnds = []
    const flush = () => { for (const o of cluster) o.cols = colEnds.length; cluster = []; colEnds = [] }
    for (const o of t) {
        const s = mins(o.start)
        if (cluster.length && s >= clusterEnd) { flush(); clusterEnd = -1 }
        let c = colEnds.findIndex(e => e <= s)
        if (c < 0) { c = colEnds.length; colEnds.push(0) }
        colEnds[c] = endOf(o)
        o.col = c
        cluster.push(o)
        clusterEnd = Math.max(clusterEnd, endOf(o))
    }
    flush()
    return t
}

// the next `limit` occurrences from (date, minutes) on, within `days` days; all-day events count from midnight
function upcoming(events, date, minutes, limit, days) {
    const out = []
    for (let i = 0; i <= days && out.length < limit; i++) {
        const d = addDays(date, i)
        for (const o of occurrences(events, d)) {
            if (i === 0 && !o.allDay && o.start && mins(o.end || o.start) < minutes) continue
            out.push(o)
            if (out.length >= limit) break
        }
    }
    return out
}

// alerts that fall in (fromMs, toMs]: [{ at (ms), occ }]
function alertsBetween(events, fromMs, toMs) {
    const out = []
    const first = ds(new Date(fromMs - 86400000)), last = ds(new Date(toMs + 2 * 86400000))
    for (let d = first, i = 0; d <= last && i < 10; d = addDays(d, 1), i++) {
        for (const o of occurrences(events, d)) {
            if (o.allDay || !o.start || o.alert === undefined || o.alert < 0) continue
            const p = parse(d)
            p.setHours(Math.floor(mins(o.start) / 60), mins(o.start) % 60, 0, 0)
            const at = p.getTime() - o.alert * 60000
            if (at > fromMs && at <= toMs) out.push({ at, occ: o })
        }
    }
    return out.sort((a, b) => a.at - b.at)
}
