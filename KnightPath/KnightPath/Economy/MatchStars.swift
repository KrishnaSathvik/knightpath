import Foundation

/// The three stars of a rival or boss battle. Each one needs the ones before it.
/// Take-backs don't exist in these games, so the third star asks for a game without a move you'd want to take back.
struct MatchStars: Equatable, Sendable {
    /// What each star asks for, first to last.
    static let goals = ["Win", "No hints", "No blunders"]
    static let explanation = "A blunder is a move that throws away a big part of your winning chances."

    var hintsUsed: Int
    var blunders: Int
    /// Where the first blunder was, for the note after the game.
    var blunderMove: Int?

    /// For a game that was won.
    var count: Int { hintsUsed > 0 ? 1 : blunders > 0 ? 2 : 3 }

    /// What kept the next star away, or what earned them all.
    var note: String {
        if hintsUsed > 0 { return blunders > 0 ? "Win without hints for the second star." : "Win without hints and all three are yours." }
        guard blunders > 0 else { return "No hints and no blunders. All three stars!" }
        if blunders == 1, let blunderMove { return "One blunder, on move \(blunderMove), cost the third star." }
        return "\(blunders) blunders cost the third star. Review shows where."
    }
}

extension MatchStars {
    init(hintsUsed: Int, reviews: [MoveReview]) {
        let bad = reviews.filter { $0.verdict == .blunder }
        self.init(hintsUsed: hintsUsed, blunders: bad.count, blunderMove: bad.first?.moveNumber)
    }
}
