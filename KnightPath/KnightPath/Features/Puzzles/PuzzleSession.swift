import Foundation
import Observation
import ChessKit

/// Plays one puzzle: checks the player's moves against the solution and plays the replies.
@MainActor
@Observable
final class PuzzleSession {
    enum Status: Equatable {
        /// The opponent's last move is about to be shown.
        case opening
        case yourMove, correct, wrong, solved
    }

    let puzzle: PuzzleDefinition
    let game: GameViewModel
    /// The first puzzle for a new idea: the arrow is always drawn and nothing counts as a miss.
    let isGuided: Bool
    private(set) var status = Status.yourMove
    private(set) var hadMiss: Bool
    /// Goes up on every wrong move, so the board can shake.
    private(set) var missCount = 0
    /// The first press lights the piece, the second shows its move. Stays through wrong moves.
    private(set) var hint: BoardHint?
    /// Green or red on the square the player's piece landed on.
    private(set) var mark: BoardMark?

    @ObservationIgnored var onMiss: (() -> Void)?
    @ObservationIgnored private var step = 0
    @ObservationIgnored private var foundOwnMate = false
    @ObservationIgnored private var replying = false
    @ObservationIgnored private let replyDelay: Duration

    /// With `showsLastMove`, the board starts one move earlier, and `begin` plays what the opponent did.
    /// `hadMiss` is true for a puzzle that was closed after a hint or a wrong move, so opening it again isn't a clean start.
    init(puzzle: PuzzleDefinition, showsLastMove: Bool = false, isGuided: Bool = false, hadMiss: Bool = false,
         replyDelay: Duration = .milliseconds(550)) {
        self.hadMiss = hadMiss
        self.puzzle = puzzle
        self.isGuided = isGuided
        self.replyDelay = replyDelay
        let opening = showsLastMove && puzzle.played != nil ? puzzle.before : nil
        game = GameViewModel(fen: opening ?? puzzle.fen)
        game.playableSides = [puzzle.playerIsWhite ? .white : .black]
        game.soundForMove = { [weak self] in self?.sound(for: $0, isLast: $1) ?? .forMove($0, isLast: $1) }
        game.onMove = { [weak self] in self?.played($0) }
        if opening != nil {
            status = .opening
            game.isLocked = true
        } else {
            guide()
        }
    }

    /// Call when the board is on screen.
    func begin() async {
        guard status == .opening, let last = puzzle.played else { return }
        try? await Task.sleep(for: replyDelay * 1.4)
        guard status == .opening else { return }
        replying = true
        game.play(uci: last)
        replying = false
        game.isLocked = false
        status = .yourMove
        guide()
    }

    var isSolved: Bool { status == .solved }
    var isFirstMove: Bool { step == 0 }
    /// Why the answer worked, once it's found. A mate the book doesn't have gets no story that isn't its own.
    var reason: String? { isSolved && !foundOwnMate ? PuzzleReason.text(for: puzzle) : nil }

    /// After a correct move the next step is the reply, not the player's move.
    var canHint: Bool { !isSolved && !isGuided && status != .correct && status != .opening && hint?.showsMove != true && puzzle.solution.indices.contains(step) }

    func showHint() {
        guard canHint else { return }
        status = .yourMove
        hint = BoardHint(uci: puzzle.solution[step], showsMove: hint != nil)
        liftHintedPiece()
        recordMiss()
    }

    /// Draws the move of a guided puzzle as soon as it's the player's turn.
    private func guide() {
        guard isGuided, puzzle.solution.indices.contains(step) else { return }
        hint = BoardHint(uci: puzzle.solution[step], showsMove: true)
        liftHintedPiece()
    }

    /// Picks the piece up, so the board also shows where it can go.
    private func liftHintedPiece() {
        guard let hint, let square = Square.fromUCI(hint.from) else { return }
        game.select(square)
    }

    private func recordMiss() {
        guard !hadMiss, !isGuided else { return }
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
        foundOwnMate = move.uci != puzzle.solution[step]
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
        if step >= puzzle.solution.count {
            solve()
        } else {
            status = .yourMove
            guide()
        }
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
