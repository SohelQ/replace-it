import StoreKit
import SwiftUI

let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
let privacyURL = URL(string: "https://sohelq.github.io/replace-it/privacy.html")!

/// Full-screen paywall shown whenever there is no active subscription.
struct PaywallView: View {
    @Environment(SubscriptionStore.self) private var store
    @State private var selected = SubscriptionStore.yearlyID
    @State private var float = false

    private let benefits: [(String, String)] = [
        ("infinity", "Track unlimited household items"),
        ("bell.badge.fill", "Reminders before anything expires"),
        ("car.side.fill", "Car-seat expiry & fit check"),
        ("square.grid.2x2.fill", "Home & Lock Screen widgets"),
        ("lock.shield.fill", "Private — everything stays on your device")
    ]

    var body: some View {
        ZStack {
            PaywallBackdrop()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        hero
                            .padding(.top, 8)

                        Text("Replace It Premium")
                            .font(.system(size: 29, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
                            .padding(.top, 6)

                        Text("Never miss a replacement again.")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.72))
                            .padding(.top, 4)

                        VStack(alignment: .leading, spacing: 9) {
                            ForEach(benefits, id: \.1) { symbol, text in
                                HStack(spacing: 13) {
                                    ItemGlyph(symbol: symbol, tint: Brand.violet, size: 32)
                                    Text(text)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .padding(.top, 16)

                        VStack(spacing: 12) {
                            PlanCard(
                                title: "Yearly",
                                price: "\(yearlyPrice) / year",
                                detail: "Just \(perMonth) / month",
                                badge: "BEST VALUE · SAVE \(savePercent)%",
                                isSelected: selected == SubscriptionStore.yearlyID
                            ) { selected = SubscriptionStore.yearlyID }

                            PlanCard(
                                title: "Monthly",
                                price: "\(monthlyPrice) / month",
                                detail: "Flexible — cancel anytime",
                                badge: nil,
                                isSelected: selected == SubscriptionStore.monthlyID
                            ) { selected = SubscriptionStore.monthlyID }
                        }
                        .padding(.top, 20)

                        if let message = store.message {
                            Text(message)
                                .font(.footnote)
                                .foregroundStyle(Color(hex: 0xFFB4C0))
                                .multilineTextAlignment(.center)
                                .padding(.top, 14)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)
                }
                .scrollIndicators(.hidden)

                VStack(spacing: 10) {
                    Button {
                        Task { await store.purchase(selected) }
                    } label: {
                        ZStack {
                            if store.isBusy {
                                ProgressView().tint(.white)
                            } else {
                                Text("Continue")
                            }
                        }
                        .frame(height: 22)
                    }
                    .buttonStyle(PrimaryButtonStyle(tint: [Color(hex: 0x6E63FF), Color(hex: 0xA066FF)]))
                    .disabled(store.isBusy)

                    HStack(spacing: 18) {
                        Button("Restore") { Task { await store.restore() } }
                        Link("Terms", destination: termsURL)
                        Link("Privacy", destination: privacyURL)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))

                    Text(legal)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 22)
                .padding(.top, 6)
                .padding(.bottom, 8)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            if store.products.isEmpty { await store.loadProducts() }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { float = true }
        }
    }

    // MARK: Pricing text

    private var yearlyPrice: String { store.yearly?.displayPrice ?? SubscriptionStore.fallbackYearlyPrice }
    private var monthlyPrice: String { store.monthly?.displayPrice ?? SubscriptionStore.fallbackMonthlyPrice }

    private var perMonth: String {
        guard let yearly = store.yearly else { return "$1.25" }
        return (yearly.price / 12).formatted(yearly.priceFormatStyle)
    }

    private var savePercent: Int {
        guard let yearly = store.yearly, let monthly = store.monthly, monthly.price > 0 else { return 37 }
        let full = monthly.price * 12
        let saved = (full - yearly.price) / full * 100
        return Int((saved as NSDecimalNumber).doubleValue.rounded())
    }

    private var legal: String {
        let price = selected == SubscriptionStore.yearlyID ? "\(yearlyPrice) per year" : "\(monthlyPrice) per month"
        return "\(price), charged to your Apple ID. Renews automatically unless cancelled at least 24 hours before the period ends. Manage in Settings › Apple ID › Subscriptions."
    }

    // MARK: Hero

    /// A little 3D stack of glossy tiles floating over a glow.
    private var hero: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(
                    colors: [Brand.cyan.opacity(0.45), Brand.violet.opacity(0.25), .clear],
                    center: .center, startRadius: 0, endRadius: 130
                ))
                .frame(width: 260, height: 260)

            ItemGlyph(symbol: "wind", tint: Brand.cyan, size: 62)
                .rotation3DEffect(.degrees(float ? 16 : 6), axis: (x: 1, y: 1, z: 0))
                .offset(x: -78, y: float ? 24 : 32)

            ItemGlyph(symbol: "car.side.fill", tint: Color(hex: 0xFF9F1C), size: 62)
                .rotation3DEffect(.degrees(float ? -14 : -6), axis: (x: 1, y: -1, z: 0))
                .offset(x: 80, y: float ? 18 : 28)

            ItemGlyph(symbol: "battery.100", tint: Color(hex: 0x19C48A), size: 52)
                .rotation3DEffect(.degrees(float ? 12 : 4), axis: (x: -1, y: 1, z: 0))
                .offset(x: 6, y: float ? -66 : -58)

            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(Brand.gradient)
                    .overlay {
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .fill(LinearGradient(colors: [.white.opacity(0.4), .clear], startPoint: .top, endPoint: .center))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .strokeBorder(LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
                    }
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
            }
            .frame(width: 112, height: 112)
            .shadow(color: Brand.indigo.opacity(0.7), radius: 26, y: 16)
            .rotation3DEffect(.degrees(float ? 8 : -8), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(y: float ? -4 : 4)
        }
        .scaleEffect(0.78)
        .frame(height: 178)
    }
}

// MARK: - Plan card

private struct PlanCard: View {
    var title: String
    var price: String
    var detail: String
    var badge: String?
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? Color.clear : Color.white.opacity(0.35), lineWidth: 2)
                        .frame(width: 26, height: 26)
                    if isSelected {
                        Circle().fill(LinearGradient(colors: [Brand.cyan, Brand.violet], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 26, height: 26)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
                Spacer(minLength: 8)
                Text(price)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background {
                let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
                shape
                    .fill(LinearGradient(
                        colors: isSelected
                            ? [Color.white.opacity(0.20), Color.white.opacity(0.08)]
                            : [Color.white.opacity(0.09), Color.white.opacity(0.04)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .overlay {
                        shape.strokeBorder(
                            isSelected
                                ? AnyShapeStyle(LinearGradient(colors: [Brand.cyan, Brand.violet], startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(Color.white.opacity(0.14)),
                            lineWidth: isSelected ? 2 : 1
                        )
                    }
                    .shadow(color: isSelected ? Brand.violet.opacity(0.5) : .clear, radius: 16, y: 6)
            }
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            LinearGradient(colors: [Color(hex: 0xFF9F1C), Color(hex: 0xFF5D8F)], startPoint: .leading, endPoint: .trailing),
                            in: Capsule()
                        )
                        .shadow(color: Color(hex: 0xFF5D8F).opacity(0.5), radius: 6, y: 3)
                        .offset(x: -14, y: -11)
                }
            }
            .scaleEffect(isSelected ? 1 : 0.985)
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Backdrop

struct PaywallBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x1E1763), Color(hex: 0x100D3C), Color(hex: 0x06071C)],
                startPoint: .top, endPoint: .bottom
            )
            Circle()
                .fill(RadialGradient(colors: [Brand.violet.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 220))
                .frame(width: 440, height: 440)
                .offset(x: 130, y: -250)
            Circle()
                .fill(RadialGradient(colors: [Brand.cyan.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 200))
                .frame(width: 400, height: 400)
                .offset(x: -170, y: 320)
            Canvas { context, size in
                var y: CGFloat = 24
                while y < size.height {
                    var x: CGFloat = 24
                    while x < size.width {
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(.white.opacity(0.05)))
                        x += 34
                    }
                    y += 34
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// Splash while the first entitlement check runs, so the paywall never flashes for subscribers.
struct LaunchSplash: View {
    var body: some View {
        ZStack {
            PaywallBackdrop()
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
        }
    }
}
