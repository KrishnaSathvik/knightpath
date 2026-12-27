import SwiftUI

/// Steps through the player's moves with the engine's note on each.
struct GameReviewView: View {
    let reviews: [MoveReview]
    let playerColor: PieceColor
    /// The rival's short name, for the explanations.
    let rival: String
    @State private var index = 0
    @State private var showsBest = false
    @State private var explainsWords = false
    /// Another go at the move on show.
    @State private var retry: RetrySession?
    @Environment(PlayerStore.self) private var player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Opens at the move played on `ply`, or at the one that cost the most.
    init(reviews: [MoveReview], playerColor: PieceColor, rival: String, ply: Int? = nil) {
        self.reviews = reviews
        self.playerColor = playerColor
        self.rival = rival
        let start = ply ?? GameHighlights.biggestMistake(reviews)?.ply
        _index = State(initialValue: reviews.firstIndex { $0.ply == start } ?? 0)
    }

    var body: some View {
        GeometryReader { proxy in page(isShort: proxy.size.height < 680) }
            .kpDialog(isPresented: $explainsWords) { .gameWords }
    }

    /// On a short phone the board gives way a little, so the words and the buttons stay on screen.
    private func page(isShort: Bool) -> some View {
        ZStack {
            KPBackdrop()
            VStack(spacing: isShort ? KPSpacing.xs : KPSpacing.sm) {
                Text("Game Review")
                    .kpText(.title)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(alignment: .leading) { KPIconButton(systemName: "xmark", label: "Close") { dismiss() } }
                    .overlay(alignment: .trailing) { KPIconButton(systemName: "questionmark", label: "What the words mean") { explainsWords = true } }
                    .accessibilityAddTraits(.isHeader)
                if reviews.indices.contains(index) {
                    review(reviews[index], isShort: isShort)
                } else {
                    Spacer()
                    AssetPlaceholder("pathy-think", systemIcon: "figure.wave", height: 150)
                    Text("Too short to review. Play a few more moves next time.").kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
                    Spacer()
                }
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, KPSpacing.xs)
        }
    }

    private func review(_ move: MoveReview, isShort: Bool) -> some View {
        VStack(spacing: isShort ? KPSpacing.xs : KPSpacing.sm) {
            chart(height: isShort ? 24 : 44)
            if let retry {
                BoardView(game: retry.game, isFlipped: playerColor == .black, theme: player.progress.boardTheme,
                          hint: retry.mark == nil ? retry.hint : nil, mark: retry.mark)
                    .overlay { PromotionPicker(game: retry.game) }
                    .modifier(ShakeEffect(count: reduceMotion ? 0 : CGFloat(retry.missCount)))
                    .animation(.linear(duration: 0.4), value: retry.missCount)
                    .padding(.horizontal, -6)
                    .frame(maxWidth: isShort ? 330 : 520)
                retryCard(retry)
            } else {
                MiniBoard(fen: move.fenBefore, arrow: showsBest ? move.bestUCI : move.uci,
                          arrowColor: showsBest ? KPColor.success : move.verdict.color, theme: player.progress.boardTheme,
                          isFlipped: playerColor == .black)
                    .frame(maxWidth: isShort ? 270 : 520)
                ViewThatFits(in: .vertical) {
                    card(move)
                    ScrollView { card(move) }.scrollBounceBehavior(.basedOnSize)
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: KPSpacing.sm) {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(KPButtonStyle(look: .secondary, height: 44)).disabled(index == 0).accessibilityLabel("Previous move")
                Text("\(index + 1) of \(reviews.count)").kpText(.label, KPColor.Text.secondary).monospacedDigit().fixedSize()
                Button { step(1) } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(KPButtonStyle(look: .secondary, height: 44)).disabled(index >= reviews.count - 1).accessibilityLabel("Next move")
            }
        }
    }

    private func card(_ move: MoveReview) -> some View {
        VStack(spacing: KPSpacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Move \(move.moveNumber): \(move.notation)").kpText(.heading)
                    Spacer(minLength: KPSpacing.xs)
                    Text(move.verdict.label).kpText(.label, move.verdict.textColor)
                }
                Text(MistakeExplainer.explain(move, rival: rival)?.text ?? move.praise)
                    .kpText(.caption, KPColor.Text.primary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if move.verdict != .best, move.verdict != .good {
                HStack(spacing: KPSpacing.xs) {
                    Button("Try again") { withAnimation(.spring(response: 0.3)) { retry = RetrySession(review: move) } }
                        .buttonStyle(KPButtonStyle(height: 44))
                    Button(showsBest ? "Your move" : "Show \(move.bestNotation)") { showsBest.toggle() }
                        .buttonStyle(KPButtonStyle(look: .secondary, height: 44))
                }
            }
        }
        .padding(KPSpacing.sm)
        .kpCard()
    }

    private func retryCard(_ retry: RetrySession) -> some View {
        HStack(spacing: 6) {
            AssetPlaceholder(retry.isDone ? "pathy-cheer" : retry.status == .wrong ? "pathy-wince" : "pathy-think", systemIcon: "figure.wave", height: 78)
            KPBubble(text: line(for: retry), role: .label)
            Spacer(minLength: 0)
            if retry.isDone {
                Button("Done") { withAnimation(.spring(response: 0.3)) { self.retry = nil } }
                    .buttonStyle(KPButtonStyle(height: 44, fillsWidth: false)).fixedSize()
            } else {
                Button(retry.hint == nil ? "Hint" : "Show move") { retry.showHint() }
                    .buttonStyle(KPButtonStyle(look: .secondary, height: 44, fillsWidth: false)).fixedSize()
                    .disabled(!retry.canHint)
            }
        }
    }

    private func line(for retry: RetrySession) -> String {
        switch retry.status {
        case .yourMove:
            guard let hint = retry.hint else { return "Find something better than \(retry.review.notation)." }
            return hint.showsMove ? "Follow the arrow." : "Look at the glowing piece."
        case .checking: return "Let me see..."
        case .wrong: return "Not quite. Have another look."
        case .right(let isBest): return isBest ? "That's the one!" : "That works too! \(retry.review.bestNotation) was my pick."
        }
    }

    /// Winning chance after each move. Tap a bar to jump to it.
    private func chart(height: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(reviews.indices, id: \.self) { spot in
                RoundedRectangle(cornerRadius: 2)
                    .fill(reviews[spot].verdict.color.opacity(spot == index ? 1 : 0.45))
                    .frame(maxWidth: 14)
                    .frame(height: 6 + height * reviews[spot].chanceAfter / 100)
                    .frame(height: height + 6, alignment: .bottom)
                    .contentShape(Rectangle())
                    .onTapGesture { show(spot) }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .kpCard(KPColor.softFill)
        .accessibilityHidden(true)
    }

    private func show(_ spot: Int) {
        index = spot
        showsBest = false
        retry = nil
    }

    private func step(_ by: Int) {
        show(min(max(0, index + by), reviews.count - 1))
        HapticsService.shared.tick()
    }
}
