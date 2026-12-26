import Foundation
import Observation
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
        if move.color == .white { movesUsed += 1 }
        if crowns(move) {
            finish(.passed(stars: DrillCatalog.stars(for: drill, movesUsed: movesUsed, secondsLeft: secondsLeft)))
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
            finish(.passed(stars: DrillCatalog.stars(for: drill, movesUsed: movesUsed, secondsLeft: secondsLeft)))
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
