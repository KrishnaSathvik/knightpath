import SwiftUI

/// Steps through the player's moves with the engine's note on each.
struct GameReviewView: View {
    let match: BotGameViewModel
    @State private var index = 0
    @State private var showsBest = false
    @Environment(PlayerStore.self) private var player
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            KPBackdrop()
            VStack(spacing: KPSpacing.md) {
                Text("Game Review")
                    .kpText(.title)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(alignment: .leading) { KPIconButton(systemName: "xmark", label: "Close") { dismiss() } }
                    .accessibilityAddTraits(.isHeader)
                if match.reviews.indices.contains(index) {
                    review(match.reviews[index])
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

    private func review(_ move: MoveReview) -> some View {
        VStack(spacing: KPSpacing.md) {
            chart
            MiniBoard(fen: move.fenBefore, arrow: showsBest ? move.bestUCI : move.uci,
                      arrowColor: showsBest ? KPColor.success : move.verdict.color, theme: player.progress.boardTheme,
                      isFlipped: match.playerColor == .black)
                .frame(maxWidth: 520)
            HStack(spacing: KPSpacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Move \(move.moveNumber): \(move.notation)").kpText(.heading)
                    Text(move.verdict.label).kpText(.label, move.verdict.textColor)
                }
                Spacer()
                if move.verdict != .best {
                    Button(showsBest ? "Your move" : "Show \(move.bestNotation)") { showsBest.toggle() }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(KPColor.Brand.dark)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .kpCard(KPColor.Background.lavender, radius: 12)
                }
            }
            .padding(KPSpacing.md)
            .kpCard()
            Spacer(minLength: 0)
            HStack(spacing: KPSpacing.sm) {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(.kpSecondary).disabled(index == 0).accessibilityLabel("Previous move")
                Text("\(index + 1) of \(match.reviews.count)").kpText(.label, KPColor.Text.secondary).monospacedDigit().fixedSize()
                Button { step(1) } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(.kpSecondary).disabled(index >= match.reviews.count - 1).accessibilityLabel("Next move")
            }
        }
    }

    /// Winning chance after each move. Tap a bar to jump to it.
    private var chart: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(match.reviews.indices, id: \.self) { spot in
                RoundedRectangle(cornerRadius: 2)
                    .fill(match.reviews[spot].verdict.color.opacity(spot == index ? 1 : 0.45))
                    .frame(maxWidth: 14)
                    .frame(height: 6 + 44 * match.reviews[spot].chanceAfter / 100)
                    .frame(height: 50, alignment: .bottom)
                    .contentShape(Rectangle())
                    .onTapGesture { index = spot; showsBest = false }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .kpCard(KPColor.softFill)
        .accessibilityHidden(true)
    }

    private func step(_ by: Int) {
        index = min(max(0, index + by), match.reviews.count - 1)
        showsBest = false
        HapticsService.shared.tick()
    }
}
