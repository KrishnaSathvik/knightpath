import Foundation

/// A finished game in the history, as the list shows it. Rewards were paid when it ended; nothing here can pay again.
/// Fields added in later versions have to be optional, so older games stay readable.
struct GameSummary: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var playedAt = Date()
    var mode = GameMode.path
    /// The rival or the boss. Empty between two people.
    var rivalID = ""
    /// Kept with the game, so it reads the same even if a later version renames or drops the rival.
    var rivalName = ""
    var rivalArt = ""
    /// Names and clock, between two people.
    var setup: PassAndPlaySetup?
    var playerColor = PieceColor.white
    /// `GameResult.code`.
    var ending: String
    /// Counted for each side in turn, as they are played.
    var halfMoves: Int
    var hintsUsed = 0
    /// 0 to 1. Missing when no move was judged.
    var accuracy: Double?
    /// What the game earned. Missing for a loss, a draw, and games that don't give stars.
    var stars: Int?

    enum Outcome: Sendable { case won, lost, drawn, decided }

    var result: GameResult? { GameResult(code: ending) }

    /// From the player's side. Between two people somebody won, and that's all the app knows.
    var outcome: Outcome {
        guard let winner = result?.winner else { return .drawn }
        return mode == .passAndPlay ? .decided : winner == playerColor ? .won : .lost
    }

    var bot: BotDefinition? { mode == .boss ? BossRoster.boss(withId: rivalID)?.bot : BotRoster.bot(withId: rivalID) }

    var title: String { setup.map { "\($0.white) vs \($0.black)" } ?? rivalName }

    /// Whole moves, the way the board counts them.
    var moveCount: Int { (halfMoves + 1) / 2 }

    var modeName: String {
        switch mode {
        case .path: return "Path"
        case .practice: return "Practice"
        case .boss: return "Boss Battle"
        case .passAndPlay: return "Pass & Play"
        }
    }

    /// How it ended, in a few words.
    var endingText: String {
        guard let result else { return "Finished" }
        if case .draw(let reason) = result { return "Draw: \(reason.shortName)" }
        guard let winner = result.winner else { return "Draw" }
        if let setup {
            switch result {
            case .resignation: return "\(setup.name(winner.opposite)) resigned"
            case .timeout, .outOfMoves: return "\(setup.name(winner)) won on time"
            default: return "\(setup.name(winner)) won by checkmate"
            }
        }
        let won = winner == playerColor
        switch result {
        case .resignation: return won ? "Won: \(rivalName) resigned" : "Lost: you resigned"
        case .timeout: return won ? "Won on time" : "Lost on time"
        case .outOfMoves: return won ? "Won" : "Lost: out of moves"
        default: return won ? "Won by checkmate" : "Lost by checkmate"
        }
    }
}

/// Everything needed to see a finished game again.
struct GameRecord: Equatable, Sendable {
    var summary: GameSummary
    var details: Details

    struct Details: Codable, Equatable, Sendable {
        /// Where the pieces began, when it wasn't the usual setup.
        var startFEN: String?
        /// A boss's bent rule, in the words of the day.
        var rule: String?
        var moveLimit: Int?
        /// Every move of both sides, in long form.
        var moves: [String]
        /// The engine's notes on the player's own moves.
        var reviews: [MoveReview] = []
    }

    /// Plays the moves again on a quiet board, for stepping through.
    @MainActor
    func replay() -> [PlayedMove] {
        let game = GameViewModel(fen: details.startFEN)
        game.isSilent = true
        details.moves.forEach { game.play(uci: $0) }
        return game.gameState.history
    }
}

extension GameResult {
    /// Reads `code` back.
    init?(code: String) {
        let parts = code.split(separator: "_", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        if parts[0] == "draw" {
            guard let reason = DrawReason(rawValue: parts[1]) else { return nil }
            self = .draw(reason)
            return
        }
        guard let winner = PieceColor(rawValue: parts[1]) else { return nil }
        switch parts[0] {
        case "checkmate": self = .checkmate(winner: winner)
        case "resignation": self = .resignation(winner: winner)
        case "timeout": self = .timeout(winner: winner)
        case "outOfMoves": self = .outOfMoves(winner: winner)
        default: return nil
        }
    }
}

extension DrawReason {
    var shortName: String {
        switch self {
        case .stalemate: return "stalemate"
        case .fiftyMoves: return "fifty quiet moves"
        case .repetition: return "same position three times"
        case .insufficientMaterial: return "too few pieces"
        case .agreement: return "agreed"
        }
    }
}
