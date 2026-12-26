import Foundation
import Observation
import ChessKit
import KnightEngine

/// A drill the player walked away from. Saved after every move, so leaving keeps the place.
struct DrillPlace: Codable, Equatable, Sendable {
    /// Every move of this try, both sides, in long form.
    var moves: [String] = []
    var secondsLeft = 0
    var hasUsedHint = false
    var isGuided = false
    /// Tries that ran out of time or moves.
    var failedTries = 0

    var isUnderway: Bool { !moves.isEmpty }
}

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
    /// The first time through: no clock, no move limit, and an arrow for every move.
    private(set) var isGuided: Bool
    private(set) var failedTries = 0
    /// Where the player is, for saving. Called after every move and whenever the drill stops.
    @ObservationIgnored var onPlace: ((DrillPlace) -> Void)?

    @ObservationIgnored private let engine = MoveEngine()
    @ObservationIgnored private var timer: Task<Void, Never>?

    init(drill: DrillDefinition, isGuided: Bool = false, resuming place: DrillPlace? = nil) {
        self.drill = drill
        self.isGuided = place?.isUnderway == true ? place?.isGuided ?? isGuided : isGuided
        secondsLeft = drill.timeLimitSeconds ?? 0
        game = GameViewModel(fen: drill.fen)
        if let place {
            failedTries = place.failedTries
            if place.isUnderway {
                secondsLeft = drill.timeLimitSeconds == nil ? 0 : max(1, place.secondsLeft)
                hasUsedHint = place.hasUsedHint
                game.isSilent = true
                place.moves.forEach { game.play(uci: $0) }
                game.isSilent = false
                movesUsed = game.gameState.history.filter { $0.color == .white }.count
            }
        }
        game.playableSides = [.white]
        game.onMove = { [weak self] in self?.moved($0) }
        // The queen that ends the drill leaves the celebrating to the fanfare.
        game.soundForMove = { [weak self] move, isLast in .forMove(move, isLast: isLast || self?.crowns(move) == true) }
        game.onEnd = { [weak self] in self?.ended($0) }
    }

    var movesLeft: Int? { isGuided ? nil : drill.moveLimit.map { max(0, $0 - movesUsed) } }

    var canHint: Bool {
        !isGuided && outcome == nil && game.phase == .playing && game.currentPlayer == .white && !isFindingHint && hint?.showsMove != true
    }

    func showHint() async {
        guard canHint else { return }
        if var shown = hint {
            shown.showsMove = true
            hint = shown
        } else {
            guard await findHint(showsMove: false) else { return }
        }
        hasUsedHint = true
        save()
        HapticsService.shared.tick()
        liftHintedPiece()
    }

    private func findHint(showsMove: Bool) async -> Bool {
        isFindingHint = true
        defer { isFindingHint = false }
        let fen = game.gameState.fen
        let lines = await engine.analyze(fen: fen, limits: SearchLimits(depth: 16, milliseconds: 400), earlier: earlierPositions)
        guard outcome == nil, game.gameState.fen == fen, let best = lines.first else { return false }
        hint = BoardHint(uci: best.move.uci, showsMove: showsMove)
        return true
    }

    /// Also shows where the piece can go.
    private func liftHintedPiece() {
        guard game.selectedSquare == nil, let square = hint.flatMap({ Square.fromUCI($0.from) }) else { return }
        game.select(square)
    }

    /// Draws the next arrow of the guided run.
    private func guide() async {
        guard isGuided, outcome == nil, game.currentPlayer == .white, await findHint(showsMove: true) else { return }
        liftHintedPiece()
    }

    /// From the guided run to the real thing.
    func startForStars() {
        isGuided = false
        retry()
    }

    private var earlierPositions: [String] { game.gameState.history.map(\.fenBefore) }

    var place: DrillPlace {
        DrillPlace(moves: outcome == nil ? game.gameState.history.map(\.uci) : [], secondsLeft: secondsLeft,
                   hasUsedHint: hasUsedHint, isGuided: isGuided, failedTries: failedTries)
    }

    private func save() { onPlace?(place) }

    func start() {
        if outcome == nil, game.currentPlayer == .black {
            // Left before the reply came.
            Task { [weak self] in await self?.reply() }
        } else if isGuided {
            Task { [weak self] in await self?.guide() }
        }
        if isGuided { return }
        guard drill.timeLimitSeconds != nil, timer == nil, outcome == nil else { return }
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self?.tick()
            }
        }
    }

    /// Stops the clock, for good or until `start`.
    func stop() {
        timer?.cancel()
        timer = nil
    }

    /// Call when the screen or the app goes away.
    func leave() {
        stop()
        if case .passed = outcome { return }
        save()
    }

    func retry() {
        stop()
        outcome = nil
        movesUsed = 0
        secondsLeft = drill.timeLimitSeconds ?? 0
        hint = nil
        hasUsedHint = false
        game.apply(.reset())
        save()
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
        defer { if outcome == nil { save() } }
        if crowns(move) {
            finish(.passed(stars: stars))
            return
        }
        if game.gameState.result != nil { return }
        if move.color == .white {
            if !isGuided, let limit = drill.moveLimit, movesUsed >= limit {
                finish(.failed("Out of moves. One more try?"))
                return
            }
            Task { [weak self] in await self?.reply() }
        }
    }

    /// Three stars are for passing without help, the same as in a match.
    private var stars: Int {
        isGuided ? 1 : min(hasUsedHint ? 2 : 3, DrillCatalog.stars(for: drill, movesUsed: movesUsed, secondsLeft: secondsLeft))
    }

    private func crowns(_ move: PlayedMove) -> Bool { drill.goal == .promote && move.color == .white && move.uci.count == 5 }

    private func reply() async {
        let fen = game.gameState.fen
        let lines = await engine.analyze(fen: fen, limits: SearchLimits(depth: 10, milliseconds: 250))
        guard outcome == nil, game.gameState.fen == fen, let best = lines.first else { return }
        game.play(uci: best.move.uci)
        await guide()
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
        if case .passed = result {
            SoundService.shared.playEnding(.win)
        } else {
            failedTries += 1
            save()
            HapticsService.shared.rigid()
        }
    }
}
