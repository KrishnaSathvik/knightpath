import Foundation

/// One rule, for looking up any time.
struct RuleTopic: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
    let icon: String
    let points: [String]
    /// Boards to try it on.
    var steps: [BasicsStep] = []

    var lesson: BasicsLesson? {
        steps.isEmpty ? nil : BasicsLesson(id: id, title: title, summary: summary, icon: icon, steps: steps)
    }
}

/// The rules that don't fit into how a piece moves. The Basics teach those.
enum RulesLibrary {
    static let topics: [RuleTopic] = [
        RuleTopic(id: "values", title: "What pieces are worth", summary: "Counting trades", icon: "scalemass.fill", points: [
            "Pawn 1, knight 3, bishop 3, rook 5, queen 9. The king can't be traded, so he has no number.",
            "The numbers aren't a score. They help you tell a good trade from a bad one."
        ]),
        RuleTopic(id: "check", title: "Check", summary: "The king is attacked", icon: "exclamationmark.shield.fill", points: [
            "When a piece attacks the king, he's in check, and that has to be dealt with right away.",
            "There are three ways out: move him, block with another piece, or take the attacker."
        ], steps: [
            BasicsStep(say: "You're in check from the rook. Take it with your own.", fen: "4r2R/k7/8/8/8/8/8/4K3 w - - 0 1",
                       goal: .moves(["h8e8"]), solution: ["h8e8"], done: "No attacker, no check.",
                       wrong: "That gets you out too. Now try taking the rook.")
        ]),
        RuleTopic(id: "checkmate", title: "Checkmate", summary: "How you win", icon: "crown.fill", points: [
            "Check with no way out is checkmate. The game ends there, however many pieces are left."
        ], steps: [
            BasicsStep(say: "Find the check this king can't escape.", fen: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1",
                       goal: .mate, solution: ["a1a8"], done: "Checkmate. His own pawns shut him in.")
        ]),
        RuleTopic(id: "castling", title: "Castling", summary: "King and rook move together", icon: "house.fill", points: [
            "Once a game, the king may step two squares toward a rook, and the rook hops to his other side.",
            "Neither may have moved before, and nothing may stand between them.",
            "He can't castle out of check, through an attacked square, or into check."
        ], steps: [
            BasicsStep(say: "Castle here: move your king two squares toward the rook.", fen: "4k3/8/8/8/8/8/5PPP/4K2R w K - 0 1",
                       goal: .moves(["e1g1"]), solution: ["e1g1"], done: "Tucked in behind his pawns, and the rook is in the game.",
                       wrong: "That's allowed, but it isn't castling. Move the king from e1 to g1."),
            BasicsStep(say: "It works on the queen's side too. Two squares again, toward the other rook.", fen: "4k3/8/8/8/8/8/PPP5/R3K3 w Q - 0 1",
                       goal: .moves(["e1c1"]), solution: ["e1c1"], done: "That's the long way. The rook lands on d1.",
                       wrong: "That's allowed, but it isn't castling. Move the king from e1 to c1.")
        ]),
        RuleTopic(id: "en-passant", title: "En passant", summary: "The pawn surprise", icon: "arrow.up.right", points: [
            "When a pawn runs two squares and lands right beside an enemy pawn, that pawn may take it as if it had gone only one.",
            "It has to be done on the very next move, or the chance is gone. The name is French for \u{201C}in passing\u{201D}."
        ], steps: [
            BasicsStep(say: "Black's pawn just ran from d7 to d5, past yours. Take it by moving diagonally to d6.",
                       fen: "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2", goal: .moves(["e5d6"]), solution: ["e5d6"],
                       done: "Gone, though you landed behind it. No other capture works like that.",
                       wrong: "That's allowed, but the chance would be gone. Move your pawn to d6.")
        ]),
        RuleTopic(id: "promotion", title: "Promotion", summary: "A pawn's big day", icon: "arrow.up.circle.fill", points: [
            "A pawn that reaches the far side becomes a queen, rook, bishop or knight at once.",
            "It's almost always a queen, even when you still have yours."
        ], steps: [
            BasicsStep(say: "One more step. Pick what your pawn becomes.", fen: "8/4P2k/8/8/8/8/8/4K3 w - - 0 1",
                       goal: .promote, solution: ["e7e8q"], done: "A brand-new piece.")
        ]),
        RuleTopic(id: "stalemate", title: "Stalemate", summary: "No moves, no check, a draw", icon: "equal.circle.fill", points: [
            "If the player to move has no legal move and isn't in check, the game is a draw.",
            "It's how won games slip away. When you're far ahead, leave the king a square until you can give mate."
        ], steps: [
            BasicsStep(say: "Let's do it on purpose. Put your queen on f7 and see what Black has left.", fen: "7k/8/6K1/8/8/8/8/5Q2 w - - 0 1",
                       goal: .moves(["f1f7"]), solution: ["f1f7"], done: "No check, and nowhere to go. A draw, though you're a queen up!",
                       wrong: "Not that one. Move the queen to f7 to see a stalemate.")
        ]),
        RuleTopic(id: "draws", title: "Other draws", summary: "When nobody wins", icon: "hands.clap.fill", points: [
            "The same position comes up three times.",
            "Fifty moves go by with no capture and no pawn move.",
            "Neither side has enough left to give mate, such as a king and bishop against a king.",
            "Both players agree. You can offer a draw from the game menu."
        ]),
        RuleTopic(id: "notation", title: "Reading moves", summary: "What Nf3 means", icon: "textformat.abc", points: [
            "A letter for the piece, then the square it goes to. K king, Q queen, R rook, B bishop, N knight. Pawns have no letter.",
            "x means it took something, + is check and # is checkmate.",
            "O-O is castling on the king's side, and O-O-O on the queen's."
        ], steps: [
            BasicsStep(say: "Play Nf3 on this board.", fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
                       goal: .moves(["g1f3"]), solution: ["g1f3"], done: "N for knight, f3 for the square. You can read chess!",
                       wrong: "N is the knight, and f3 is where it lands. One of yours can get there.")
        ])
    ]
}
