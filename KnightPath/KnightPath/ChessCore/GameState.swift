import Foundation
import Observation
import ChessKit

/// One finished half-move, with what the rest of the app needs to know about it.
struct PlayedMove: Equatable, Identifiable {
    /// 1 for White's first move, 2 for Black's reply, and so on.
    let ply: Int
    let color: PieceColor
    let from: Square
    let to: Square
    let uci: String
    let notation: String
    let fenBefore: String
    let fenAfter: String
    let captured: Piece.Kind?
    let givesCheck: Bool

    var id: Int { ply }
    var moveNumber: Int { (ply + 1) / 2 }
}

/// Wraps ChessKit's `Board`. Every rule comes from ChessKit; nothing here decides legality.
@Observable
final class GameState {
    private var board: Board
    private(set) var history: [PlayedMove] = []
    /// Boards before each move. Kept whole so taking a move back also restores the repetition count.
    @ObservationIgnored private var earlier: [Board] = []

    init() {
        board = Board(position: .standard)
    }

    init(fen: String) {
        board = Board(position: Position(fen: fen) ?? .standard)
    }

    var position: Position { board.position }
    var fen: String { board.position.fen }
    var currentPlayer: PieceColor { board.position.sideToMove == .white ? .white : .black }

    var isCheck: Bool {
        // On a board that was set up, ChessKit looks at the wrong king until someone moves.
        guard !history.isEmpty else {
            let pieces = PieceMap(self)
            return pieces.king(of: currentPlayer).map { !pieces.attackers(of: $0, by: currentPlayer.opposite).isEmpty } ?? false
        }
        switch board.state {
        case .check, .checkmate: return true
        default: return false
        }
    }

    /// Set once ChessKit says the game is over.
    var result: GameResult? {
        guard !history.isEmpty else { return nil }
        switch board.state {
        case .checkmate: return .checkmate(winner: currentPlayer.opposite)
        case .draw(let reason):
            switch reason {
            case .stalemate: return .draw(.stalemate)
            case .fiftyMoves: return .draw(.fiftyMoves)
            case .repetition: return .draw(.repetition)
            case .insufficientMaterial: return .draw(.insufficientMaterial)
            case .agreement: return .draw(.agreement)
            }
        default: return nil
        }
    }

    func piece(at square: Square) -> Piece? { board.position.piece(at: square) }
    func legalMoves(from square: Square) -> [Square] { board.legalMoves(forPieceAt: square) }
    func canMove(from: Square, to: Square) -> Bool { board.canMove(pieceAt: from, to: to) }

    func needsPromotion(from: Square, to: Square) -> Bool {
        guard let piece = piece(at: from), piece.kind == .pawn, canMove(from: from, to: to) else { return false }
        return to.rank.value == (piece.color == .white ? 8 : 1)
    }

    @discardableResult
    func makeMove(from: Square, to: Square, promotion: Piece.Kind? = nil) throws -> PlayedMove {
        guard let mover = piece(at: from), mover.side == currentPlayer, canMove(from: from, to: to) else {
            throw GameError.illegalMove
        }
        if needsPromotion(from: from, to: to), promotion == nil { throw GameError.promotionRequired }

        let before = board
        var captured = piece(at: to)?.kind
        if captured == nil, mover.kind == .pawn, from.file != to.file { captured = .pawn }

        guard var move = board.move(pieceAt: from, to: to) else { throw GameError.illegalMove }
        if case .promotion(let pending) = board.state, let promotion {
            move = board.completePromotion(of: pending, to: promotion)
        }

        earlier.append(before)
        let played = PlayedMove(
            ply: history.count + 1,
            color: mover.side,
            from: from,
            to: to,
            uci: from.notation + to.notation + (promotion?.uciLetter ?? ""),
            notation: move.san,
            fenBefore: before.position.fen,
            fenAfter: fen,
            captured: captured,
            givesCheck: isCheck
        )
        history.append(played)
        return played
    }

    func undo() {
        guard let previous = earlier.popLast() else { return }
        board = previous
        history.removeLast()
    }
}

enum GameError: Error, Equatable {
    case illegalMove
    case promotionRequired
}
