import Foundation

/// Mirrors the JSON written by the app's WidgetBridge. Kept as its own copy so
/// the extension does not need to compile the SwiftData model.
struct WidgetSnapshot: Codable {
    var generatedAt: Date
    var overdue: Int
    var dueSoon: Int
    var total: Int
    var items: [WidgetItem]

    static let empty = WidgetSnapshot(
        generatedAt: .now, overdue: 0, dueSoon: 0, total: 0, items: []
    )

    static let placeholder = WidgetSnapshot(
        generatedAt: .now,
        overdue: 1,
        dueSoon: 2,
        total: 6,
        items: [
            WidgetItem(id: "1", name: "HVAC / furnace filter", symbol: "wind", days: -4, isExpiry: false),
            WidgetItem(id: "2", name: "Car seat", symbol: "car.side.fill", days: 12, isExpiry: true),
            WidgetItem(id: "3", name: "Dish sponge", symbol: "sparkles", days: 21, isExpiry: false)
        ]
    )
}

struct WidgetItem: Codable, Identifiable {
    var id: String
    var name: String
    var symbol: String
    var days: Int
    var isExpiry: Bool
}

enum WidgetSnapshotStore {
    static let appGroupID = "group.com.jupy.replaceit"
    private static let key = "widgetSnapshot"

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: appGroupID)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
