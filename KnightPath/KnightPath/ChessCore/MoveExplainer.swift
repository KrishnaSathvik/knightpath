import ChessKit

/// Says why a move isn't allowed, in words for someone new to chess.
/// ChessKit decides whether it is; this only looks for the reason.
enum MoveExplainer {
    /// Nil when the move is legal, or when there's nothing worth saying.
    static func reason(from: Square?, to: Square, in state: GameState) -> String? {
        let mine = state.currentPlayer
        guard let from, let piece = state.piece(at: from) else {
            guard let other = state.piece(at: to), other.side != mine else { return nil }
            return "That's a \(other.side.name.lowercased()) \(other.kind.spokenName). You play \(mine.name), so press a \(mine.name.lowercased()) piece."
        }
        guard from != to, !state.legalMoves(from: from).contains(to) else { return nil }
        if let own = state.piece(at: to), own.side == piece.side {
            return "That's your own \(own.kind.spokenName). Two pieces can't share a square."
        }
        let board = PieceMap(state)
        if let rule = shape(piece, from: from, to: to, board) { return rule }
        return safety(piece, from: from, to: to, board, isCheck: state.isCheck)
    }

    // MARK: - How each piece moves

    private static func shape(_ piece: Piece, from: Square, to: Square, _ board: PieceMap) -> String? {
        let across = abs(to.column - from.column), up = abs(to.row - from.row)
        switch piece.kind {
        case .pawn: return pawn(piece, from: from, to: to, board)
        case .knight:
            return across * up == 2 ? nil : "Knights move in an L: two squares one way, then one to the side."
        case .bishop where across != up: return "Bishops only move diagonally."
        case .rook where across != 0 && up != 0: return "Rooks move in straight lines: up, down or sideways."
        case .queen where across != up && across != 0 && up != 0:
            return "Queens move in a straight line or a diagonal one. That square is on neither."
        case .king where max(across, up) > 1:
            guard up == 0, across == 2, from.column == 4 else { return "The king moves just one square at a time." }
            return "You can't castle now. King and rook must not have moved, nothing may stand between them, and no enemy may attack the king's way."
        case .king: return nil
        default: break
        }
        guard let blocker = board.blocker(from: from, to: to) else { return nil }
        return "The \(blocker) is in the way. Only knights can jump."
    }

    private static func pawn(_ piece: Piece, from: Square, to: Square, _ board: PieceMap) -> String? {
        let across = abs(to.column - from.column), ahead = (to.row - from.row) * (piece.side == .white ? 1 : -1)
        if ahead <= 0 { return "Pawns only go forward, never back or sideways." }
        if across == 1, ahead == 1 { return board[to] == nil ? "Pawns step diagonally only to take a piece, and nothing is there to take." : nil }
        guard across == 0 else { return "Pawns walk straight ahead, and take one square diagonally." }
        if let blocker = board.blocker(from: from, to: to) { return "The \(blocker) is in the way. Only knights can jump." }
        if ahead == 1 || ahead == 2 && board[to] != nil {
            return board[to] == nil ? nil : "Pawns can't take straight ahead, only diagonally. A piece in front blocks them."
        }
        let isHome = from.row == (piece.side == .white ? 1 : 6)
        return ahead == 2 && isHome ? nil : "Pawns take one step at a time. Two squares are only for a pawn's first move."
    }

    // MARK: - The king comes first

    private static func safety(_ piece: Piece, from: Square, to: Square, _ board: PieceMap, isCheck: Bool) -> String? {
        var after = board
        after[from] = nil
        after[to] = piece
        guard let king = after.king(of: piece.side), let attacker = after.attackers(of: king, by: piece.side.opposite).first else {
            return "That piece can't go there."
        }
        if piece.kind == .king { return "The \(after.name(attacker)) attacks that square, so your king can't step there." }
        return isCheck ? "Your king is in check from the \(after.name(attacker)). Save him first."
            : "That would open your king to the \(after.name(attacker))."
    }
}

/// Where every piece stands, for looking along lines. Works without kings, as some exercises have none.
struct PieceMap {
    private var pieces: [Piece?]

    init(_ state: GameState) {
        pieces = Array(repeating: nil, count: 64)
        state.position.pieces.forEach { self[$0.square] = $0 }
    }

    subscript(square: Square) -> Piece? {
        get { pieces[square.row * 8 + square.column] }
        set { pieces[square.row * 8 + square.column] = newValue }
    }

    var squares: [Square] { Square.allCases.filter { self[$0] != nil } }

    /// "rook on e8".
    func name(_ square: Square) -> String { "\(self[square]?.kind.spokenName ?? "piece") on \(square.notation)" }

    func king(of side: PieceColor) -> Square? {
        squares.first { self[$0]?.kind == .king && self[$0]?.side == side }
    }

    /// The first piece standing between two squares on one line.
    func blocker(from: Square, to: Square) -> String? {
        let across = (to.column - from.column).signum(), up = (to.row - from.row).signum()
        var column = from.column + across, row = from.row + up
        while (column, row) != (to.column, to.row), (0..<8).contains(column), (0..<8).contains(row) {
            if pieces[row * 8 + column] != nil, let square = Square.at(column: column, row: row) { return name(square) }
            column += across
            row += up
        }
        return nil
    }

    func attackers(of target: Square, by side: PieceColor) -> [Square] {
        squares.filter { self[$0]?.side == side && attacks($0, target) }
    }

    /// Whether the piece on `from` could take on `to`. Says nothing about whose king that would leave open.
    func attacks(_ from: Square, _ to: Square) -> Bool {
        guard let piece = self[from], from != to else { return false }
        let across = abs(to.column - from.column), up = abs(to.row - from.row)
        switch piece.kind {
        case .pawn: return across == 1 && to.row - from.row == (piece.side == .white ? 1 : -1)
        case .knight: return across * up == 2
        case .king: return max(across, up) == 1
        case .bishop: return across == up && blocker(from: from, to: to) == nil
        case .rook: return (across == 0 || up == 0) && blocker(from: from, to: to) == nil
        case .queen: return (across == up || across == 0 || up == 0) && blocker(from: from, to: to) == nil
        }
    }
}
