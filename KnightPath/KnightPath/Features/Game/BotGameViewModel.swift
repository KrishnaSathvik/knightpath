import ChessKit
import Foundation
import KnightEngine
import Observation

enum BotGameMode: Equatable, Sendable {
    /// A path match: three hints, no take-backs, rewards at the end.
    case path
    /// Free play: unlimited hints and take-backs, with Pathy commenting.
    case practice
    /// A boss battle: a path match with one rule bent.
    case boss

    /// Where an unfinished one is kept.
    var saveMode: GameMode {
        switch self {
        case .path: return .path
        case .practice: return .practice
        case .boss: return .boss
        }
    }
}

/// Pathy's note after a practice move.
struct CoachNote: Equatable {
    let text: String
    let verdict: MoveVerdict
    /// The stronger move, in long form, for the board to show.
    var betterMove: String?
}

/// Runs a game against a bot: the bot's turns, hints, move reviews, speech and saving.
@MainActor
@Observable
final class BotGameViewModel {
    let bot: BotDefinition
    let boss: BossDefinition?
    let playerColor: PieceColor
    let mode: BotGameMode
    let game: GameViewModel
    let hints: HintSystem
    let clock: GameClock

    private(set) var isThinking = false
    private(set) var speech: String?
    /// Gloats when it takes or checks, sulks when it has lost.
    private(set) var mood = BotMood.neutral
    /// The bot's last word on the game, for the report.
    private(set) var closingLine = "Good game."
    private(set) var coach: CoachNote?
    /// Pathy's general advice for someone's first match. Free, and never a move to play.
    private(set) var tip: CoachTip?
    var isCoached = false { didSet { if !isCoached { closeTip() } } }
    private(set) var reviews: [MoveReview] = []
    /// White's winning chance, 0 to 100, for the evaluation bar.
    private(set) var whiteChance = 50.0
    private(set) var isFindingHint = false
    /// Set once the game is over and its last move has been judged.
    private(set) var finished: GameResult?
    /// What the game paid. Nil in practice, which doesn't pay.
    private(set) var payout: PlayerProgress.Payout?
    var isFlipped: Bool

    @ObservationIgnored var speechEnabled = true
    /// Records the result and pays for it. Asked once per game, even if the screen has closed by then.
    @ObservationIgnored var settle: ((BotGameViewModel, GameResult) -> PlayerProgress.Payout?)?
    /// Puts the finished game in the history, after it has been paid for.
    @ObservationIgnored var keep: ((GameRecord) -> Void)?
    /// One per game played, so a game can't be in the history twice.
    @ObservationIgnored private var gameID = UUID()
    @ObservationIgnored private let shelf: GameShelf
    /// Whether the saved game of this mode is this one, and not an earlier one.
    @ObservationIgnored private var ownsSave: Bool
    @ObservationIgnored private var isAbandoned = false
    @ObservationIgnored private let engine = MoveEngine()
    @ObservationIgnored private var turn: Task<Void, Never>?
    @ObservationIgnored private var speechTask: Task<Void, Never>?
    /// What the engine makes of the player's turn, worked out while they think.
    @ObservationIgnored private var outlook: Task<[EngineLine], Never>?
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var tips = MatchCoach()
    /// The turn the last tip was looked up for, in half-moves.
    @ObservationIgnored private var tipPly: Int?
    @ObservationIgnored private var nudge: Task<Void, Never>?

    convenience init(boss: BossDefinition, resuming saved: SavedGame? = nil, shelf: GameShelf = .standard) {
        self.init(bot: boss.bot, mode: .boss, resuming: saved, boss: boss, shelf: shelf)
    }

    init(bot: BotDefinition, playerColor: PieceColor = .white, mode: BotGameMode = .path, resuming saved: SavedGame? = nil,
         boss: BossDefinition? = nil, shelf: GameShelf = .standard) {
        self.bot = bot
        self.boss = boss
        let side = saved?.playerColor ?? playerColor
        self.playerColor = side
        self.mode = mode
        self.shelf = shelf
        ownsSave = saved != nil
        isFlipped = saved?.isFlipped ?? (side == .black)
        game = GameViewModel(fen: boss?.startFEN)
        hints = HintSystem(limit: mode == .practice ? nil : 3, used: saved?.hintsUsed ?? 0, extra: saved?.extraHints ?? 0)
        clock = GameClock(limit: nil, used: saved?.secondsUsed ?? [])
        if let saved {
            game.isSilent = true
            saved.moves.forEach { game.play(uci: $0) }
            game.isSilent = false
            reviews = saved.reviews
            // The evaluation bar picks up where it was.
            if let last = reviews.last { whiteChance = side == .white ? last.chanceAfter : 100 - last.chanceAfter }
        }
        game.playableSides = [self.playerColor]
        game.onMove = { [weak self] in self?.moved($0) }
        game.onEnd = { [weak self] in self?.ended($0) }
        game.onRefused = { [weak self] in self?.explain($0, $1) }
    }

    var isPlayersTurn: Bool { game.currentPlayer == playerColor }
    var accuracy: Double { AccuracyMath.gameAccuracy(reviews) }
    /// How the stars stand, if this game is won.
    var stars: MatchStars { MatchStars(hintsUsed: hints.used, reviews: reviews) }
    var playerWon: Bool { finished?.winner == playerColor }
    /// Moves the player has left to win, in a battle that counts them.
    var movesLeft: Int? {
        boss?.moveLimit.map { max(0, $0 - movesPlayed) }
    }

    /// The player's own moves so far.
    var movesPlayed: Int { game.gameState.history.filter { $0.color == playerColor }.count }

    /// Call when the screen appears.
    func start() {
        guard !hasStarted, finished == nil, !isAbandoned else { return }
        hasStarted = true
        if let result = game.result { return ended(result) }
        if game.gameState.history.isEmpty { say(.start) }
        clock.start(game.currentPlayer)
        nextTurn()
    }

    /// Call when the screen or the app goes away. Keeps an unfinished game for later.
    func leave() {
        turn?.cancel()
        outlook?.cancel()
        nudge?.cancel()
        clock.pause()
        hasStarted = false
        save()
    }

    /// Throws an unfinished game away, with nothing won or lost.
    func abandon() {
        isAbandoned = true
        leave()
        forgetSave()
    }

    /// Runs after every move too, so a phone that dies keeps the game.
    private func save() {
        guard !game.phase.isOver, !isAbandoned else { return }
        let moves = game.gameState.history.map(\.uci)
        guard moves.count >= 2 else {
            // A game that never got going leaves an earlier saved one alone.
            return forgetSave()
        }
        ownsSave = true
        shelf.save(SavedGame(mode: mode.saveMode, botID: boss?.id ?? bot.id, playerColor: playerColor, moves: moves, hintsUsed: hints.used,
                             extraHints: hints.extra, reviews: reviews,
                             secondsUsed: [clock.used[.white] ?? 0, clock.used[.black] ?? 0], isFlipped: isFlipped))
    }

    private func forgetSave() {
        if ownsSave { shelf.clear(mode.saveMode) }
        ownsSave = false
    }

    func resign() { game.apply(.resign(playerColor)) }

    /// Bots agree to a draw only when they aren't better.
    func offerDraw() {
        guard isPlayersTurn, !isThinking else { return }
        let botChance = playerColor == .white ? 100 - whiteChance : whiteChance
        if game.gameState.history.count >= 20, botChance <= 52 {
            game.apply(.agreeDraw)
        } else {
            show(speech: "No draw for me. Let's play on.", isAnswer: true)
        }
    }

    func restart() {
        turn?.cancel()
        outlook?.cancel()
        forgetSave()
        gameID = UUID()
        payout = nil
        game.apply(.reset())
        hints.reset()
        clock.reset()
        reviews = []
        coach = nil
        closeTip()
        tips = MatchCoach()
        tipPly = nil
        speech = nil
        mood = .neutral
        finished = nil
        whiteChance = 50
        isThinking = false
        hasStarted = false
        start()
    }

    /// Practice only: takes back the bot's reply and the player's move.
    func takeBack() {
        guard mode == .practice, !game.gameState.history.isEmpty else { return }
        turn?.cancel()
        outlook?.cancel()
        isThinking = false
        finished = nil
        repeat { game.apply(.undo) } while !isPlayersTurn && !game.gameState.history.isEmpty
        let ply = game.gameState.history.count
        reviews.removeAll { $0.ply > ply }
        hints.clear()
        coach = nil
        clock.start(game.currentPlayer)
        save()
        nextTurn()
    }

    /// Practice only: goes back to before the last move and draws the one Pathy liked better.
    func showBetterMove() {
        guard mode == .practice, let better = coach?.betterMove else { return }
        takeBack()
        hints.show(uci: better)
        HapticsService.shared.tick()
    }

    /// Whether a hint would show something new right now. Says nothing about having one left.
    var canAskForHint: Bool {
        isPlayersTurn && !isThinking && !isFindingHint && game.phase == .playing && hints.current == nil
    }

    func hint() async {
        guard hints.canUse, canAskForHint else { return }
        isFindingHint = true
        defer { isFindingHint = false }
        let fen = game.gameState.fen
        var lines = await outlook?.value ?? []
        if lines.isEmpty {
            // The study of this position was cut short, so look again.
            lines = await engine.analyze(fen: fen, limits: SearchLimits(depth: 14, milliseconds: 600), earlier: earlierPositions)
        }
        guard fen == game.gameState.fen, game.phase == .playing, let best = lines.first else { return }
        hints.show(uci: best.move.uci)
        save()
        HapticsService.shared.tick()
    }

    /// A hint bought with coins. Saved with the game, so leaving can't lose it.
    func addHint() {
        hints.addOne()
        save()
    }

    // MARK: - Turns

    private func nextTurn() {
        guard !game.phase.isOver else { return }
        if isPlayersTurn {
            studyPosition()
            giveTip()
        } else {
            turn = Task { [weak self] in
                await self?.judgeMissed()
                guard !Task.isCancelled else { return }
                await self?.botTurn()
            }
        }
    }

    private var earlierPositions: [String] { game.gameState.history.map(\.fenBefore) }

    private func studyPosition() {
        let fen = game.gameState.fen, earlier = earlierPositions, engine = engine
        outlook = Task {
            await engine.analyze(fen: fen, limits: SearchLimits(depth: 14, milliseconds: 600), earlier: earlier)
        }
    }

    private func moved(_ move: PlayedMove) {
        hints.clear()
        closeTip()
        clock.start(move.color.opposite)
        if game.gameState.result == nil { save() }
        if move.color == playerColor {
            coach = nil
            let study = outlook
            outlook = nil
            turn = Task { [weak self] in
                await self?.judge(move, with: study)
                guard !Task.isCancelled else { return }
                await self?.botTurn()
            }
            // Mate on the very last move still wins.
            if movesLeft == 0, game.gameState.result == nil { game.apply(.outOfMoves(playerColor)) }
        } else {
            if move.givesCheck { say(.check) } else if (move.captured?.points ?? 0) >= 3 || move.captured != nil && Bool.random() {
                say(.capture)
            }
            nextTurn()
        }
    }

    private func ended(_ result: GameResult) {
        clock.pause()
        forgetSave()
        if let cue = SoundCue.forEnding(result, player: playerColor) { SoundService.shared.playEnding(cue) }
        if result.winner == nil {
            closingLine = "A draw. Same time tomorrow?"
        } else {
            closingLine = bot.line(for: result.winner == playerColor ? .lose : .win) ?? closingLine
        }
        show(speech: closingLine)
        // Kept until the report opens, even with taunts turned off.
        speechTask?.cancel()
        mood = result.winner == nil ? .neutral : result.winner == playerColor ? .defeated : .taunt
        let pending = turn
        let round = game.gameState
        // Holds on to the match until it's settled, so closing the screen can't lose a result.
        Task {
            // Let the last move be judged before the report opens.
            await pending?.value
            guard round === game.gameState, finished == nil else { return }
            if payout == nil { payout = settle?(self, result) }
            if let record = record(result) { keep?(record) }
            try? await Task.sleep(for: .milliseconds(700))
            guard round === game.gameState, game.phase.isOver else { return }
            finished = result
        }
    }

    /// The finished game for the history. One that ended before both sides had moved is no game to look back on.
    private func record(_ result: GameResult) -> GameRecord? {
        let moves = game.gameState.history.map(\.uci)
        guard moves.count >= 2 else { return nil }
        return GameRecord(
            summary: GameSummary(id: gameID, mode: mode.saveMode, rivalID: boss?.id ?? bot.id, rivalName: bot.name, rivalArt: bot.artID,
                                 playerColor: playerColor, ending: result.code, halfMoves: moves.count, hintsUsed: hints.used,
                                 accuracy: reviews.isEmpty ? nil : accuracy,
                                 stars: result.winner == playerColor ? payout?.rewards.stars : nil),
            details: GameRecord.Details(startFEN: boss?.startFEN, rule: boss?.rule, moveLimit: boss?.moveLimit, moves: moves, reviews: reviews)
        )
    }

    /// Looks at the player's last move when leaving cut that short, so no blunder goes missing.
    private func judgeMissed() async {
        guard let move = game.gameState.history.last, move.color == playerColor, !reviews.contains(where: { $0.ply == move.ply }) else { return }
        let earlier = Array(earlierPositions.dropLast()), engine = engine
        await judge(move, with: Task {
            await engine.analyze(fen: move.fenBefore, limits: SearchLimits(depth: 14, milliseconds: 600), earlier: earlier)
        })
    }

    private func judge(_ move: PlayedMove, with study: Task<[EngineLine], Never>?) async {
        guard let best = await study?.value.first, let position = ChessPosition(fen: move.fenBefore) else { return }
        let chanceBefore = AccuracyMath.winChance(centipawns: best.centipawns)
        var chanceAfter = chanceBefore
        var reply: EngineLine?
        let mates = game.gameState.history.last?.ply == move.ply && move.notation.hasSuffix("#")
        if mates {
            chanceAfter = 100
        } else if best.move.uci != move.uci {
            if game.gameState.result != nil {
                chanceAfter = 50
            } else {
                let replies = await engine.analyze(fen: move.fenAfter,
                                                   limits: SearchLimits(depth: max(4, best.depth - 1), milliseconds: 350))
                reply = replies.first
                chanceAfter = reply.map { AccuracyMath.winChance(centipawns: -$0.centipawns) } ?? 50
            }
        }
        guard !Task.isCancelled else { return }
        let review = MoveReview(
            ply: move.ply,
            notation: move.notation,
            uci: move.uci,
            bestNotation: position.notation(for: best.move),
            bestUCI: best.move.uci,
            fenBefore: move.fenBefore,
            chanceBefore: chanceBefore,
            chanceAfter: min(chanceAfter, max(chanceBefore, mates ? 100 : 0)),
            wasCheckmate: mates,
            reply: reply?.continuation.prefix(8).map(\.uci),
            bestLine: best.continuation.prefix(8).map(\.uci)
        )
        reviews.append(review)
        save()
        whiteChance = playerColor == .white ? chanceAfter : 100 - chanceAfter
        if mode == .practice, !game.phase.isOver { coach = BotGameViewModel.note(for: review, rival: bot.shortName) }
    }

    private func botTurn() async {
        guard !game.phase.isOver, !isPlayersTurn else { return }
        isThinking = true
        defer { isThinking = false }
        let pause = Task { try? await Task.sleep(for: .seconds(Double.random(in: bot.thinkingDelay))) }
        let choice = await BotBrain(bot: bot).chooseMove(
            fen: game.gameState.fen, moves: boss?.startFEN == nil ? game.gameState.history.map(\.uci) : nil, earlier: earlierPositions, engine: engine
        )
        await pause.value
        guard !Task.isCancelled, !game.phase.isOver, !isPlayersTurn, let choice else { return }
        isThinking = false
        game.play(uci: choice)
    }

    static func note(for review: MoveReview, rival: String = "Your rival") -> CoachNote? {
        // The reason when there is one, else just the stronger move.
        let why = MistakeExplainer.explain(review, rival: rival).flatMap { $0.kind == .fallback ? nil : $0.problem }
        let text: String
        switch review.verdict {
        case .best: text = ["Lovely. I'd play that too.", "Spot on!", "That's the one."].randomElement() ?? "Spot on!"
        case .good: return nil
        case .inaccuracy: text = "Not bad. \(review.bestNotation) was a touch stronger."
        case .mistake: text = why.map { "Careful. \($0)" } ?? "Careful. \(review.bestNotation) was stronger."
        case .blunder: text = why.map { "Ouch. \($0)" } ?? "Ouch, that one hurts. \(review.bestNotation) was much stronger."
        }
        return CoachNote(text: text, verdict: review.verdict, betterMove: review.verdict == .best ? nil : review.bestUCI)
    }

    // MARK: - Tips

    private func giveTip() {
        guard isCoached else { return }
        let ply = game.gameState.history.count
        // Coming back to the same turn keeps what was said, or what was closed.
        if ply != tipPly { tip = tips.tip(fen: game.gameState.fen, ply: ply) }
        tipPly = ply
        guard ply < 6 else { return }
        // Someone who sits still at the start may not know that pieces are picked up first.
        nudge = Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard !Task.isCancelled, let self, isCoached, tip == nil, game.selectedSquare == nil, game.gameState.history.count == ply else { return }
            tip = CoachTip(kind: .select, text: "Take your time. Press a piece to see where it can go, then press a dot to move there.")
        }
    }

    private func explain(_ from: Square?, _ to: Square) {
        guard isCoached, let reason = MoveExplainer.reason(from: from, to: to, in: game.gameState) else { return }
        tip = CoachTip(kind: .illegal, text: reason)
        HapticsService.shared.rigid()
    }

    func closeTip() {
        nudge?.cancel()
        tip = nil
    }

    // MARK: - Speech

    private func say(_ moment: BotMoment) {
        if let line = bot.line(for: moment) { show(speech: line, mood: moment == .capture || moment == .check ? .taunt : .neutral) }
    }

    #if DEBUG
    /// Has the bot talk, for the screenshot.
    func pose() {
        speech = bot.lines.capture.first
        mood = .taunt
    }
    #endif

    /// `isAnswer` is for replies to something the player asked, which show even with taunts turned off.
    private func show(speech line: String, mood face: BotMood = .neutral, isAnswer: Bool = false) {
        guard speechEnabled || isAnswer else { return }
        speech = line
        mood = face
        speechTask?.cancel()
        speechTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.speech = nil
            self?.mood = .neutral
        }
    }
}
