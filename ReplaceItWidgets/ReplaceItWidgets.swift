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
        guard let first = entry.snapshot.items.first else { return Color(hex: 0x7C6CFF) }
        return statusColor(first.days)
    }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .systemMedium: medium
        default: small
        }
    }

    private func statusColor(_ days: Int) -> Color {
        if days < 0 { return Color(hex: 0xFF4D6D) }
        if days <= 30 { return Color(hex: 0xFF9F1C) }
        return Color(hex: 0x19C48A)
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
                        .background(statusColor(-1), in: Capsule())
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
                            .foregroundStyle(statusColor(item.days))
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
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [Color(hex: 0x1E1763), Color(hex: 0x0C0A33)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                }
                .environment(\.colorScheme, .dark)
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

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
