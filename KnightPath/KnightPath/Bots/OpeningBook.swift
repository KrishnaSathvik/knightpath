import Foundation

/// Opening lines written for KnightPath from well-known theory. Moves are in long form.
enum OpeningBook: Sendable {
    case none, common, castleEarly, gambits

    private var lines: [String] {
        switch self {
        case .none: return []
        case .common: return OpeningBook.classics
        case .castleEarly: return OpeningBook.quiet
        case .gambits: return OpeningBook.sharp + OpeningBook.classics
        }
    }

    /// Book moves for a game that began from the usual start, given the moves so far.
    func replies(to history: [String]) -> [String] {
        var found: [String] = []
        for line in lines {
            let moves = line.split(separator: " ").map(String.init)
            if moves.count > history.count, Array(moves.prefix(history.count)) == history {
                found.append(moves[history.count])
            }
        }
        return found
    }

    static var allLines: [String] { classics + quiet + sharp }

    private static let classics = [
        // Italian, Ruy Lopez, Four Knights, Scotch
        "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3 d7d6 e1g1",
        "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d3 f8c5 e1g1 d7d6",
        "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6",
        "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f6e4 d2d4",
        "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f1b5 f8b4 e1g1 e8g8",
        "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6 b1c3 f8b4",
        "e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3 f6e4 d2d4 d6d5",
        // Sicilian, French, Caro-Kann, Scandinavian
        "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6",
        "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g8f6 b1c3 e7e5",
        "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 a7a6",
        "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8e7 e4e5 f6d7",
        "e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3 b8c6 g1f3 d8b6",
        "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g3 f5g6",
        "e2e4 c7c6 d2d4 d7d5 e4e5 c8f5 g1f3 e7e6 f1e2",
        "e2e4 d7d5 e4d5 d8d5 b1c3 d5a5 d2d4 g8f6 g1f3",
        // Queen's pawn games
        "d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 f8e7 e2e3 e8g8 g1f3",
        "d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 d5c4 a2a4 c8f5",
        "d2d4 d7d5 c2c4 d5c4 g1f3 g8f6 e2e3 e7e6 f1c4 c7c5",
        "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8 f1d3 d7d5",
        "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8 f1e2 e7e5",
        "d2d4 d7d5 g1f3 g8f6 c1f4 e7e6 e2e3 f8d6 f4g3 e8g8",
        "c2c4 e7e5 b1c3 g8f6 g1f3 b8c6 g2g3 d7d5",
        "g1f3 d7d5 g2g3 g8f6 f1g2 e7e6 e1g1 f8e7"
    ]

    private static let quiet = [
        "g1f3 d7d5 g2g3 g8f6 f1g2 e7e6 e1g1",
        "g1f3 g8f6 g2g3 g7g6 f1g2 f8g7 e1g1 e8g8",
        "g1f3 c7c5 g2g3 b8c6 f1g2 g7g6 e1g1",
        "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 e1g1",
        "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1 g8f6 d2d3 e8g8",
        "e2e4 g7g6 d2d4 f8g7 g1f3 d7d6 f1e2 g8f6 b1c3 e8g8",
        "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1 f8e7 f1e1 e8g8",
        "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8",
        "d2d4 g8f6 g1f3 g7g6 c1f4 f8g7 e2e3 e8g8",
        "c2c4 g8f6 b1c3 g7g6 g2g3 f8g7 f1g2 e8g8",
        "g1f3 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 e8g8"
    ]

    private static let sharp = [
        // King's Gambit, Evans, Danish, Smith-Morra, Queen's Gambit
        "e2e4 e7e5 f2f4 e5f4 g1f3 g7g5 h2h4 g5g4 f3e5",
        "e2e4 e7e5 f2f4 e5f4 g1f3 d7d6 d2d4 g7g5",
        "e2e4 e7e5 f2f4 e5f4 f1c4 d8h4 e1f1",
        "e2e4 e7e5 f2f4 d7d5 e4d5 e5e4",
        "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3 b4a5 d2d4",
        "e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4 c3b2 c1b2",
        "e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3 b8c6 g1f3",
        "e2e4 e7e6 d2d4 d7d5 b1c3 d5e4 f2f3",
        // Black's share: Budapest, Benko, Albin, Marshall idea
        "d2d4 g8f6 c2c4 e7e5 d4e5 f6g4 g1f3 b8c6",
        "d2d4 g8f6 c2c4 c7c5 d4d5 b7b5 c4b5 a7a6",
        "d2d4 d7d5 c2c4 e7e5 d4e5 d5d4 g1f3 b8c6",
        "c2c4 e7e5 b1c3 f7f5"
    ]
}
