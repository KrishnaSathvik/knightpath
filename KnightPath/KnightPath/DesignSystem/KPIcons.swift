import SwiftUI

/// A puffed gold star, or its pale silver twin while it isn't earned.
struct StarView: View {
    let filled: Bool
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            AssetPlaceholder("icon-star", systemIcon: "star.fill", size: size)
                .saturation(filled ? 1 : 0)
                .opacity(filled ? 1 : 0.42)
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

/// The three stars of a match with what each one asks for. Lit ones are the best result so far.
struct StarGoals: View {
    let stars: Int
    var size: CGFloat = 24
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // With very large text each goal gets a line of its own.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(Array(MatchStars.goals.enumerated()), id: \.offset) { index, goal in
                let part = typeSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 2))
                part {
                    StarView(filled: index < stars, size: size)
                    Text(goal).kpText(.tiny, index < stars ? KPColor.Accent.goldText : KPColor.Text.secondary).fontWeight(.semibold)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: typeSize.isAccessibilitySize ? nil : .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Best result \(stars) of 3 stars. One star for a win, two without hints, three without hints or blunders")
    }
}

struct CoinView: View {
    var size: CGFloat = 24

    var body: some View {
        AssetPlaceholder("icon-coin", systemIcon: "circle.fill", size: size)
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
    var color = KPColor.Accent.glint
    var delay = 0.0
    @State private var isBright = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        SparkleShape()
            .fill(color)
            .frame(width: size, height: size)
            .scaleEffect(isBright ? 1 : 0.82)
            .opacity(isBright ? 1 : 0.8)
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
    var color = KPColor.Accent.glint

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

/// A purple ribbon that bows up in the middle, with folded ends hanging behind it.
struct RibbonBand: View {
    var bow: CGFloat = 0.14
    var tail: CGFloat = 30
    var fold: CGFloat = 16
    var drop: CGFloat = 10
    var hasGoldEdge = true

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .topLeading) {
                end.frame(width: tail + fold, height: size.height).offset(x: -tail, y: drop)
                end.frame(width: tail + fold, height: size.height).scaleEffect(x: -1).offset(x: size.width - fold, y: drop)
                crease.frame(width: fold, height: drop).offset(y: size.height - 0.5)
                crease.frame(width: fold, height: drop).scaleEffect(x: -1).offset(x: size.width - fold, y: size.height - 0.5)
                RibbonShape(bow: bow)
                    .fill(LinearGradient(stops: [.init(color: Color(hex: 0x4F15BE), location: 0), .init(color: Color(hex: 0x7C31F2), location: 0.12),
                                                 .init(color: Color(hex: 0x6D26E4), location: 0.5), .init(color: Color(hex: 0x7C31F2), location: 0.88),
                                                 .init(color: Color(hex: 0x4F15BE), location: 1)], startPoint: .leading, endPoint: .trailing))
                    .overlay {
                        if hasGoldEdge { RibbonShape(bow: bow).stroke(KPColor.Accent.gold.opacity(0.85), lineWidth: 1.2) }
                    }
                    .shadow(color: KPColor.Brand.deep.opacity(0.3), radius: 3, y: 2)
            }
        }
        .accessibilityHidden(true)
    }

    private var end: some View {
        RibbonTail().fill(LinearGradient(colors: [Color(hex: 0x7430EA), Color(hex: 0x4611A8)], startPoint: .leading, endPoint: .trailing))
    }

    private var crease: some View { FoldShape().fill(Color(hex: 0x2B0873)) }
}

struct RibbonBanner: View {
    let title: String
    var height: CGFloat = 42

    var body: some View {
        Text(title)
            .kpText(.button, .white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .shadow(color: KPColor.Brand.deep.opacity(0.6), radius: 1, y: 1.5)
            .padding(.horizontal, KPSpacing.lg)
            .frame(maxWidth: 284, minHeight: height)
            .background { RibbonBand() }
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A solid pencil.
struct PencilIcon: View {
    var size: CGFloat = 15

    var body: some View {
        Canvas { canvas, area in
            let s = area.height / 24
            var tip = Path()
            tip.addLines([CGPoint(x: 8 * s, y: 17.4 * s), CGPoint(x: 16 * s, y: 17.4 * s), CGPoint(x: 12 * s, y: 24 * s)])
            tip.closeSubpath()
            canvas.fill(Path(roundedRect: CGRect(x: 8 * s, y: 0, width: 8 * s, height: 4 * s), cornerRadius: 1.6 * s), with: .foreground)
            canvas.fill(Path(CGRect(x: 8 * s, y: 5.2 * s, width: 8 * s, height: 11 * s)), with: .foreground)
            canvas.fill(tip, with: .foreground)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(45))
        .accessibilityHidden(true)
    }
}

/// A house with a doorway, for the tab bar.
struct HouseIcon: View {
    var body: some View {
        Canvas { canvas, size in
            let s = size.width / 27
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            var roof = Path()
            roof.addLines([p(13.5, 3), p(24.5, 13), p(2.5, 13)])
            roof.closeSubpath()
            var walls = Path()
            walls.addLines([p(5.5, 12), p(21.5, 12), p(21.5, 24), p(5.5, 24)])
            walls.closeSubpath()
            let round = StrokeStyle(lineWidth: 3 * s, lineJoin: .round)
            canvas.fill(roof, with: .foreground)
            canvas.stroke(roof, with: .foreground, style: round)
            canvas.fill(walls, with: .foreground)
            canvas.stroke(walls, with: .foreground, style: StrokeStyle(lineWidth: 1.5 * s, lineJoin: .round))
            canvas.blendMode = .destinationOut
            canvas.fill(Path(roundedRect: CGRect(x: 10.8 * s, y: 16.5 * s, width: 5.4 * s, height: 9 * s), cornerRadius: 1.4 * s), with: .color(.black))
        }
        .frame(width: 27, height: 27)
        .accessibilityHidden(true)
    }
}

/// A crowned face, for the profile tab.
struct CrownedFaceIcon: View {
    var body: some View {
        Canvas { canvas, size in
            let s = size.width / 28
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * s, y: y * s, width: w * s, height: h * s) }
            var crown = Path()
            crown.addLines([p(8.6, 7.6), p(7.4, 2.4), p(11, 4.6), p(14, 0.6), p(17, 4.6), p(20.6, 2.4), p(19.4, 7.6)])
            crown.closeSubpath()
            canvas.fill(crown, with: .foreground)
            canvas.fill(Path(ellipseIn: box(4, 8.6, 20, 17)), with: .foreground)
            canvas.fill(Path(roundedRect: box(2.6, 17, 22.8, 9), cornerRadius: 4 * s), with: .foreground)
            canvas.blendMode = .destinationOut
            canvas.fill(Path(ellipseIn: box(7.2, 12.2, 13.6, 13)), with: .color(.black))
            canvas.blendMode = .normal
            canvas.fill(Path(ellipseIn: box(8.4, 13.4, 11.2, 10.6)), with: .foreground)
            canvas.blendMode = .destinationOut
            canvas.fill(Path(ellipseIn: box(10.7, 16.4, 2, 2.4)), with: .color(.black))
            canvas.fill(Path(ellipseIn: box(15.3, 16.4, 2, 2.4)), with: .color(.black))
            var smile = Path()
            smile.move(to: p(11.4, 20))
            smile.addQuadCurve(to: p(16.6, 20), control: p(14, 23))
            canvas.stroke(smile, with: .color(.black), style: StrokeStyle(lineWidth: 1.3 * s, lineCap: .round))
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }
}

/// A small robot head, for the bot taunts switch.
struct RobotIcon: View {
    var body: some View {
        Canvas { canvas, size in
            let s = size.width / 24
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * s, y: y * s, width: w * s, height: h * s) }
            canvas.fill(Path(ellipseIn: box(10, 1, 4, 4)), with: .foreground)
            canvas.fill(Path(box(11.2, 4, 1.6, 3)), with: .foreground)
            canvas.fill(Path(roundedRect: box(4, 6.5, 16, 14.5), cornerRadius: 5 * s), with: .foreground)
            canvas.fill(Path(roundedRect: box(0.6, 11, 2.6, 6), cornerRadius: 1.2 * s), with: .foreground)
            canvas.fill(Path(roundedRect: box(20.8, 11, 2.6, 6), cornerRadius: 1.2 * s), with: .foreground)
            canvas.blendMode = .destinationOut
            canvas.fill(Path(ellipseIn: box(7.4, 10.6, 3.2, 3.6)), with: .color(.black))
            canvas.fill(Path(ellipseIn: box(13.4, 10.6, 3.2, 3.6)), with: .color(.black))
            canvas.fill(Path(roundedRect: box(8.6, 16.2, 6.8, 1.8), cornerRadius: 0.9 * s), with: .color(.black))
        }
        .frame(width: 21, height: 21)
        .accessibilityHidden(true)
    }
}

/// The compact purple switch from the design.
struct KPToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) { configuration.isOn.toggle() }
            HapticsService.shared.tick()
        } label: {
            HStack(spacing: KPSpacing.sm) {
                configuration.label
                Spacer(minLength: 0)
                Capsule()
                    .fill(configuration.isOn ? AnyShapeStyle(KPColor.primaryFill) : AnyShapeStyle(Color(hex: 0xCFC8DF)))
                    .frame(width: 46, height: 27)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).padding(3).shadow(color: KPColor.Brand.deep.opacity(0.3), radius: 2, y: 1)
                    }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}
