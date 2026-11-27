#if DEBUG
import Foundation
import SwiftData

/// Debug-only sample data, enabled with the `-demo` launch argument.
/// Used for screenshots and manual testing; compiled out of release builds.
enum DemoSeed {
    static var isRequested: Bool {
        ProcessInfo.processInfo.arguments.contains("-demo")
    }

    static var itemToOpen: String? {
        value(after: "-demo-open")
    }

    static var presetSearch: String? {
        value(after: "-demo-search")
    }

    /// `-demo-edit <preset-id>` opens that preset in the editor (defaults to the car seat).
    static var editPresetID: String? {
        value(after: "-demo-edit") ?? "car-seat"
    }

    static func hasFlag(_ flag: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(flag)
    }

    private static func value(after flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else {
            return nil
        }
        return arguments[index + 1]
    }

    @MainActor
    static func seedIfNeeded(in context: ModelContext) -> TrackedItem? {
        let existing = (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? []
        if existing.isEmpty {
            for item in makeItems() {
                context.insert(item)
            }
            try? context.save()
        }

        let items = (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? []
        guard let name = itemToOpen else { return nil }
        return items.first { $0.name == name }
    }

    private static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
    }

    private static func monthsAgo(_ months: Int) -> Date {
        Calendar.current.date(byAdding: .month, value: -months, to: .now) ?? .now
    }

    private static func makeItems() -> [TrackedItem] {
        let carSeat = TrackedItem(
            name: "Car seat",
            category: .kids,
            symbolName: "car.side.fill",
            intervalDays: 0,
            lastReplacedAt: monthsAgo(20),
            notes: "Handed down from cousin Rayan. Expiry stamped on the shell.",
            manufactureDate: monthsAgo(122),
            expiryMonths: 120
        )
        carSeat.childName = "Ayaan"
        carSeat.childHeightCm = 118
        carSeat.childWeightKg = 22.5

        let hvac = TrackedItem(
            name: "HVAC / furnace filter",
            category: .filters,
            symbolName: "wind",
            intervalDays: 90,
            lastReplacedAt: daysAgo(103),
            notes: "20x25x1 MERV 11."
        )
        hvac.brand = "Filtrete"

        let toothbrush = TrackedItem(
            name: "Toothbrush head",
            category: .personal,
            symbolName: "sparkles",
            intervalDays: 90,
            lastReplacedAt: daysAgo(78)
        )

        let sponge = TrackedItem(
            name: "Dish sponge",
            category: .kitchen,
            symbolName: "sparkles",
            intervalDays: 14,
            lastReplacedAt: daysAgo(3)
        )

        let smokeBattery = TrackedItem(
            name: "Smoke alarm battery",
            category: .safety,
            symbolName: "battery.100",
            intervalDays: 365,
            lastReplacedAt: daysAgo(300)
        )

        let helmet = TrackedItem(
            name: "Bike helmet",
            category: .outdoor,
            symbolName: "bicycle",
            intervalDays: 0,
            lastReplacedAt: monthsAgo(30)
        )

        return [carSeat, hvac, toothbrush, sponge, smokeBattery, helmet]
    }
}
#endif
