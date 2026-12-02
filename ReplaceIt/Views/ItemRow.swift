import SwiftUI

struct ItemRow: View {
    let item: TrackedItem

    var body: some View {
        HStack(spacing: 14) {
            ItemGlyph(symbol: item.symbolName, tint: item.category.tint, size: 50)

            VStack(alignment: .leading, spacing: 5) {
                Text(item.name)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)

                HStack(spacing: 6) {
                    if let days = item.daysUntilDue {
                        StatusPill(text: Fmt.due(days), tint: item.status.tint)
                    }
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if item.daysUntilDue != nil {
                ZStack {
                    LifecycleRing(fraction: item.elapsedFraction, tint: item.status.tint, lineWidth: 4)
                    Text("\(Int((item.elapsedFraction * 100).rounded()))")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .card(radius: 22)
    }

    private var detail: String {
        if item.isExpiryTracked, let expiry = item.expiryDate {
            return "Expires \(Fmt.shortDate(expiry))"
        }
        if item.intervalDays > 0 {
            return "\(Fmt.intervalShort(item.intervalDays)) · \(Fmt.agoShort(item.lastReplacedAt))"
        }
        return "No schedule set"
    }
}
