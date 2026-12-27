import KnightEngine

/// Small true things about a position, for putting moves into words. Nothing here guesses.
enum BoardFacts {
    /// "knight to f5", "queen takes the pawn on e5".
    static func words(_ move: ChessMove) -> String {
        if move.isCastle { return "castling" }
        let square = ChessPosition.name(move.to)
        let crown = move.promotion.map { ", becoming a \($0.spokenName)" } ?? ""
        if let captured = move.captured {
            return "\(move.kind.spokenName) takes the \(captured.spokenName)\(move.isEnPassant ? " in passing" : "") on \(square)\(crown)"
        }
        return "\(move.kind.spokenName) to \(square)\(crown)"
    }

    static func sentence(_ words: String) -> String { words.prefix(1).uppercased() + words.dropFirst() }

    static func list(_ parts: [String]) -> String {
        guard let last = parts.last, parts.count > 1 else { return parts.first ?? "" }
        return parts.dropLast().joined(separator: ", ") + " and " + last
    }

    /// The enemy pieces a move goes after at once, when there are two or more and the piece can't simply be taken.
    /// Only the king, bigger pieces and unguarded ones count.
    static func doubleAttack(by move: ChessMove, in position: ChessPosition) -> [(kind: Kind, square: Int)] {
        guard let after = position.playing(move) else { return [] }
        let me = position.side, piece = move.promotion ?? move.kind
        let targets = (0..<64).compactMap { square -> (kind: Kind, square: Int)? in
            guard let target = after.piece(at: square), target.side != me, target.kind != .pawn,
                  after.attackerSquares(of: square, by: me).contains(move.to) else { return nil }
            let isLoose = after.attackerSquares(of: square, by: me.other).isEmpty
            return target.kind == .king || target.kind.points > piece.points || isLoose ? (target.kind, square) : nil
        }
        guard targets.count > 1, !ExchangeMath.winning(in: after).contains(where: { $0.move.to == move.to }) else { return [] }
        return targets.sorted { ($0.kind == .king ? 100 : $0.kind.points) > ($1.kind == .king ? 100 : $1.kind.points) }
    }

    /// The pieces standing behind each other on a line of the piece that just moved: the first enemy, then the next.
    static func inLine(with move: ChessMove, in position: ChessPosition) -> [(front: Kind, back: Kind)] {
        guard let after = position.playing(move) else { return [] }
        let piece = move.promotion ?? move.kind, me = position.side
        var steps: [(Int, Int)] = []
        if piece == .rook || piece == .queen { steps += [(1, 0), (-1, 0), (0, 1), (0, -1)] }
        if piece == .bishop || piece == .queen { steps += [(1, 1), (1, -1), (-1, 1), (-1, -1)] }
        return steps.compactMap { across, up in
            var found: [Kind] = [], column = move.to & 7 + across, row = move.to >> 3 + up
            while (0..<8).contains(column), (0..<8).contains(row), found.count < 2 {
                if let next = after.piece(at: row * 8 + column) {
                    guard next.side != me else { return nil }
                    found.append(next.kind)
                }
                column += across
                row += up
            }
            return found.count == 2 ? (found[0], found[1]) : nil
        }
    }

    /// A piece that was waiting behind the one that moved, and what it attacks now that the way is clear.
    static func uncovered(by move: ChessMove, in position: ChessPosition) -> (by: Kind, target: Kind)? {
        guard !move.isCastle, let after = position.playing(move) else { return nil }
        let me = position.side
        let found = (0..<64).flatMap { square -> [(by: Kind, target: Kind)] in
            guard let target = after.piece(at: square), target.side != me, target.kind != .pawn else { return [] }
            let old = position.attackerSquares(of: square, by: me)
            return after.attackerSquares(of: square, by: me).filter { $0 != move.to && !old.contains($0) }
                .compactMap { after.piece(at: $0).map { ($0.kind, target.kind) } }
        }
        return found.max { ($0.target == .king ? 100 : $0.target.points) < ($1.target == .king ? 100 : $1.target.points) }
    }

    /// Plays a line out. Stops at the first move that isn't legal.
    static func play(_ line: [String], from position: ChessPosition) -> (end: ChessPosition, moves: [ChessMove]) {
        var end = position, moves: [ChessMove] = []
        for uci in line {
            guard let move = end.legalMove(uci: uci), let next = end.playing(move) else { break }
            moves.append(move)
            end = next
        }
        return (end, moves)
    }

    /// Pawns' worth that `side` comes out ahead by, once a capture at the end of the line has been answered.
    static func gain(for side: Side, over line: [String], from position: ChessPosition) -> Int {
        let (end, moves) = play(line, from: position)
        func lead(_ position: ChessPosition) -> Int { position.materialBalance * (side == .white ? 1 : -1) }
        guard let last = moves.last else { return 0 }
        let answer = last.isCapture ? ExchangeMath.winning(in: end).first { $0.move.to == last.to }?.gain ?? 0 : 0
        return lead(end) - lead(position) - answer * (end.side == side ? -1 : 1)
    }

    /// "a rook's worth", for a number of pawns.
    static func worth(_ pawns: Int) -> String {
        switch pawns {
        case ...1: return "a pawn's worth"
        case 2: return "two pawns' worth"
        case 3...4: return "a knight's worth"
        case 5...7: return "a rook's worth"
        default: return "a queen's worth"
        }
    }
}
