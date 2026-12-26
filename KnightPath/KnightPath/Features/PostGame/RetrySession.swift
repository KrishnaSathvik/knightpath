import ChessKit
import Foundation
import KnightEngine
import Observation

/// Another go at a move from the game: find the better one, or one just as good.
@MainActor
@Observable
final class RetrySession {
    enum Status: Equatable {
        case yourMove, checking, wrong
        /// True when it was the engine's own choice.
        case right(isBest: Bool)
    }

    let review: MoveReview
    let game: GameViewModel
    private(set) var status = Status.yourMove
    private(set) var hint: BoardHint?
    private(set) var mark: BoardMark?
    private(set) var missCount = 0

    @ObservationIgnored private let engine = MoveEngine()
    @ObservationIgnored private let takeBackDelay: Duration

    init(review: MoveReview, takeBackDelay: Duration = .milliseconds(1100)) {
        self.review = review
        self.takeBackDelay = takeBackDelay
        game = GameViewModel(fen: review.fenBefore)
        game.playableSides = [game.currentPlayer]
        game.onMove = { [weak self] move in
            self?.game.isLocked = true
            self?.status = .checking
            Task { await self?.judge(move) }
        }
    }

    var isDone: Bool { if case .right = status { return true } else { return false } }
    var canHint: Bool { status == .yourMove && hint?.showsMove != true || status == .wrong && !game.isLocked && hint?.showsMove != true }

    /// The first press lights the piece, the second shows its move.
    func showHint() {
        guard canHint else { return }
        status = .yourMove
        hint = BoardHint(uci: review.bestUCI, showsMove: hint != nil)
        lift()
        HapticsService.shared.tick()
    }

    private func judge(_ move: PlayedMove) async {
        if move.uci == review.bestUCI || move.notation.hasSuffix("#") { return pass(move, isBest: true) }
        if move.uci != review.uci {
            let lines = await engine.analyze(fen: move.fenAfter, limits: SearchLimits(depth: 12, milliseconds: 400))
            let after = lines.first.map { AccuracyMath.winChance(centipawns: -$0.centipawns) } ?? 50
            if AccuracyMath.verdict(before: review.chanceBefore, after: after, playedBest: false) == .good { return pass(move, isBest: false) }
        }
        status = .wrong
        missCount += 1
        mark = BoardMark(square: move.to.notation, isRight: false)
        SoundService.shared.play(.wrong)
        HapticsService.shared.rigid()
        try? await Task.sleep(for: takeBackDelay)
        mark = nil
        game.apply(.undo)
        game.isLocked = false
        lift()
    }

    private func pass(_ move: PlayedMove, isBest: Bool) {
        hint = nil
        mark = BoardMark(square: move.to.notation, isRight: true)
        status = .right(isBest: isBest)
        SoundService.shared.play(.puzzle)
        HapticsService.shared.checkmate()
    }

    private func lift() {
        guard let hint, let square = Square.fromUCI(hint.from) else { return }
        game.select(square)
    }
}
