import Foundation

enum GamePhase: Equatable {
    case playing
    case promotion(square: String)
    case over(result: GameResult)

    var isPromotion: Bool {
        if case .promotion = self { return true }
        return false
    }

    var isOver: Bool {
        if case .over = self { return true }
        return false
    }
}

enum DrawReason: String, Equatable, Codable, Sendable {
    case stalemate, fiftyMoves, repetition, insufficientMaterial, agreement

    var explanation: String {
        switch self {
        case .stalemate: return "No legal moves left, and no check"
        case .fiftyMoves: return "Fifty moves with no capture or pawn move"
        case .repetition: return "The same position came up three times"
        case .insufficientMaterial: return "Not enough pieces left to give mate"
        case .agreement: return "Both players agreed"
        }
    }
}

enum GameResult: Equatable, Sendable {
    case checkmate(winner: PieceColor)
    case resignation(winner: PieceColor)
    case timeout(winner: PieceColor)
    /// A boss battle's move limit ran out.
    case outOfMoves(winner: PieceColor)
    case draw(DrawReason)

    var winner: PieceColor? {
        switch self {
        case .checkmate(let winner), .resignation(let winner), .timeout(let winner), .outOfMoves(let winner): return winner
        case .draw: return nil
        }
    }

    /// Stable text for saved games.
    var code: String {
        switch self {
        case .checkmate(let winner): return "checkmate_\(winner.rawValue)"
        case .resignation(let winner): return "resignation_\(winner.rawValue)"
        case .timeout(let winner): return "timeout_\(winner.rawValue)"
        case .outOfMoves(let winner): return "outOfMoves_\(winner.rawValue)"
        case .draw(let reason): return "draw_\(reason.rawValue)"
        }
    }
}

enum PieceColor: String, Codable, Hashable, CaseIterable, Sendable {
    case white
    case black

    var opposite: PieceColor { self == .white ? .black : .white }
    var name: String { self == .white ? "White" : "Black" }
}
