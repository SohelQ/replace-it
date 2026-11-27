import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [TrackedItem]

    @State private var showingDeleteAll = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Replace It")
                            .font(.headline)
                        Text("Everything in your home that quietly expires — filters, alarms, blades, car seats — with a reminder before it's past its safe life.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Notifications") {
                    Button("Open Notification Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section("Data") {
                    LabeledContent("Items tracked", value: "\(items.count)")
                    Button("Delete all items", role: .destructive) {
                        showingDeleteAll = true
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0 (1)")
                    Text("Intervals are sensible defaults, not manufacturer instructions. Always check the label or manual for the item you track.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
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
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes every tracked item and its replacement history.")
            }
        }
    }
}
