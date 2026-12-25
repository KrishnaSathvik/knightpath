import SwiftUI

struct OnboardingView: View {
    let onDone: () -> Void
    @State private var page: Int
    @State private var hasMoved = false

    init(page: Int = 0, onDone: @escaping () -> Void) {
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
                    default: FirstMovePage(hasMoved: $hasMoved)
                    }
                }
                .frame(maxHeight: .infinity)
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
                dots
                Button(action: next) {
                    HStack(spacing: 10) {
                        if page == 2 { Image(systemName: "crown.fill") }
                        Text(page == 2 ? "Begin your Path" : "Next")
                    }
                }
                .buttonStyle(.kpPrimary)
                .disabled(page == 2 && !hasMoved)
            }
            .padding(.horizontal, KPSpacing.lg)
            .padding(.bottom, KPSpacing.md)
        }
    }

    private var topBar: some View {
        Text("\(page + 1) of 3")
            .kpText(.label, KPColor.Brand.primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 32)
            .overlay { Capsule().strokeBorder(KPColor.Brand.mist, lineWidth: 1.5) }
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(alignment: .leading) {
                if page > 0 { KPIconButton(systemName: "chevron.left", label: "Back") { withAnimation(.spring) { page -= 1 } } }
            }
            .padding(.top, KPSpacing.xs)
    }

    private var dots: some View {
        HStack(spacing: 14) {
            ForEach(0..<3, id: \.self) { index in
                Circle().fill(index == page ? KPColor.Brand.primary : KPColor.Brand.mist.opacity(0.6)).frame(width: 11, height: 11)
            }
        }
        .accessibilityHidden(true)
    }

    private func next() {
        if page == 2 { onDone() } else { withAnimation(.spring) { page += 1 } }
    }

    private var opponents: some View {
        VStack(spacing: KPSpacing.lg) {
            headline("Every rival has\na weak spot", "Nine opponents, each with their own style. Learn how they think, then beat them.")
            ZStack(alignment: .bottom) {
                AssetPlaceholder("bot-ryan-taunt", systemIcon: "person.fill", height: 190).offset(x: -92, y: -34)
                AssetPlaceholder("bot-tara-neutral", systemIcon: "person.fill", height: 230).offset(x: 84, y: -30)
                AssetPlaceholder("bot-greg-neutral", systemIcon: "person.fill", width: 236).offset(x: -14)
            }
            .frame(maxHeight: .infinity)
            .overlay { SparkleField(spots: [(0.06, 0.2, 16), (0.94, 0.14, 13), (0.5, 0.08, 11)]) }
        }
    }

    private var rewards: some View {
        VStack(spacing: KPSpacing.lg) {
            headline("Every game\npays you back", "Win or lose, you earn XP and coins. No timers and no energy. Play as much as you like.")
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

    private func headline(_ title: String, _ text: String) -> some View {
        VStack(spacing: KPSpacing.xs) {
            Text(title).kpText(.hero).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            Text(text).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, KPSpacing.sm)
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
                .kpText(.hero)
                .multilineTextAlignment(.center)
                .overlay { SparkleField(spots: [(-0.12, 0, 16), (1.12, 0.95, 16)]) }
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
                AssetPlaceholder("piece-w-knight", systemIcon: "crown.fill", size: cell * 0.92)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 3)
                    .position(center(hasMoved ? goal : start, cell))
                    .offset(pull)
                    .gesture(drag(cell))
                    .accessibilityElement()
                    .accessibilityLabel("White knight")
                    .accessibilityHint("Moves the knight to the glowing square")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { land() }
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
        SoundService.shared.move()
    }
}

/// Pale chess pieces in the margins.
struct GhostPieces: View {
    var body: some View {
        GeometryReader { proxy in
            ghost("knight", 130, x: proxy.size.width - 18, y: 80)
            ghost("queen", 90, x: 14, y: 130)
            ghost("rook", 104, x: 14, y: proxy.size.height * 0.72)
            ghost("pawn", 80, x: proxy.size.width - 12, y: proxy.size.height * 0.62)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func ghost(_ kind: String, _ size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        AssetPlaceholder("piece-w-\(kind)", systemIcon: "circle", size: size)
            .colorMultiply(KPColor.Brand.mist)
            .opacity(0.16)
            .position(x: x, y: y)
    }
}
