import Foundation

enum IntervalUnit: String, CaseIterable, Identifiable {
    case days, weeks, months, years

    var id: String { rawValue }

    var title: String {
        switch self {
        case .days: "days"
        case .weeks: "weeks"
        case .months: "months"
        case .years: "years"
        }
    }

    var daysPerUnit: Int {
        switch self {
        case .days: 1
        case .weeks: 7
        case .months: 30
        case .years: 365
        }
    }

    func days(_ value: Int) -> Int {
        max(1, value) * daysPerUnit
    }

    /// Splits a day count back into the cleanest whole unit for display/editing.
    static func best(for days: Int) -> (value: Int, unit: IntervalUnit) {
        guard days > 0 else { return (1, .months) }
        if days % 365 == 0 { return (days / 365, .years) }
        if days % 30 == 0 { return (days / 30, .months) }
        if days % 7 == 0 { return (days / 7, .weeks) }
        return (days, .days)
    }
}

enum Fmt {
    static func interval(_ days: Int) -> String {
        guard days > 0 else { return "One-time" }
        if days % 365 == 0 {
            let years = days / 365
            return years == 1 ? "Every year" : "Every \(years) years"
        }
        if days % 30 == 0 {
            let months = days / 30
            return months == 1 ? "Every month" : "Every \(months) months"
        }
        if days % 7 == 0 {
            let weeks = days / 7
            return weeks == 1 ? "Every week" : "Every \(weeks) weeks"
        }
        return "Every \(days) days"
    }

    /// Compact interval for dense list rows, e.g. "3 mo".
    static func intervalShort(_ days: Int) -> String {
        guard days > 0 else { return "One-time" }
        if days % 365 == 0 { return "\(days / 365) yr" }
        if days % 30 == 0 { return "\(days / 30) mo" }
        if days % 7 == 0 { return "\(days / 7) wk" }
        return "\(days) d"
    }

    static func due(_ days: Int) -> String {
        if days == 0 { return "Due today" }
        if days > 0 {
            return "Due in \(days) day\(days == 1 ? "" : "s")"
        }
        let overdue = -days
        return "Overdue by \(overdue) day\(overdue == 1 ? "" : "s")"
    }

    static func ago(_ date: Date) -> String {
        daysSince(date).map(describe(days:)) ?? "never"
    }

    /// Compact form for list rows, e.g. "7mo ago".
    static func agoShort(_ date: Date) -> String {
        guard let days = daysSince(date) else { return "never" }
        switch days {
        case 0: return "today"
        case 1: return "1d ago"
        case 2..<14: return "\(days)d ago"
        case 14..<60: return "\(days / 7)wk ago"
        case 60..<365: return "\(days / 30)mo ago"
        default:
            let years = days / 365
            let months = (days % 365) / 30
            return months > 0 ? "\(years)y \(months)m ago" : "\(years)y ago"
        }
    }

    /// Whole days between the given date and today, ignoring time of day.
    static func daysSince(_ date: Date) -> Int? {
        let calendar = Calendar.current
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: .now)
        ).day
    }

    private static func describe(days: Int) -> String {
        switch days {
        case ..<0: return "in the future"
        case 0: return "today"
        case 1: return "yesterday"
        case 2..<14: return "\(days) days ago"
        case 14..<60: return "\(days / 7) weeks ago"
        case 60..<365:
            let months = days / 30
            return "\(months) months ago"
        default:
            let years = days / 365
            let months = (days % 365) / 30
            let yearText = years == 1 ? "1 year" : "\(years) years"
            guard months > 0 else { return "\(yearText) ago" }
            let monthText = months == 1 ? "1 month" : "\(months) months"
            return "\(yearText) \(monthText) ago"
        }
    }

    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}
