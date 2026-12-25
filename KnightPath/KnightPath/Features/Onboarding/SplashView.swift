import SwiftUI

struct SplashView: View {
    let onDone: () -> Void
    @State private var isIn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            KPBackdrop()
            CornerChecks()
            VStack(spacing: 0) {
                AssetPlaceholder("logo-shield", systemIcon: "shield.fill", width: 230)
                    .scaleEffect(isIn ? 1 : 0.6)
                    .overlay {
                        SparkleField(spots: [(-0.08, -0.2, 28), (1.06, 0.1, 17), (1.2, 0.5, 10), (-0.18, 0.86, 14), (1.15, 1.04, 9)])
                    }
                Text("KnightPath")
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .foregroundStyle(KPColor.Text.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 30)
                Text("Every move writes your story.").kpText(.body, KPColor.Text.secondary).padding(.top, 2)
            }
            .padding(.horizontal, KPSpacing.lg)
            .opacity(isIn ? 1 : 0)
            .offset(y: -20)
        }
        .task {
            withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.65)) { isIn = true }
            try? await Task.sleep(for: .seconds(1.5))
            onDone()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Faint tilted checkerboards in two corners.
struct CornerChecks: View {
    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.width * 0.9
            checks(side).position(x: proxy.size.width * 0.95, y: side * 0.12)
            checks(side).position(x: proxy.size.width * 0.08, y: proxy.size.height - side * 0.12)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func checks(_ side: CGFloat) -> some View {
        Canvas { canvas, size in
            let cell = size.width / 6
            for row in 0..<6 {
                for column in 0..<6 where (row + column).isMultiple(of: 2) {
                    canvas.fill(Path(CGRect(x: CGFloat(column) * cell, y: CGFloat(row) * cell, width: cell, height: cell)),
                                with: .color(KPColor.Background.lavender.opacity(0.75)))
                }
            }
        }
        .frame(width: side, height: side)
        .mask { RadialGradient(colors: [.black, .clear], center: .center, startRadius: side * 0.15, endRadius: side * 0.55) }
        .rotationEffect(.degrees(20))
    }
}
