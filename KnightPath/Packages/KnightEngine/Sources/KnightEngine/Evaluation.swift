/// Static judgement of a position, in hundredths of a pawn, for the side to move.
/// Blends an opening score and an endgame score by how much material is left.
struct Evaluator: @unchecked Sendable {
    static let shared = Evaluator()

    /// `[kind * 64 + square]` from White's side; Black reads the mirrored square.
    private let opening: UnsafeMutablePointer<Int32>
    private let ending: UnsafeMutablePointer<Int32>
    private let passedMask: UnsafeMutablePointer<UInt64>
    private let fileMask: UnsafeMutablePointer<UInt64>
    /// The files on either side of a file.
    private let besideMask: UnsafeMutablePointer<UInt64>

    static let value: [Int32] = [100, 320, 335, 500, 960, 0]
    private static let phaseWeight = [0, 1, 1, 2, 4, 0]

    private init() {
        opening = .allocate(capacity: 384)
        ending = .allocate(capacity: 384)
        passedMask = .allocate(capacity: 128)
        fileMask = .allocate(capacity: 8)
        besideMask = .allocate(capacity: 8)
        for file in 0..<8 { fileMask[file] = 0x0101_0101_0101_0101 << UInt64(file) }
        for file in 0..<8 { besideMask[file] = (file > 0 ? fileMask[file - 1] : 0) | (file < 7 ? fileMask[file + 1] : 0) }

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
        late = late * scale(position, whiteLeads: late > 0) / 16
        var total = (early * weight + late * (24 - weight)) / 24

        // Help drive a bare king to the edge when there are no pawns left to promote.
        if position.pawns == 0, weight < 14, abs(total) > 300 {
            let strong: Side = total > 0 ? .white : .black
            let mine = position.kingSquare(strong), theirs = position.kingSquare(strong.other)
            let file = theirs & 7, rank = theirs >> 3
            let edge = max(3 - file, file - 4) + max(3 - rank, rank - 4)
            let bonus = Int32(edge * 12 + (7 - Evaluator.gap(mine, theirs)) * 8)
            total += total > 0 ? bonus : -bonus
        }
        return (position.side == .white ? total : -total) + 10
    }

    /// King steps between two squares.
    @inline(__always)
    private static func gap(_ a: Int, _ b: Int) -> Int { max(abs((a & 7) - (b & 7)), abs((a >> 3) - (b >> 3))) }

    /// Sixteenths of an endgame lead worth believing. Leads that are hard to win count for less.
    @inline(__always)
    private func scale(_ position: ChessPosition, whiteLeads: Bool) -> Int32 {
        let strong = position.pieces(whiteLeads ? .white : .black)
        let heavy = position.rooks | position.queens
        if position.pawns & strong == 0, (heavy & strong) == 0, ((position.knights | position.bishops) & strong).nonzeroBitCount < 2 {
            return 1
        }
        // Bishops on opposite colors, nothing else but pawns.
        if heavy | position.knights == 0, position.bishops.nonzeroBitCount == 2, (position.bishops & position.white).nonzeroBitCount == 1 {
            let dark: UInt64 = 0xAA55_AA55_AA55_AA55
            if (position.bishops & dark).nonzeroBitCount == 1 { return 9 }
        }
        return 16
    }

    @inline(__always)
    private func side(_ position: ChessPosition, _ side: Side, _ early: inout Int32, _ late: inout Int32, _ phase: inout Int) {
        let tables = Tables.shared
        let own = position.pieces(side), all = position.occupied
        let isWhite = side == .white
        let flip = isWhite ? 0 : 56
        let ownPawns = position.pawns & own
        let foePawns = position.pawns & ~own
        let notA: UInt64 = 0xFEFE_FEFE_FEFE_FEFE, notH: UInt64 = 0x7F7F_7F7F_7F7F_7F7F
        let foeGuards = isWhite ? (foePawns & notA) >> 9 | (foePawns & notH) >> 7 : (foePawns & notA) << 7 | (foePawns & notH) << 9
        let ownGuards = isWhite ? (ownPawns & notA) << 7 | (ownPawns & notH) << 9 : (ownPawns & notA) >> 9 | (ownPawns & notH) >> 7
        let useful = ~own & ~foeGuards

        let king = position.kingSquare(side), foeKing = position.kingSquare(side.other)
        let foeRing = tables.king[foeKing] | 1 << UInt64(foeKing)
        let foeZone = foeRing | (isWhite ? foeRing >> 8 : foeRing << 8)
        var hunters = 0, danger = 0

        @inline(__always) func place(_ kind: Kind, _ square: Int) {
            let index = Int(kind.rawValue) * 64 + (square ^ flip)
            early += opening[index]
            late += ending[index]
        }
        @inline(__always) func hunt(_ reach: UInt64, _ weight: Int) {
            let hits = (reach & foeZone).nonzeroBitCount
            if hits > 0 { hunters += 1; danger += weight * hits }
        }

        var board = ownPawns
        while board != 0 {
            let square = board.trailingZeroBitCount
            let bit = board & (0 &- board)
            board &= board - 1
            place(.pawn, square)
            let file = square & 7
            if (ownPawns & fileMask[file]).nonzeroBitCount > 1 { early -= 6; late -= 12 }
            if ownPawns & besideMask[file] == 0 {
                early -= foePawns & fileMask[file] == 0 ? 16 : 9
                late -= 12
            } else if ownGuards & bit != 0 {
                early += 7
                late += 5
            }
            if passedMask[(isWhite ? 0 : 64) + square] & foePawns == 0 {
                let step = Int32(isWhite ? square >> 3 : 7 - (square >> 3))
                early += step * 4
                late += step * step * 3
                if step >= 3 {
                    let front = square + (isWhite ? 8 : -8)
                    let pull = Int32(Evaluator.gap(foeKing, front) * 5 - Evaluator.gap(king, front) * 2)
                    late += pull * (step - 2)
                    if all & 1 << UInt64(front) != 0 { late -= step * step; early -= step * 2 }
                    if ownGuards & bit != 0 { late += step * 5 }
                }
            }
        }
        board = position.knights & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            let bit = board & (0 &- board)
            board &= board - 1
            place(.knight, square)
            phase += 1
            let reach = tables.knight[square]
            hunt(reach, 2)
            let free = Int32((reach & useful).nonzeroBitCount)
            early += free * 4 - 15
            late += free * 4 - 15
            let rank = isWhite ? square >> 3 : 7 - (square >> 3)
            if rank >= 3, rank <= 5, ownGuards & bit != 0,
               passedMask[(isWhite ? 0 : 64) + square] & besideMask[square & 7] & foePawns == 0 {
                early += 22
                late += 12
            }
        }
        board = position.bishops & own
        if board.nonzeroBitCount > 1 { early += 28; late += 46 }
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.bishop, square)
            phase += 1
            let reach = tables.bishop(square, all & ~(position.queens & own))
            hunt(reach, 2)
            let free = Int32((reach & useful).nonzeroBitCount)
            early += free * 4 - 22
            late += free * 5 - 26
        }
        board = position.rooks & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.rook, square)
            phase += 2
            let reach = tables.rook(square, all & ~((position.queens | position.rooks) & own))
            hunt(reach, 3)
            let free = Int32((reach & useful).nonzeroBitCount)
            early += free * 2 - 12
            late += free * 4 - 24
            let file = fileMask[square & 7]
            if ownPawns & file == 0 { early += foePawns & file == 0 ? 24 : 11 }
        }
        board = position.queens & own
        while board != 0 {
            let square = board.trailingZeroBitCount
            board &= board - 1
            place(.queen, square)
            phase += 4
            let reach = tables.rook(square, all) | tables.bishop(square, all)
            hunt(reach, 5)
            let free = Int32((reach & useful).nonzeroBitCount)
            early += free - 10
            late += free * 3 - 30
        }

        // One attacker is a visit; two or more with a queen about is a storm.
        if hunters >= 2 {
            let storm = position.queens & own != 0 ? danger * danger / 5 : danger * danger / 14
            early += Int32(min(storm, 420))
        }

        place(.king, king)
        let shield = tables.king[king] | (isWhite ? tables.king[king] << 8 : tables.king[king] >> 8)
        early += Int32(min(3, (shield & ownPawns).nonzeroBitCount)) * 11
        for file in max(0, (king & 7) - 1)...min(7, (king & 7) + 1) where ownPawns & fileMask[file] == 0 {
            early -= foePawns & fileMask[file] == 0 ? 20 : 13
        }
    }
}
