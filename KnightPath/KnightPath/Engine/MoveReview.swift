import Foundation

/// How good a move was, judged by how much winning chance it gave away.
enum MoveVerdict: String, Codable, Equatable, Sendable {
    case best, good, inaccuracy, mistake, blunder

    var label: String {
        switch self {
        case .best: return "Best move"
        case .good: return "Good"
        case .inaccuracy: return "Slip"
        case .mistake: return "Mistake"
        case .blunder: return "Blunder"
        }
    }

    /// Pathy's picture beside a note on the move.
    var pathy: String {
        switch self {
        case .best, .good: return "pathy-cheer"
        case .inaccuracy: return "pathy-think"
        case .mistake, .blunder: return "pathy-wince"
        }
    }
}

enum AccuracyMath {
    /// Chance of winning, 0 to 100, for a score in hundredths of a pawn.
    static func winChance(centipawns: Int) -> Double {
        50 + 50 * (2 / (1 + exp(-0.003_682_08 * Double(max(-1500, min(1500, centipawns))))) - 1)
    }

    /// 0 to 100 for one move, from the winning chance before and after it.
    static func moveAccuracy(before: Double, after: Double) -> Double {
        let lost = max(0, before - after)
        return max(0, min(100, 103.1668 * exp(-0.043_54 * lost) - 3.1669))
    }

    static func verdict(before: Double, after: Double, playedBest: Bool) -> MoveVerdict {
        if playedBest { return .best }
        switch before - after {
        case ..<5: return .good
        case ..<10: return .inaccuracy
        case ..<20: return .mistake
        default: return .blunder
        }
    }

    /// 0 to 1 for a whole game.
    static func gameAccuracy(_ reviews: [MoveReview]) -> Double {
        guard !reviews.isEmpty else { return 0 }
        return reviews.reduce(0) { $0 + $1.accuracy } / Double(reviews.count) / 100
    }
}

/// The engine's note on one of the player's moves.
struct MoveReview: Identifiable, Equatable, Codable, Sendable {
    let ply: Int
    let notation: String
    let uci: String
    let bestNotation: String
    let bestUCI: String
    let fenBefore: String
    /// Winning chance for the player, 0 to 100.
    let chanceBefore: Double
    let chanceAfter: Double
    let wasCheckmate: Bool
    /// The rival's strongest play after this move, in long form. Missing in older saves, and after a best move.
    var reply: [String]?
    /// The play the engine expected after its own choice.
    var bestLine: [String]?

    var id: Int { ply }
    var moveNumber: Int { (ply + 1) / 2 }
    var lost: Double { max(0, chanceBefore - chanceAfter) }
    var accuracy: Double { AccuracyMath.moveAccuracy(before: chanceBefore, after: chanceAfter) }
    var verdict: MoveVerdict {
        AccuracyMath.verdict(before: chanceBefore, after: chanceAfter, playedBest: uci == bestUCI || wasCheckmate)
    }
}

extension MoveReview {
    /// A word for a move that needs no explaining.
    var praise: String {
        if wasCheckmate { return "Checkmate! The game ends here, and it's yours." }
        return verdict == .best ? "The strongest move there was." : "A sound move. It gave nothing much away."
    }
}

/// Picks the two moves worth showing after a game.
enum GameHighlights {
    /// The mating move if there was one, else the engine-approved move that mattered most.
    static func best(_ reviews: [MoveReview]) -> MoveReview? {
        if let mate = reviews.last(where: \.wasCheckmate) { return mate }
        let approved = reviews.filter { $0.verdict == .best && $0.ply > 6 }
        return approved.max { $0.chanceAfter < $1.chanceAfter } ?? reviews.filter { $0.verdict == .best }.last
    }

    /// The move that gave away the most, if any really did.
    static func biggestMistake(_ reviews: [MoveReview]) -> MoveReview? {
        reviews.filter { $0.lost >= 5 && $0.verdict != .best }.max { $0.lost < $1.lost }
    }
}
