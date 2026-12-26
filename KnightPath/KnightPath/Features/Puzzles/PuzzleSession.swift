import Foundation
import Observation
import ChessKit

/// Plays one puzzle: checks the player's moves against the solution and plays the replies.
@MainActor
@Observable
final class PuzzleSession {
    enum Status: Equatable {
        case yourMove, correct, wrong, solved
    }

    let puzzle: PuzzleDefinition
    let game: GameViewModel
    private(set) var status = Status.yourMove
    private(set) var hadMiss = false
    /// Goes up on every wrong move, so the board can shake.
    private(set) var missCount = 0
    /// The first press lights the piece, the second shows its move. Stays through wrong moves.
    private(set) var hint: BoardHint?
    /// Green or red on the square the player's piece landed on.
    private(set) var mark: BoardMark?

    @ObservationIgnored var onMiss: (() -> Void)?
    @ObservationIgnored private var step = 0
    @ObservationIgnored private var replying = false
    @ObservationIgnored private let replyDelay: Duration

    init(puzzle: PuzzleDefinition, replyDelay: Duration = .milliseconds(550)) {
        self.puzzle = puzzle
        self.replyDelay = replyDelay
        game = GameViewModel(fen: puzzle.fen)
        game.playableSides = [puzzle.playerIsWhite ? .white : .black]
        game.soundForMove = { [weak self] in self?.sound(for: $0, isLast: $1) ?? .forMove($0, isLast: $1) }
        game.onMove = { [weak self] in self?.played($0) }
    }

    var isSolved: Bool { status == .solved }

    /// After a correct move the next step is the reply, not the player's move.
    var canHint: Bool { !isSolved && status != .correct && hint?.showsMove != true && puzzle.solution.indices.contains(step) }

    func showHint() {
        guard canHint else { return }
        status = .yourMove
        hint = BoardHint(uci: puzzle.solution[step], showsMove: hint != nil)
        liftHintedPiece()
        recordMiss()
    }

    /// Picks the piece up, so the board also shows where it can go.
    private func liftHintedPiece() {
        guard let hint, let square = Square.fromUCI(hint.from) else { return }
        game.select(square)
    }

    private func recordMiss() {
        guard !hadMiss else { return }
        hadMiss = true
        onMiss?()
    }

    private func played(_ move: PlayedMove) {
        guard !replying, !isSolved else { return }
        // Any checkmate solves a mating puzzle, even when the book names another.
        let mates = move.notation.hasSuffix("#")
        guard move.uci == puzzle.solution[step] || mates else {
            status = .wrong
            missCount += 1
            recordMiss()
            HapticsService.shared.rigid()
            mark = BoardMark(square: move.to.notation, isRight: false)
            game.isLocked = true
            Task { [weak self] in
                // Twice as long as a reply, so the red square can sink in.
                try? await Task.sleep(for: (self?.replyDelay ?? .zero) * 2)
                self?.takeBackMiss()
            }
            return
        }
        hint = nil
        mark = BoardMark(square: move.to.notation, isRight: true)
        step += 1
        if mates || step >= puzzle.solution.count {
            solve()
            return
        }
        status = .correct
        game.isLocked = true
        let reply = puzzle.solution[step]
        Task { [weak self] in
            try? await Task.sleep(for: self?.replyDelay ?? .zero)
            self?.answer(reply)
        }
    }

    private func takeBackMiss() {
        mark = nil
        game.apply(.undo)
        game.isLocked = false
        liftHintedPiece()
    }

    private func answer(_ reply: String) {
        mark = nil
        replying = true
        game.play(uci: reply)
        replying = false
        step += 1
        game.isLocked = false
        if step >= puzzle.solution.count { solve() } else { status = .yourMove }
    }

    private func solve() {
        status = .solved
        game.isLocked = true
        SoundService.shared.playEnding(.puzzle)
        HapticsService.shared.checkmate()
    }

    /// Asked before the move is judged: a dull tap for a wrong one, plain wood for the one that solves it.
    private func sound(for move: PlayedMove, isLast: Bool) -> SoundCue {
        let isRight = replying || isSolved || move.uci == puzzle.solution[step] || move.notation.hasSuffix("#")
        guard isRight else { return .wrong }
        return .forMove(move, isLast: isLast || step + 1 >= puzzle.solution.count)
    }
}
