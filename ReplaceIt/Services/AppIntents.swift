import AppIntents
import Foundation
import SwiftData

// MARK: - Entity

struct TrackedItemEntity: AppEntity, IndexedEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Tracked Item"
    static var defaultQuery = TrackedItemQuery()

    var id: UUID
    var name: String
    var dueSummary: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(dueSummary)")
    }

    init(id: UUID, name: String, dueSummary: String) {
        self.id = id
        self.name = name
        self.dueSummary = dueSummary
    }

    @MainActor
    init(_ item: TrackedItem) {
        self.id = item.id
        self.name = item.name
        self.dueSummary = item.daysUntilDue.map(Fmt.due) ?? "No schedule set"
    }
}

struct TrackedItemQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [TrackedItemEntity] {
        await MainActor.run {
            let items = (try? Storage.shared.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
            return items
                .filter { identifiers.contains($0.id) }
                .map { TrackedItemEntity($0) }
        }
    }

    func suggestedEntities() async throws -> [TrackedItemEntity] {
        await MainActor.run {
            let items = (try? Storage.shared.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
            return items
                .filter { !$0.isArchived && $0.daysUntilDue != nil }
                .sorted { ($0.daysUntilDue ?? .max) < ($1.daysUntilDue ?? .max) }
                .map { TrackedItemEntity($0) }
        }
    }
}

// MARK: - Intents

struct NextDueIntent: AppIntent {
    static var title: LocalizedStringResource = "What's Due"
    static var description: IntentDescription? = IntentDescription(
        "Lists the items that need replacing, most urgent first."
    )

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let summary = await MainActor.run { () -> String in
            let items = (try? Storage.shared.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
            let due = items
                .filter { !$0.isArchived && $0.daysUntilDue != nil }
                .sorted { ($0.daysUntilDue ?? .max) < ($1.daysUntilDue ?? .max) }

            guard let first = due.first, let days = first.daysUntilDue else {
                return "Nothing is scheduled right now."
            }
            let overdue = due.filter { ($0.daysUntilDue ?? 0) < 0 }.count
            let lead = overdue > 0
                ? "\(overdue) item\(overdue == 1 ? " is" : "s are") overdue."
                : "Nothing is overdue."
            return "\(lead) Next up: \(first.name), \(Fmt.due(days).lowercased())."
        }
        return .result(dialog: IntentDialog(stringLiteral: summary))
    }
}

struct ReplaceMostUrgentIntent: AppIntent {
    static var title: LocalizedStringResource = "Replace Most Urgent Item"
    static var description: IntentDescription? = IntentDescription(
        "Logs a replacement for whatever is due first."
    )

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result: (String, PersistentIdentifier?) = await MainActor.run {
            let context = Storage.shared.mainContext
            let items = (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? []
            guard let item = items
                .filter({ !$0.isArchived && $0.daysUntilDue != nil })
                .min(by: { ($0.daysUntilDue ?? .max) < ($1.daysUntilDue ?? .max) })
            else {
                return ("Nothing is scheduled right now.", nil)
            }
            item.markReplaced()
            try? context.save()
            WidgetBridge.refresh(from: items)
            return ("Logged a replacement for \(item.name).", item.persistentModelID)
        }
        await reschedule(result.1)
        return .result(dialog: IntentDialog(stringLiteral: result.0))
    }
}

struct ReplaceItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Replace Item"
    static var description: IntentDescription? = IntentDescription(
        "Logs a replacement for a specific item and resets its schedule."
    )

    @Parameter(title: "Item")
    var item: TrackedItemEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Replace \(\.$item)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result: (String, PersistentIdentifier?) = await MainActor.run {
            let context = Storage.shared.mainContext
            let items = (try? context.fetch(FetchDescriptor<TrackedItem>())) ?? []
            guard let tracked = items.first(where: { $0.id == item.id }) else {
                return ("That item is no longer tracked.", nil)
            }
            tracked.markReplaced()
            try? context.save()
            WidgetBridge.refresh(from: items)
            return ("Logged a replacement for \(tracked.name).", tracked.persistentModelID)
        }
        await reschedule(result.1)
        return .result(dialog: IntentDialog(stringLiteral: result.0))
    }
}

private extension AppIntent {
    /// Keeps the model on the main actor: only a PersistentIdentifier crosses the boundary.
    @MainActor
    func reschedule(_ identifier: PersistentIdentifier?) async {
        guard let identifier,
              let tracked = Storage.shared.mainContext.model(for: identifier) as? TrackedItem
        else { return }
        await NotificationScheduler.shared.reschedule(for: tracked)
    }
}

// MARK: - Siri phrases

struct ReplaceItShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NextDueIntent(),
            phrases: [
                "What's due in \(.applicationName)",
                "What needs replacing in \(.applicationName)"
            ],
            shortTitle: "What's due",
            systemImageName: "clock.badge.exclamationmark"
        )
        AppShortcut(
            intent: ReplaceMostUrgentIntent(),
            phrases: [
                "Replace what's due in \(.applicationName)",
                "Log a replacement in \(.applicationName)"
            ],
            shortTitle: "Replace due item",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }
}
