.pragma library

// Pure calendar logic (no QML): dates are "YYYY-MM-DD" strings, times "HH:MM" strings (local time).
// An event: { id, title, date, start, end, allDay, color, notes, alert (minutes before, -1 = none),
//   repeat: { freq: "none|daily|weekly|monthly|yearly", interval, days: [0..6, Mon = 0] (weekly), until: "YYYY-MM-DD" | "", count: 0 },
//   exceptions: [dates removed], overrides: { date: { title, start, end, ... } },
//   span: extra days an all-day event covers (0 = one day; a week off = 6), day: "" | "off" | "office" | "home" (what it
//   makes of your work day) }. Exceptions and overrides are keyed by the date an occurrence starts.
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

function startsOn(ev, date) {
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
function spanOf(ev, start) {
    const ov = ev.overrides && ev.overrides[start]
    const s = ov && ov.span !== undefined ? ov.span : ev.span
    return ev.allDay || (ov && ov.allDay) ? Math.max(0, Math.floor(s || 0)) : 0
}
// the date the occurrence covering `date` starts on (multi-day all-day events), or "" if none does
function coverStart(ev, date) {
    let most = ev.span || 0
    if (ev.overrides) for (const k in ev.overrides) most = Math.max(most, ev.overrides[k].span || 0)
    most = Math.min(366, Math.max(0, Math.floor(most)))
    for (let k = 0; k <= most; k++) {
        const s = k ? addDays(date, -k) : date
        if (startsOn(ev, s) && spanOf(ev, s) >= k) return s
    }
    return ""
}
function occursOn(ev, date) { return coverStart(ev, date) !== "" }

// every occurrence on one date: all-day first, then by start time. o.date is the day the occurrence starts (what the
// editor works on), o.day the date asked for. `extra` = occurrences that aren't events (public holidays), put first
function occurrences(events, date, extra) {
    const out = []
    for (const ev of events) {
        const s = coverStart(ev, date)
        if (!s) continue
        const o = Object.assign({}, ev, (ev.overrides && ev.overrides[s]) || {})
        o.date = s; o.on = date; o.baseDate = ev.date; o.id = ev.id
        o.span = spanOf(ev, s)
        o.recurring = !!(ev.repeat && ev.repeat.freq && ev.repeat.freq !== "none")
        o.key = ev.id + "|" + s
        out.push(o)
    }
    out.sort((x, y) => (y.allDay ? 1 : 0) - (x.allDay ? 1 : 0) || (x.start || "").localeCompare(y.start || "") || (x.title || "").localeCompare(y.title || ""))
    return extra && extra.length ? extra.concat(out) : out
}

// ---- UK public holidays ----
// Easter Sunday (anonymous Gregorian algorithm)
function easter(y) {
    const a = y % 19, b = Math.floor(y / 100), c = y % 100, d = Math.floor(b / 4), e = b % 4
    const f = Math.floor((b + 8) / 25), g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30
    const i = Math.floor(c / 4), k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451)
    const month = Math.floor((h + l - 7 * m + 114) / 31), day = (h + l - 7 * m + 114) % 31 + 1
    return y + "-" + pad(month) + "-" + pad(day)
}
function nthMonday(y, m, n) {   // n = 1 first, -1 last; m = 1..12
    if (n > 0) { const f = y + "-" + pad(m) + "-01"; return addDays(f, (7 - weekday(f)) % 7 + (n - 1) * 7) }
    const l = y + "-" + pad(m) + "-" + pad(daysInMonth(y, m)); return addDays(l, -weekday(l))
}
// the usual rules for a region ("england-and-wales" | "scotland" | "northern-ireland"): [{ date, title }].
// A day that lands on a weekend (or on another holiday's substitute) moves to the next free weekday.
function ukRules(y, region) {
    const e = easter(y), fixed = [], movable = []
    const d = (m, dd) => y + "-" + pad(m) + "-" + pad(dd)
    fixed.push([d(1, 1), "New Year’s Day"])
    if (region === "scotland") fixed.push([d(1, 2), "2nd January"])
    if (region === "northern-ireland") fixed.push([d(3, 17), "St Patrick’s Day"])
    movable.push([addDays(e, -2), "Good Friday"])
    if (region !== "scotland") movable.push([addDays(e, 1), "Easter Monday"])
    movable.push([nthMonday(y, 5, 1), "Early May bank holiday"])
    movable.push([nthMonday(y, 5, -1), "Spring bank holiday"])
    if (region === "northern-ireland") fixed.push([d(7, 12), "Battle of the Boyne (Orangemen’s Day)"])
    movable.push([region === "scotland" ? nthMonday(y, 8, 1) : nthMonday(y, 8, -1), "Summer bank holiday"])
    if (region === "scotland") fixed.push([d(11, 30), "St Andrew’s Day"])
    fixed.push([d(12, 25), "Christmas Day"], [d(12, 26), "Boxing Day"])
    const taken = {}, out = []
    for (const [date, title] of movable) { taken[date] = true; out.push({ date, title }) }
    // fixed days already on a free weekday stay put first, so a weekend one moves past them (Christmas on a Sunday
    // goes to Tuesday, Boxing Day keeps Monday)
    const stays = f => weekday(f[0]) < 5 && !taken[f[0]]
    for (const [date, title] of fixed.filter(stays).concat(fixed.filter(f => !stays(f)))) {
        let x = date
        while (weekday(x) >= 5 || taken[x]) x = addDays(x, 1)
        taken[x] = true
        out.push({ date: x, title })
    }
    return out.sort((a, b) => a.date.localeCompare(b.date))
}
// holidays for one year: the gov.uk list for years it covers (it has one-off days the rules can't know), the rules otherwise.
// gov = the parsed https://www.gov.uk/bank-holidays.json or null
function holidays(y, region, gov) {
    if (!region || region === "none") return []
    const list = gov && gov[region] && gov[region].events
    if (list) {
        const mine = list.filter(h => h.date && h.date.slice(0, 4) === String(y)).map(h => ({ date: h.date, title: h.title }))
        if (mine.length) return mine
    }
    return ukRules(y, region)
}

// your day: { status: "office" | "home" | "off", why } from your events (off beats home beats office), then public
// holidays, then the work week (workDays = [0..6], Mon = 0). `hol` = the holiday on that date or null
function dayStatus(occs, date, hol, workDays) {
    for (const st of ["off", "home", "office"]) {
        const o = occs.find(x => x.day === st && !x.holiday)
        if (o) return { status: st, why: o.title }
    }
    if (hol) return { status: "off", why: hol.title }
    return (workDays || [0, 1, 2, 3, 4]).indexOf(weekday(date)) >= 0 ? { status: "office", why: "" } : { status: "off", why: "weekend" }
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
// (a multi-day event shows once); extraOn(date) gives the non-event occurrences of a date (public holidays)
function upcoming(events, date, minutes, limit, days, extraOn) {
    const out = [], seen = {}
    for (let i = 0; i <= days && out.length < limit; i++) {
        const d = addDays(date, i)
        for (const o of occurrences(events, d, extraOn ? extraOn(d) : null)) {
            if (i === 0 && !o.allDay && o.start && mins(o.end || o.start) < minutes) continue
            if (seen[o.key]) continue
            seen[o.key] = true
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
