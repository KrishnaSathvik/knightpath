import Foundation
import KnightEngine

/// Turns the engine's ranked moves into the move a character would play.
struct BotBrain: Sendable {
    let bot: BotDefinition

    /// The bot's move in long form, or nil when the game is over.
    /// `moves` are the moves so far when the game began from the usual start; pass nil for a set position.
    func chooseMove(fen: String, moves: [String]?, earlier: [String], engine: MoveEngine) async -> String? {
        guard let position = ChessPosition(fen: fen) else { return nil }
        var random = SystemRandomNumberGenerator()

        if let moves, let reply = bot.book.replies(to: moves).randomElement(using: &random),
           position.legalMove(uci: reply) != nil {
            return reply
        }
        let style = bot.style
        let lines = await engine.analyze(
            fen: fen,
            count: style.breadth ?? 250,
            limits: SearchLimits(depth: style.depth, milliseconds: style.milliseconds),
            earlier: earlier
        )
        return style.choose(from: lines, in: position, using: &random)?.uci
    }
}
