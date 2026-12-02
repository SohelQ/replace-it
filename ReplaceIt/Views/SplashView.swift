import SwiftUI

/// Animated launch splash: the app mark lands with a light sweep, rings pulse outward.
struct SplashView: View {
    @State private var landed = false
    @State private var sweep = false
    @State private var pulse = false
    @State private var textIn = false

    var body: some View {
        ZStack {
            PaywallBackdrop()

            // expanding rings
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .strokeBorder(
                        LinearGradient(colors: [Brand.cyan.opacity(0.55), Brand.violet.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1.5
                    )
                    .frame(width: 150, height: 150)
                    .scaleEffect(pulse ? 2.6 : 0.9)
                    .opacity(pulse ? 0 : 0.7)
                    .animation(
                        .easeOut(duration: 2.4).repeatForever(autoreverses: false).delay(Double(i) * 0.8),
                        value: pulse
                    )
            }

            VStack(spacing: 26) {
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Brand.violet.opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: 150))
                        .frame(width: 300, height: 300)
                        .scaleEffect(landed ? 1 : 0.4)
                        .opacity(landed ? 1 : 0)

                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 148, height: 148)
                        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 34, style: .continuous)
                                .strokeBorder(LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
                        }
                        .overlay {
                            // light sweep
                            RoundedRectangle(cornerRadius: 34, style: .continuous)
                                .fill(LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing))
                                .frame(width: 60)
                                .rotationEffect(.degrees(20))
                                .offset(x: sweep ? 170 : -170)
                                .blendMode(.plusLighter)
                                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                        }
                        .shadow(color: Brand.indigo.opacity(0.45), radius: 30, y: 18)
                        .scaleEffect(landed ? 1 : 0.55)
                        .rotation3DEffect(.degrees(landed ? 0 : -35), axis: (x: 1, y: 0.4, z: 0), perspective: 0.6)
                        .opacity(landed ? 1 : 0)
                }

                VStack(spacing: 6) {
                    Text("Replace It")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
                    Text("Know before it wears out")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.65))
                }
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : 14)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.68)) { landed = true }
            withAnimation(.easeInOut(duration: 1.1).delay(0.5)) { sweep = true }
            withAnimation(.easeOut(duration: 0.7).delay(0.45)) { textIn = true }
            pulse = true
        }
    }
}
