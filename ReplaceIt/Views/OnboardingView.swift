import SwiftUI

/// Three-page welcome shown once, before the paywall.
struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0
    @State private var float = false

    private struct Page {
        var title: String
        var text: String
        var glyphs: [(String, Color)]
    }

    private let pages: [Page] = [
        Page(title: "Track what quietly wears out",
             text: "Filters, alarm batteries, razor blades, toothbrushes, car seats — all in one beautiful list.",
             glyphs: [("wind", ItemCategory.filters.tint), ("battery.100", ItemCategory.safety.tint), ("sparkles", ItemCategory.personal.tint)]),
        Page(title: "Reminders that find you",
             text: "Get nudged before anything is past its life — and swipe once to log the swap.",
             glyphs: [("bell.badge.fill", Brand.violet), ("checkmark.circle.fill", ItemStatus.ok.tint), ("clock.fill", ItemStatus.dueSoon.tint)]),
        Page(title: "Built for real life",
             text: "Car-seat expiry dates, home & lock screen widgets, Siri and Spotlight. All private, all on your device.",
             glyphs: [("car.side.fill", ItemCategory.car.tint), ("square.grid.2x2.fill", Brand.indigo), ("lock.shield.fill", ItemCategory.outdoor.tint)])
    ]

    var body: some View {
        ZStack {
            PaywallBackdrop()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { onFinish() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .opacity(page < pages.count - 1 ? 1 : 0)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        pageView(pages[index]).tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == page ? Color.white : Color.white.opacity(0.28))
                            .frame(width: index == page ? 26 : 8, height: 8)
                            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: page)
                    }
                }
                .padding(.bottom, 22)

                Button {
                    if page < pages.count - 1 {
                        withAnimation(.easeInOut) { page += 1 }
                    } else {
                        onFinish()
                    }
                } label: {
                    Text(page < pages.count - 1 ? "Continue" : "Get started")
                }
                .buttonStyle(PrimaryButtonStyle(tint: [Color(hex: 0x6E63FF), Color(hex: 0xA066FF)]))
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { float = true }
        }
    }

    private func pageView(_ page: Page) -> some View {
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Brand.violet.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 160))
                    .frame(width: 320, height: 320)
                ItemGlyph(symbol: page.glyphs[0].0, tint: page.glyphs[0].1, size: 92)
                    .rotation3DEffect(.degrees(float ? 14 : 6), axis: (x: 1, y: 1, z: 0))
                    .offset(x: -82, y: float ? 40 : 50)
                ItemGlyph(symbol: page.glyphs[2].0, tint: page.glyphs[2].1, size: 92)
                    .rotation3DEffect(.degrees(float ? -14 : -6), axis: (x: 1, y: -1, z: 0))
                    .offset(x: 82, y: float ? 28 : 38)
                ItemGlyph(symbol: page.glyphs[1].0, tint: page.glyphs[1].1, size: 124)
                    .rotation3DEffect(.degrees(float ? 8 : -8), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
                    .offset(y: float ? -34 : -26)
            }
            .frame(height: 300)

            Text(page.title)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
            Text(page.text)
                .font(.body)
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 28)
    }
}
