import SwiftUI
import ChessKit

struct DrillGameView: View {
    let drill: DrillDefinition
    let onFinished: (Int) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: GameViewModel
    @State private var secondsRemaining: Int
    @State private var playerPlies = 0
    @State private var finished = false
    @State private var resultStars = 0
    @State private var statusText: String
    
    init(drill: DrillDefinition, onFinished: @escaping (Int) -> Void) {
        self.drill = drill
        self.onFinished = onFinished
        _viewModel = State(initialValue: GameViewModel(fen: drill.fen))
        _secondsRemaining = State(initialValue: drill.timeLimitSeconds ?? 0)
        _statusText = State(initialValue: drill.objective)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: KPSpacing.lg) {
                header
                
                BoardView(viewModel: viewModel)
                    .padding(.horizontal, KPSpacing.md)
                    .onChange(of: viewModel.gameState.moveHistory.count) { oldCount, newCount in
                        guard newCount > oldCount else { return }
                        handlePly()
                    }
                
                Text(statusText)
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                if finished {
                    KPButton("Collect \(resultStars)★", style: .primary) {
                        onFinished(resultStars)
                        dismiss()
                    }
                    .padding(.horizontal, KPSpacing.xl)
                } else {
                    HStack {
                        KPButton("Resign", style: .secondary) {
                            finish(stars: 0, message: "Drill abandoned")
                        }
                        KPButton("Hint", style: .secondary) {
                            statusText = "Look for checks and forcing moves."
                        }
                    }
                    .padding(.horizontal, KPSpacing.lg)
                }
            }
            .padding(.vertical, KPSpacing.md)
            .navigationTitle(drill.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear { startTimerIfNeeded() }
        }
    }
    
    private var header: some View {
        HStack {
            AssetPlaceholder("pathy-teach", systemIcon: "stopwatch", size: 40)
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(drill.objective)
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.Text.primary)
                if let limit = drill.moveLimit {
                    Text("Moves left: \(max(0, limit - playerPlies))")
                        .font(KPFont.captionLarge())
                        .foregroundColor(KPColor.Text.secondary)
                }
            }
            Spacer()
            if drill.timeLimitSeconds != nil {
                Text("\(secondsRemaining)s")
                    .font(KPFont.displaySmall())
                    .foregroundColor(secondsRemaining <= 10 ? KPColor.danger : KPColor.Brand.primary)
                    .accessibilityLabel("\(secondsRemaining) seconds remaining")
            }
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private func handlePly() {
        guard !finished else { return }
        
        // Count only player plies (odd/even depending on side to move at start).
        let playerColor: PieceColor = drill.playerIsWhite ? .white : .black
        let previousMover = viewModel.gameState.currentPlayer.opposite
        if previousMover == playerColor {
            playerPlies += 1
        }
        
        if case .over(let result) = viewModel.phase {
            switch result {
            case .checkmate(let winner) where winner == playerColor:
                let stars = starsForSuccess()
                finish(stars: stars, message: "Checkmate! \(stars)★")
            case .checkmate:
                finish(stars: 0, message: "You were checkmated")
            case .stalemate, .draw:
                finish(stars: 0, message: "Draw — try again for mate")
            case .resignation:
                finish(stars: 0, message: "Resigned")
            }
            return
        }
        
        if let limit = drill.moveLimit, playerPlies >= limit {
            finish(stars: 0, message: "Out of moves")
            return
        }
        
        // Simple bot reply for endgame drills when it's not the player's turn.
        if viewModel.gameState.currentPlayer != playerColor,
           case .playing = viewModel.phase {
            Task { await playWeakReply() }
        }
    }
    
    private func playWeakReply() async {
        try? await Task.sleep(for: .milliseconds(400))
        guard !finished, case .playing = viewModel.phase else { return }
        if let move = viewModel.gameState.allLegalMoves().randomElement() {
            await MainActor.run {
                viewModel.apply(.play(from: move.from, to: move.to))
            }
        }
    }
    
    private func starsForSuccess() -> Int {
        if let limit = drill.moveLimit {
            let remaining = max(0, limit - playerPlies)
            if remaining >= limit / 2 { return 3 }
            if remaining >= 1 { return 2 }
            return 1
        }
        if let total = drill.timeLimitSeconds {
            let ratio = Double(secondsRemaining) / Double(total)
            if ratio >= 0.5 { return 3 }
            if ratio >= 0.2 { return 2 }
            return 1
        }
        return 2
    }
    
    private func finish(stars: Int, message: String) {
        finished = true
        resultStars = stars
        statusText = message
        if stars > 0 {
            HapticsService.shared.checkmate()
            SoundService.shared.victory()
        } else {
            HapticsService.shared.rigid()
        }
    }
    
    private func startTimerIfNeeded() {
        guard drill.timeLimitSeconds != nil else { return }
        Task {
            while !finished, secondsRemaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                await MainActor.run {
                    guard !finished else { return }
                    secondsRemaining -= 1
                    if secondsRemaining <= 0 {
                        finish(stars: 0, message: "Time’s up")
                    }
                }
            }
        }
    }
}
