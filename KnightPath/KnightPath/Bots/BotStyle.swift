import Foundation
import KnightEngine

/// What a bot can see about a move before choosing it.
struct MoveTraits {
    let move: ChessMove
    /// Hundredths of a pawn compared with the engine's favourite. Zero or below.
    let gap: Int
    /// Points taken, in pawns.
    let taken: Int
    let givesCheck: Bool
    let castles: Bool
    /// Gives up the right to castle without castling.
    let losesCastling: Bool
    /// Ranks gained toward the other side. Negative when retreating.
    let advance: Int
    /// Pushes a pawn that shelters the bot's own king.
    let opensOwnKing: Bool
    /// Swaps for something of about equal worth.
    let trades: Bool
    /// Leaves the moved piece where something cheaper, or anything unopposed, can take it.
    let offersPiece: Bool
    /// Brings a knight or bishop off the back rank.
    let develops: Bool
    let moveNumber: Int
    let piecesLeft: Int

    init(_ line: EngineLine, best: Int, in position: ChessPosition) {
        let move = line.move
        let side = position.side
        self.move = move
        gap = min(0, line.centipawns - best)
        taken = move.captured?.points ?? 0
        let after = position.playing(move) ?? position
        givesCheck = after.isCheck
        castles = move.isCastle
        let rights: UInt8 = side == .white ? 3 : 12
        losesCastling = !move.isCastle && position.castling & rights != 0 && after.castling & rights == 0
        let forward = move.to / 8 - move.from / 8
        advance = side == .white ? forward : -forward
        let king = position.king(of: side)
        opensOwnKing = move.kind == .pawn && taken == 0 && abs(move.from % 8 - king % 8) <= 1
            && abs(move.from / 8 - king / 8) <= 2
        let attackers = after.attackers(of: move.to, by: side.other)
        let defenders = after.attackers(of: move.to, by: side)
        trades = taken > 0 && attackers > 0 && taken == move.kind.points
        offersPiece = attackers > 0 && (defenders == 0 || move.kind.points >= 5) && taken < move.kind.points
        develops = (move.kind == .knight || move.kind == .bishop) && move.from / 8 == (side == .white ? 0 : 7)
        moveNumber = position.fullmoves
        piecesLeft = position.pieceCount
    }
}

/// How a bot thinks: how far it looks, how steady it is, and what it likes.
struct BotStyle: Sendable {
    /// How many half-moves ahead it looks.
    var depth: Int
    var milliseconds: Int
    /// How many moves it weighs up. `nil` means every legal move.
    var breadth: Int?
    /// How loosely it picks among good moves, in hundredths of a pawn.
    var looseness: Double
    /// It never chooses to give away more than this, in hundredths of a pawn.
    var tolerance: Int
    /// How often it moves on instinct and misses the reply.
    var slipRate: Double
    /// The worst an instinctive move may cost, in hundredths of a pawn.
    var slipLimit: Int
    /// Extra liking for a move, in hundredths of a pawn.
    var taste: @Sendable (MoveTraits) -> Double

    /// Picks a move from the engine's ranked list. A slip is still a move this character would want.
    func choose(from lines: [EngineLine], in position: ChessPosition,
                using random: inout some RandomNumberGenerator) -> ChessMove? {
        guard let best = lines.first else { return nil }
        // Anyone finishes a game they can finish at once.
        if best.mateIn == 1 { return best.move }
        let traits = lines.map { MoveTraits($0, best: best.centipawns, in: position) }

        if Double.random(in: 0..<1, using: &random) < slipRate {
            // Instinct sees what a move takes and likes, but not what comes back.
            let tempting = traits.filter { $0.gap >= -slipLimit && $0.gap < 0 }
            if let pick = weighted(tempting, looseness: 60, using: &random, score: {
                Double($0.taken) * 60 + taste($0) + Double($0.gap) * 0.15
            }) { return pick.move }
        }
        let steady = traits.filter { $0.gap >= -tolerance }
        return weighted(steady, looseness: looseness, using: &random) { Double($0.gap) + taste($0) }?.move ?? best.move
    }

    private func weighted(_ options: [MoveTraits], looseness: Double, using random: inout some RandomNumberGenerator,
                          score: (MoveTraits) -> Double) -> MoveTraits? {
        guard !options.isEmpty else { return nil }
        let scores = options.map(score)
        let top = scores.max() ?? 0
        let weights = scores.map { exp(($0 - top) / max(1, looseness)) }
        var spot = Double.random(in: 0..<weights.reduce(0, +), using: &random)
        for (option, weight) in zip(options, weights) {
            spot -= weight
            if spot < 0 { return option }
        }
        return options.last
    }
}
