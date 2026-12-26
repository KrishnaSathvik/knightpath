import Foundation

/// Every sound the app can make, and which one an event gets.
enum SoundCue: Equatable {
    case move, capture, castle, promote, check
    case win, loss
    case puzzle, wrong
    case star(Int)
    case coins, clock

    /// Every recording in the app, to load ahead of time.
    static let allFiles = [move, capture, castle, promote, check, win, loss, puzzle, wrong, star(1), star(2), star(3), coins, clock].flatMap(\.files)

    /// The recordings to choose from, as named in Resources/Sounds. Moves take turns between three.
    var files: [String] {
        switch self {
        case .move: return ["move-1", "move-2", "move-3"]
        case .star(let number): return ["star-\(min(max(number, 1), 3))"]
        default: return ["\(self)"]
        }
    }

    /// One sound per move. The rarest news wins: check, then a new queen, castling, a capture, a plain move.
    /// The last move of a game or puzzle keeps to its wooden sound, so the ending has the air to itself.
    static func forMove(_ move: PlayedMove, isLast: Bool) -> SoundCue {
        if !isLast, move.givesCheck { return .check }
        if !isLast, move.uci.count == 5 { return .promote }
        if move.notation.hasPrefix("O-O") { return .castle }
        return move.captured == nil ? .move : .capture
    }

    /// Draws end quietly.
    static func forEnding(_ result: GameResult, player: PieceColor) -> SoundCue? {
        result.winner.map { $0 == player ? .win : .loss }
    }
}

/// Decides when a clock running out should tick: once for each of a side's last ten seconds.
struct LowTime {
    static let seconds = 1...10
    private var last: [PieceColor: Int] = [:]

    /// True the first time each low second comes up, so quick moves back and forth never tick twice.
    mutating func ticks(_ side: PieceColor, secondsLeft: Int) -> Bool {
        guard Self.seconds.contains(secondsLeft), last[side] != secondsLeft else { return false }
        last[side] = secondsLeft
        return true
    }
}
