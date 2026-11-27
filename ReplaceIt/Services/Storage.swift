import CoreSpotlight
import Foundation
import SwiftData
import WidgetKit

/// Single SwiftData container shared by the app and its App Intents.
enum Storage {
    static let appGroupID = "group.com.jupy.replaceit"

    static let shared: ModelContainer = {
        do {
            return try ModelContainer(for: TrackedItem.self)
        } catch {
            fatalError("Could not create the data store: \(error)")
        }
    }()

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }
}

/// Publishes a small snapshot of what's due so the widget can render without
/// opening the SwiftData store.
enum WidgetBridge {
    private static let snapshotKey = "widgetSnapshot"

    struct Entry: Codable, Identifiable {
        var id: String
        var name: String
        var symbol: String
        var days: Int
        var isExpiry: Bool
    }

    struct Snapshot: Codable {
        var generatedAt: Date
        var overdue: Int
        var dueSoon: Int
        var total: Int
        var items: [Entry]
    }

    @MainActor
    static func refresh(from items: [TrackedItem]) {
        let active = items.filter { !$0.isArchived }
        let entries = active
            .compactMap { item -> Entry? in
                guard let days = item.daysUntilDue else { return nil }
                return Entry(
                    id: item.id.uuidString,
                    name: item.name,
                    symbol: item.symbolName,
                    days: days,
                    isExpiry: item.isExpiryTracked
                )
            }
            .sorted { $0.days < $1.days }

        let snapshot = Snapshot(
            generatedAt: .now,
            overdue: entries.filter { $0.days < 0 }.count,
            dueSoon: entries.filter { (0...30).contains($0.days) }.count,
            total: active.count,
            items: Array(entries.prefix(4))
        )

        if let data = try? JSONEncoder().encode(snapshot) {
            Storage.sharedDefaults?.set(data, forKey: snapshotKey)
        }
        WidgetCenter.shared.reloadAllTimelines()

        let index = CSSearchableIndex.default()
        index.deleteAllSearchableItems()
        let searchable = active.map { item -> CSSearchableItem in
            let attributes = CSSearchableItemAttributeSet(contentType: .item)
            attributes.title = item.name
            attributes.contentDescription = item.daysUntilDue.map(Fmt.due) ?? item.notes
            attributes.keywords = ["replace", "expiry", "renew", item.category.title]
            return CSSearchableItem(
                uniqueIdentifier: item.id.uuidString,
                domainIdentifier: "com.jupy.replaceit.items",
                attributeSet: attributes
            )
        }
        index.indexSearchableItems(searchable)
    }
}
