import SwiftUI

struct OnboardingView: View {
    let onDone: (ChessLevel) -> Void
    /// Set when it's shown again from Settings, so there's a way out.
    let onClose: (() -> Void)?
    @State private var level: ChessLevel
    @State private var page: Int
    @State private var hasMoved = false

    init(page: Int = 0, level: ChessLevel = .new, onClose: (() -> Void)? = nil, onDone: @escaping (ChessLevel) -> Void) {
        _level = State(initialValue: level)
        self.onClose = onClose
        _page = State(initialValue: page)
        self.onDone = onDone
    }

    var body: some View {
        ZStack {
            KPBackdrop()
            GhostPieces()
            VStack(spacing: KPSpacing.md) {
                topBar
                Group {
                    switch page {
                    case 0: opponents
                    case 1: rewards
                    case 2: levels
                    default: FirstMovePage(hasMoved: $hasMoved)
                    }
                }
                .frame(maxHeight: .infinity)
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
                dots
                Button(action: next) {
                    HStack(spacing: 10) {
                        if isLast { Image(systemName: "crown.fill") }
                        Text(isLast ? onClose == nil ? "Begin your Path" : "Back to Settings" : "Next")
                    }
                }
                .buttonStyle(.kpPrimary)
                .disabled(isLast && !hasMoved)
            }
            .padding(.horizontal, KPSpacing.lg)
            .padding(.bottom, KPSpacing.md)
        }
    }

    private static let pages = 4
    private var isLast: Bool { page == Self.pages - 1 }

    private var topBar: some View {
        Text("\(page + 1) of \(Self.pages)")
            .kpText(.label, KPColor.Brand.primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 32)
            .overlay { Capsule().strokeBorder(KPColor.Brand.mist, lineWidth: 1.5) }
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(alignment: .leading) {
                if page > 0 { KPIconButton(systemName: "chevron.left", label: "Back") { withAnimation(.spring) { page -= 1 } } }
            }
            .overlay(alignment: .trailing) {
                if let onClose { KPIconButton(systemName: "xmark", label: "Close", action: onClose) }
            }
            .padding(.top, KPSpacing.xs)
    }

    private var dots: some View {
        HStack(spacing: 14) {
            ForEach(0..<Self.pages, id: \.self) { index in
                Circle().fill(index == page ? KPColor.Brand.primary : KPColor.Brand.mist.opacity(0.6)).frame(width: 11, height: 11)
            }
        }
        .accessibilityHidden(true)
    }

    private func next() {
        if isLast { onDone(level) } else { withAnimation(.spring) { page += 1 } }
    }

    private var opponents: some View {
        VStack(spacing: KPSpacing.lg) {
            headline("Every rival has\na weak spot", "Nine opponents, each with their own style. Learn how they think, then beat them.")
            ZStack(alignment: .bottom) {
                AssetPlaceholder("bot-ryan-taunt", systemIcon: "person.fill", height: 188).offset(x: -96)
                AssetPlaceholder("bot-tara-neutral", systemIcon: "person.fill", height: 222).offset(x: 82)
                AssetPlaceholder("bot-greg-neutral", systemIcon: "person.fill", height: 176).offset(x: -10)
            }
            .frame(maxWidth: .infinity)
            .mask { LinearGradient(stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
            .frame(maxHeight: .infinity)
            .overlay { SparkleField(spots: [(0.06, 0.2, 16), (0.94, 0.14, 13), (0.5, 0.08, 11)]) }
        }
    }

    private var rewards: some View {
        VStack(spacing: KPSpacing.lg) {
            headline("Every game\npays you back", "Finish a game, win or lose, and you earn XP and coins. No timers and no energy. Play as much as you like.")
            VStack(spacing: KPSpacing.lg) {
                AssetPlaceholder("icon-chest", systemIcon: "shippingbox.fill", width: 210)
                HStack(spacing: KPSpacing.lg) {
                    XPBadge(size: 56)
                    CoinView(size: 54)
                    StarView(filled: true, size: 58)
                    FlameView(size: 56)
                }
            }
            .frame(maxHeight: .infinity)
            .overlay { SparkleField(spots: [(0.08, 0.18, 16), (0.92, 0.24, 14), (0.86, 0.72, 10)]) }
        }
    }

    /// One question, so nobody has to sit through what they already know.
    private var levels: some View {
        VStack(spacing: KPSpacing.lg) {
            headline("How much chess\ndo you know?", "You'll start where it gets interesting. You can still go back to any stop you skip.")
            VStack(spacing: KPSpacing.sm) {
                ForEach(ChessLevel.allCases, id: \.self) { choice in
                    LevelRow(level: choice, isOn: choice == level) { level = choice }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private func headline(_ title: String, _ text: String) -> some View {
        VStack(spacing: KPSpacing.xs) {
            Text(title).kpText(.hero).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            Text(text).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, KPSpacing.sm)
    }
}

/// One answer to "How much chess do you know?".
struct LevelRow: View {
    let level: ChessLevel
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: KPSpacing.sm) {
                AssetPlaceholder("piece-w-\(level.piece)", systemIcon: "crown.fill", size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(level.title).kpText(.body).fontWeight(.bold)
                    Text(level.detail).kpText(.caption, KPColor.Text.secondary)
                }
                Spacer(minLength: 0)
                if isOn { CheckBadge(size: 22) }
            }
            .padding(.horizontal, KPSpacing.md)
            .frame(maxWidth: .infinity, minHeight: 64)
            .kpCard(isOn ? KPColor.Background.lavender : .white, border: isOn ? KPColor.Brand.primary : KPColor.Card.border, lineWidth: isOn ? 2.5 : 1)
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

private extension ChessLevel {
    /// The piece beside each answer.
    var piece: String {
        switch self {
        case .new: return "pawn"
        case .rules: return "knight"
        case .regular: return "rook"
        case .strong: return "queen"
        }
    }
}

/// A four-by-four board with one knight and one legal move to try.
private struct FirstMovePage: View {
    @Binding var hasMoved: Bool
    @State private var pull = CGSize.zero
    @State private var isPulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let start = (column: 0, row: 1)
    private let goal = (column: 2, row: 2)

    var body: some View {
        VStack(spacing: 0) {
            Text("Make your\nfirst move")
                .kpText(.display)
                .multilineTextAlignment(.center)
                .overlay { SparkleField(spots: [(-0.1, 0, 21), (1.1, 0.95, 21)]) }
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: KPSpacing.xs)
            ZStack(alignment: .topLeading) {
                board.padding(.top, 112).padding(.leading, 26)
                AssetPlaceholder("pathy-teach", systemIcon: "figure.wave", width: 158).offset(x: -14, y: 0)
                KPBubble(text: hasMoved ? "That's it! You're a natural." : "Knights move\nin an L. Try it!", tail: .bottomLeading, role: .body)
                    .multilineTextAlignment(.center)
                    .offset(x: 140, y: 0)
            }
            .frame(maxWidth: 340)
            Spacer(minLength: KPSpacing.xs)
        }
    }

    private var board: some View {
        GeometryReader { proxy in
            let cell = proxy.size.width / 4
            ZStack(alignment: .topLeading) {
                BoardSquares(columns: 4, rows: 4)
                if !hasMoved {
                    target(cell)
                    trail(cell)
                }
                AssetPlaceholder("piece-w-knight", systemIcon: "crown.fill", size: cell)
                    .scaleEffect(x: -1)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 3)
                    .contentShape(Rectangle())
                    .gesture(drag(cell))
                    .accessibilityElement()
                    .accessibilityLabel("White knight")
                    .accessibilityHint("Moves the knight to the glowing square")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { land() }
                    .offset(pull)
                    .position(center(hasMoved ? goal : start, cell))
            }
            .contentShape(Rectangle())
            .onTapGesture { point in
                if Int(point.x / cell) == goal.column, Int(point.y / cell) == goal.row { land() }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(7)
        .kpCard(radius: 22)
    }

    private func target(_ cell: CGFloat) -> some View {
        ZStack {
            Circle().fill(KPColor.Brand.primary.opacity(0.35)).blur(radius: 8).scaleEffect(isPulsing ? 1.25 : 1)
            Circle().strokeBorder(.white, lineWidth: 4)
            Circle().fill(KPColor.Brand.light.opacity(0.7)).padding(cell * 0.17)
            Circle().strokeBorder(.white, lineWidth: 3).padding(cell * 0.17)
        }
        .frame(width: cell * 0.98, height: cell * 0.98)
        .position(center(goal, cell))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { isPulsing = true }
        }
    }

    /// Two across, one down, in purple dots.
    private func trail(_ cell: CGFloat) -> some View {
        let from = center(start, cell), to = center(goal, cell)
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: CGPoint(x: from.x + cell * 0.5, y: from.y))
                path.addLine(to: CGPoint(x: to.x, y: from.y))
                path.addLine(to: CGPoint(x: to.x, y: to.y - cell * 0.62))
            }
            .stroke(KPColor.Brand.primary, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round, dash: [0.1, 14]))
            Triangle().fill(KPColor.Brand.primary).frame(width: 16, height: 11).position(x: to.x, y: to.y - cell * 0.52)
        }
    }

    private func center(_ spot: (column: Int, row: Int), _ cell: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(spot.column) + 0.5) * cell, y: (CGFloat(spot.row) + 0.5) * cell)
    }

    private func drag(_ cell: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { if !hasMoved { pull = $0.translation } }
            .onEnded { value in
                let from = center(start, cell), to = center(goal, cell)
                let miss = hypot(from.x + value.translation.width - to.x, from.y + value.translation.height - to.y)
                if miss < cell * 0.7 { land() } else { withAnimation(.spring) { pull = .zero } }
            }
    }

    private func land() {
        guard !hasMoved else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.65)) {
            pull = .zero
            hasMoved = true
        }
        HapticsService.shared.checkmate()
        SoundService.shared.play(.move)
    }
}

/// Pale outlines of chess pieces in the margins.
struct GhostPieces: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width, height = proxy.size.height
            line("knight", 124, x: width - 38, y: 70)
            line("king", 96, x: 18, y: 128)
            line("pawn", 62, x: width - 20, y: height * 0.58)
            line("rook", 92, x: 29, y: height * 0.68)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func line(_ name: String, _ height: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        AssetPlaceholder("line-\(name)", systemIcon: "crown", height: height).position(x: x, y: y)
    }
}
