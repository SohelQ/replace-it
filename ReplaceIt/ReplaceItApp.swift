import SwiftUI
import SwiftData
import UserNotifications

@main
struct ReplaceItApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer
    private let notificationDelegate = NotificationDelegate()

    init() {
        container = Storage.shared
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            ItemListView()
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            let items = (try? container.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
            WidgetBridge.refresh(from: items)
        }
    }
}
