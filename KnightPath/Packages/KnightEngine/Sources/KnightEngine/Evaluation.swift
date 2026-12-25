/// Static judgement of a position, in hundredths of a pawn, for the side to move.
/// Blends an opening score and an endgame score by how much material is left.
struct Evaluator: @unchecked Sendable {
    static let shared = Evaluator()

    /// `[kind * 64 + square]` from White's side; Black reads the mirrored square.
    private let opening: UnsafeMutablePointer<Int32>
    private let ending: UnsafeMutablePointer<Int32>
    private let passedMask: UnsafeMutablePointer<UInt64>
    private let fileMask: UnsafeMutablePointer<UInt64>

    static let value: [Int32] = [100, 320, 335, 500, 960, 0]
    private static let phaseWeight = [0, 1, 1, 2, 4, 0]

    private init() {
        opening = .allocate(capacity: 384)
        ending = .allocate(capacity: 384)
        passedMask = .allocate(capacity: 128)
        fileMask = .allocate(capacity: 8)
        for file in 0..<8 { fileMask[file] = 0x0101_0101_0101_0101 << UInt64(file) }

        for square in 0..<64 {
            let file = square & 7, rank = square >> 3
            // 0 on the rim, 3 in the middle.
            let central = min(min(file, 7 - file), min(rank, 7 - rank))
            let middleFile = min(file, 7 - file)

            func set(_ kind: Kind, _ early: Int, _ late: Int) {
                let base = Int(Evaluator.value[Int(kind.rawValue)])
                opening[Int(kind.rawValue) * 64 + square] = Int32(base + early)
                ending[Int(kind.rawValue) * 64 + square] = Int32(base + late)
            }

            let pawnCenter = middleFile == 3 ? [0, -18, 4, 22, 30, 34, 40, 0][rank]
                : middleFile == 2 ? [0, 0, 6, 12, 14, 22, 36, 0][rank] : [0, 4, 0, -2, 2, 10, 30, 0][rank]
            set(.pawn, pawnCenter, [0, 0, 4, 12, 28, 55, 95, 0][rank])
            set(.knight, [-38, -12, 12, 22][central] - (rank == 0 ? 6 : 0) + (rank >= 4 && central >= 2 ? 8 : 0),
                [-40, -14, 8, 18][central])
            set(.bishop, [-12, 6, 10, 12][central] - (rank == 0 ? 8 : 0), [-10, 0, 6, 10][central])
            set(.rook, rank == 6 ? 18 : rank == 0 ? middleFile * 3 : -2, rank == 6 ? 16 : 4)
            set(.queen, rank == 0 ? -2 : [-8, 0, 3, 4][central], [-24, -4, 14, 26][central])
            let shelter = rank == 0 ? [18, 30, 4, -8][middleFile] : -26 * min(rank, 4)
            set(.king, shelter, [-36, -8, 16, 30][central])

            var white: UInt64 = 0, black: UInt64 = 0
            for f in max(0, file - 1)...min(7, file + 1) {
                for r in 0..<8 {
                    if r > rank { white |= 1 << UInt64(r * 8 + f) }
                    if r < rank { black |= 1 << UInt64(r * 8 + f) }
                }
            }
            passedMask[square] = white
            passedMask[64 + square] = black
        }
    }

    @inline(__always)
    func score(_ position: ChessPosition) -> Int32 {
        var early: Int32 = 0, late: Int32 = 0, phase = 0
        side(position, .white, &early, &late, &phase)
        var foeEarly: Int32 = 0, foeLate: Int32 = 0
        side(position, .black, &foeEarly, &foeLate, &phase)
        early -= foeEarly
        late -= foeLate
        let weight = Int32(min(phase, 24))
        var total = (early * weight + late * (24 - weight)) / 24

        // Help drive a bare king to the edge when there are no pawns left to promote.
        if position.pawns == 0, weight < 14, abs(total) > 300 {
            let strong: Side = total > 0 ? .white : .black
            let mine = position.kingSquare(strong), theirs = position.kingSquare(strong.other)
            let file = theirs & 7, rank = theirs >> 3
            let edge = max(3 - file, file - 4) + max(3 - rank, rank - 4)
            let gap = max(abs((mine & 7) - file), abs((mine >> 3) - rank))
            let bonus = Int32(edge * 12 + (7 - gap) * 8)
            total += total > 0 ? bonus : -bonus
        }
        return (position.side == .white ? total : -total) + 10
    }

    @inline(__always)
    private func side(_ position: ChessPosition, _ side: Side, _ early: inout Int32, _ late: inout Int32, _ phase: inout Int) {
        let tables = Tables.shared
        let own = position.pieces(side), all = position.occupied
        let flip = side == .white ? 0 : 56
        let ownPawns = position.pawns & own
        let foePawns = position.pawns & ~own

        @inline(__always) func place(_ kind: Kind, _ square: Int) {
            let index = Int(kind.rawValue) * 64 + (square ^ flip)
            early += opening[index]
            late += ending[index]
        }

        var board = ownPawns
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.pawn, square)
            let file = fileMask[square & 7]
            if (ownPawns & file).nonzeroBitCount > 1 { early -= 6; late -= 12 }
            if passedMask[(side == .white ? 0 : 64) + square] & foePawns == 0 {
                let step = Int32(side == .white ? square >> 3 : 7 - (square >> 3))
                early += step * 4
                late += step * step * 3
            }
        }
        board = position.knights & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.knight, square)
            phase += 1
            let reach = Int32((tables.knight[square] & ~own).nonzeroBitCount)
            early += reach * 3 - 12
            late += reach * 3 - 12
        }
        board = position.bishops & own
        if board.nonzeroBitCount > 1 { early += 28; late += 42 }
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.bishop, square)
            phase += 1
            let reach = Int32((tables.bishop(square, all) & ~own).nonzeroBitCount)
            early += reach * 4 - 22
            late += reach * 4 - 22
        }
        board = position.rooks & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.rook, square)
            phase += 2
            let reach = Int32((tables.rook(square, all) & ~own).nonzeroBitCount)
            early += reach * 2 - 12
            late += reach * 3 - 18
            let file = fileMask[square & 7]
            if ownPawns & file == 0 { early += foePawns & file == 0 ? 20 : 10 }
        }
        board = position.queens & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.queen, square)
            phase += 4
            let reach = Int32(((tables.rook(square, all) | tables.bishop(square, all)) & ~own).nonzeroBitCount)
            early += reach - 10
            late += reach * 2 - 20
        }

        let king = position.kingSquare(side)
        place(.king, king)
        early += Int32((tables.king[king] & ownPawns).nonzeroBitCount) * 10
    }
}
