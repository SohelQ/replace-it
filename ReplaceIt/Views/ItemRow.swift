import SwiftUI

struct ItemRow: View {
    let item: TrackedItem

    var body: some View {
        HStack(spacing: 12) {
            ItemGlyph(symbol: item.symbolName, tint: item.status.tint)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.body.weight(.medium))
                    .lineLimit(2)

                HStack(spacing: 6) {
                    if let days = item.daysUntilDue {
                        Text(Fmt.due(days))
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(item.status.tint.opacity(0.15), in: Capsule())
                            .foregroundStyle(item.status.tint)
                            .fixedSize()
                    }

                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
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
