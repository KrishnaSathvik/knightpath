import KnightEngine

/// What comes of taking on a square, once everyone who can take back has. Uses legal moves only, so a pinned guard doesn't count.
enum ExchangeMath {
    /// Pawns won by a capture, or lost when negative. Each side may stop as soon as going on would cost it.
    static func gain(of move: ChessMove, in position: ChessPosition) -> Int {
        guard let after = position.playing(move) else { return 0 }
        let promoted = move.promotion.map { $0.points - Kind.pawn.points } ?? 0
        let won = (move.captured?.points ?? 0) + promoted
        let answer = after.legalMoves().filter { $0.to == move.to && $0.isCapture }.min { $0.kind.points < $1.kind.points }
        return won - max(0, answer.map { gain(of: $0, in: after) } ?? 0)
    }

    /// The captures that win something, best first.
    static func winning(in position: ChessPosition) -> [(move: ChessMove, gain: Int)] {
        position.legalMoves().filter(\.isCapture).map { ($0, gain(of: $0, in: position)) }.filter { $0.gain > 0 }.sorted { $0.gain > $1.gain }
    }

    /// The same board with the other side to move: what they'd do if they had another turn. Nil when a king is in check.
    static func passed(_ position: ChessPosition) -> ChessPosition? {
        guard !position.isCheck else { return nil }
        var fields = position.fen.split(separator: " ").map(String.init)
        fields[1] = position.side == .white ? "b" : "w"
        fields[3] = "-"
        return ChessPosition(fen: fields.joined(separator: " "))
    }
}

extension Kind {
    var spokenName: String {
        switch self {
        case .pawn: return "pawn"
        case .knight: return "knight"
        case .bishop: return "bishop"
        case .rook: return "rook"
        case .queen: return "queen"
        case .king: return "king"
        }
    }
}
