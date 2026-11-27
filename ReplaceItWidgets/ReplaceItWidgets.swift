import SwiftUI
import WidgetKit

struct DueEntry: TimelineEntry {
    var date: Date
    var snapshot: WidgetSnapshot
}

struct DueProvider: TimelineProvider {
    func placeholder(in context: Context) -> DueEntry {
        DueEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (DueEntry) -> Void) {
        completion(DueEntry(date: .now, snapshot: WidgetSnapshotStore.load() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DueEntry>) -> Void) {
        let entry = DueEntry(date: .now, snapshot: WidgetSnapshotStore.load() ?? .empty)
        // The app reloads timelines on every change; this is only a safety net.
        let next = Calendar.current.date(byAdding: .hour, value: 6, to: .now) ?? .now.addingTimeInterval(21_600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct DueWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: DueEntry

    private var tint: Color {
        guard let first = entry.snapshot.items.first else { return .accentColor }
        if first.days < 0 { return .red }
        if first.days <= 30 { return .orange }
        return .green
    }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .systemMedium: medium
        default: small
        }
    }

    private var next: WidgetItem? { entry.snapshot.items.first }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: next?.symbol ?? "arrow.triangle.2.circlepath")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
                Spacer()
                if entry.snapshot.overdue > 0 {
                    Text("\(entry.snapshot.overdue)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.red, in: Capsule())
                }
            }
            Spacer(minLength: 0)
            if let next {
                Text(next.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Text(dueLabel(next.days))
                    .font(.caption)
                    .foregroundStyle(tint)
            } else {
                Text("Nothing tracked")
                    .font(.subheadline.weight(.semibold))
                Text("Open Replace It")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Due next")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(entry.snapshot.total) tracked")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if entry.snapshot.items.isEmpty {
                Text("Nothing tracked yet")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxHeight: .infinity, alignment: .center)
            } else {
                ForEach(entry.snapshot.items.prefix(3)) { item in
                    HStack(spacing: 8) {
                        Image(systemName: item.symbol)
                            .font(.caption)
                            .foregroundStyle(item.days < 0 ? .red : (item.days <= 30 ? .orange : .green))
                            .frame(width: 18)
                        Text(item.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(dueLabel(item.days))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var circular: some View {
        Gauge(value: 1) {
            Image(systemName: "arrow.triangle.2.circlepath")
        } currentValueLabel: {
            Text(next.map { "\(abs($0.days))" } ?? "–")
                .font(.caption2)
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Replace It")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            if let next {
                Text(next.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(dueLabel(next.days))
                    .font(.caption)
            } else {
                Text("Nothing tracked")
                    .font(.headline)
            }
        }
    }

    private func dueLabel(_ days: Int) -> String {
        if days == 0 { return "Due today" }
        if days > 0 { return "in \(days) day\(days == 1 ? "" : "s")" }
        return "\(-days) day\(days == -1 ? "" : "s") late"
    }
}

struct ReplaceItWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ReplaceItDueWidget", provider: DueProvider()) { entry in
            DueWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("What's due")
        .description("The next things in your home that need replacing.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct ReplaceItWidgetBundle: WidgetBundle {
    var body: some Widget {
        ReplaceItWidget()
    }
}
