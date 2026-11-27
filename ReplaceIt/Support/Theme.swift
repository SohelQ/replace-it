import SwiftUI
import UIKit

extension ItemStatus {
    var tint: Color {
        switch self {
        case .overdue: .red
        case .dueSoon: .orange
        case .ok: .green
        case .unscheduled: .secondary
        }
    }

    var title: String {
        switch self {
        case .overdue: "Overdue"
        case .dueSoon: "Due soon"
        case .ok: "On track"
        case .unscheduled: "No schedule"
        }
    }
}

/// Thin ring that fills as the current lifecycle is used up.
struct LifecycleRing: View {
    var fraction: Double
    var tint: Color
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.16), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(fraction, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(.easeInOut(duration: 0.4), value: fraction)
    }
}

/// Rounded-square icon tile used in list rows.
struct ItemGlyph: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 40

    var body: some View {
        #if DEBUG
        // A missing SF Symbol renders as nothing, with no crash — catch it while developing.
        assert(UIImage(systemName: symbol) != nil, "Unknown SF Symbol: \(symbol)")
        #endif
        return Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}
