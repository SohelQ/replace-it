import Foundation

func day(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: .now)! }
func month(_ n: Int) -> Date { Calendar.current.date(byAdding: .month, value: n, to: .now)! }

var failures = 0
func expect(_ label: String, _ actual: Any, _ expected: Any) {
    let a = "\(actual)", e = "\(expected)"
    if a == e { print("  PASS  \(label) -> \(a)") }
    else { failures += 1; print("  FAIL  \(label): got \(a), expected \(e)") }
}
func expectInt(_ label: String, _ actual: Int?, _ expected: Int) {
    if actual == expected { print("  PASS  \(label) = \(actual!)") }
    else { failures += 1; print("  FAIL  \(label): got \(String(describing: actual)), expected \(expected)") }
}

// Scheduling math
let hvac = TrackedItem(name: "Filter", intervalDays: 90, lastReplacedAt: day(-100))
expectInt("interval 90d replaced 100d ago", hvac.daysUntilDue, -10)
if hvac.status == .overdue { print("  PASS  overdue status") } else { failures += 1; print("  FAIL  overdue status") }

let brush = TrackedItem(name: "Brush", intervalDays: 90, lastReplacedAt: day(-60))
expectInt("due in exactly 30 days", brush.daysUntilDue, 30)
if brush.status == .dueSoon { print("  PASS  30 days = due soon") } else { failures += 1; print("  FAIL  30 days") }

let soap = TrackedItem(name: "Soap", intervalDays: 90, lastReplacedAt: day(-59))
if soap.status == .ok { print("  PASS  31 days = on track") } else { failures += 1; print("  FAIL  31 days") }

// Expiry
let seat = TrackedItem(name: "Seat", intervalDays: 0, lastReplacedAt: month(-20),
                       manufactureDate: month(-122), expiryMonths: 120)
expectInt("expired seat days until due", seat.daysUntilDue, -61)
if seat.isExpiryTracked, seat.status == .overdue { print("  PASS  expiry tracked + overdue") } else { failures += 1; print("  FAIL  expiry") }

let dual = TrackedItem(name: "Dual", intervalDays: 30, lastReplacedAt: day(-10),
                       manufactureDate: month(-119), expiryMonths: 120)
expectInt("earlier of interval vs expiry", dual.daysUntilDue, 20)

let helmet = TrackedItem(name: "Helmet", intervalDays: 0, lastReplacedAt: month(-30))
if helmet.status == .unscheduled, helmet.dueDate == nil { print("  PASS  one-time has no schedule") } else { failures += 1; print("  FAIL  one-time") }

// Replace advances cycle
let before = hvac.history.count
hvac.markReplaced()
expectInt("after replace days until due", hvac.daysUntilDue, 90)
expectInt("history length", hvac.history.count, before + 1)
if hvac.status == .ok { print("  PASS  back on track after replace") } else { failures += 1; print("  FAIL  after replace") }

// Unit round-trip
for d in [14, 30, 60, 90, 365, 1825, 3650] {
    let best = IntervalUnit.best(for: d)
    expectInt("unit round-trip \(d)d", best.unit.days(best.value), d)
}

// Labels
expect("two weeks", Fmt.interval(14), "Every 2 weeks")
expect("three months", Fmt.interval(90), "Every 3 months")
expect("yearly", Fmt.interval(365), "Every year")
expect("short months", Fmt.intervalShort(90), "3 mo")
expect("short years", Fmt.intervalShort(3650), "10 yr")
expect("due today", Fmt.due(0), "Due today")
expect("due in 1", Fmt.due(1), "Due in 1 day")
expect("overdue 1", Fmt.due(-1), "Overdue by 1 day")

// Precise relative dates (regression: 20 months used to render as "1 year ago")
expect("3 days", Fmt.ago(day(-3)), "3 days ago")
expect("today", Fmt.ago(day(0)), "today")
expect("yesterday", Fmt.ago(day(-1)), "yesterday")
expect("3 weeks", Fmt.ago(day(-21)), "3 weeks ago")
expect("3 months", Fmt.ago(day(-100)), "3 months ago")
expect("1 year 1 month", Fmt.ago(day(-400)), "1 year 1 month ago")
expect("20 months precise", Fmt.ago(month(-20)), "1 year 8 months ago")
expect("short 400d", Fmt.agoShort(day(-400)), "1y 1m ago")
expect("short 3mo", Fmt.agoShort(day(-100)), "3mo ago")
expect("short today", Fmt.agoShort(day(0)), "today")

// Fit checks
let child = TrackedItem(name: "Seat", intervalDays: 0, manufactureDate: month(-12), expiryMonths: 120)
child.childHeightCm = 118; child.childWeightKg = 22.5
expect("fit at 118cm/22.5kg", child.carSeatFit?.title ?? "nil", "Booster range")
child.childHeightCm = 150; child.childWeightKg = 40
expect("fit at 150cm/40kg", child.carSeatFit?.isOutgrown ?? false, true)
child.childHeightCm = 80; child.childWeightKg = 10
expect("fit at 80cm/10kg", child.carSeatFit?.title ?? "nil", "Within seat limits")
child.childHeightCm = 0; child.childWeightKg = 0
expect("no child data", child.carSeatFit == nil, true)

// Replacing an expired car seat restarts its expiry clock
let oldSeat = TrackedItem(name: "Old seat", intervalDays: 0, lastReplacedAt: month(-20),
                          manufactureDate: month(-122), expiryMonths: 120)
oldSeat.markReplaced()
if let d = oldSeat.daysUntilDue, d > 3000 { print("  PASS  replaced seat is fresh (\(d)d)") } else { failures += 1; print("  FAIL  replaced seat") }

// Snooze pushes an interval reminder out, never past a hard expiry; replacing clears it
let snz = TrackedItem(name: "Snz", intervalDays: 30, lastReplacedAt: day(-29))
snz.snooze(days: 14)
expectInt("snoozed 14 days", snz.daysUntilDue, 14)
snz.markReplaced()
expectInt("replace clears snooze", snz.daysUntilDue, 30)
let snzSeat = TrackedItem(name: "S2", intervalDays: 30, lastReplacedAt: day(-29),
                          manufactureDate: month(-119), expiryMonths: 120)
snzSeat.snooze(days: 400)
if let d = snzSeat.daysUntilDue, d < 40 { print("  PASS  snooze capped by expiry (\(d)d)") } else { failures += 1; print("  FAIL  snooze cap") }


print(failures == 0 ? "\nALL \(failures == 0 ? "" : "")CHECKS PASSED" : "\n\(failures) CHECK(S) FAILED")
exit(failures == 0 ? 0 : 1)
