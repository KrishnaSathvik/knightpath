import Foundation
import Observation
import ChessKit

/// The only ways to change a board. Everything goes through `GameViewModel.apply`.
enum BoardCommand: Equatable {
    case play(from: Square, to: Square, promotion: Piece.Kind? = nil)
    case undo
    case resign(PieceColor)
    case flagFell(PieceColor)
    case outOfMoves(PieceColor)
    case agreeDraw
    case reset(fen: String? = nil)
}

/// A piece with an identity that survives moves, so the board can slide it.
struct BoardPiece: Identifiable, Equatable {
    let id: Int
    var piece: Piece
    var square: Square
}

@MainActor
@Observable
final class GameViewModel {
    private(set) var gameState: GameState
    private(set) var phase: GamePhase = .playing
    private(set) var pieces: [BoardPiece] = []
    private(set) var selectedSquare: Square?
    private(set) var legalMoves: [Square] = []
    /// Squares beside a lifted king that he can't step on, because something attacks them.
    private(set) var unsafeSquares: [Square] = []
    private(set) var lastMove: (from: Square, to: Square)?
    /// The piece the last move took, so the board can clear it as the taker lands.
    private(set) var fallen: BoardPiece?

    /// Sides the person holding the phone may move. Both for two players, one against a bot.
    var playableSides: Set<PieceColor> = [.white, .black]
    /// Blocks touches while a bot thinks or a reply plays out.
    var isLocked = false
    /// Off for exercises, whose boards may have no kings and would count as drawn.
    @ObservationIgnored var endsGames = true
    /// No sounds or buzzes, for replaying a saved game.
    @ObservationIgnored var isSilent = false
    /// Puzzles and drills judge a move first, and may give it another sound.
    @ObservationIgnored var soundForMove: ((PlayedMove, _ isLast: Bool) -> SoundCue)?

    @ObservationIgnored var onMove: ((PlayedMove) -> Void)?
    @ObservationIgnored var onEnd: ((GameResult) -> Void)?
    /// A press that led nowhere: a square the held piece can't reach, or with nothing held, a piece that isn't theirs.
    @ObservationIgnored var onRefused: ((_ from: Square?, _ to: Square) -> Void)?
    /// Takes over every press, for exercises that ask for a square and not a move.
    @ObservationIgnored var onPress: ((Square) -> Void)?

    @ObservationIgnored private var startFEN: String?
    @ObservationIgnored private var promotionFrom: Square?
    @ObservationIgnored private var nextID = 0

    init(fen: String? = nil) {
        startFEN = fen
        gameState = fen.map(GameState.init(fen:)) ?? GameState()
        syncPieces()
    }

    var currentPlayer: PieceColor { gameState.currentPlayer }
    var canUndo: Bool { !gameState.history.isEmpty }
    var result: GameResult? {
        if case .over(let result) = phase { return result }
        return nil
    }

    // MARK: - The one way in

    @discardableResult
    func apply(_ command: BoardCommand) -> Bool {
        switch command {
        case .play(let from, let to, let promotion): return play(from: from, to: to, promotion: promotion)
        case .undo: undo()
        case .resign(let loser): finish(.resignation(winner: loser.opposite))
        case .flagFell(let loser): finish(.timeout(winner: loser.opposite))
        case .outOfMoves(let loser): finish(.outOfMoves(winner: loser.opposite))
        case .agreeDraw: finish(.draw(.agreement))
        case .reset(let fen): reset(fen: fen)
        }
        return true
    }

    /// Plays a move written like `e2e4` or `e7e8q`.
    @discardableResult
    func play(uci: String) -> Bool {
        guard uci.count >= 4, let from = Square.fromUCI(uci.prefix(2)),
              let to = Square.fromUCI(uci.dropFirst(2).prefix(2)) else { return false }
        return apply(.play(from: from, to: to, promotion: Piece.Kind.promotion(uciLetter: String(uci.dropFirst(4)))))
    }

    // MARK: - Touch

    var canTouch: Bool { phase == .playing && !isLocked && playableSides.contains(currentPlayer) }

    func canPickUp(_ square: Square) -> Bool {
        canTouch && onPress == nil && gameState.piece(at: square)?.side == currentPlayer
    }

    func select(_ square: Square) {
        guard canPickUp(square) else { return }
        selectedSquare = square
        legalMoves = gameState.legalMoves(from: square)
        unsafeSquares = []
        guard let piece = gameState.piece(at: square), piece.kind == .king else { return }
        unsafeSquares = Square.allCases.filter {
            $0 != square && abs($0.column - square.column) <= 1 && abs($0.row - square.row) <= 1
                && gameState.piece(at: $0)?.side != piece.side && !legalMoves.contains($0)
        }
    }

    func deselect() {
        selectedSquare = nil
        legalMoves = []
        unsafeSquares = []
    }

    func tap(_ square: Square) {
        guard canTouch else { return }
        if let onPress { return onPress(square) }
        if let selected = selectedSquare, legalMoves.contains(square) {
            apply(.play(from: selected, to: square))
        } else if selectedSquare == square {
            deselect()
        } else if !canPickUp(square) {
            refuse(square)
        } else {
            select(square)
            HapticsService.shared.tick()
        }
    }

    /// Puts the held piece back, and says so to whoever explains the rules.
    func refuse(_ target: Square) {
        let held = selectedSquare
        deselect()
        onRefused?(held, target)
    }

    func choosePromotion(_ kind: Piece.Kind) {
        guard case .promotion(let target) = phase, let from = promotionFrom, let to = Square.fromUCI(target) else { return }
        phase = .playing
        apply(.play(from: from, to: to, promotion: kind))
    }

    func cancelPromotion() {
        guard phase.isPromotion else { return }
        phase = .playing
        promotionFrom = nil
        deselect()
    }

    // MARK: - Material

    /// White's lead in pawns; negative when Black is ahead.
    var materialLead: Int {
        pieces.reduce(0) { $0 + ($1.piece.color == .white ? 1 : -1) * $1.piece.kind.points }
    }

    /// Pieces `color` has taken, smallest first.
    func captures(by color: PieceColor) -> [Piece.Kind] {
        gameState.history.filter { $0.color == color }.compactMap(\.captured).sorted { $0.points < $1.points }
    }

    // MARK: - Private

    private func play(from: Square, to: Square, promotion: Piece.Kind?) -> Bool {
        guard phase == .playing else { return false }
        if promotion == nil, gameState.needsPromotion(from: from, to: to) {
            promotionFrom = from
            phase = .promotion(square: to.notation)
            deselect()
            return false
        }
        guard let move = try? gameState.makeMove(from: from, to: to, promotion: promotion) else {
            deselect()
            return false
        }
        promotionFrom = nil
        lastMove = (from, to)
        deselect()
        slide(move)

        if !isSilent {
            if move.captured != nil { HapticsService.shared.capture() } else { HapticsService.shared.move() }
            let isLast = gameState.result != nil
            SoundService.shared.play(soundForMove?(move, isLast) ?? .forMove(move, isLast: isLast))
        }
        onMove?(move)
        if endsGames, let result = gameState.result {
            finish(result)
        } else if move.givesCheck, !isSilent {
            HapticsService.shared.check()
        }
        return true
    }

    private func finish(_ result: GameResult) {
        guard !phase.isOver else { return }
        phase = .over(result: result)
        deselect()
        if !isSilent { HapticsService.shared.checkmate() }
        onEnd?(result)
    }

    private func undo() {
        guard canUndo else { return }
        gameState.undo()
        phase = .playing
        promotionFrom = nil
        lastMove = gameState.history.last.map { ($0.from, $0.to) }
        fallen = nil
        deselect()
        syncPieces()
        HapticsService.shared.tick()
    }

    private func reset(fen: String?) {
        if let fen { startFEN = fen }
        gameState = startFEN.map(GameState.init(fen:)) ?? GameState()
        phase = .playing
        promotionFrom = nil
        lastMove = nil
        fallen = nil
        isLocked = false
        deselect()
        syncPieces()
    }

    private func slide(_ move: PlayedMove) {
        // En passant takes a pawn beside the square the taker lands on.
        fallen = move.captured == nil ? nil : pieces.first { $0.square == move.to }
            ?? pieces.first { $0.square.column == move.to.column && $0.square.row == move.from.row }
        pieces.removeAll { $0.square == move.to }
        if let mover = pieces.firstIndex(where: { $0.square == move.from }) { pieces[mover].square = move.to }
        syncPieces()
    }

    /// Lines the drawn pieces up with the board, keeping identities wherever a piece can be traced.
    private func syncPieces() {
        var wanted: [(square: Square, piece: Piece)] = Square.allCases.compactMap { square in
            gameState.piece(at: square).map { (square, $0) }
        }
        var kept: [BoardPiece] = []
        var loose: [BoardPiece] = []
        for old in pieces {
            if let match = wanted.firstIndex(where: { $0.square == old.square && $0.piece.color == old.piece.color
                && $0.piece.kind == old.piece.kind }) {
                kept.append(old)
                wanted.remove(at: match)
            } else {
                loose.append(old)
            }
        }
        for target in wanted {
            // Same piece elsewhere (castling rook, an undone move), else a pawn that was crowned here.
            let match = loose.firstIndex { $0.piece.color == target.piece.color && $0.piece.kind == target.piece.kind }
                ?? loose.firstIndex { $0.square == target.square && $0.piece.color == target.piece.color }
            if let match {
                kept.append(BoardPiece(id: loose[match].id, piece: target.piece, square: target.square))
                loose.remove(at: match)
            } else {
                kept.append(BoardPiece(id: nextID, piece: target.piece, square: target.square))
                nextID += 1
            }
        }
        pieces = kept.sorted { $0.id < $1.id }
    }
}
