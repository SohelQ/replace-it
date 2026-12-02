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

/// Splash → one-time welcome → paywall or app.
struct RootView: View {
    @Environment(SubscriptionStore.self) private var store
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @State private var splashDone = false

    private var holdSplash: Bool {
        #if DEBUG
        return DemoSeed.hasFlag("-demo-splash")
        #else
        return false
        #endif
    }

    var body: some View {
        ZStack {
            if !splashDone || store.access == .checking || holdSplash {
                SplashView().transition(.opacity)
            } else if !hasOnboarded {
                OnboardingView { withAnimation { hasOnboarded = true } }
                    .transition(.opacity)
            } else {
                switch store.access {
                case .subscribed: MainView().transition(.opacity)
                default: PaywallView().transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.4), value: splashDone)
        .animation(.easeInOut(duration: 0.4), value: store.access)
        .animation(.easeInOut(duration: 0.4), value: hasOnboarded)
        .task {
            #if DEBUG
            if DemoSeed.isRequested && !DemoSeed.hasFlag("-demo-onboarding") { hasOnboarded = true }
            if DemoSeed.hasFlag("-demo-onboarding") { hasOnboarded = false }
            #endif
            try? await Task.sleep(for: .seconds(2.2))
            splashDone = true
        }
        .task {
            try? await Task.sleep(for: .seconds(6))
            store.resolveIfStuck()
        }
    }
}
