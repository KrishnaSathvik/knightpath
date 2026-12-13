import Foundation

struct DrillDefinition: Identifiable, Hashable {
    let id: String
    let title: String
    let objective: String
    let fen: String
    /// Player side in the FEN (`w` / `b` from side-to-move is used).
    let playerIsWhite: Bool
    let moveLimit: Int?
    let timeLimitSeconds: Int?
    
    /// Win condition: checkmate the opponent within limits.
    var requiresCheckmate: Bool { true }
}

enum DrillCatalog {
    static func drill(id: String) -> DrillDefinition? {
        all.first { $0.id == id }
    }
    
    static let all: [DrillDefinition] = [
        DrillDefinition(
            id: "checkmate-basic",
            title: "King + Rook Mate",
            objective: "Checkmate with king and rook in 60 seconds",
            fen: "8/8/8/4k3/8/8/8/4K2R w - - 0 1",
            playerIsWhite: true,
            moveLimit: nil,
            timeLimitSeconds: 60
        ),
        DrillDefinition(
            id: "endgame-pawns",
            title: "Promote the Pawn",
            objective: "Promote a pawn or mate within 8 moves",
            fen: "8/8/8/8/4k3/8/4P3/4K3 w - - 0 1",
            playerIsWhite: true,
            moveLimit: 8,
            timeLimitSeconds: nil
        ),
        DrillDefinition(
            id: "tactical-sequence",
            title: "Tactical Finish",
            objective: "Find the forced mate",
            fen: "6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1",
            playerIsWhite: true,
            moveLimit: 6,
            timeLimitSeconds: 90
        )
    ]
}

enum PathPuzzleThemes {
    static func themes(for nodeTheme: String) -> [String] {
        switch nodeTheme.lowercased() {
        case "forks":
            return ["fork", "knight"]
        case "pins":
            return ["pin", "skewer"]
        case "mate-in-2", "mate":
            return ["mate", "mateIn2", "backRank"]
        default:
            return [nodeTheme.lowercased()]
        }
    }
    
    static func chapterGauntletThemes(chapter: Int) -> [String] {
        switch chapter {
        case 1: return ["fork", "mate"]
        case 2: return ["pin", "skewer"]
        default: return ["mate", "fork"]
        }
    }
}
