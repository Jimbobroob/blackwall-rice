// Tests for quickshell/services/calendar-logic.js: node tools/test-calendar.js quickshell/services/calendar-logic.js
const fs = require("fs"), vm = require("vm"), assert = require("assert");
const src = fs.readFileSync(process.argv[2] || require("path").join(__dirname, "../quickshell/services/calendar-logic.js"), "utf8").replace(/^\.pragma library\n/, "");
const ctx = {}; vm.createContext(ctx); vm.runInContext(src, ctx);
const C = ctx;
const ev = (o) => Object.assign({ id: "e", title: "t", date: "2026-11-02", start: "09:00", end: "10:00", repeat: { freq: "none" } }, o);
const on = (e, d) => C.occursOn(e, d);
// single
assert(on(ev({}), "2026-11-02") && !on(ev({}), "2026-11-03") && !on(ev({}), "2026-11-01"));
// daily every 2
let e = ev({ repeat: { freq: "daily", interval: 2 } });
assert(on(e, "2026-11-04") && !on(e, "2026-11-05") && on(e, "2026-11-06") && !on(e, "2026-11-01"));
// weekly Mon/Wed/Fri (2026-11-02 is a Monday)
e = ev({ repeat: { freq: "weekly", interval: 1, days: [0, 2, 4] } });
assert(on(e, "2026-11-02") && on(e, "2026-11-04") && on(e, "2026-11-06") && !on(e, "2026-11-03") && on(e, "2026-11-09"));
// weekly every 2 weeks, default day
e = ev({ repeat: { freq: "weekly", interval: 2 } });
assert(on(e, "2026-11-16") && !on(e, "2026-11-09") && !on(e, "2026-11-17"));
// monthly on the 31st skips short months
e = ev({ date: "2026-01-31", repeat: { freq: "monthly", interval: 1 } });
assert(on(e, "2026-03-31") && !on(e, "2026-02-28") && !on(e, "2026-04-30") && on(e, "2026-05-31"));
// yearly + Feb 29
e = ev({ date: "2024-02-29", repeat: { freq: "yearly", interval: 1 } });
assert(on(e, "2028-02-29") && !on(e, "2025-02-28"));
// until / count / exceptions
e = ev({ repeat: { freq: "daily", interval: 1, until: "2026-11-05" } });
assert(on(e, "2026-11-05") && !on(e, "2026-11-06"));
e = ev({ repeat: { freq: "daily", interval: 1, count: 3 } });
assert(on(e, "2026-11-04") && !on(e, "2026-11-05"));
e = ev({ repeat: { freq: "daily", interval: 1 }, exceptions: ["2026-11-03"] });
assert(!on(e, "2026-11-03") && on(e, "2026-11-04"));
// occurrences: overrides + ordering + all-day first
const list = [ev({ id: "a", start: "13:00", end: "14:00" }), ev({ id: "b", start: "08:00", end: "09:00" }), ev({ id: "c", allDay: true, start: undefined, end: undefined }),
  ev({ id: "d", repeat: { freq: "daily", interval: 1 }, overrides: { "2026-11-02": { title: "moved" } }, start: "11:00", end: "12:00" })];
let o = C.occurrences(list, "2026-11-02");
assert(JSON.stringify(o.map(x => x.id)) === JSON.stringify(["c", "b", "d", "a"]));
assert(o.find(x => x.id === "d").title === "moved" && C.occurrences(list, "2026-11-03").find(x => x.id === "d").title === "t");
assert(o.find(x => x.id === "d").recurring && !o.find(x => x.id === "a").recurring);
// layout: two overlapping share columns, third later alone
const lay = C.layoutDay([ev({ id: "1", start: "09:00", end: "11:00" }), ev({ id: "2", start: "10:00", end: "11:30" }), ev({ id: "3", start: "12:00", end: "13:00" })]);
const g = id => lay.find(x => x.id === id);
assert(g("1").cols === 2 && g("2").cols === 2 && g("1").col !== g("2").col && g("3").cols === 1 && g("3").col === 0);
// upcoming skips finished events today
const up = C.upcoming([ev({ id: "x", start: "08:00", end: "09:00" }), ev({ id: "y", start: "15:00", end: "16:00" })], "2026-11-02", 12 * 60, 5, 3);
assert(JSON.stringify(up.map(x => x.id)) === JSON.stringify(["y"]));
// alerts: 10 minutes before 09:00 on 2026-11-02
const t0 = new Date(2026, 10, 2, 8, 40).getTime(), t1 = new Date(2026, 10, 2, 8, 51).getTime();
const al = C.alertsBetween([ev({ alert: 10 })], t0, t1);
assert(al.length === 1 && al[0].at === new Date(2026, 10, 2, 8, 50).getTime());
assert(C.alertsBetween([ev({ alert: 10 })], t1, t1 + 3600000).length === 0);
assert(C.alertsBetween([ev({ alert: -1 })], t0, t1).length === 0);
// validators
assert(C.validDate("2026-02-28") && !C.validDate("2026-02-30") && !C.validDate("26-1-1") && C.validTime("09:05") && !C.validTime("24:00") && !C.validTime("9:5"));
assert(C.addDays("2026-12-31", 1) === "2027-01-01" && C.weekStart("2026-11-08") === "2026-11-02" && C.hhmm(125) === "02:05");
console.log("calendar logic: all tests passed");
