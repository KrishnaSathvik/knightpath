import Foundation
import ChessKit

/// ChessKit `Board` wrapper — all legality / mate / promotion via ChessKit, never hand-rolled.
@Observable
final class GameState {
    private var board: Board
    private(set) var moveHistory: [Move] = []
    private var undoFENs: [String] = []
    private var redoFENs: [String] = []
    private var redoMoves: [Move] = []
    
    var position: Position {
        board.position
    }
    
    var boardState: Board.State {
        board.state
    }
    
    var currentPlayer: PieceColor {
        position.sideToMove == .white ? .white : .black
    }
    
    var isCheck: Bool {
        switch board.state {
        case .check, .checkmate:
            return true
        default:
            return false
        }
    }
    
    var isCheckmate: Bool {
        if case .checkmate = board.state { return true }
        return false
    }
    
    var isStalemate: Bool {
        if case .draw(let reason) = board.state, reason == .stalemate {
            return true
        }
        return false
    }
    
    var isDraw: Bool {
        if case .draw = board.state { return true }
        return false
    }
    
    init() {
        self.board = Board(position: .standard)
    }
    
    init(fen: String) {
        if let parsed = Position(fen: fen) {
            self.board = Board(position: parsed)
        } else {
            self.board = Board(position: .standard)
        }
    }
    
    func legalMoves(from square: Square) -> [Square] {
        board.legalMoves(forPieceAt: square)
    }
    
    /// Every legal destination from every piece belonging to the side to move.
    func allLegalMoves() -> [(from: Square, to: Square)] {
        var result: [(from: Square, to: Square)] = []
        let side = position.sideToMove
        for square in Square.allCases {
            guard let piece = position.piece(at: square), piece.color == side else { continue }
            for end in board.legalMoves(forPieceAt: square) {
                result.append((square, end))
            }
        }
        return result
    }
    
    func canMove(from: Square, to: Square) -> Bool {
        board.canMove(pieceAt: from, to: to)
    }
    
    func piece(at square: Square) -> Piece? {
        position.piece(at: square)
    }
    
    /// True when moving `from → to` is a legal pawn move onto the promotion rank.
    func needsPromotion(from: Square, to: Square) -> Bool {
        guard let piece = position.piece(at: from), piece.kind == .pawn else { return false }
        guard canMove(from: from, to: to) else { return false }
        if piece.color == .white {
            return to.rank.value == 8
        }
        return to.rank.value == 1
    }
    
    func makeMove(from: Square, to: Square, promotion: Piece.Kind? = nil) throws {
        guard canMove(from: from, to: to) else {
            throw GameError.illegalMove
        }
        
        undoFENs.append(position.fen)
        redoFENs.removeAll()
        redoMoves.removeAll()
        
        guard let move = board.move(pieceAt: from, to: to) else {
            _ = undoFENs.popLast()
            throw GameError.illegalMove
        }
        
        if case .promotion(let promoMove) = board.state {
            guard let promotion else {
                // Roll back — caller should have asked for a piece first.
                if let fen = undoFENs.popLast(), let pos = Position(fen: fen) {
                    board = Board(position: pos)
                }
                throw GameError.promotionRequired
            }
            let completed = board.completePromotion(of: promoMove, to: promotion)
            moveHistory.append(completed)
        } else {
            moveHistory.append(move)
        }
    }
    
    func undo() {
        guard let fen = undoFENs.popLast(), let pos = Position(fen: fen) else { return }
        redoFENs.append(position.fen)
        if let last = moveHistory.popLast() {
            redoMoves.append(last)
        }
        board = Board(position: pos)
    }
    
    func redo() {
        guard let fen = redoFENs.popLast(), let pos = Position(fen: fen) else { return }
        undoFENs.append(position.fen)
        board = Board(position: pos)
        if let move = redoMoves.popLast() {
            moveHistory.append(move)
        }
    }
    
    func reset() {
        board = Board(position: .standard)
        moveHistory.removeAll()
        undoFENs.removeAll()
        redoFENs.removeAll()
        redoMoves.removeAll()
    }
    
    func load(fen: String) {
        guard let pos = Position(fen: fen) else { return }
        board = Board(position: pos)
        moveHistory.removeAll()
        undoFENs.removeAll()
        redoFENs.removeAll()
        redoMoves.removeAll()
    }
}

enum GameError: Error {
    case illegalMove
    case gameOver
    case promotionRequired
}
