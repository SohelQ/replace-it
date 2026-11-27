import CoreSpotlight
import SwiftData
import SwiftUI

struct ItemListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\TrackedItem.createdAt, order: .reverse)])
    private var allItems: [TrackedItem]

    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var showingInsights = false
    @State private var searchText = ""
    @State private var path = NavigationPath()

    private var items: [TrackedItem] { allItems.filter { !$0.isArchived } }

    private var matches: [TrackedItem] {
        guard !searchText.isEmpty else { return items }
        return items.filter {
            $0.name.localizedStandardContains(searchText) ||
            $0.brand.localizedStandardContains(searchText)
        }
    }

    private func sorted(_ list: [TrackedItem]) -> [TrackedItem] {
        list.sorted { ($0.daysUntilDue ?? .max) < ($1.daysUntilDue ?? .max) }
    }

    private var overdue: [TrackedItem] { sorted(matches.filter { $0.status == .overdue }) }
    private var dueSoon: [TrackedItem] { sorted(matches.filter { $0.status == .dueSoon }) }
    private var onTrack: [TrackedItem] { sorted(matches.filter { $0.status == .ok }) }
    private var unscheduled: [TrackedItem] { sorted(matches.filter { $0.status == .unscheduled }) }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                section("Overdue", overdue)
                section("Due soon", dueSoon)
                section("On track", onTrack)
                section("No schedule", unscheduled)
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Replace It")
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Search items"
            )
            .overlay {
                if items.isEmpty {
                    emptyState
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .navigationDestination(for: TrackedItem.self) { item in
                ItemDetailView(item: item)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSettings = true } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingInsights = true } label: {
                        Label("Insights", systemImage: "chart.bar.xaxis")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Label("Add item", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) { AddItemView() }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .sheet(isPresented: $showingInsights) { InsightsView() }
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                guard let raw = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                      let id = UUID(uuidString: raw),
                      let item = allItems.first(where: { $0.id == id }) else { return }
                path.append(item)
            }
            #if DEBUG
            .onAppear {
                guard DemoSeed.isRequested else { return }
                if let item = DemoSeed.seedIfNeeded(in: context) {
                    path.append(item)
                }
                if DemoSeed.hasFlag("-demo-add") {
                    showingAdd = true
                }
                if DemoSeed.hasFlag("-demo-insights") {
                    showingInsights = true
                }
            }
            #endif
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ list: [TrackedItem]) -> some View {
        if !list.isEmpty {
            Section(title) {
                ForEach(list) { item in
                    NavigationLink(value: item) {
                        ItemRow(item: item)
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            replace(item)
                        } label: {
                            Label("Replace", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .tint(.green)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            delete(item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.22), Color.accentColor.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 104, height: 104)
                LifecycleRing(fraction: 0.72, tint: .accentColor, lineWidth: 5)
                    .frame(width: 76, height: 76)
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.tint)
            }

            VStack(spacing: 6) {
                Text("Nothing tracked yet")
                    .font(.title3.weight(.semibold))
                Text("Add the things in your home that quietly wear out — filters, alarms, blades, car seats.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Button {
                showingAdd = true
            } label: {
                Label("Add your first item", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .controlSize(.large)
            .shadow(color: Color.accentColor.opacity(0.28), radius: 14, y: 8)
            .padding(.horizontal, 44)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 40)
    }

    private func replace(_ item: TrackedItem) {
        item.markReplaced()
        try? context.save()
        WidgetBridge.refresh(from: allItems)
        Task { await NotificationScheduler.shared.reschedule(for: item) }
    }

    private func delete(_ item: TrackedItem) {
        NotificationScheduler.shared.cancel(for: item)
        context.delete(item)
        try? context.save()
        WidgetBridge.refresh(from: allItems)
    }
}
