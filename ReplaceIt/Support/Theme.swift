import SwiftUI
import UIKit

// MARK: - Palette

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// A colour that switches with the interface style.
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// Indigo → violet brand with a cyan spark. Same family as the app icon.
enum Brand {
    static let indigo = Color(hex: 0x4F5BE0)
    static let violet = Color(hex: 0x7E83E8)
    static let cyan = Color(hex: 0x4CC0DE)
    static let ink = Color(hex: 0x0C0E1E)
    static let night = Color(hex: 0x161A33)

    static let gradient = LinearGradient(
        colors: [Color(hex: 0x3D49C9), Color(hex: 0x5560DC), Color(hex: 0x6E78EA)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension ItemCategory {
    /// Each category owns a hue so icons read at a glance.
    var tint: Color {
        switch self {
        case .filters: Color(hex: 0x2FA7C9)
        case .personal: Color(hex: 0xD0629A)
        case .safety: Color(hex: 0xE0524F)
        case .kitchen: Color(hex: 0xEE9A2A)
        case .kids: Color(hex: 0x8E78E0)
        case .car: Color(hex: 0x3F7FE0)
        case .pets: Color(hex: 0xC0804C)
        case .tech: Color(hex: 0x5A62D6)
        case .outdoor: Color(hex: 0x34B27B)
        case .other: Color(hex: 0x8A91A8)
        }
    }
}

extension ItemStatus {
    var tint: Color {
        switch self {
        case .overdue: Color(hex: 0xE2495A)
        case .dueSoon: Color(hex: 0xF0962E)
        case .ok: Color(hex: 0x2FB67F)
        case .unscheduled: Color(hex: 0x8A91A8)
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

// MARK: - Backdrop

/// Soft lit stage behind every screen: lavender in light mode, deep night in dark.
struct AppBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Brand.ink, Brand.night]
                    : [Color(hex: 0xF3F4FC), Color(hex: 0xE6E9F8)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(RadialGradient(
                    colors: [Brand.violet.opacity(dark ? 0.22 : 0.16), .clear],
                    center: .center, startRadius: 0, endRadius: 230
                ))
                .frame(width: 460, height: 460)
                .offset(x: 150, y: -300)
            Circle()
                .fill(RadialGradient(
                    colors: [Brand.cyan.opacity(dark ? 0.10 : 0.10), .clear],
                    center: .center, startRadius: 0, endRadius: 200
                ))
                .frame(width: 400, height: 400)
                .offset(x: -170, y: 330)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Surfaces

/// Raised glass card: gradient fill, bright top edge, layered shadows.
struct CardSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        let dark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                shape
                    .fill(
                        LinearGradient(
                            colors: dark
                                ? [Color.white.opacity(0.11), Color.white.opacity(0.05)]
                                : [Color.white, Color(hex: 0xF6F7FB)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay {
                        shape.strokeBorder(
                            LinearGradient(
                                colors: dark
                                    ? [Color.white.opacity(0.30), Color.white.opacity(0.04)]
                                    : [Color.white, Brand.indigo.opacity(0.05)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                    }
                    .shadow(color: (dark ? Color.black : Brand.indigo).opacity(dark ? 0.40 : 0.07), radius: 16, y: 8)
                    .shadow(color: (dark ? Color.black : Brand.indigo).opacity(dark ? 0.22 : 0.05), radius: 2, y: 1)
            }
    }
}

extension View {
    func card(radius: CGFloat = 22) -> some View {
        modifier(CardSurface(radius: radius))
    }

    /// Lavender stage + clear scroll background for Lists and Forms.
    func premiumList() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(AppBackground())
    }
}

/// Fill used for grouped-list rows so Forms match the card look.
struct RowFill: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Rectangle().fill(
            scheme == .dark
                ? AnyShapeStyle(Color.white.opacity(0.07))
                : AnyShapeStyle(Color.white.opacity(0.92))
        )
    }
}

// MARK: - Buttons

/// Glossy gradient call-to-action with a coloured glow and a press-in.
struct PrimaryButtonStyle: ButtonStyle {
    var tint: [Color] = [Color(hex: 0x4350D2), Color(hex: 0x6670E4)]
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                shape.fill(LinearGradient(colors: tint, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay {
                        shape.fill(LinearGradient(
                            colors: [Color.white.opacity(0.2), Color.white.opacity(0)],
                            startPoint: .top, endPoint: .center
                        ))
                    }
                    .overlay {
                        shape.strokeBorder(
                            LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.05)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 1
                        )
                    }
            }
            .shadow(color: tint[0].opacity(configuration.isPressed ? 0.15 : 0.32), radius: configuration.isPressed ? 6 : 12, y: configuration.isPressed ? 2 : 7)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Ring

/// Ring that fills as the current lifecycle is used up, with a soft glow.
struct LifecycleRing: View {
    var fraction: Double
    var tint: Color
    var lineWidth: CGFloat = 8

    var body: some View {
        let progress = min(max(fraction, 0), 1)
        ZStack {
            Circle()
                .stroke(tint.opacity(0.16), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [tint.mix(with: .white, by: 0.35), tint],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * max(progress, 0.01))
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: tint.opacity(0.5), radius: lineWidth * 0.7)
        }
        .animation(.easeInOut(duration: 0.5), value: fraction)
    }
}

// MARK: - Glyph

/// Premium 3D icon tile: deep gradient body, glass highlight, bevelled rim,
/// glowing symbol and a coloured contact shadow.
struct ItemGlyph: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 44

    var body: some View {
        #if DEBUG
        // A missing SF Symbol renders as nothing, with no crash — catch it while developing.
        assert(UIImage(systemName: symbol) != nil, "Unknown SF Symbol: \(symbol)")
        #endif
        let radius = size * 0.31
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let light = tint.mix(with: .white, by: 0.3)
        let deep = tint.mix(with: Color(hex: 0x1B2250), by: 0.30).mix(with: .black, by: 0.06)
        return ZStack {
            shape.fill(
                LinearGradient(colors: [light, tint, deep], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            // soft inner glow along the bottom
            shape.fill(
                RadialGradient(colors: [light.opacity(0.4), .clear], center: .bottomTrailing, startRadius: 0, endRadius: size * 0.8)
            )
            // glass highlight cap
            shape
                .fill(LinearGradient(colors: [Color.white.opacity(0.42), Color.white.opacity(0.0)], startPoint: .top, endPoint: .center))
                .padding(size * 0.035)
                .mask(alignment: .top) { Rectangle().frame(height: size * 0.52) }
            // bevel rim
            shape.strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.6), Color.white.opacity(0.06), Color.white.opacity(0.22)],
                    startPoint: .top, endPoint: .bottom
                ),
                lineWidth: max(1, size * 0.02)
            )
            ZStack {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(tint.mix(with: .black, by: 0.5).opacity(0.55))
                    .blur(radius: size * 0.03)
                    .offset(y: size * 0.035)
                Image(systemName: symbol)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.white, Color.white.opacity(0.82)], startPoint: .top, endPoint: .bottom)
                    )
            }
            .symbolRenderingMode(.hierarchical)
        }
        .frame(width: size, height: size)
        .shadow(color: deep.opacity(0.32), radius: size * 0.2, y: size * 0.14)
        .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
    }
}

/// Calm, flat icon tile for dense grids: tinted wash with a coloured symbol.
struct SoftGlyph: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 44

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(tint.mix(with: .black, by: 0.12))
            .frame(width: size, height: size)
            .background(shape.fill(tint.opacity(0.15)))
            .overlay(shape.strokeBorder(tint.opacity(0.22), lineWidth: 1))
    }
}

/// Small status pill used in rows and headers.
struct StatusPill: View {
    var text: String
    var tint: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .monospacedDigit()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.16), in: Capsule())
            .foregroundStyle(tint)
            .fixedSize()
    }
}
