import SwiftUI

enum AppTab: Hashable { case items, insights, settings }

/// The subscribed app: three tabs.
struct MainView: View {
    @State private var tab: AppTab = .items

    var body: some View {
        TabView(selection: $tab) {
            Tab("Items", systemImage: "square.stack.3d.up.fill", value: AppTab.items) {
                ItemListView()
            }
            Tab("Insights", systemImage: "chart.bar.xaxis", value: AppTab.insights) {
                InsightsView()
            }
            Tab("Settings", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsView()
            }
        }
        #if DEBUG
        .onAppear {
            let target: AppTab? = DemoSeed.hasFlag("-demo-insights") ? .insights
                : DemoSeed.hasFlag("-demo-settings") ? .settings : nil
            if let target {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { tab = target }
            }
        }
        #endif
    }
}
