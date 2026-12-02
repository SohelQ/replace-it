import SwiftUI
import SwiftData
import StoreKit
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SubscriptionStore.self) private var store
    @Query private var items: [TrackedItem]

    @AppStorage(NotificationScheduler.leadDaysKey) private var leadDays = 14
    @AppStorage(NotificationScheduler.hourKey) private var hour = 9
    @State private var showingDeleteAll = false

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func hourLabel(_ h: Int) -> String {
        let date = Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: .now) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func row(_ symbol: String, _ tint: Color, _ title: String) -> some View {
        HStack(spacing: 12) {
            ItemGlyph(symbol: symbol, tint: tint, size: 30)
            Text(title)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image("Logo")
                            .resizable().scaledToFit()
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Brand.indigo.opacity(0.5), radius: 10, y: 6)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Replace It Premium").font(.headline)
                            HStack(spacing: 5) {
                                Image(systemName: "checkmark.seal.fill")
                                Text("Active")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ItemStatus.ok.tint)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(RowFill())

                Section("Subscription") {
                    Button {
                        Task {
                            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                                try? await AppStore.showManageSubscriptions(in: scene)
                            }
                        }
                    } label: { row("creditcard.fill", Brand.indigo, "Manage subscription") }
                    Button {
                        Task { await store.restore() }
                    } label: { row("arrow.clockwise", Brand.cyan, "Restore purchases") }
                }
                .listRowBackground(RowFill())

                Section {
                    Picker(selection: $leadDays) {
                        Text("3 days").tag(3)
                        Text("1 week").tag(7)
                        Text("2 weeks").tag(14)
                        Text("1 month").tag(30)
                    } label: { row("bell.badge.fill", ItemStatus.dueSoon.tint, "Remind me ahead") }
                    Picker(selection: $hour) {
                        ForEach([7, 8, 9, 10, 12, 18, 20], id: \.self) { Text(hourLabel($0)).tag($0) }
                    } label: { row("clock.fill", Brand.violet, "Reminder time") }
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: { row("gearshape.fill", .gray, "Notification permissions") }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("You always get a second reminder on the day an item is due.")
                }
                .listRowBackground(RowFill())

                Section("Data") {
                    LabeledContent { Text("\(items.count)") } label: { row("shippingbox.fill", Brand.indigo, "Items tracked") }
                    Button(role: .destructive) {
                        showingDeleteAll = true
                    } label: { row("trash.fill", ItemStatus.overdue.tint, "Delete all items") }
                }
                .listRowBackground(RowFill())

                Section("About") {
                    LabeledContent { Text(versionText) } label: { row("info.circle.fill", Brand.cyan, "Version") }
                    Link(destination: privacyURL) { row("hand.raised.fill", ItemStatus.ok.tint, "Privacy Policy") }
                    Link(destination: termsURL) { row("doc.text.fill", Brand.violet, "Terms of Use") }
                    Text("Intervals are sensible defaults, not manufacturer instructions. Always check the label or manual for the item you track.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(RowFill())
            }
            .premiumList()
            .navigationTitle("Settings")
            .onChange(of: leadDays) { _, _ in reschedule() }
            .onChange(of: hour) { _, _ in reschedule() }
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

    private func reschedule() {
        Task { await NotificationScheduler.shared.rescheduleAll(items) }
    }
}
