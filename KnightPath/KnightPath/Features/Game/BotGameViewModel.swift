import Foundation
import ChessKit

@Observable
final class BotGameViewModel {
    private(set) var gameViewModel: GameViewModel
    private(set) var bot: BotDefinition
    private(set) var playerColor: PieceColor
    
    private(set) var isThinking = false
    private(set) var currentTaunt: String?
    
    let hintSystem: HintSystem
    private let accuracyTracker: AccuracyTracker
    
    private var engine: StockfishEngine?
    private var botTask: Task<Void, Never>?
    
    init(bot: BotDefinition, playerColor: PieceColor = .white) {
        self.bot = bot
        self.playerColor = playerColor
        self.gameViewModel = GameViewModel()
        self.hintSystem = HintSystem(maxHints: 3)
        self.accuracyTracker = AccuracyTracker()
        self.engine = StockfishEngine()
        
        Task {
            try? await engine?.start()
            try? await engine?.newGame()
            
            if playerColor == .black {
                await makeBotMove()
            }
        }
    }
    
    func selectSquare(_ square: Square) {
        guard !isThinking,
              gameViewModel.phase == .playing,
              gameViewModel.gameState.currentPlayer == playerColor else {
            return
        }
        
        gameViewModel.selectSquare(square)
    }
    
    func attemptMove(from: Square, to: Square) {
        guard !isThinking else { return }
        
        let movesBefore = gameViewModel.gameState.moveHistory.count
        gameViewModel.attemptMove(from: from, to: to)
        let movesAfter = gameViewModel.gameState.moveHistory.count
        
        if movesAfter > movesBefore {
            checkForTaunt(event: .capture)
            
            Task {
                await recordPlayerAccuracyIfPossible()
                await makeBotMove()
            }
        }
    }
    
    /// BoardView talks to GameViewModel directly — detect player plies and reply.
    func handleExternalMoveIfNeeded() async {
        guard !isThinking,
              case .playing = gameViewModel.phase,
              gameViewModel.gameState.currentPlayer != playerColor else {
            return
        }
        await recordPlayerAccuracyIfPossible()
        await makeBotMove()
    }
    
    private func recordPlayerAccuracyIfPossible() async {
        guard let engine,
              let lastMove = gameViewModel.gameState.moveHistory.last else { return }
        
        do {
            let candidates = try await engine.analyze(
                position: gameViewModel.gameState.position,
                multiPV: 1,
                depth: 10,
                moveTime: 300
            )
            let bestEval = candidates.first?.centipawns ?? 0
            await accuracyTracker.recordMove(
                moveNumber: gameViewModel.gameState.moveHistory.count,
                move: lastMove,
                engineEval: -bestEval,
                bestMove: nil,
                bestEval: 0
            )
        } catch {
            // Skip accuracy sample when engine unavailable
        }
    }
    
    func requestHint() async {
        guard hintSystem.canUseHint(),
              gameViewModel.phase == .playing,
              gameViewModel.gameState.currentPlayer == playerColor else {
            return
        }
        
        guard let engine = engine else { return }
        
        do {
            let candidates = try await engine.analyze(
                position: gameViewModel.gameState.position,
                multiPV: 1,
                depth: 15,
                moveTime: 1000
            )
            
            guard let best = candidates.first,
                  let fromSquare = Square.fromUCI(best.from),
                  let toSquare = Square.fromUCI(best.to) else {
                return
            }
            
            hintSystem.showHint(from: fromSquare, to: toSquare, evaluation: best.evaluation)
        } catch {
            print("Hint request failed: \(error)")
        }
    }
    
    func resign() {
        gameViewModel.resign()
        checkForTaunt(event: .win)
    }
    
    func reset() {
        botTask?.cancel()
        gameViewModel.reset()
        hintSystem.reset()
        
        Task {
            await accuracyTracker.reset()
            try? await engine?.newGame()
            
            if playerColor == .black {
                await makeBotMove()
            }
        }
    }
    
    func getAccuracy() async -> Double {
        await accuracyTracker.getAccuracy()
    }
    
    private func makeBotMove() async {
        guard case .playing = gameViewModel.phase,
              gameViewModel.gameState.currentPlayer != playerColor else {
            return
        }
        
        isThinking = true
        
        let thinkingTime = Double.random(in: bot.thinkingDelay)
        try? await Task.sleep(for: .seconds(thinkingTime))
        
        guard let engine = engine else {
            isThinking = false
            return
        }
        
        do {
            let moveTime = Int.random(in: bot.moveTimeRange)
            let candidates = try await engine.analyze(
                position: gameViewModel.gameState.position,
                multiPV: bot.multiPV,
                depth: bot.skillLevel,
                moveTime: moveTime
            )
            
            guard let selectedCandidate = bot.selectMove(
                from: candidates,
                position: gameViewModel.gameState.position
            ) else {
                isThinking = false
                return
            }
            
            if let fromSquare = Square.fromUCI(selectedCandidate.from),
               let toSquare = Square.fromUCI(selectedCandidate.to) {
                
                await MainActor.run {
                    gameViewModel.apply(.play(from: fromSquare, to: toSquare))
                }
                
                if gameViewModel.gameState.isCheck {
                    checkForTaunt(event: .check)
                }
                
                if case .over = gameViewModel.phase {
                    checkForTaunt(event: .lose)
                }
            }
        } catch {
            // Legal-move fallback when engine binary is unavailable
            if let move = gameViewModel.gameState.allLegalMoves().randomElement() {
                await MainActor.run {
                    gameViewModel.apply(.play(from: move.from, to: move.to))
                }
            }
        }
        
        isThinking = false
    }
    
    func reviewItems() async -> [MoveReviewItem] {
        let analyses = await accuracyTracker.getMoveAnalyses()
        return analyses.map { analysis in
            MoveReviewItem(
                plyIndex: analysis.moveNumber,
                sanLabel: "\(analysis.actualMove.start)\(analysis.actualMove.end)",
                classification: "\(analysis.classification)",
                centipawnLoss: max(0, analysis.centipawnLoss),
                fenBefore: nil
            )
        }
    }
    
    func bestAndWorstLabels() async -> (best: String?, worst: String?, bestPly: Int?, worstPly: Int?) {
        let best = await accuracyTracker.getBestMove()
        let worst = await accuracyTracker.getWorstMove()
        let bestLabel = best.map { "\($0.actualMove.start)\($0.actualMove.end)" }
        let worstLabel = worst.map { "\($0.actualMove.start)\($0.actualMove.end)" }
        return (bestLabel, worstLabel, best?.moveNumber, worst?.moveNumber)
    }
    
    private func checkForTaunt(event: TauntEvent) {
        guard let taunt = bot.randomTaunt(for: event) else { return }
        
        currentTaunt = taunt
        
        Task {
            try? await Task.sleep(for: .seconds(3))
            await MainActor.run {
                if self.currentTaunt == taunt {
                    self.currentTaunt = nil
                }
            }
        }
    }
    
    func persistInterruptedGame() {
        let history = gameViewModel.gameState.moveHistory.map {
            "\($0.start.notation)\($0.end.notation)"
        }
        GameStateManager.saveGame(
            position: gameViewModel.gameState.position,
            botId: bot.id,
            playerColor: playerColor,
            moveHistory: history
        )
    }
    
    deinit {
        botTask?.cancel()
        Task {
            await engine?.stop()
        }
    }
}
