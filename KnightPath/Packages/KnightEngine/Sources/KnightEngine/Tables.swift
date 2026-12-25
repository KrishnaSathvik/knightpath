/// Precomputed attack masks and hash keys. Squares run a1 = 0 … h8 = 63.
final class Tables: @unchecked Sendable {
    static let shared = Tables()

    let knight: UnsafeMutablePointer<UInt64>
    let king: UnsafeMutablePointer<UInt64>
    /// `pawn[side * 64 + square]`: squares a pawn of `side` on `square` attacks.
    let pawn: UnsafeMutablePointer<UInt64>
    /// `ray[direction * 64 + square]`; directions 0-3 run toward h8, 4-7 toward a1.
    let ray: UnsafeMutablePointer<UInt64>
    /// `piece[(side * 6 + kind) * 64 + square]`.
    let pieceKey: UnsafeMutablePointer<UInt64>
    let castleKey: UnsafeMutablePointer<UInt64>
    let epKey: UnsafeMutablePointer<UInt64>
    let sideKey: UInt64

    static let steps: [(file: Int, rank: Int)] = [(0, 1), (1, 0), (1, 1), (-1, 1), (0, -1), (-1, 0), (-1, -1), (1, -1)]

    private init() {
        knight = .allocate(capacity: 64)
        king = .allocate(capacity: 64)
        pawn = .allocate(capacity: 128)
        ray = .allocate(capacity: 512)
        pieceKey = .allocate(capacity: 768)
        castleKey = .allocate(capacity: 16)
        epKey = .allocate(capacity: 8)

        func bit(_ file: Int, _ rank: Int) -> UInt64 {
            (0..<8).contains(file) && (0..<8).contains(rank) ? 1 << UInt64(rank * 8 + file) : 0
        }

        let jumps = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
        for square in 0..<64 {
            let file = square & 7, rank = square >> 3
            knight[square] = jumps.reduce(0) { $0 | bit(file + $1.0, rank + $1.1) }
            king[square] = Tables.steps.reduce(0) { $0 | bit(file + $1.file, rank + $1.rank) }
            pawn[square] = bit(file - 1, rank + 1) | bit(file + 1, rank + 1)
            pawn[64 + square] = bit(file - 1, rank - 1) | bit(file + 1, rank - 1)
            for (direction, step) in Tables.steps.enumerated() {
                var mask: UInt64 = 0
                var f = file + step.file, r = rank + step.rank
                while (0..<8).contains(f) && (0..<8).contains(r) {
                    mask |= bit(f, r)
                    f += step.file
                    r += step.rank
                }
                ray[direction * 64 + square] = mask
            }
        }

        var random = SplitMix64(seed: 0x4B_6E_69_67_68_74)
        for index in 0..<768 { pieceKey[index] = random.next() }
        for index in 0..<16 { castleKey[index] = random.next() }
        for index in 0..<8 { epKey[index] = random.next() }
        sideKey = random.next()
    }

    @inline(__always)
    func sliding(_ square: Int, _ occupied: UInt64, diagonal: Bool) -> UInt64 {
        // Straight lines are directions 0, 1, 4, 5; diagonals are 2, 3, 6, 7.
        let offset = diagonal ? 2 : 0
        var attacks: UInt64 = 0
        for step in 0..<2 {
            let up = ray[(offset + step) * 64 + square]
            let upHit = up & occupied
            attacks |= upHit == 0 ? up : up ^ ray[(offset + step) * 64 + upHit.trailingZeroBitCount]
            let down = ray[(offset + step + 4) * 64 + square]
            let downHit = down & occupied
            attacks |= downHit == 0 ? down : down ^ ray[(offset + step + 4) * 64 + (63 - downHit.leadingZeroBitCount)]
        }
        return attacks
    }

    @inline(__always) func rook(_ square: Int, _ occupied: UInt64) -> UInt64 {
        sliding(square, occupied, diagonal: false)
    }

    @inline(__always) func bishop(_ square: Int, _ occupied: UInt64) -> UInt64 {
        sliding(square, occupied, diagonal: true)
    }
}

/// Small seeded generator, so tests and hash keys are repeatable.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
