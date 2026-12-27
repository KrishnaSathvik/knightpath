import ChessKit
import Foundation
import KnightEngine
import Observation

/// Runs one lesson of Chess Basics: shows, asks, explains what went wrong, and never runs out of patience.
@MainActor
@Observable
final class BasicsSession {
    enum Status: Equatable {
        /// Pathy is showing how it's done.
        case demo
        case yourTurn
        /// Black is answering, in the little match.
        case reply
        /// A wrong move is on the board, about to be taken back.
        case wrong
        /// The little match ended without a win.
        case tryAgain
        case done
    }

    let lesson: BasicsLesson
    let game: GameViewModel
    private(set) var index: Int
    private(set) var status = Status.yourTurn
    private(set) var message = ""
    /// Stars still to collect.
    private(set) var stars: [String] = []
    private(set) var hint: BoardHint?
    private(set) var mark: BoardMark?
    /// Goes up with every wrong move, so the board can shake.
    private(set) var missCount = 0
    private(set) var isFinished = false

    @ObservationIgnored var onPlace: ((Int) -> Void)?
    @ObservationIgnored var onMatchMoves: (([String]) -> Void)?
    @ObservationIgnored private var matchMoves: [String]
    @ObservationIgnored private let delay: Duration
    /// Moves the lesson plays itself aren't judged.
    @ObservationIgnored private var isShowing = false
    @ObservationIgnored private var show: Task<Void, Never>?
    @ObservationIgnored private var coach = MatchCoach()
    @ObservationIgnored private let engine = MoveEngine()

    init(lesson: BasicsLesson, step: Int = 0, matchMoves: [String] = [], delay: Duration = .milliseconds(650)) {
        self.lesson = lesson
        self.delay = delay
        self.matchMoves = matchMoves
        let place = min(max(0, step), lesson.steps.count - 1)
        index = place
        game = GameViewModel(fen: lesson.steps[place].fen)
        game.playableSides = [.white]
        game.onMove = { [weak self] in self?.moved($0) }
        game.onRefused = { [weak self] in self?.refused($0, $1) }
        game.soundForMove = { [weak self] move, isLast in
            guard let self, !self.isShowing, self.verdict(on: move) == .wrong else { return .forMove(move, isLast: isLast && move.notation.hasSuffix("#")) }
            return .wrong
        }
        set()
    }

    var step: BasicsStep { lesson.steps[index] }
    var isLastStep: Bool { index == lesson.steps.count - 1 }
    var hasDemo: Bool { !step.demo.isEmpty }
    var isMatch: Bool { step.goal == .match }
    var canTakeBack: Bool { isMatch && status != .reply && status != .done && !game.gameState.history.isEmpty }
    var canShowMe: Bool { status == .yourTurn && hint == nil && step.goal != .meet && !game.phase.isPromotion }

    /// Adds news the lesson brought, such as a week in a row, to Pathy's last words.
    func add(news: String) { message += " " + news }

    // MARK: - Steps

    /// Call when the board is on screen.
    func begin() {
        guard status != .demo, show == nil else { return }
        if hasDemo, status == .yourTurn { playDemo() }
        if isMatch { resumeMatch() }
    }

    /// Call when the screen goes away.
    func stop() {
        show?.cancel()
        show = nil
    }

    func next() {
        guard status == .done else { return }
        skipStep()
    }

    func skipStep() {
        stop()
        guard !isLastStep else { return isFinished = true }
        index += 1
        onPlace?(index)
        set()
        begin()
    }

    /// The same step from the top.
    func restartStep() {
        stop()
        if isMatch { rememberMatch([]) }
        set()
    }

    private func set() {
        game.endsGames = isMatch
        put(step.fen)
        coach = MatchCoach()
        hint = nil
        mark = nil
        message = step.say
        status = .yourTurn
        stars = []
        game.onPress = nil
        switch step.goal {
        case .stars(let squares): stars = squares
        case .find: game.onPress = { [weak self] in self?.pressed($0) }
        case .meet:
            status = .done
            game.isLocked = true
        default: break
        }
    }

    /// A fresh board, always with White to move, as Black only plays when the lesson says so.
    private func put(_ fen: String) { game.apply(.reset(fen: fen)) }

    private func turn(_ fen: String, to side: String) -> String {
        var fields = fen.split(separator: " ").map(String.init)
        fields[1] = side
        fields[3] = "-"
        return fields.joined(separator: " ")
    }

    func playDemo() {
        guard hasDemo, status == .yourTurn else { return }
        stop()
        set()
        status = .demo
        message = "Watch me first, then it's your turn."
        game.isLocked = true
        show = Task { [weak self] in
            guard let self else { return }
            for uci in step.demo {
                try? await Task.sleep(for: delay * 1.3)
                guard !Task.isCancelled else { return }
                self.showMove(uci)
            }
            try? await Task.sleep(for: delay * 1.6)
            guard !Task.isCancelled else { return }
            set()
            show = nil
        }
    }

    private func showMove(_ uci: String) {
        isShowing = true
        let before = game.gameState.fen
        game.play(uci: uci)
        isShowing = false
        if game.gameState.fen != before, status == .demo {
            put(turn(game.gameState.fen, to: "w"))
            game.isLocked = true
        }
    }

    // MARK: - Judging

    private enum Verdict { case fine, right, wrong }

    /// Asked twice for each move: once for its sound, once to act on it.
    private func verdict(on move: PlayedMove) -> Verdict {
        switch step.goal {
        case .stars:
            if stars.contains(move.to.notation), game.gameState.piece(at: move.to)?.kind != collector { return .wrong }
            return stars.allSatisfy { $0 == move.to.notation } ? .right : .fine
        case .captures: return game.gameState.position.pieces.contains { $0.color == .black } ? .fine : .right
        case .moves(let answers): return answers.contains(move.uci) ? .right : .wrong
        case .promote: return move.uci.count == 5 ? .right : .fine
        case .check: return move.givesCheck ? .right : .wrong
        case .mate: return move.notation.hasSuffix("#") ? .right : .wrong
        case .match: return game.gameState.result == nil ? .fine : move.notation.hasSuffix("#") ? .right : .wrong
        case .find, .meet: return .fine
        }
    }

    /// The kind of piece this step's stars are for.
    private var collector: Piece.Kind? {
        step.solution.first.flatMap { Square.fromUCI($0.prefix(2)) }.flatMap { GameState(fen: step.fen).piece(at: $0)?.kind }
    }

    private func moved(_ move: PlayedMove) {
        guard !isShowing else { return }
        hint = nil
        mark = nil
        if isMatch { return matchMoved(move) }
        switch verdict(on: move) {
        case .fine:
            if stars.contains(move.to.notation) {
                stars.removeAll { $0 == move.to.notation }
                HapticsService.shared.tick()
            }
            message = step.say
            put(turn(move.fenAfter, to: "w"))
        case .right:
            stars = []
            mark = BoardMark(square: move.to.notation, isRight: true)
            finishStep()
        case .wrong:
            miss(move)
        }
    }

    private func finishStep() {
        status = .done
        message = step.done
        SoundService.shared.playEnding(.puzzle)
        if let reply = step.reply {
            game.isLocked = true
            show = Task { [weak self] in
                try? await Task.sleep(for: self?.delay ?? .zero)
                guard !Task.isCancelled else { return }
                self?.mark = nil
                self?.showMove(reply)
                self?.game.isLocked = true
                self?.show = nil
            }
        }
        game.isLocked = true
    }

    /// Says why, shows what Black would do about it, then puts the piece back.
    private func miss(_ move: PlayedMove) {
        status = .wrong
        missCount += 1
        message = why(move)
        mark = BoardMark(square: move.to.notation, isRight: false)
        HapticsService.shared.rigid()
        game.isLocked = true
        let reply = step.punish[move.uci], fen = step.fen
        show = Task { [weak self, delay] in
            try? await Task.sleep(for: delay * 1.8)
            guard !Task.isCancelled else { return }
            if let reply, let self {
                mark = nil
                put(turn(move.fenAfter, to: "b"))
                showMove(reply)
                game.isLocked = true
                try? await Task.sleep(for: delay * 2.2)
                guard !Task.isCancelled else { return }
            }
            self?.mark = nil
            self?.put(fen)
            self?.status = .yourTurn
            self?.show = nil
        }
    }

    private func why(_ move: PlayedMove) -> String {
        if let words = step.hints[move.uci] ?? step.hints[move.from.notation] { return words }
        switch step.goal {
        case .stars: return "That star is for your \(collector?.spokenName ?? "other piece")."
        case .check: return "That's allowed, but nothing attacks the king yet. Put your rook on a line that leads to him."
        case .mate: return BasicsSession.whyNotMate(move.fenAfter)
        default: return step.wrong
        }
    }

    /// How the king gets away, read off the board.
    static func whyNotMate(_ fen: String) -> String {
        guard let position = ChessPosition(fen: fen) else { return "Not quite checkmate. Try again." }
        if position.isStalemate {
            return "Stalemate! He isn't in check, but he has no move left. That's a draw, not a win."
        }
        guard position.isCheck else { return "That isn't check, so he's in no danger yet. Attack him first." }
        let moves = position.legalMoves()
        if let taking = moves.first(where: { $0.isCapture && position.attackerSquares(of: position.king(of: position.side), by: position.side.other).contains($0.to) }) {
            return "Check, but his \(taking.kind.spokenName) simply takes your \(taking.captured?.spokenName ?? "piece")."
        }
        if let step = moves.first(where: { $0.kind == .king }) { return "Check, but he can still step to \(ChessPosition.name(step.to))." }
        if let block = moves.first { return "Check, but his \(block.kind.spokenName) can block on \(ChessPosition.name(block.to))." }
        return "Not quite checkmate. Try again."
    }

    private func pressed(_ square: Square) {
        guard status == .yourTurn, case .find(let squares) = step.goal else { return }
        hint = nil
        if squares.contains(square.notation) {
            mark = BoardMark(square: square.notation, isRight: true)
            status = .done
            message = step.done
            game.isLocked = true
            SoundService.shared.playEnding(.puzzle)
            return
        }
        missCount += 1
        mark = BoardMark(square: square.notation, isRight: false)
        HapticsService.shared.rigid()
        if let piece = game.gameState.piece(at: square) {
            message = "That's the \(piece.side.name.lowercased()) \(piece.kind.spokenName) on \(square.notation). Have another look."
        } else {
            message = "That's \(square.notation): letter \(square.notation.prefix(1)), number \(square.notation.suffix(1)). Have another look."
        }
    }

    private func refused(_ from: Square?, _ to: Square) {
        guard status == .yourTurn, let reason = MoveExplainer.reason(from: from, to: to, in: game.gameState) else { return }
        message = reason
        HapticsService.shared.rigid()
    }

    // MARK: - Help

    /// Draws a move that helps. Free, as often as anyone likes.
    func showMe() async {
        guard canShowMe else { return }
        let fen = game.gameState.fen
        var uci: String?
        switch step.goal {
        case .find(let squares):
            hint = squares.first.flatMap { BoardHint(uci: $0 + $0, showsMove: false) }
            return
        case .stars: uci = way(to: stars, by: collector)
        case .captures: uci = way(to: game.gameState.position.pieces.filter { $0.color == .black }.map(\.square.notation))
        case .match:
            uci = await engine.analyze(fen: fen, limits: SearchLimits(depth: 10, milliseconds: 500),
                                       earlier: game.gameState.history.map(\.fenBefore)).first?.move.uci
        case .moves, .promote, .check, .mate: uci = step.solution.first
        case .meet: return
        }
        guard status == .yourTurn, fen == game.gameState.fen, let uci else { return }
        hint = BoardHint(uci: uci, showsMove: true)
        if let from = Square.fromUCI(uci.prefix(2)) { game.select(from) }
        HapticsService.shared.tick()
    }

    /// The first move of the shortest way for one of White's pieces to reach a goal, with everything else standing still.
    private func way(to goals: [String], by kind: Piece.Kind? = nil) -> String? {
        let state = game.gameState
        var best: (move: String, length: Int)?
        for start in state.position.pieces where start.color == .white && (kind == nil || start.kind == kind) {
            var seen: Set<Square> = [start.square]
            var queue = state.legalMoves(from: start.square).map { (square: $0, first: $0, length: 1) }
            while !queue.isEmpty {
                let here = queue.removeFirst()
                guard seen.insert(here.square).inserted else { continue }
                if goals.contains(here.square.notation) {
                    if here.length < best?.length ?? .max { best = (start.square.notation + here.first.notation, here.length) }
                    break
                }
                guard state.piece(at: here.square) == nil, here.length < 5 else { continue }
                var fields = state.fen.split(separator: " ").map(String.init)
                fields[0] = BasicsSession.moving(start.square, to: here.square, in: state)
                queue += GameState(fen: fields.joined(separator: " ")).legalMoves(from: here.square).map { ($0, here.first, here.length + 1) }
            }
        }
        return best?.move
    }

    private static func moving(_ from: Square, to: Square, in state: GameState) -> String {
        (0..<8).reversed().map { row in
            (0..<8).map { column -> String in
                guard let square = Square.at(column: column, row: row), square != from,
                      let piece = state.piece(at: square == to ? from : square) else { return "1" }
                let letter = piece.kind == .pawn ? "p" : piece.kind == .king ? "k" : piece.kind.uciLetter
                return piece.color == .white ? letter.uppercased() : letter
            }.joined()
        }.joined(separator: "/")
    }

    // MARK: - The little match

    private func resumeMatch() {
        guard game.gameState.history.isEmpty, !matchMoves.isEmpty else { return }
        isShowing = true
        game.isSilent = true
        for uci in matchMoves where !game.play(uci: uci) { break }
        game.isSilent = false
        isShowing = false
        if game.phase.isOver || game.currentPlayer == .black { restartStep() }
    }

    private func rememberMatch(_ moves: [String]) {
        matchMoves = moves
        onMatchMoves?(moves)
    }

    private func matchMoved(_ move: PlayedMove) {
        if game.gameState.result != nil { return endMatch(move) }
        status = .reply
        message = "Black is thinking."
        let fen = move.fenAfter
        show = Task { [weak self, delay] in
            async let pause: ()? = try? Task.sleep(for: delay)
            guard let engine = self?.engine, let earlier = self?.game.gameState.history.map(\.fenBefore) else { return }
            let choice = await BotBrain(bot: BotRoster.rookieRyan).chooseMove(fen: fen, moves: nil, earlier: earlier, engine: engine)
            _ = await pause
            guard !Task.isCancelled, let self, let choice, game.gameState.fen == fen else { return }
            answer(choice)
            show = nil
        }
    }

    private func answer(_ uci: String) {
        showMove(uci)
        if let last = game.gameState.history.last, game.gameState.result != nil { return endMatch(last) }
        rememberMatch(game.gameState.history.map(\.uci))
        status = .yourTurn
        message = coach.tip(fen: game.gameState.fen, ply: game.gameState.history.count)?.text ?? "Your move."
    }

    private func endMatch(_ move: PlayedMove) {
        guard move.color == .white, move.notation.hasSuffix("#") else {
            status = .tryAgain
            message = move.notation.hasSuffix("#") ? "Checkmate, and this time it's your king. Take a move back and look for a way out."
                : move.color == .white && game.gameState.result == .draw(.stalemate) ? BasicsSession.whyNotMate(move.fenAfter) + " Take it back and try another."
                : "That's a draw. Take a move back, or start over."
            return
        }
        rememberMatch([])
        mark = BoardMark(square: move.to.notation, isRight: true)
        finishStep()
    }

    /// Back to White's last turn.
    func takeBack() {
        guard canTakeBack else { return }
        stop()
        repeat { game.apply(.undo) } while game.currentPlayer != .white && !game.gameState.history.isEmpty
        rememberMatch(game.gameState.history.map(\.uci))
        hint = nil
        mark = nil
        status = .yourTurn
        message = "Back you go. Have another look."
    }
}
