import SwiftUI

extension View {
    /// The bordered card every screen is built from.
    func kpCard(_ fill: some ShapeStyle = Color.white, border: Color = KPColor.Card.border, radius: CGFloat = KPRadius.card,
                lineWidth: CGFloat = 1.5) -> some View {
        background {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            shape.fill(fill)
                .overlay { shape.strokeBorder(border, lineWidth: lineWidth) }
                .shadow(color: KPColor.Brand.deep.opacity(0.06), radius: 6, y: 3)
        }
    }
}

/// White page with the faint lavender wash used behind every screen.
struct KPBackdrop: View {
    var body: some View {
        LinearGradient(colors: [.white, Color(hex: 0xFCFAFF)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

struct KPProgressBar: View {
    let progress: Double
    var height: CGFloat = 10
    var fill: AnyShapeStyle = AnyShapeStyle(KPColor.primaryFill)

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * min(1, max(0, progress))
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: 0xDDD4F7))
                Capsule().fill(fill)
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.3)).frame(height: height * 0.25)
                            .padding(.horizontal, height * 0.5).padding(.top, height * 0.18)
                    }
                    .frame(width: progress > 0 ? max(height, width) : 0)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.7, dampingFraction: 0.8), value: progress)
        .accessibilityElement()
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

/// Coin or flame count in a white capsule. The number rolls when it changes.
struct KPPill<Icon: View>: View {
    let value: Int
    let label: String
    @ViewBuilder let icon: Icon

    var body: some View {
        HStack(spacing: 6) {
            icon.frame(width: 24, height: 24)
            Text(value, format: .number)
                .kpText(.body)
                .fontWeight(.bold)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .frame(minHeight: 34)
        .background {
            Capsule().fill(.white)
                .overlay { Capsule().strokeBorder(KPColor.Card.border, lineWidth: 1) }
                .shadow(color: KPColor.Brand.deep.opacity(0.1), radius: 4, y: 2)
        }
        .animation(.spring, value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }
}

/// The player's picture inside the ring that fills toward the next level.
struct KPAvatarRing: View {
    let level: Int
    let progress: Double
    var size: CGFloat = 70
    var showsLevel = true
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(KPColor.Card.border, lineWidth: 1.5)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(KPColor.Brand.primary, style: StrokeStyle(lineWidth: size * 0.065, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle()
                .fill(LinearGradient(colors: [.white, Color(hex: 0xE9E6F0)], startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .bottom) {
                    AssetPlaceholder("hero-scepter", systemIcon: "person.fill", width: size * 0.92)
                        .offset(x: -size * 0.02, y: size * 0.05)
                }
                .clipShape(Circle())
                .padding(size * 0.075)
        }
        .frame(width: size, height: size)
        .overlay(alignment: .bottom) {
            if showsLevel {
                Text("LVL \(level)")
                    .kpText(.tiny, .white)
                    .fixedSize()
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KPColor.primaryFill))
                    .offset(y: 11)
            }
        }
        .padding(.bottom, showsLevel ? 11 : 0)
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { shown = progress } }
        .onChange(of: progress) { _, new in withAnimation(.easeOut(duration: 0.9)) { shown = new } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level), \(Int(progress * 100)) percent of the way to the next level")
    }
}

/// Speech bubble with its tail on the left, bottom left or not at all.
struct BubbleShape: Shape {
    enum Tail { case leading, bottomLeading }
    var tail: Tail = .leading
    var radius: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: min(radius, rect.height / 2), style: .continuous)
        switch tail {
        case .leading:
            path.move(to: CGPoint(x: rect.minX + 1, y: rect.midY - 6))
            path.addLine(to: CGPoint(x: rect.minX - 8, y: rect.midY + 1))
            path.addLine(to: CGPoint(x: rect.minX + 1, y: rect.midY + 7))
        case .bottomLeading:
            path.move(to: CGPoint(x: rect.minX + 26, y: rect.maxY - 1))
            path.addLine(to: CGPoint(x: rect.minX + 14, y: rect.maxY + 11))
            path.addLine(to: CGPoint(x: rect.minX + 42, y: rect.maxY - 1))
        }
        path.closeSubpath()
        return path
    }
}

struct KPBubble: View {
    let text: String
    var tail = BubbleShape.Tail.leading
    var role = KPTextRole.caption

    var body: some View {
        Text(text)
            .kpText(role)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                BubbleShape(tail: tail)
                    .fill(KPColor.softFill)
                    .shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 3, y: 1)
            }
    }
}

/// Avatar, logo and counts across the top of Home, Path and the victory screen.
struct KPHeader: View {
    @Environment(PlayerStore.self) private var player

    var body: some View {
        ZStack(alignment: .top) {
            HStack(alignment: .top) {
                KPAvatarRing(level: player.level, progress: player.levelProgress)
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    KPPill(value: player.coins, label: "coins") { CoinView(size: 24) }
                    KPPill(value: player.streak, label: "day streak") { FlameView(size: 24) }
                }
            }
            VStack(spacing: 0) {
                AssetPlaceholder("logo-shield", systemIcon: "shield.fill", height: 66)
                Text("KnightPath").kpText(.title).padding(.top, -2)
                HStack(spacing: 4) {
                    Text("Your chess adventure awaits").kpText(.tiny, KPColor.Text.secondary)
                    SparkleView(size: 13)
                }
            }
            .padding(.top, 2)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, KPSpacing.md)
    }
}
