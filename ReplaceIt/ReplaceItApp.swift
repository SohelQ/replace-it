import SwiftUI
import SwiftData
import UserNotifications

@main
struct ReplaceItApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer
    private let notificationDelegate = NotificationDelegate()
    @State private var store = SubscriptionStore()

    init() {
        container = Storage.shared
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .task {
                    #if DEBUG
                    store.applyDemoOverrides()
                    if DemoSeed.isRequested { return }
                    #endif
                    await store.start()
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            let items = (try? container.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
            WidgetBridge.refresh(from: items)
            Task { await NotificationScheduler.shared.rescheduleAll(items) }
            #if DEBUG
            if DemoSeed.isRequested { return }
            #endif
            Task { await store.refreshEntitlements() }
        }
    }
}

/// Gates the app on an active subscription.
struct RootView: View {
    @Environment(SubscriptionStore.self) private var store

    var body: some View {
        Group {
            switch store.access {
            case .checking: LaunchSplash()
            case .subscribed: ItemListView()
            case .locked: PaywallView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: store.access)
    }
}
