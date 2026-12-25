import Foundation
import ChessKit

/// Intent passed through `GameViewModel.apply` — the sole board-mutation entry point.
enum BoardCommand: Equatable {
    case play(from: Square, to: Square, promotion: Piece.Kind?)
    case undo
    case resign
    case draw
    case reset
}

extension BoardCommand {
    static func play(from: Square, to: Square) -> BoardCommand {
        .play(from: from, to: to, promotion: nil)
    }
}

@Observable
final class GameViewModel {
    private(set) var gameState: GameState
    private(set) var phase: GamePhase = .playing
    
    private(set) var selectedSquare: Square?
    private(set) var legalMoves: [Square] = []
    private(set) var lastMove: (from: Square, to: Square)?
    
    private(set) var capturedPieces: (white: [Piece], black: [Piece]) = ([], [])
    
    /// Pending from-square while the promotion picker is open.
    private var promotionFrom: Square?
    
    init() {
        self.gameState = GameState()
    }
    
    init(fen: String) {
        self.gameState = GameState(fen: fen)
    }
    
    // MARK: - Sole mutation entry
    
    func apply(_ command: BoardCommand) {
        switch command {
        case .play(let from, let to, let promotion):
            executePlay(from: from, to: to, promotion: promotion)
        case .undo:
            executeUndo()
        case .resign:
            executeResign()
        case .draw:
            executeDraw()
        case .reset:
            executeReset()
        }
    }
    
    // MARK: - Selection (non-mutating board)
    
    func selectSquare(_ square: Square) {
        guard phase == .playing else { return }
        
        if let selected = selectedSquare {
            if selected == square {
                deselectSquare()
            } else if legalMoves.contains(square) {
                attemptMove(from: selected, to: square)
            } else if isSelectablePiece(at: square) {
                selectedSquare = square
                legalMoves = gameState.legalMoves(from: square)
                HapticsService.shared.move()
            } else {
                deselectSquare()
            }
        } else if isSelectablePiece(at: square) {
            selectedSquare = square
            legalMoves = gameState.legalMoves(from: square)
            HapticsService.shared.move()
        }
    }
    
    func deselectSquare() {
        selectedSquare = nil
        legalMoves = []
    }
    
    /// Convenience for views / bots — routes through `apply`.
    func attemptMove(from: Square, to: Square) {
        apply(.play(from: from, to: to))
    }
    
    func promoteTopiece(_ kind: Piece.Kind) {
        guard case .promotion(let squareStr, _) = phase,
              let from = promotionFrom ?? selectedSquare else {
            return
        }
        let target = Square(squareStr)
        apply(.play(from: from, to: target, promotion: kind))
    }
    
    func resign() {
        apply(.resign)
    }
    
    func reset() {
        apply(.reset)
    }
    
    func applyUndo() {
        apply(.undo)
    }
    
    var canUndo: Bool {
        !gameState.moveHistory.isEmpty
    }
    
    /// Material balance in pawns (white-positive): Q=9 R=5 B/N=3 P=1.
    var materialDiff: Int {
        let values: [Piece.Kind: Int] = [
            .pawn: 1, .knight: 3, .bishop: 3, .rook: 5, .queen: 9, .king: 0
        ]
        var score = 0
        for square in Square.allCases {
            guard let piece = gameState.piece(at: square) else { continue }
            let v = values[piece.kind] ?? 0
            score += piece.color == .white ? v : -v
        }
        return score
    }
    
    // MARK: - Private execution
    
    private func executePlay(from: Square, to: Square, promotion: Piece.Kind?) {
        guard phase == .playing || phase.isPromotion else { return }
        
        if promotion == nil, gameState.needsPromotion(from: from, to: to) {
            phase = .promotion(square: to.notation, availablePieces: ["queen", "rook", "bishop", "knight"])
            promotionFrom = from
            selectedSquare = from
            return
        }
        
        let wasCapture = isCapture(from: from, to: to)
        
        do {
            try gameState.makeMove(from: from, to: to, promotion: promotion)
            
            lastMove = (from, to)
            promotionFrom = nil
            phase = .playing
            deselectSquare()
            
            if wasCapture {
                HapticsService.shared.capture()
                SoundService.shared.capture()
            } else {
                HapticsService.shared.move()
                SoundService.shared.move()
            }
            updateCapturedPieces()
            syncPhaseFromBoard()
        } catch {
            if phase.isPromotion {
                phase = .playing
            }
            deselectSquare()
            promotionFrom = nil
        }
    }
    
    private func executeUndo() {
        guard phase == .playing || phase.isPromotion else { return }
        gameState.undo()
        phase = .playing
        selectedSquare = nil
        legalMoves = []
        lastMove = nil
        promotionFrom = nil
        updateCapturedPieces()
        HapticsService.shared.tick()
    }
    
    private func executeResign() {
        let winner = gameState.currentPlayer.opposite
        phase = .over(result: .resignation(winner: winner))
        HapticsService.shared.checkmate()
        SoundService.shared.victory()
    }
    
    private func executeDraw() {
        phase = .over(result: .draw)
        HapticsService.shared.tick()
    }
    
    private func executeReset() {
        gameState.reset()
        phase = .playing
        selectedSquare = nil
        legalMoves = []
        lastMove = nil
        promotionFrom = nil
        capturedPieces = ([], [])
    }
    
    private func syncPhaseFromBoard() {
        if gameState.isCheckmate {
            let winner = gameState.currentPlayer.opposite
            phase = .over(result: .checkmate(winner: winner))
            HapticsService.shared.checkmate()
            SoundService.shared.victory()
        } else if gameState.isStalemate || gameState.isDraw {
            phase = .over(result: gameState.isStalemate ? .stalemate : .draw)
            HapticsService.shared.checkmate()
        } else if gameState.isCheck {
            HapticsService.shared.check()
            SoundService.shared.check()
        }
    }
    
    private func isSelectablePiece(at square: Square) -> Bool {
        guard let piece = gameState.piece(at: square) else { return false }
        let side: Piece.Color = gameState.currentPlayer == .white ? .white : .black
        return piece.color == side
    }
    
    private func isCapture(from: Square, to: Square) -> Bool {
        if gameState.piece(at: to) != nil { return true }
        // En passant: destination empty but pawn move onto capture square.
        guard let piece = gameState.piece(at: from), piece.kind == .pawn else { return false }
        return from.file != to.file && gameState.piece(at: to) == nil
    }
    
    private func updateCapturedPieces() {
        var whiteCaptured: [Piece] = []
        var blackCaptured: [Piece] = []
        
        let currentPieces = Square.allCases.compactMap { gameState.piece(at: $0) }
        
        let startingCounts: [Piece.Kind: Int] = [
            .pawn: 8, .knight: 2, .bishop: 2, .rook: 2, .queen: 1, .king: 1
        ]
        
        for color: Piece.Color in [.white, .black] {
            for kind in [Piece.Kind.pawn, .knight, .bishop, .rook, .queen] {
                let currentCount = currentPieces.filter { $0.kind == kind && $0.color == color }.count
                let captured = (startingCounts[kind] ?? 0) - currentCount
                for _ in 0..<max(0, captured) {
                    // Square is required by ChessKit Piece init; captured tray ignores location.
                    let piece = Piece(kind, color: color, square: .a1)
                    if color == .white {
                        whiteCaptured.append(piece)
                    } else {
                        blackCaptured.append(piece)
                    }
                }
            }
        }
        
        capturedPieces = (whiteCaptured, blackCaptured)
    }
}
