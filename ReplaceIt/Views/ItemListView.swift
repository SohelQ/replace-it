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
                if !items.isEmpty && searchText.isEmpty {
                    summaryCard
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 10, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                section("Overdue", .overdue, overdue)
                section("Due soon", .dueSoon, dueSoon)
                section("On track", .ok, onTrack)
                section("No schedule", .unscheduled, unscheduled)
            }
            .listStyle(.plain)
            .listSectionSpacing(6)
            .premiumList()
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

    private var summaryCard: some View {
        let attention = overdue.count + dueSoon.count
        return HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(attention == 0 ? "All clear" : "\(attention)")
                    .font(.system(size: attention == 0 ? 30 : 46, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
                Text(attention == 0 ? "Nothing needs replacing" : attention == 1 ? "item needs attention" : "items need attention")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.8))
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 8) {
                summaryStat(overdue.count, "Overdue", ItemStatus.overdue.tint)
                summaryStat(dueSoon.count, "Due soon", ItemStatus.dueSoon.tint)
                summaryStat(onTrack.count, "On track", ItemStatus.ok.tint)
            }
        }
        .padding(20)
        .background {
            let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
            shape.fill(Brand.gradient)
                .overlay(alignment: .topLeading) {
                    Circle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 190, height: 190)
                        .offset(x: -70, y: -90)
                }
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Brand.cyan.opacity(0.30))
                        .frame(width: 150, height: 150)
                        .blur(radius: 24)
                        .offset(x: 40, y: 50)
                }
                .clipShape(shape)
                .overlay {
                    shape.fill(LinearGradient(colors: [.white.opacity(0.28), .clear], startPoint: .top, endPoint: .center))
                }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1.2
                    )
                }
                .shadow(color: Brand.indigo.opacity(0.5), radius: 22, y: 14)
        }
    }

    private func summaryStat(_ count: Int, _ title: String, _ tint: Color) -> some View {
        HStack(spacing: 7) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.85))
            Text("\(count)")
                .font(.caption.weight(.heavy))
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(minWidth: 24)
                .padding(.vertical, 3)
                .background(tint.gradient, in: Capsule())
                .shadow(color: tint.opacity(0.6), radius: 5, y: 2)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ status: ItemStatus, _ list: [TrackedItem]) -> some View {
        if !list.isEmpty {
            Section {
                ForEach(list) { item in
                    ZStack {
                        NavigationLink(value: item) { EmptyView() }.opacity(0)
                        ItemRow(item: item)
                    }
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            replace(item)
                        } label: {
                            Label("Replace", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .tint(ItemStatus.ok.tint)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            delete(item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            } header: {
                HStack(spacing: 8) {
                    Circle().fill(status.tint.gradient).frame(width: 9, height: 9)
                        .shadow(color: status.tint.opacity(0.7), radius: 4)
                    Text(title.uppercased())
                        .font(.caption.weight(.heavy))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)
                    Text("\(list.count)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
                .textCase(nil)
                .padding(.leading, 4)
            }
            .listSectionSeparator(.hidden)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Brand.violet.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 90))
                    .frame(width: 180, height: 180)
                ItemGlyph(symbol: "arrow.triangle.2.circlepath", tint: Brand.indigo, size: 92)
                LifecycleRing(fraction: 0.72, tint: Brand.cyan, lineWidth: 5)
                    .frame(width: 128, height: 128)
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
            }
            .buttonStyle(PrimaryButtonStyle())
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
        let id = item.id
        context.delete(item)
        try? context.save()
        WidgetBridge.refresh(from: allItems.filter { $0.id != id })
    }
}
