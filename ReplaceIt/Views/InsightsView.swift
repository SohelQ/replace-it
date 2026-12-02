import Charts
import SwiftData
import SwiftUI

struct InsightsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [TrackedItem]

    private var active: [TrackedItem] { items.filter { !$0.isArchived } }
    private var overdue: [TrackedItem] { active.filter { $0.status == .overdue } }
    private var dueSoon: [TrackedItem] { active.filter { $0.status == .dueSoon } }

    private var replacementsLast90Days: Int {
        let cutoff = Calendar.current.date(byAdding: .day, value: -90, to: .now) ?? .now
        return active.reduce(0) { total, item in
            total + item.history.filter { $0 >= cutoff }.count
        }
    }

    /// Replacements per month for the last six months, straight from item history.
    private var monthly: [(month: Date, count: Int)] {
        let calendar = Calendar.current
        let now = calendar.startOfMonth(for: .now)
        return (0..<6).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: now),
                  let next = calendar.date(byAdding: .month, value: 1, to: month) else { return nil }
            let count = active.reduce(0) { total, item in
                total + item.history.filter { $0 >= month && $0 < next }.count
            }
            return (month, count)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        statTile("Tracked", value: "\(active.count)", symbol: "shippingbox.fill", tint: Brand.indigo)
                        statTile("Overdue", value: "\(overdue.count)", symbol: "exclamationmark.triangle.fill", tint: ItemStatus.overdue.tint)
                        statTile("Due soon", value: "\(dueSoon.count)", symbol: "clock.fill", tint: ItemStatus.dueSoon.tint)
                        statTile("Logged (90d)", value: "\(replacementsLast90Days)", symbol: "checkmark.circle.fill", tint: ItemStatus.ok.tint)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Replacements per month")
                            .font(.headline)
                        if monthly.allSatisfy({ $0.count == 0 }) {
                            Text("Nothing logged yet — replace an item and it will show up here.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, minHeight: 120)
                        } else {
                            Chart(monthly, id: \.month) { entry in
                                BarMark(
                                    x: .value("Month", entry.month, unit: .month),
                                    y: .value("Replacements", entry.count)
                                )
                                .foregroundStyle(LinearGradient(colors: [Brand.cyan, Brand.indigo], startPoint: .top, endPoint: .bottom))
                                .cornerRadius(6)
                            }
                            .chartXAxis {
                                AxisMarks(values: .stride(by: .month)) { value in
                                    AxisGridLine()
                                    AxisValueLabel(format: .dateTime.month(.narrow))
                                }
                            }
                            .frame(height: 160)
                        }
                    }
                    .padding(16)
                    .card(radius: 22)

                    if !overdue.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Needs attention")
                                .font(.headline)
                            ForEach(overdue) { item in
                                HStack {
                                    ItemGlyph(symbol: item.symbolName, tint: item.status.tint, size: 32)
                                    Text(item.name)
                                    Spacer()
                                    if let days = item.daysUntilDue {
                                        Text(Fmt.due(days))
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(item.status.tint)
                                    }
                                }
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(radius: 22)
                    }
                }
                .padding(16)
            }
            .background(AppBackground())
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func statTile(_ title: String, value: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ItemGlyph(symbol: symbol, tint: tint, size: 38)
            Text(value)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card(radius: 22)
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? date
    }
}
