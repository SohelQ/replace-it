import SwiftUI
import SwiftData

struct ItemListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\TrackedItem.createdAt, order: .reverse)])
    private var allItems: [TrackedItem]

    @State private var showingAdd = false
    @State private var showingSettings = false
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
                    Button { showingAdd = true } label: {
                        Label("Add item", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) { AddItemView() }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            #if DEBUG
            .onAppear {
                guard DemoSeed.isRequested else { return }
                if let item = DemoSeed.seedIfNeeded(in: context) {
                    path.append(item)
                }
                if DemoSeed.hasFlag("-demo-add") {
                    showingAdd = true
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
        ContentUnavailableView {
            Label("Nothing tracked yet", systemImage: "arrow.triangle.2.circlepath")
        } description: {
            Text("Add the things in your home that quietly wear out — filters, alarms, blades, car seats.")
        } actions: {
            Button("Add your first item") { showingAdd = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private func replace(_ item: TrackedItem) {
        item.markReplaced()
        try? context.save()
        Task { await NotificationScheduler.shared.reschedule(for: item) }
    }

    private func delete(_ item: TrackedItem) {
        NotificationScheduler.shared.cancel(for: item)
        context.delete(item)
        try? context.save()
    }
}
