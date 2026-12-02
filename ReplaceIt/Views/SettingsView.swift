import SwiftUI
import SwiftData
import StoreKit
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionStore.self) private var store
    @Query private var items: [TrackedItem]

    @State private var showingDeleteAll = false

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        ItemGlyph(symbol: "arrow.triangle.2.circlepath", tint: Brand.indigo, size: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Replace It")
                                .font(.headline)
                            Text("Everything in your home that quietly expires — with a reminder before it's past its safe life.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(RowFill())

                Section("Premium") {
                    HStack {
                        Label("Replace It Premium", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(ItemStatus.ok.tint)
                        Spacer()
                        Text("Active")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Button("Manage subscription") {
                        Task {
                            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                                try? await AppStore.showManageSubscriptions(in: scene)
                            }
                        }
                    }
                    Button("Restore purchases") {
                        Task { await store.restore() }
                    }
                }
                .listRowBackground(RowFill())

                Section("Notifications") {
                    Button("Open Notification Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                .listRowBackground(RowFill())

                Section("Data") {
                    LabeledContent("Items tracked", value: "\(items.count)")
                    Button("Delete all items", role: .destructive) {
                        showingDeleteAll = true
                    }
                }
                .listRowBackground(RowFill())

                Section("About") {
                    LabeledContent("Version", value: versionText)
                    Link("Privacy Policy", destination: privacyURL)
                    Link("Terms of Use", destination: termsURL)
                    Text("Intervals are sensible defaults, not manufacturer instructions. Always check the label or manual for the item you track.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(RowFill())
            }
            .premiumList()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Delete all items?", isPresented: $showingDeleteAll) {
                Button("Delete All", role: .destructive) {
                    for item in items {
                        NotificationScheduler.shared.cancel(for: item)
                        context.delete(item)
                    }
                    try? context.save()
                    WidgetBridge.refresh(from: [])
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes every tracked item and its replacement history.")
            }
        }
    }
}
