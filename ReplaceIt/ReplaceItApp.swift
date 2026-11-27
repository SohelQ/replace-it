import SwiftUI
import SwiftData
import UserNotifications

@main
struct ReplaceItApp: App {
    private let container: ModelContainer
    private let notificationDelegate = NotificationDelegate()

    init() {
        do {
            container = try ModelContainer(for: TrackedItem.self)
        } catch {
            fatalError("Could not create the data store: \(error)")
        }
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            ItemListView()
        }
        .modelContainer(container)
    }
}
