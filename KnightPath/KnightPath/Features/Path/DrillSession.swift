import Foundation
import Observation
import ChessKit
import KnightEngine

/// Runs a drill: the clock, the move allowance and a stubborn defender.
@MainActor
@Observable
final class DrillSession {
    enum Outcome: Equatable {
        case passed(stars: Int)
        case failed(String)
    }

    let drill: DrillDefinition
    let game: GameViewModel
    private(set) var movesUsed = 0
    private(set) var secondsLeft: Int
    private(set) var outcome: Outcome?
    /// The first press lights the piece, the second shows its move.
    private(set) var hint: BoardHint?
    private(set) var isFindingHint = false
    private(set) var hasUsedHint = false

    @ObservationIgnored private let engine = MoveEngine()
    @ObservationIgnored private var timer: Task<Void, Never>?

    init(drill: DrillDefinition) {
        self.drill = drill
        secondsLeft = drill.timeLimitSeconds ?? 0
        game = GameViewModel(fen: drill.fen)
        game.playableSides = [.white]
        game.onMove = { [weak self] in self?.moved($0) }
        // The queen that ends the drill leaves the celebrating to the fanfare.
        game.soundForMove = { [weak self] move, isLast in .forMove(move, isLast: isLast || self?.crowns(move) == true) }
        game.onEnd = { [weak self] in self?.ended($0) }
    }

    var movesLeft: Int? { drill.moveLimit.map { max(0, $0 - movesUsed) } }

    var canHint: Bool {
        outcome == nil && game.phase == .playing && game.currentPlayer == .white && !isFindingHint && hint?.showsMove != true
    }

    func showHint() async {
        guard canHint else { return }
        if var shown = hint {
            shown.showsMove = true
            hint = shown
        } else {
            isFindingHint = true
            defer { isFindingHint = false }
            let fen = game.gameState.fen
            let lines = await engine.analyze(fen: fen, limits: SearchLimits(depth: 16, milliseconds: 400), earlier: earlierPositions)
            guard outcome == nil, game.gameState.fen == fen, let best = lines.first else { return }
            hint = BoardHint(uci: best.move.uci, showsMove: false)
        }
        hasUsedHint = true
        HapticsService.shared.tick()
        // Also shows where the piece can go.
        if let square = hint.flatMap({ Square.fromUCI($0.from) }) { game.select(square) }
    }

    private var earlierPositions: [String] { game.gameState.history.map(\.fenBefore) }

    func start() {
        guard drill.timeLimitSeconds != nil, timer == nil, outcome == nil else { return }
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self?.tick()
            }
        }
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    func retry() {
        stop()
        outcome = nil
        movesUsed = 0
        secondsLeft = drill.timeLimitSeconds ?? 0
        hint = nil
        hasUsedHint = false
        game.apply(.reset())
        start()
    }

    private func tick() {
        guard outcome == nil else { return }
        secondsLeft -= 1
        if LowTime.seconds.contains(secondsLeft) { SoundService.shared.play(.clock) }
        if secondsLeft <= 0 { finish(.failed("Time's up. So close!")) }
    }

    private func moved(_ move: PlayedMove) {
        guard outcome == nil else { return }
        hint = nil
        if move.color == .white { movesUsed += 1 }
        if crowns(move) {
            finish(.passed(stars: stars))
            return
        }
        if game.gameState.result != nil { return }
        if move.color == .white {
            if let limit = drill.moveLimit, movesUsed >= limit {
                finish(.failed("Out of moves. One more try?"))
                return
            }
            Task { [weak self] in await self?.reply() }
        }
    }

    /// Three stars are for passing without help, the same as in a match.
    private var stars: Int {
        min(hasUsedHint ? 2 : 3, DrillCatalog.stars(for: drill, movesUsed: movesUsed, secondsLeft: secondsLeft))
    }

    private func crowns(_ move: PlayedMove) -> Bool { drill.goal == .promote && move.color == .white && move.uci.count == 5 }

    private func reply() async {
        let fen = game.gameState.fen
        let lines = await engine.analyze(fen: fen, limits: SearchLimits(depth: 10, milliseconds: 250))
        guard outcome == nil, game.gameState.fen == fen, let best = lines.first else { return }
        game.play(uci: best.move.uci)
    }

    private func ended(_ result: GameResult) {
        guard outcome == nil else { return }
        switch result {
        case .checkmate(winner: .white):
            finish(.passed(stars: stars))
        case .draw(.stalemate):
            finish(.failed("Stalemate! Leave the king a square until you're ready."))
        default:
            finish(.failed("That's a draw. Try again."))
        }
    }

    private func finish(_ result: Outcome) {
        stop()
        outcome = result
        game.isLocked = true
        if case .passed = result { SoundService.shared.playEnding(.win) } else { HapticsService.shared.rigid() }
    }
}
