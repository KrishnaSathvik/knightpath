import Foundation
import Observation

struct PassAndPlaySetup: Codable, Equatable, Sendable {
    var white = "Player One"
    var black = "Player Two"
    /// Minutes per side; nil means no clock.
    var minutes: Int? = 10
    var flipsEachTurn = true

    /// Without stray spaces or empty names.
    var cleaned: PassAndPlaySetup {
        var copy = self
        copy.white = white.trimmingCharacters(in: .whitespaces)
        copy.black = black.trimmingCharacters(in: .whitespaces)
        if copy.white.isEmpty { copy.white = "Player One" }
        if copy.black.isEmpty { copy.black = "Player Two" }
        return copy
    }

    func name(_ side: PieceColor) -> String { side == .white ? white : black }
}

/// A game between two people on one phone: the board, both clocks and saving. It never pays.
@MainActor
@Observable
final class PassAndPlayMatch {
    let setup: PassAndPlaySetup
    let game: GameViewModel
    let clock: GameClock
    var isFlipped: Bool

    @ObservationIgnored var onTurn: (() -> Void)?
    @ObservationIgnored var onEnd: ((GameResult) -> Void)?
    /// Puts the finished game in the history.
    @ObservationIgnored var keep: ((GameRecord) -> Void)?
    @ObservationIgnored private var gameID = UUID()
    @ObservationIgnored private let shelf: GameShelf
    /// Whether the saved two-player game is this one, and not an earlier one.
    @ObservationIgnored private var ownsSave: Bool

    init(setup: PassAndPlaySetup, resuming saved: SavedGame? = nil, shelf: GameShelf = .standard) {
        let setup = saved?.setup ?? setup
        self.setup = setup
        self.shelf = shelf
        ownsSave = saved != nil
        game = GameViewModel()
        clock = GameClock(limit: setup.minutes.map { TimeInterval($0 * 60) }, used: saved?.secondsUsed ?? [])
        isFlipped = saved?.isFlipped ?? false
        if let saved {
            game.isSilent = true
            saved.moves.forEach { game.play(uci: $0) }
            game.isSilent = false
            if setup.flipsEachTurn { isFlipped = game.currentPlayer == .black }
        }
        game.onMove = { [weak self] in self?.moved($0) }
        game.onEnd = { [weak self] in self?.ended($0) }
        clock.onFlag = { [weak self] in self?.game.apply(.flagFell($0)) }
    }

    /// Call when the screen appears, and when the app comes back to it.
    func start() {
        guard !game.phase.isOver else { return }
        clock.start(game.currentPlayer)
    }

    /// Call when the screen or the app goes away.
    func leave() {
        clock.pause()
        save()
    }

    func undo() {
        guard game.canUndo, !game.phase.isOver else { return }
        game.apply(.undo)
        clock.start(game.currentPlayer)
        save()
    }

    /// The same two players, from the start.
    func again() {
        gameID = UUID()
        game.apply(.reset())
        clock.reset()
        isFlipped = false
        ownsSave = false
        start()
    }

    /// Throws the game away. Nobody wins.
    func abandon() {
        clock.pause()
        if ownsSave { shelf.clear(.passAndPlay) }
        ownsSave = false
        isAbandoned = true
    }

    @ObservationIgnored private var isAbandoned = false

    private func moved(_ move: PlayedMove) {
        clock.start(move.color.opposite)
        if game.gameState.result == nil { save() }
        onTurn?()
    }

    private func ended(_ result: GameResult) {
        clock.pause()
        if ownsSave { shelf.clear(.passAndPlay) }
        ownsSave = false
        let moves = game.gameState.history.map(\.uci)
        if moves.count >= 2 {
            keep?(GameRecord(summary: GameSummary(id: gameID, mode: .passAndPlay, setup: setup, ending: result.code, halfMoves: moves.count),
                             details: GameRecord.Details(moves: moves)))
        }
        onEnd?(result)
    }

    private func save() {
        guard !game.phase.isOver, !isAbandoned else { return }
        let moves = game.gameState.history.map(\.uci)
        guard !moves.isEmpty else {
            // Everything was taken back, so there is nothing left to keep.
            if ownsSave { shelf.clear(.passAndPlay) }
            return
        }
        ownsSave = true
        shelf.save(SavedGame(mode: .passAndPlay, moves: moves, secondsUsed: [clock.used[.white] ?? 0, clock.used[.black] ?? 0],
                             isFlipped: isFlipped, setup: setup))
    }
}
