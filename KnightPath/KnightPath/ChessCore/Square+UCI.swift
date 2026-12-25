import ChessKit

extension Square {
    /// Parses a two-character square name (`e2`). Returns nil for anything else.
    static func fromUCI(_ text: some StringProtocol) -> Square? {
        let name = text.lowercased()
        return Square.allCases.first { $0.notation == name }
    }

    /// 0 for the a-file through 7 for the h-file.
    var column: Int { file.number - 1 }
    /// 0 for the first rank through 7 for the eighth.
    var row: Int { rank.value - 1 }
    var isDark: Bool { (column + row) % 2 == 0 }

    static func at(column: Int, row: Int) -> Square? {
        guard (0..<8).contains(column), (0..<8).contains(row) else { return nil }
        return Square.allCases.first { $0.column == column && $0.row == row }
    }
}

extension Piece {
    var side: PieceColor { color == .white ? .white : .black }
}

extension Piece.Kind {
    var spokenName: String {
        switch self {
        case .king: return "king"
        case .queen: return "queen"
        case .rook: return "rook"
        case .bishop: return "bishop"
        case .knight: return "knight"
        case .pawn: return "pawn"
        }
    }

    /// Everyday material count in pawns.
    var points: Int {
        switch self {
        case .king: return 0
        case .queen: return 9
        case .rook: return 5
        case .bishop, .knight: return 3
        case .pawn: return 1
        }
    }

    var uciLetter: String {
        switch self {
        case .queen: return "q"
        case .rook: return "r"
        case .bishop: return "b"
        case .knight: return "n"
        case .king, .pawn: return ""
        }
    }

    static func promotion(uciLetter: String) -> Piece.Kind? {
        [.queen, .rook, .bishop, .knight].first { $0.uciLetter == uciLetter.lowercased() }
    }
}
