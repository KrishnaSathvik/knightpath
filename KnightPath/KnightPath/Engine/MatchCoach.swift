import KnightEngine

/// A word of general advice. It says what to look for, and never which move to play: that's what hints are for.
struct CoachTip: Equatable {
    enum Kind: String, CaseIterable {
        case start, select, illegal, check, mate, promotion, enPassant, threat, stalemate, castle, capture

        /// How often one game may bring it up.
        fileprivate var limit: Int {
            switch self {
            case .illegal: return .max
            case .check, .mate, .capture: return 3
            case .threat: return 4
            case .stalemate: return 2
            case .start, .select, .promotion, .enPassant, .castle: return 1
            }
        }

        /// Worth saying even right after another tip.
        fileprivate var isUrgent: Bool { [.check, .mate, .illegal, .promotion, .enPassant].contains(self) }
    }

    let kind: Kind
    let text: String
}

/// Picks Pathy's tip for a turn, if there is one. Reads only what stands on the board.
struct MatchCoach {
    private var counts: [CoachTip.Kind: Int] = [:]
    private var lastPly = -100
    /// Half-moves to stay quiet after a tip, so nobody is talked through every move.
    private let quiet = 6

    /// `ply` is how many half-moves have been played.
    mutating func tip(fen: String, ply: Int) -> CoachTip? {
        guard let position = ChessPosition(fen: fen) else { return nil }
        for tip in MatchCoach.candidates(position, ply: ply) {
            guard counts[tip.kind, default: 0] < tip.kind.limit, tip.kind.isUrgent || ply - lastPly >= quiet else { continue }
            counts[tip.kind, default: 0] += 1
            lastPly = ply
            return tip
        }
        return nil
    }

    /// The most pressing first.
    private static func candidates(_ position: ChessPosition, ply: Int) -> [CoachTip] {
        var tips: [CoachTip] = []
        let moves = position.legalMoves()
        if ply < 2 {
            tips.append(CoachTip(kind: .start, text: "Press one of your pieces, and dots show where it can go. Pawns in the middle are a fine way to begin."))
        }
        let nexts = moves.map { ($0, position.playing($0)) }
        if nexts.contains(where: { $0.1?.isCheckmate == true }) {
            tips.append(CoachTip(kind: .mate, text: "There's a checkmate on the board! Look for a check the king can't get out of."))
        }
        if position.isCheck { tips.append(CoachTip(kind: .check, text: check(position, moves))) }
        if moves.contains(where: { $0.promotion != nil }) {
            tips.append(CoachTip(kind: .promotion, text: "One of your pawns is a step from the far side. Get it there and it becomes a queen."))
        }
        if moves.contains(where: \.isEnPassant) {
            tips.append(CoachTip(kind: .enPassant, text: "A rare one! A pawn that just ran two squares past yours can be taken as if it had gone one. It's called en passant, and it's now or never."))
        }
        if let threat = threat(to: position) { tips.append(threat) }
        if nexts.contains(where: { $0.1?.isStalemate == true }) {
            tips.append(CoachTip(kind: .stalemate, text: "Careful now. If their king isn't in check but has no move left, it's stalemate, and that's only a draw."))
        }
        if moves.contains(where: \.isCastle) {
            tips.append(CoachTip(kind: .castle, text: "You can castle! Move your king two squares toward a rook, and the rook hops over him. It tucks him away safely."))
        }
        if !ExchangeMath.winning(in: position).isEmpty {
            tips.append(CoachTip(kind: .capture, text: "Something is there for the taking. Before you take, check who could take back."))
        }
        return tips
    }

    /// Only the ways out that this position really has.
    private static func check(_ position: ChessPosition, _ moves: [ChessMove]) -> String {
        let attackers = position.attackerSquares(of: position.king(of: position.side), by: position.side.other)
        var ways: [String] = []
        if moves.contains(where: { $0.kind == .king && !attackers.contains($0.to) }) { ways.append("move him to a safe square") }
        if moves.contains(where: { $0.kind != .king && !$0.isCapture }) { ways.append("block with another piece") }
        if moves.contains(where: { attackers.contains($0.to) || $0.isEnPassant }) { ways.append("take the attacker") }
        guard let last = ways.last else { return "Your king is in check." }
        let list = ways.count == 1 ? last : ways.dropLast().joined(separator: ", ") + " or " + last
        return "Check! Your king is under attack. You can \(list)."
    }

    private static func threat(to position: ChessPosition) -> CoachTip? {
        guard let theirs = ExchangeMath.passed(position),
              let worst = ExchangeMath.winning(in: theirs).first(where: { $0.gain >= 2 }), let target = worst.move.captured else { return nil }
        let square = worst.move.to, attackers = theirs.attackerSquares(of: square, by: theirs.side).count
        // Guarding only helps when their piece would cost at least as much, and nothing backs it up.
        let canGuard = worst.move.kind == .king || worst.move.kind.points >= target.points && attackers == 1
        let text = "Their \(worst.move.kind.spokenName) is after your \(target.spokenName) on \(ChessPosition.name(square)). You could move it\(canGuard ? ", guard it" : "") or strike first."
        return CoachTip(kind: .threat, text: text)
    }
}
