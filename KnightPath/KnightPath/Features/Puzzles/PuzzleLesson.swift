import Foundation

/// A puzzle stop the player is in the middle of. Saved, so leaving keeps the place.
struct PuzzleStop: Codable, Equatable, Sendable {
    var ids: [String] = []
    /// Guided puzzles still to come before the real ones.
    var lessons: [PuzzleTheme] = []
    var index = 0
    var firstTries = 0
    /// Whether the current puzzle has already taken a hint or a wrong move.
    var hasMissed = false

    var currentID: String? { lessons.isEmpty && ids.indices.contains(index) ? ids[index] : nil }
    var isFinished: Bool { lessons.isEmpty && !ids.isEmpty && index >= ids.count }
}

/// The first puzzle for a new idea: few pieces, the arrow already drawn, and Pathy saying why it works.
struct PuzzleLesson: Equatable, Sendable {
    let theme: PuzzleTheme
    let puzzleID: String
    let intro: String
    let why: String

    static func lesson(for theme: PuzzleTheme, pool: [PuzzleDefinition] = PuzzleCatalog.all) -> PuzzleLesson? {
        all.first { lesson in lesson.theme == theme && pool.contains { $0.id == lesson.puzzleID } }
    }

    static let all = [
        PuzzleLesson(theme: .fork, puzzleID: "52KJA",
                     intro: "A fork attacks two pieces at once. Follow the arrow.",
                     why: "Your knight hit the king and the rook together. The king had to move, so the rook was yours."),
        PuzzleLesson(theme: .mateIn1, puzzleID: "E6G12",
                     intro: "Checkmate: the king is attacked and has nowhere to go. Follow the arrow.",
                     why: "The rook gives check, your knight guards it, and every way out is covered."),
        PuzzleLesson(theme: .pin, puzzleID: "OAv2y",
                     intro: "A pin freezes a piece, because something bigger stands behind it. Follow the arrow.",
                     why: "The queen couldn't leave the line, or her king would be in check. A pinned piece is an easy target."),
        PuzzleLesson(theme: .skewer, puzzleID: "pMcWc",
                     intro: "A skewer is a pin turned around: the bigger piece is in front. Follow the arrow.",
                     why: "The king had to step aside, and the rook behind it had no one left to guard it."),
        PuzzleLesson(theme: .discoveredAttack, puzzleID: "52IWj",
                     intro: "Move one piece away, and the one behind it attacks. Follow the arrow.",
                     why: "The pawn gave check and uncovered your rook. White could only answer one of the two."),
        PuzzleLesson(theme: .mateIn2, puzzleID: "L9jVO",
                     intro: "Look for a check that leaves only one reply. Follow the arrow.",
                     why: "Your first check forced their only move. The second one was checkmate.")
    ]
}
