import SwiftUI

/// A gem-cut gold star, or the pale socket where one goes.
struct StarView: View {
    let filled: Bool
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            if filled {
                StarShape().fill(KPColor.Accent.goldDark).offset(y: size * 0.05)
                StarShape().fill(KPColor.Accent.gold)
                StarFacets(lit: true).fill(Color(hex: 0xFFE27A)).scaleEffect(0.82)
                StarFacets(lit: false).fill(Color(hex: 0xFFC62E)).scaleEffect(0.82)
            } else {
                StarShape().fill(Color(hex: 0xD9D5E5)).offset(y: size * 0.04)
                StarShape().fill(Color(hex: 0xF1EFF7))
                StarShape().stroke(Color(hex: 0xD9D5E5), lineWidth: max(1, size * 0.03))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Three small stars under a stop or on a card.
struct StarRow: View {
    let stars: Int
    var size: CGFloat = 16
    var spacing: CGFloat = 1
    /// Drops the middle star a little, as on the path.
    var isArched = false

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<3, id: \.self) { index in
                StarView(filled: index < stars, size: size)
                    .offset(y: isArched && index == 1 ? size * 0.18 : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) of 3 stars")
    }
}

struct CoinView: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            Circle().fill(KPColor.Accent.goldDark).offset(y: size * 0.05)
            Circle().fill(KPColor.goldFill)
            Circle().strokeBorder(Color(hex: 0xE08C12), lineWidth: size * 0.05).padding(size * 0.12)
            Image(systemName: "crown.fill")
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(Color(hex: 0xFFF1B8))
                .shadow(color: Color(hex: 0xB86A00), radius: 0, y: size * 0.03)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct XPBadge: View {
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            HexagonShape().fill(KPColor.Brand.dark).offset(y: size * 0.05)
            HexagonShape().fill(KPColor.primaryFill)
            HexagonShape().inset(by: size * 0.08).stroke(KPColor.Brand.mist, lineWidth: size * 0.035)
            Text("XP")
                .font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: KPColor.Brand.deep, radius: 0, y: size * 0.03)
        }
        .frame(width: size * 0.9, height: size)
        .accessibilityHidden(true)
    }
}

/// The streak flame. It flickers unless motion is reduced or the streak is out.
struct FlameView: View {
    var size: CGFloat = 24
    var isLit = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || !isLit)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let sway = reduceMotion ? 0 : sin(t * 5.1) * 0.03 + sin(t * 8.3) * 0.02
            ZStack(alignment: .bottom) {
                FlameShape()
                    .fill(LinearGradient(colors: outer, startPoint: .bottom, endPoint: .top))
                    .scaleEffect(x: 1 - sway, y: 1 + sway, anchor: .bottom)
                FlameShape()
                    .fill(LinearGradient(colors: inner, startPoint: .bottom, endPoint: .top))
                    .frame(width: size * 0.42, height: size * 0.5)
                    .scaleEffect(x: 1 + sway, y: 1 - sway * 2, anchor: .bottom)
                    .padding(.bottom, size * 0.05)
            }
            .frame(width: size * 0.84, height: size)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var outer: [Color] { isLit ? [Color(hex: 0xFF5A1F), KPColor.streak] : [Color(hex: 0xBDB7CC), Color(hex: 0xD9D5E5)] }
    private var inner: [Color] { isLit ? [Color(hex: 0xFFF0A3), KPColor.Accent.goldLight] : [Color(hex: 0xE9E6F0), Color(hex: 0xF4F2F8)] }
}

/// A four-point glint that breathes.
struct SparkleView: View {
    var size: CGFloat = 14
    var color = KPColor.Accent.goldLight
    var delay = 0.0
    @State private var isBright = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        SparkleShape()
            .fill(color)
            .frame(width: size, height: size)
            .scaleEffect(isBright ? 1 : 0.7)
            .opacity(isBright ? 1 : 0.55)
            .onAppear {
                guard !reduceMotion else { isBright = true; return }
                withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true).delay(delay)) { isBright = true }
            }
            .accessibilityHidden(true)
    }
}

/// Sparkles at fixed spots, given as fractions of the frame.
struct SparkleField: View {
    let spots: [(x: CGFloat, y: CGFloat, size: CGFloat)]
    var color = KPColor.Accent.goldLight

    var body: some View {
        GeometryReader { proxy in
            ForEach(spots.indices, id: \.self) { index in
                SparkleView(size: spots[index].size, color: color, delay: Double(index) * 0.35)
                    .position(x: proxy.size.width * spots[index].x, y: proxy.size.height * spots[index].y)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct CheckBadge: View {
    var size: CGFloat = 20
    var color = KPColor.success

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.52, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(color))
            .accessibilityHidden(true)
    }
}

struct LockBadge: View {
    var size: CGFloat = 24

    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: size * 0.46, weight: .bold))
            .foregroundStyle(KPColor.Text.secondary)
            .frame(width: size, height: size)
            .background(Circle().fill(Color(hex: 0xE4DEF5)))
            .accessibilityHidden(true)
    }
}

/// 1 to 6 pawns, filled up to the opponent's tier.
struct DifficultyPawns: View {
    let tier: Int
    var size: CGFloat = 17

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<tier, id: \.self) { _ in
                PawnShape().fill(KPColor.primaryFill).frame(width: size * 0.72, height: size)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Difficulty \(tier) of 6")
    }
}

struct RibbonBanner: View {
    let title: String
    var height: CGFloat = 38

    var body: some View {
        Text(title)
            .kpText(.heading, .white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .shadow(color: KPColor.Brand.deep.opacity(0.5), radius: 1, y: 1)
            .padding(.horizontal, KPSpacing.lg)
            .frame(minHeight: height)
            .frame(maxWidth: 270)
            .background {
                RibbonShape()
                    .fill(KPColor.primaryFill)
                    .overlay { RibbonShape().stroke(KPColor.Accent.gold.opacity(0.8), lineWidth: 1) }
            }
            .background(alignment: .bottom) {
                HStack {
                    tail
                    Spacer()
                    tail.scaleEffect(x: -1)
                }
                .padding(.horizontal, -26)
                .offset(y: 9)
            }
            .padding(.bottom, 9)
            .accessibilityAddTraits(.isHeader)
    }

    private var tail: some View {
        RibbonTail()
            .fill(LinearGradient(colors: [KPColor.Brand.primary, KPColor.Brand.deep], startPoint: .leading, endPoint: .trailing))
            .frame(width: 48, height: height * 0.86)
    }
}
