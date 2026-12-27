import SwiftUI

/// Paper confetti falling across the screen.
struct ConfettiView: View {
    private struct Piece {
        let x, delay, speed, sway, spin, size: Double
        let color: Color
    }

    /// The last piece has landed by now: the latest start, twelve seconds of laps and one slow fall.
    private static let partyLength = Duration.seconds(21)

    @State private var start = Date()
    @State private var isOver = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let pieces: [Piece]

    init(count: Int = 70) {
        var random = SeededGenerator(seed: 11)
        let colors = [KPColor.Brand.primary, KPColor.Accent.gold, KPColor.success, Color(hex: 0x3EA6FF), Color(hex: 0xF056C8), KPColor.streak]
        pieces = (0..<count).map { index in
            Piece(x: .random(in: 0...1, using: &random), delay: .random(in: 0...2.6, using: &random),
                  speed: .random(in: 0.2...0.38, using: &random), sway: .random(in: 8...26, using: &random),
                  spin: .random(in: 1.5...5, using: &random), size: .random(in: 7...12, using: &random),
                  color: colors[index % colors.count])
        }
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isOver)) { context in
            Canvas { canvas, size in
                draw(on: canvas, size: size, elapsed: context.date.timeIntervalSince(start))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { start = Date() }
        // An empty screen shouldn't keep the phone drawing.
        .task {
            try? await Task.sleep(for: Self.partyLength)
            if !Task.isCancelled { isOver = true }
        }
    }

    private func draw(on canvas: GraphicsContext, size: CGSize, elapsed: Double) {
        for piece in pieces {
            // Reduce Motion: a still scatter down both edges.
            let time = reduceMotion ? piece.delay / piece.speed / 2.6 : elapsed - piece.delay
            var fall = time * piece.speed
            guard fall > 0 else { continue }
            if !reduceMotion {
                // Each piece starts over from the top until the party ends.
                let lap = (fall / 1.1).rounded(.down)
                guard lap * 1.1 / piece.speed < 12 else { continue }
                fall -= lap * 1.1
            }
            guard fall < 1.1 else { continue }
            let edge = piece.x < 0.5 ? piece.x * 0.24 : 0.88 + (piece.x - 0.5) * 0.24
            let across = reduceMotion ? edge : piece.x
            let sway = reduceMotion ? 0 : sin(time * 2 + piece.spin) * piece.sway
            var layer = canvas
            layer.translateBy(x: across * size.width + sway, y: fall * size.height)
            layer.rotate(by: .radians(time * piece.spin))
            layer.scaleBy(x: 1, y: abs(cos(time * piece.spin)) * 0.8 + 0.2)
            let box = CGRect(x: -piece.size / 2, y: -piece.size / 3, width: piece.size, height: piece.size * 0.66)
            layer.fill(Path(roundedRect: box, cornerRadius: 1.5), with: .color(piece.color))
        }
    }
}

/// The spray of gold behind a star as it lands.
struct StarBurst: View {
    let size: CGFloat
    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [KPColor.Accent.goldLight.opacity(0.65), .clear], center: .center,
                                     startRadius: 0, endRadius: size * 0.8))
                .frame(width: size * 1.6, height: size * 1.6)
            ForEach(0..<14, id: \.self) { index in
                Capsule()
                    .fill(index.isMultiple(of: 3) ? KPColor.Accent.gold : KPColor.Accent.goldLight)
                    .frame(width: size * 0.045, height: index.isMultiple(of: 2) ? size * 0.2 : size * 0.12)
                    .offset(y: isOut ? -size * (index.isMultiple(of: 2) ? 0.76 : 0.66) : -size * 0.3)
                    .rotationEffect(.degrees(Double(index) * 360 / 14))
            }
        }
        .opacity(isOut ? 1 : 0)
        .onAppear {
            if reduceMotion { isOut = true } else { withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { isOut = true } }
        }
        .accessibilityHidden(true)
    }
}

/// Three big stars that drop in one after another, each with its own ping. The last earned one bursts, then the coins.
struct StarReveal: View {
    let stars: Int
    var size: CGFloat = 72
    var firstStar: Duration = .milliseconds(350)
    /// Coins paid along with the stars. None, no jingle.
    var coins = 0
    /// What each star asks for, written under it.
    var goals: [String] = []
    @State private var landed = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: goals.isEmpty ? size * 0.44 : 0) {
            ForEach(0..<3, id: \.self) { index in
                VStack(spacing: 2) {
                    ZStack {
                        if index >= landed { StarView(filled: false, size: size) }
                        if index < landed {
                            if index == stars - 1 { StarBurst(size: size) }
                            StarView(filled: true, size: size)
                                .transition(reduceMotion ? .opacity : .scale(scale: 2.4).combined(with: .opacity))
                        }
                    }
                    .frame(width: size, height: size)
                    if goals.indices.contains(index) {
                        Text(goals[index])
                            .kpText(.caption, index < stars ? KPColor.Accent.goldText : KPColor.Text.secondary).fontWeight(.bold)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .frame(width: size * 1.44)
                    }
                }
            }
        }
        .task {
            for count in stride(from: 1, through: stars, by: 1) {
                try? await Task.sleep(for: count == 1 ? firstStar : .milliseconds(380))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.38, dampingFraction: 0.55)) { landed = count }
                HapticsService.shared.rigid()
                SoundService.shared.play(.star(count))
            }
            await SoundService.shared.playCoins(coins, after: .milliseconds(450))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) of 3 stars")
    }
}

/// Puffed gold letters on an arc, over a purple ribbon.
struct BigWord: View {
    let word: String
    var isGold = true
    @State private var isIn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ViewThatFits(in: .horizontal) {
            banner(66)
            banner(57)
            banner(48)
        }
        .onAppear { isIn = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word.capitalized)
        .accessibilityAddTraits(.isHeader)
    }

    private func banner(_ size: CGFloat) -> some View {
        let letters = Array(word)
        let middle = Double(letters.count - 1) / 2
        return HStack(spacing: -2) {
            ForEach(letters.indices, id: \.self) { index in
                let away = Double(index) - middle
                letter(String(letters[index]), size)
                    .rotationEffect(.degrees(away * 2.6))
                    .offset(y: away * away * 1.1)
                    .scaleEffect(isIn ? 1 : 0.2)
                    .opacity(isIn ? 1 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.55).delay(Double(index) * 0.05), value: isIn)
            }
        }
        .fixedSize()
        .padding(.horizontal, 24)
        .background {
            RibbonBand(bow: 0.26, tail: 26, fold: 14, drop: 13, hasGoldEdge: false).frame(height: size * 0.76).offset(y: 8)
        }
        // Room for the ribbon's ends.
        .padding(.horizontal, 28)
    }

    private func letter(_ character: String, _ size: CGFloat) -> some View {
        let text = Text(character).font(.system(size: size, weight: .black, design: .rounded))
        return ZStack {
            ForEach(0..<6, id: \.self) { depth in
                text.foregroundStyle(isGold ? Color(hex: 0xB65A06) : Color(hex: 0x6E6888)).offset(y: CGFloat(depth) + 1)
            }
            // A bright rim just above the face.
            text.foregroundStyle(isGold ? Color(hex: 0xFFF3B8) : .white).offset(y: -1)
            text.foregroundStyle(isGold
                ? LinearGradient(colors: [Color(hex: 0xFFDA45), Color(hex: 0xFFBE1C), Color(hex: 0xF09509)], startPoint: .top, endPoint: .bottom)
                : LinearGradient(colors: [Color(hex: 0xF3F0FA), Color(hex: 0xC2B9DE), Color(hex: 0xA89DCB)], startPoint: .top, endPoint: .bottom))
        }
        .shadow(color: KPColor.Brand.deep.opacity(0.35), radius: 2, y: 3)
    }
}

/// Side-to-side shake. Raise `count` to play it.
struct ShakeEffect: GeometryEffect {
    var count: CGFloat
    var animatableData: CGFloat {
        get { count }
        set { count = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(count * .pi * 6) * 7, y: 0))
    }
}

extension View {
    /// A jingle for coins paid on this page. Leaving the page first cancels it.
    func coinSound(_ amount: Int, after delay: Duration) -> some View {
        task { await SoundService.shared.playCoins(amount, after: delay) }
    }
}

/// Counts up from zero when it appears.
struct CountUpText: View {
    let value: Int
    var prefix = "+"
    @State private var shown = 0

    var body: some View {
        Text("\(prefix)\(shown)")
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .contentTransition(.numericText(value: Double(shown)))
            .task {
                try? await Task.sleep(for: .milliseconds(500))
                withAnimation(.easeOut(duration: 0.8)) { shown = value }
            }
            .accessibilityLabel("\(value)")
    }
}
