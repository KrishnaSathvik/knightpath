import SwiftUI
import ChessKit
import SwiftData

struct PuzzlePlayerView: View {
    let puzzle: PuzzleDefinition
    let onSolved: (_ firstTry: Bool) -> Void
    let onExit: () -> Void
    
    @State private var viewModel: PuzzlePlayerViewModel
    @State private var shakeOffset: CGFloat = 0
    
    init(puzzle: PuzzleDefinition, onSolved: @escaping (_ firstTry: Bool) -> Void, onExit: @escaping () -> Void) {
        self.puzzle = puzzle
        self.onSolved = onSolved
        self.onExit = onExit
        _viewModel = State(initialValue: PuzzlePlayerViewModel(puzzle: puzzle))
    }
    
    var body: some View {
        ZStack {
            KPColor.Background.soft.ignoresSafeArea()
            
            VStack(spacing: KPSpacing.lg) {
                header
                
                BoardView(viewModel: viewModel.gameViewModel)
                    .padding(.horizontal, KPSpacing.md)
                    .offset(x: shakeOffset)
                
                statusCard
                
                if viewModel.isSolved {
                    KPButton("Continue", style: .primary) {
                        onSolved(viewModel.solvedOnFirstTry)
                    }
                    .padding(.horizontal, KPSpacing.lg)
                }
            }
            .padding(.vertical, KPSpacing.lg)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onExit) {
                    HStack(spacing: KPSpacing.xs) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .foregroundColor(KPColor.Brand.primary)
                }
            }
        }
        .onChange(of: viewModel.shouldShake) { _, shouldShake in
            guard shouldShake else { return }
            shakeBoard()
            viewModel.clearShake()
        }
    }
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(puzzle.themes.first?.capitalized ?? "Puzzle")
                    .font(KPFont.displaySmall())
                    .foregroundColor(KPColor.Text.primary)
                
                Text("Rating \(puzzle.rating)")
                    .font(KPFont.captionLarge())
                    .foregroundColor(KPColor.Text.secondary)
            }
            
            Spacer()
            
            Text(viewModel.sideToMoveLabel)
                .font(KPFont.bodySmall())
                .fontWeight(.semibold)
                .foregroundColor(KPColor.Brand.primary)
                .padding(.horizontal, KPSpacing.sm)
                .padding(.vertical, KPSpacing.xxs)
                .background(Capsule().fill(KPColor.Brand.primary.opacity(0.15)))
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private var statusCard: some View {
        KPCard(background: .white) {
            HStack {
                Image(systemName: viewModel.statusIcon)
                    .foregroundColor(viewModel.statusColor)
                
                Text(viewModel.statusMessage)
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.primary)
                
                Spacer()
            }
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private func shakeBoard() {
        HapticsService.shared.rigid()
        withAnimation(.default) {
            shakeOffset = 12
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.default) { shakeOffset = -12 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.default) { shakeOffset = 8 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(.default) { shakeOffset = 0 }
        }
    }
}

@Observable
final class PuzzlePlayerViewModel {
    let puzzle: PuzzleDefinition
    let gameViewModel: GameViewModel
    
    private(set) var solutionIndex = 0
    private(set) var isSolved = false
    private(set) var solvedOnFirstTry = true
    private(set) var shouldShake = false
    private(set) var statusMessage = "Find the best move"
    private(set) var statusIcon = "lightbulb.fill"
    private(set) var statusColor = KPColor.Brand.primary
    
    private var awaitingAutoReply = false
    
    init(puzzle: PuzzleDefinition) {
        self.puzzle = puzzle
        self.gameViewModel = GameViewModel(fen: puzzle.fen)
        
        // Hook board selections through a thin observer pattern via BoardView binding.
        // BoardView calls GameViewModel.selectSquare; we wrap by polling move history.
    }
    
    var sideToMoveLabel: String {
        gameViewModel.gameState.currentPlayer == .white ? "White to move" : "Black to move"
    }
    
    func clearShake() {
        shouldShake = false
    }
    
    /// Called after each successful player interaction cycle.
    func handleBoardInteraction() {
        guard !isSolved, !awaitingAutoReply else { return }
        
        let history = gameViewModel.gameState.moveHistory
        guard !history.isEmpty else { return }
        
        // Only evaluate when a new ply was added since last solution step.
        let expectedPlyCount = solutionIndex + 1
        // Player moves are every even index in full solution when solution includes replies,
        // but our catalog stores the full line including auto-replies.
        // We compare only the latest move against the next expected UCI in the solution.
        
        guard solutionIndex < puzzle.solution.count else { return }
        
        let expected = puzzle.solution[solutionIndex].lowercased()
        let lastMove = history[history.count - 1]
        let actual = "\(lastMove.start.notation)\(lastMove.end.notation)".lowercased()
        
        // Ignore auto-reply plies already applied
        let playerMoveCount = playerPlyCount(in: history)
        let expectedPlayerIndex = playerSolutionIndices().firstIndex(of: solutionIndex) ?? -1
        _ = (playerMoveCount, expectedPlayerIndex)
        
        // Re-sync: find if latest move matches next expected solution move
        if actual == expected || actual.hasPrefix(String(expected.prefix(4))) {
            statusMessage = "Correct!"
            statusIcon = "checkmark.circle.fill"
            statusColor = KPColor.success
            HapticsService.shared.move()
            SoundService.shared.puzzleSolve()
            
            solutionIndex += 1
            
            if solutionIndex >= puzzle.solution.count {
                finishSolved()
                return
            }
            
            // Auto-play opponent reply if next solution move is theirs
            Task { @MainActor in
                await playAutoReplyIfNeeded()
            }
        } else {
            // Wrong move — undo and shake
            solvedOnFirstTry = false
            shouldShake = true
            statusMessage = "Not quite — try again"
            statusIcon = "xmark.circle.fill"
            statusColor = KPColor.danger
            gameViewModel.applyUndo()
        }
    }
    
    private func playAutoReplyIfNeeded() async {
        guard solutionIndex < puzzle.solution.count else {
            finishSolved()
            return
        }
        
        awaitingAutoReply = true
        try? await Task.sleep(for: .milliseconds(350))
        
        let uci = puzzle.solution[solutionIndex].lowercased()
        guard uci.count >= 4,
              let from = Square.fromUCI(String(uci.prefix(2))),
              let to = Square.fromUCI(String(uci.dropFirst(2).prefix(2))) else {
            awaitingAutoReply = false
            finishSolved()
            return
        }
        
        gameViewModel.apply(.play(from: from, to: to))
        solutionIndex += 1
        awaitingAutoReply = false
        
        if solutionIndex >= puzzle.solution.count {
            finishSolved()
        } else {
            statusMessage = "Your move"
            statusIcon = "lightbulb.fill"
            statusColor = KPColor.Brand.primary
        }
    }
    
    private func finishSolved() {
        isSolved = true
        statusMessage = solvedOnFirstTry ? "Perfect — first try!" : "Solved!"
        statusIcon = "star.fill"
        statusColor = KPColor.Accent.gold
        HapticsService.shared.checkmate()
    }
    
    private func playerSolutionIndices() -> [Int] {
        // Player moves are indices 0, 2, 4... in the solution line
        stride(from: 0, to: puzzle.solution.count, by: 2).map { $0 }
    }
    
    private func playerPlyCount(in history: [Move]) -> Int {
        // After auto-replies, odd history length means player just moved
        (history.count + 1) / 2
    }
}

/// Wrapper that observes move attempts for puzzle validation.
struct PuzzleBoardHost: View {
    @Bindable var viewModel: PuzzlePlayerViewModel
    
    var body: some View {
        BoardView(viewModel: viewModel.gameViewModel)
            .onChange(of: viewModel.gameViewModel.gameState.moveHistory.count) { oldCount, newCount in
                if newCount > oldCount {
                    viewModel.handleBoardInteraction()
                }
            }
    }
}
