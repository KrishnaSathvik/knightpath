import Foundation

/// What a step asks for.
enum BasicsGoal: Equatable, Sendable {
    /// Press one of these squares.
    case find([String])
    /// Land on every star, in any order and any number of moves.
    case stars([String])
    /// Take every black piece.
    case captures
    /// Play one of these moves.
    case moves([String])
    case promote, check, mate
    /// A little game against Ryan, won by checkmate.
    case match
    /// Say hello to the first rival.
    case meet
}

/// One exercise: a line from Pathy, a board, and something to do on it.
struct BasicsStep: Equatable, Sendable {
    let say: String
    let fen: String
    let goal: BasicsGoal
    /// One way to do it: squares to press, or moves in long form.
    var solution: [String] = []
    /// Moves Pathy plays first, to show how it's done.
    var demo: [String] = []
    /// Black's answer once it's done.
    var reply: String?
    let done: String
    /// What to say about a wrong move: by move, by the square it left, or else `wrong`.
    var hints: [String: String] = [:]
    var wrong = "That's allowed, but it's not what we're after here. Try once more."
    /// Moves Black punishes, so the player sees why they were wrong.
    var punish: [String: String] = [:]
}

struct BasicsLesson: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
    /// The piece on its tile, or a symbol.
    let icon: String
    let steps: [BasicsStep]

    static func == (lhs: BasicsLesson, rhs: BasicsLesson) -> Bool { lhs.id == rhs.id }
}

/// From never having seen a chessboard to the first real game. White is always at the bottom and always the player.
enum BasicsCourse {
    static func lesson(_ id: String) -> BasicsLesson? { lessons.first { $0.id == id } }
    static func number(of lesson: BasicsLesson) -> Int { (lessons.firstIndex(of: lesson) ?? 0) + 1 }

    private static let start = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    private static let whiteSquares = "abcdefgh".flatMap { ["\($0)1", "\($0)2"] }

    static let lessons: [BasicsLesson] = [
        BasicsLesson(id: "board", title: "The Board", summary: "Colors, turns and the goal", icon: "square.grid.3x3.fill", steps: [
            BasicsStep(say: "Hi, I'm Pathy! This is a chessboard, and you play White, at the bottom. Press any of your pieces.",
                       fen: start, goal: .find(whiteSquares), solution: ["e1"],
                       done: "That's your army. Black's stands across from it."),
            BasicsStep(say: "Every square has a name: its letter, then its number. Find e4. Go along to e, then up to 4.",
                       fen: start, goal: .find(["e4"]), solution: ["e4"],
                       done: "That's e4. You'll see names like this all over the app."),
            BasicsStep(say: "The game is all about the kings. Find the black king: top row, with a cross on his crown.",
                       fen: start, goal: .find(["e8"]), solution: ["e8"],
                       done: "There he is. Trap him so he can't get away and you win. That's checkmate."),
            BasicsStep(say: "White moves first, then you take turns, one move each. Press the pawn on e2, then press e4.",
                       fen: start, goal: .moves(["e2e4"]), solution: ["e2e4"], reply: "e7e5",
                       done: "Your move, then Black's. That's how every game goes.",
                       wrong: "Good moving! This time use the pawn in front of your king: e2 to e4.")
        ]),
        BasicsLesson(id: "pawn", title: "The Pawn", summary: "Small steps, big dreams", icon: "pawn", steps: [
            BasicsStep(say: "Pawns walk straight ahead, one square at a time. On its first move a pawn may take two. Walk to the star.",
                       fen: "8/8/8/8/8/8/4P3/8 w - - 0 1", goal: .stars(["e5"]), solution: ["e2e4", "e4e5"], demo: ["e2e4", "e4e5"],
                       done: "Pawns never walk back, so think before you push one."),
            BasicsStep(say: "To take a piece, land on its square. Pawns take diagonally, one square ahead. Take the black pawn.",
                       fen: "8/8/8/3p4/4P3/8/8/8 w - - 0 1", goal: .moves(["e4d5"]), solution: ["e4d5"],
                       done: "Got it! Pawns walk straight but take diagonally. No other piece does that.",
                       wrong: "That walks right past it. Go diagonally, onto the black pawn's square."),
            BasicsStep(say: "A piece in front blocks a pawn, because it can't take straight ahead. What can this one do?",
                       fen: "8/8/8/3np3/4P3/8/8/8 w - - 0 1", goal: .moves(["e4d5"]), solution: ["e4d5"],
                       done: "Blocked in front, but free to take on the diagonal."),
            BasicsStep(say: "Here's the pawn's dream. Reach the far side, and it turns into a new piece. Pick the queen, she's the strongest.",
                       fen: "8/4P3/8/8/8/8/8/8 w - - 0 1", goal: .promote, solution: ["e7e8q"],
                       done: "That's called promotion. Even a small pawn can win you the game.")
        ]),
        BasicsLesson(id: "rook", title: "The Rook", summary: "Straight lines", icon: "rook", steps: [
            BasicsStep(say: "Rooks slide in straight lines, up, down or sideways, as far as they like. Collect both stars.",
                       fen: "8/8/8/8/8/8/8/R7 w - - 0 1", goal: .stars(["d1", "d7"]), solution: ["a1d1", "d1d7"], demo: ["a1a6", "a6f6"],
                       done: "Two moves, right across the board."),
            BasicsStep(say: "Rooks can't jump, and your own pawn is in the way. Go around it to the star.",
                       fen: "8/8/8/8/8/P7/8/R7 w - - 0 1", goal: .stars(["a7"]), solution: ["a1b1", "b1b7", "b7a7"],
                       done: "Nicely around. Open lines are where rooks shine."),
            BasicsStep(say: "Now take both black pieces. They'll stand still for you, just this once.",
                       fen: "8/3p2b1/8/8/3R4/8/8/8 w - - 0 1", goal: .captures, solution: ["d4d7", "d7g7"],
                       done: "Both gone! The rook stops where it takes.")
        ]),
        BasicsLesson(id: "bishop", title: "The Bishop", summary: "Diagonals only", icon: "bishop", steps: [
            BasicsStep(say: "Bishops slide too, but only diagonally. Collect both stars.",
                       fen: "8/8/8/8/8/8/8/2B5 w - - 0 1", goal: .stars(["h6", "f8"]), solution: ["c1h6", "h6f8"], demo: ["c1f4", "f4d6"],
                       done: "Corner to corner. Bishops love long diagonals."),
            BasicsStep(say: "A bishop never leaves its color. One of yours can reach this star and the other never will.",
                       fen: "8/8/8/8/8/8/8/2B2B2 w - - 0 1", goal: .stars(["f7"]), solution: ["f1c4", "c4f7"],
                       done: "One for light squares, one for dark. They make a good team."),
            BasicsStep(say: "Take both black pieces with your bishop.",
                       fen: "3n4/8/5p2/8/8/8/1B6/8 w - - 0 1", goal: .captures, solution: ["b2f6", "f6d8"],
                       done: "Clean sweep.")
        ]),
        BasicsLesson(id: "knight", title: "The Knight", summary: "The one that jumps", icon: "knight", steps: [
            BasicsStep(say: "Knights move in an L: two squares one way, then one to the side. Collect both stars.",
                       fen: "8/8/8/8/8/8/8/1N6 w - - 0 1", goal: .stars(["d5", "f6"]), solution: ["b1c3", "c3d5", "d5f6"], demo: ["b1c3", "c3e4"],
                       done: "It feels odd at first. Soon you'll see the L without trying."),
            BasicsStep(say: "Knights are the only pieces that jump over others. Hop out to the star.",
                       fen: "8/8/8/8/8/8/4PPPP/4KBNR w - - 0 1", goal: .stars(["f3"]), solution: ["g1f3"],
                       done: "Over the wall! That's why knights often come out first."),
            BasicsStep(say: "Now take both black pawns.",
                       fen: "8/8/7p/5p2/3N4/8/8/8 w - - 0 1", goal: .captures, solution: ["d4f5", "f5h6"],
                       done: "Two hops, two pawns.")
        ]),
        BasicsLesson(id: "queen", title: "The Queen", summary: "Your strongest piece", icon: "queen", steps: [
            BasicsStep(say: "The queen moves like a rook and a bishop in one: any straight line, any diagonal. Collect the stars.",
                       fen: "8/8/8/8/8/8/8/3Q4 w - - 0 1", goal: .stars(["h5", "h8", "a1"]), solution: ["d1h5", "h5h8", "h8a1"], demo: ["d1d5", "d5g8"],
                       done: "No piece covers more ground."),
            BasicsStep(say: "Take both black pieces. Look along the straight lines and the diagonals.",
                       fen: "8/3n4/8/8/3Q4/7p/8/8 w - - 0 1", goal: .captures, solution: ["d4d7", "d7h3"],
                       done: "Strong, isn't she? Keep her safe, since losing her hurts.")
        ]),
        BasicsLesson(id: "king", title: "The King", summary: "Slow, but he's everything", icon: "king", steps: [
            BasicsStep(say: "The king steps one square at a time, in any direction. Walk him to the star.",
                       fen: "8/8/8/8/8/8/8/4K3 w - - 0 1", goal: .stars(["f3"]), solution: ["e1f2", "f2f3"], demo: ["e1e2", "e2d3"],
                       done: "Small steps, but you can't play without him."),
            BasicsStep(say: "He may never step where an enemy could take him. Red crosses mark those squares. Find a safe way to the star.",
                       fen: "8/8/b7/8/8/8/8/4K3 w - - 0 1", goal: .stars(["e3"]), solution: ["e1f2", "f2e3"],
                       done: "Around the bishop's diagonal. Always ask: can anything reach me there?"),
            BasicsStep(say: "Kings take pieces too, but only ones nobody guards. Which knight is safe to take?",
                       fen: "8/8/2p5/3n1n2/4K3/8/8/8 w - - 0 1", goal: .moves(["e4f5"]), solution: ["e4f5"],
                       done: "Right. The pawn on c6 guards the other one.",
                       wrong: "He's safe there, but one of the knights is free. Take that one.")
        ]),
        BasicsLesson(id: "protect", title: "Taking and Guarding", summary: "What pieces are worth", icon: "shield.lefthalf.filled", steps: [
            BasicsStep(say: "A pawn is worth 1, a knight or bishop 3, a rook 5 and a queen 9. Your rook can take two pieces. Pick the bigger one.",
                       fen: "8/3r4/8/8/3R2n1/8/8/8 w - - 0 1", goal: .moves(["d4d7"]), solution: ["d4d7"],
                       done: "5 beats 3. Counting like this settles most choices.",
                       hints: ["d4g4": "A knight is worth 3. The rook is worth 5, and it's just as free."],
                       wrong: "Two black pieces are in your rook's reach. Take the one worth more."),
            BasicsStep(say: "Before you take, ask who can take back. One of these black pieces is guarded and the other is free.",
                       fen: "8/8/2p5/3n3r/8/8/8/3Q4 w - - 0 1", goal: .moves(["d1h5"]), solution: ["d1h5"],
                       done: "A free rook! Nobody could take back.",
                       hints: ["d1d5": "Watch the pawn on c6. It guards that knight, so you'd lose your queen for it."],
                       wrong: "Look for the black piece that nobody guards.", punish: ["d1d5": "c6d5"]),
            BasicsStep(say: "Your turn to guard. The black rook wants your knight. Back it up with a pawn, so taking it costs a rook.",
                       fen: "4r3/8/8/8/4N3/8/3P1P2/8 w - - 0 1", goal: .moves(["d2d3", "f2f3"]), solution: ["d2d3"],
                       done: "Guarded. If the rook takes, your pawn takes back: 5 for 3.",
                       hints: ["e4": "Running away saves it too. This time, let the knight stay and guard it with a pawn."],
                       wrong: "Your knight still stands alone. Pawns guard diagonally, so put one beside its square.",
                       punish: ["d2d4": "e8e4", "f2f4": "e8e4"])
        ]),
        BasicsLesson(id: "check", title: "Check!", summary: "And three ways out", icon: "exclamationmark.shield.fill", steps: [
            BasicsStep(say: "Attacking the king is called check. Give check with your rook.",
                       fen: "4k3/8/8/8/8/8/8/R3K3 w - - 0 1", goal: .check, solution: ["a1a8"],
                       done: "Check! Now Black has to save the king before doing anything else."),
            BasicsStep(say: "Now you're in check, and you have to get out of it. The first way: move your king out of line.",
                       fen: "k3r3/8/8/8/8/8/8/4K3 w - - 0 1", goal: .moves(["e1d1", "e1d2", "e1f1", "e1f2"]), solution: ["e1d1"],
                       done: "Safe. A move that leaves your king in check isn't allowed."),
            BasicsStep(say: "The second way: put something in between. Block the rook with your bishop, where your king can guard it.",
                       fen: "k3r3/8/8/8/2B5/8/8/4K3 w - - 0 1", goal: .moves(["c4e2"]), solution: ["c4e2"],
                       done: "Blocked, and guarded by the king himself.",
                       hints: ["c4e6": "That blocks it too, but nobody guards your bishop there. The rook just takes it.",
                               "e1": "Moving works too. This time, keep him still and block with the bishop."],
                       punish: ["c4e6": "e8e6"]),
            BasicsStep(say: "The third way is the best one, when you can: take the piece that gives check.",
                       fen: "4r2R/k7/8/8/8/8/8/4K3 w - - 0 1", goal: .moves(["h8e8"]), solution: ["h8e8"],
                       done: "Move, block or take. Those are the only three ways out of check.",
                       wrong: "That gets you out too. But look, your rook can take the one giving check.")
        ]),
        BasicsLesson(id: "mate", title: "Checkmate", summary: "How games are won", icon: "crown.fill", steps: [
            BasicsStep(say: "Check with no way out is checkmate, and it wins. Bring your queen right up to the king. Yours will guard her.",
                       fen: "7k/8/5K2/8/8/8/8/6Q1 w - - 0 1", goal: .mate, solution: ["g1g7"],
                       done: "Checkmate! He can't run, and he can't take a guarded queen."),
            BasicsStep(say: "This king is shut in by his own pawns. Find the check he can't escape.",
                       fen: "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", goal: .mate, solution: ["a1a8"],
                       done: "Checkmate on the back row. This one wins real games."),
            BasicsStep(say: "Two rooks work as a team. One already holds the seventh row. Finish with the other.",
                       fen: "4k3/R7/8/8/8/8/8/1R4K1 w - - 0 1", goal: .mate, solution: ["b1b8"],
                       done: "One rook fences him in and the other gives mate."),
            BasicsStep(say: "Careful! No check and no moves left is stalemate, only a draw. Find the move that's checkmate.",
                       fen: "7k/8/6K1/8/8/8/8/5Q2 w - - 0 1", goal: .mate, solution: ["f1f8"],
                       done: "Mate, and not a draw. Always check that he has a move, or that he's in check.")
        ]),
        BasicsLesson(id: "match", title: "A Little Match", summary: "Fewer pieces, real rules", icon: "flag.checkered", steps: [
            BasicsStep(say: "A small game to try it all. You have far more pieces. Take what's free, then trap the king. Ask me any time.",
                       fen: "1n2k3/3ppp2/8/8/8/8/3PPP2/R2QK2R w - - 0 1", goal: .match, solution: [],
                       done: "Checkmate! You just won a game of chess.")
        ]),
        BasicsLesson(id: "ryan", title: "Meet Ryan", summary: "Your first rival", icon: "person.fill", steps: [
            BasicsStep(say: "Every real game starts like this. Open with a middle pawn, two squares. It makes room for your other pieces.",
                       fen: start, goal: .moves(["e2e4", "d2d4"]), solution: ["e2e4"],
                       done: "A classic. You've claimed the middle.",
                       wrong: "You can start that way. But first try a pawn in the middle: e2 to e4, or d2 to d4."),
            BasicsStep(say: "Black answers. Now bring a knight out toward the middle.",
                       fen: "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2", goal: .moves(["g1f3", "b1c3"]), solution: ["g1f3"],
                       done: "Pawn, then knight, then the rest. That's all the plan you need for now.",
                       wrong: "Fine, but knights love the middle early on. Try g1 to f3, or b1 to c3."),
            BasicsStep(say: "You're ready for your first rival. I'll be there with tips all through the game.",
                       fen: start, goal: .meet,
                       done: "Ryan is learning too, and he leaves pieces lying around. Take the free ones!")
        ])
    ]
}
