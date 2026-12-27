import SwiftUI

/// One finished game: how it went, every move of it, and the way to its review.
struct SavedGameView: View {
    let game: GameSummary
    @State private var record: GameRecord?
    @State private var moves: [PlayedMove] = []
    /// Half-moves played on the board in view.
    @State private var ply = 0
    @State private var isFlipped = false
    @State private var showsReview = false
    @State private var asksToDelete = false
    @State private var isLoaded = false
    @Environment(GameHistory.self) private var history
    @Environment(PlayerStore.self) private var player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                KPBackdrop()
                VStack(spacing: KPSpacing.sm) {
                    header
                    if moves.isEmpty {
                        Spacer()
                        if isLoaded { Text("This game can't be opened.").kpText(.body, KPColor.Text.secondary) } else { ProgressView() }
                        Spacer()
                    } else {
                        ViewThatFits(in: .vertical) {
                            page(boardWidth: min(520, proxy.size.width - 2 * KPSpacing.md))
                            page(boardWidth: 270)
                            ScrollView { page(boardWidth: 270) }.scrollIndicators(.hidden)
                        }
                        steps
                        if let record, !record.details.reviews.isEmpty {
                            Button("Game Review") { showsReview = true }.buttonStyle(.kpPrimary)
                        }
                    }
                }
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.xs)
                .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .task { load() }
        .fullScreenCover(isPresented: $showsReview) {
            if let record { GameReviewView(reviews: record.details.reviews, playerColor: game.playerColor, rival: game.bot?.shortName ?? game.rivalName) }
        }
        .kpDialog(isPresented: $asksToDelete) {
            .deleteGame(game) {
                history.delete(game.id)
                dismiss()
            }
        }
    }

    private func load() {
        guard !isLoaded else { return }
        record = history.record(game.id)
        moves = record?.replay() ?? []
        ply = moves.count
        isFlipped = game.playerColor == .black
        isLoaded = true
    }

    private var header: some View {
        Text(game.mode == .passAndPlay ? "Pass & Play" : game.title).kpText(.title).lineLimit(1).minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 96)
            .overlay(alignment: .leading) { KPIconButton(systemName: "chevron.left", label: "Back") { dismiss() } }
            .overlay(alignment: .trailing) {
                HStack(spacing: KPSpacing.xs) {
                    KPIconButton(systemName: "arrow.triangle.2.circlepath", label: "Flip board") { isFlipped.toggle() }
                    KPIconButton(systemName: "trash", label: "Delete this game") { asksToDelete = true }
                }
            }
            .accessibilityAddTraits(.isHeader)
    }

    private func page(boardWidth: CGFloat) -> some View {
        VStack(spacing: KPSpacing.sm) {
            facts
            MiniBoard(fen: fen, arrow: current?.uci, arrowColor: verdict?.color ?? KPColor.Brand.primary,
                      theme: player.progress.boardTheme, isFlipped: isFlipped)
                .frame(width: boardWidth)
            HStack(alignment: .firstTextBaseline) {
                Text(current.map { "Move \($0.moveNumber), \($0.color.name): \($0.notation)" } ?? "The start").kpText(.heading)
                Spacer(minLength: KPSpacing.xs)
                if let verdict { Text(verdict.label).kpText(.label, verdict.textColor) }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var facts: some View {
        HStack(spacing: KPSpacing.sm) {
            if !typeSize.isAccessibilitySize { GamePortrait(game: game, size: 64) }
            VStack(alignment: .leading, spacing: 2) {
                if game.mode == .passAndPlay { Text(game.title).kpText(.body).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.7) }
                Text(game.endingText).kpText(.label, game.outcome.ink)
                if let rule = record?.details.rule { Text(rule).kpText(.caption, KPColor.Brand.dark) }
                Text(game.playedAt.formatted(date: .abbreviated, time: .shortened)).kpText(.caption, KPColor.Text.secondary)
                Text(game.mode == .passAndPlay ? "\(game.moveCount) moves" : "You played \(game.playerColor.name)").kpText(.caption, KPColor.Text.secondary)
                if let stars = game.stars { StarRow(stars: stars, size: 16) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let accuracy = game.accuracy { AccuracyRing(value: accuracy) }
        }
        .padding(10)
        .kpCard()
        .accessibilityElement(children: .combine)
    }

    private var steps: some View {
        HStack(spacing: KPSpacing.xs) {
            step("chevron.left.2", "To the start", 0).disabled(ply == 0)
            step("chevron.left", "Previous move", ply - 1).disabled(ply == 0)
            Text("\(ply) of \(moves.count)").kpText(.label, KPColor.Text.secondary).monospacedDigit().fixedSize().frame(minWidth: 64)
            step("chevron.right", "Next move", ply + 1).disabled(ply == moves.count)
            step("chevron.right.2", "To the end", moves.count).disabled(ply == moves.count)
        }
    }

    private func step(_ icon: String, _ label: String, _ target: Int) -> some View {
        Button {
            ply = target
            HapticsService.shared.tick()
        } label: { Image(systemName: icon) }
            .buttonStyle(KPButtonStyle(look: .secondary, height: 44, sidePadding: KPSpacing.xxs))
            .accessibilityLabel(label)
    }

    private var current: PlayedMove? { moves.indices.contains(ply - 1) ? moves[ply - 1] : nil }
    private var fen: String { current?.fenAfter ?? moves.first?.fenBefore ?? "" }
    private var verdict: MoveVerdict? { record?.details.reviews.first { $0.ply == ply }?.verdict }
}
