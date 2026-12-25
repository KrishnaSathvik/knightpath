import Foundation

struct DrillDefinition: Identifiable, Hashable, Sendable {
    enum Goal: Hashable, Sendable {
        case checkmate
        case promote
    }

    let id: String
    let title: String
    let objective: String
    let tip: String
    let fen: String
    let goal: Goal
    let moveLimit: Int?
    let timeLimitSeconds: Int?
}

enum DrillCatalog {
    static func drill(id: String) -> DrillDefinition? { all.first { $0.id == id } }

    static let all: [DrillDefinition] = [
        DrillDefinition(
            id: "checkmate-basic",
            title: "Queen Mate",
            objective: "Checkmate with king and queen in 60 seconds",
            tip: "Box the king in with your queen, then walk your own king closer.",
            fen: "8/8/8/4k3/8/8/8/3QK3 w - - 0 1",
            goal: .checkmate,
            moveLimit: nil,
            timeLimitSeconds: 60
        ),
        DrillDefinition(
            id: "endgame-pawns",
            title: "Crown the Pawn",
            objective: "Turn your pawn into a queen within 10 moves",
            tip: "Lead with your king. Step in front of the pawn, not behind it.",
            fen: "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1",
            goal: .promote,
            moveLimit: 10,
            timeLimitSeconds: nil
        ),
        DrillDefinition(
            id: "tactical-sequence",
            title: "Rook Mate",
            objective: "Checkmate with king and rook within 25 moves",
            tip: "Use the rook as a wall. Push the king to the edge, one row at a time.",
            fen: "8/8/3k4/8/8/8/8/R3K3 w - - 0 1",
            goal: .checkmate,
            moveLimit: 25,
            timeLimitSeconds: nil
        )
    ]

    /// Stars by how much of the time or move allowance was left.
    static func stars(for drill: DrillDefinition, movesUsed: Int, secondsLeft: Int) -> Int {
        let spare: Double
        if let limit = drill.moveLimit {
            spare = Double(limit - movesUsed) / Double(limit)
        } else if let limit = drill.timeLimitSeconds {
            spare = Double(secondsLeft) / Double(limit)
        } else {
            spare = 1
        }
        return spare >= 0.3 ? 3 : spare >= 0.1 ? 2 : 1
    }
}
