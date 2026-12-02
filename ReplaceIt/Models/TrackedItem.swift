import Foundation
import SwiftData

enum ItemCategory: String, CaseIterable, Identifiable {
    case filters, personal, safety, kitchen, kids, car, pets, tech, outdoor, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .filters: "Filters & Air"
        case .personal: "Bath & Personal"
        case .safety: "Home Safety"
        case .kitchen: "Kitchen"
        case .kids: "Kids & Baby"
        case .car: "Car"
        case .pets: "Pets"
        case .tech: "Tech"
        case .outdoor: "Outdoor"
        case .other: "Other"
        }
    }

    var symbol: String {
        switch self {
        case .filters: "wind"
        case .personal: "sparkles"
        case .safety: "shield.lefthalf.filled"
        case .kitchen: "fork.knife"
        case .kids: "teddybear.fill"
        case .car: "car.fill"
        case .pets: "pawprint.fill"
        case .tech: "laptopcomputer"
        case .outdoor: "bicycle"
        case .other: "shippingbox.fill"
        }
    }
}

enum ItemStatus {
    case overdue, dueSoon, ok, unscheduled
}

@Model
final class TrackedItem {
    var id: UUID = UUID()
    var name: String = ""
    var categoryRaw: String = ItemCategory.other.rawValue
    var symbolName: String = "shippingbox.fill"
    var brand: String = ""

    /// Days between replacements. `0` means the item is tracked only by expiry date.
    var intervalDays: Int = 0
    var lastReplacedAt: Date = Date.now
    var createdAt: Date = Date.now
    var notes: String = ""
    var isArchived: Bool = false
    var history: [Date] = []

    /// Expiry-tracked items (e.g. car seats) count down from the manufacture date.
    var manufactureDate: Date?
    var expiryMonths: Int?

    /// Optional car-seat fit check for the growing child.
    var childName: String = ""
    var childHeightCm: Double = 0
    var childWeightKg: Double = 0

    /// What one replacement costs, for the spend insight. `0` means not set.
    var cost: Double = 0
    /// Postpones an interval reminder until this date (never past a hard expiry).
    var snoozedUntil: Date?

    init(
        name: String,
        category: ItemCategory = .other,
        symbolName: String = "shippingbox.fill",
        intervalDays: Int = 0,
        lastReplacedAt: Date = .now,
        brand: String = "",
        notes: String = "",
        manufactureDate: Date? = nil,
        expiryMonths: Int? = nil
    ) {
        self.name = name
        self.categoryRaw = category.rawValue
        self.symbolName = symbolName
        self.intervalDays = intervalDays
        self.lastReplacedAt = lastReplacedAt
        self.createdAt = .now
        self.brand = brand
        self.notes = notes
        self.manufactureDate = manufactureDate
        self.expiryMonths = expiryMonths
        self.history = [lastReplacedAt]
    }
}

extension TrackedItem {
    var category: ItemCategory { ItemCategory(rawValue: categoryRaw) ?? .other }

    var isExpiryTracked: Bool { expiryMonths != nil && manufactureDate != nil }

    var expiryDate: Date? {
        guard let manufactureDate, let expiryMonths, expiryMonths > 0 else { return nil }
        return Calendar.current.date(byAdding: .month, value: expiryMonths, to: manufactureDate)
    }

    var intervalDueDate: Date? {
        guard intervalDays > 0,
              let base = Calendar.current.date(byAdding: .day, value: intervalDays, to: lastReplacedAt)
        else { return nil }
        if let snoozedUntil, snoozedUntil > base { return snoozedUntil }
        return base
    }

    /// Whichever comes first: the replacement interval or the hard expiry date.
    var dueDate: Date? {
        [intervalDueDate, expiryDate].compactMap { $0 }.min()
    }

    var cycleStart: Date {
        if let manufactureDate, let expiry = expiryDate {
            if let intervalDue = intervalDueDate, intervalDue < expiry { return lastReplacedAt }
            return manufactureDate
        }
        return lastReplacedAt
    }

    var daysUntilDue: Int? {
        guard let dueDate else { return nil }
        let calendar = Calendar.current
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: .now),
            to: calendar.startOfDay(for: dueDate)
        ).day
    }

    var status: ItemStatus {
        guard let daysUntilDue else { return .unscheduled }
        if daysUntilDue < 0 { return .overdue }
        if daysUntilDue <= 30 { return .dueSoon }
        return .ok
    }

    /// Portion of the current lifecycle already used, clamped to 0...1.
    var elapsedFraction: Double {
        guard let dueDate else { return 0 }
        let total = dueDate.timeIntervalSince(cycleStart)
        guard total > 0 else { return 1 }
        return min(max(Date.now.timeIntervalSince(cycleStart) / total, 0), 1)
    }

    func markReplaced(on date: Date = .now) {
        history.append(date)
        lastReplacedAt = date
        snoozedUntil = nil
        // A replacement for something with a hard expiry is a new unit: its clock restarts.
        if expiryMonths != nil { manufactureDate = date }
    }

    func snooze(days: Int) {
        guard intervalDays > 0 else { return }
        snoozedUntil = Calendar.current.date(byAdding: .day, value: days, to: .now)
    }
}
