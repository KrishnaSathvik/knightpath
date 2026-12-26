public enum Side: UInt8, Sendable, CaseIterable {
    case white, black
    public var other: Side { self == .white ? .black : .white }
}

public enum Kind: UInt8, Sendable, CaseIterable {
    case pawn, knight, bishop, rook, queen, king

    public var letter: Character { ["p", "n", "b", "r", "q", "k"][Int(rawValue)] }

    public init?(letter: Character) {
        guard let kind = Kind.allCases.first(where: { $0.letter == Character(letter.lowercased()) }) else { return nil }
        self = kind
    }

    /// Everyday material count in pawns.
    public var points: Int { [1, 3, 3, 5, 9, 0][Int(rawValue)] }
}

/// A move, packed in one word: from, to, promotion, flags, moved kind, captured kind.
public struct ChessMove: Hashable, Sendable, CustomStringConvertible {
    var raw: UInt32

    static let none = ChessMove(raw: 0)

    init(raw: UInt32) { self.raw = raw }

    @inline(__always)
    init(_ from: Int, _ to: Int, _ kind: Kind, captured: Kind? = nil, promotion: Kind? = nil,
         enPassant: Bool = false, castle: Bool = false, double: Bool = false) {
        var value = UInt32(from) | UInt32(to) << 6
        if let promotion { value |= UInt32(promotion.rawValue) << 12 }
        if let captured { value |= 1 << 15 | UInt32(captured.rawValue) << 22 }
        if enPassant { value |= 1 << 16 }
        if castle { value |= 1 << 17 }
        if double { value |= 1 << 18 }
        value |= UInt32(kind.rawValue) << 19
        raw = value
    }

    @inline(__always) public var from: Int { Int(raw & 63) }
    @inline(__always) public var to: Int { Int(raw >> 6 & 63) }
    @inline(__always) public var isCapture: Bool { raw & 1 << 15 != 0 }
    @inline(__always) public var isEnPassant: Bool { raw & 1 << 16 != 0 }
    @inline(__always) public var isCastle: Bool { raw & 1 << 17 != 0 }
    @inline(__always) var isDouble: Bool { raw & 1 << 18 != 0 }
    @inline(__always) public var kind: Kind { Kind(rawValue: UInt8(raw >> 19 & 7)) ?? .pawn }
    @inline(__always) public var captured: Kind? { isCapture ? Kind(rawValue: UInt8(raw >> 22 & 7)) : nil }
    /// Pawns never promote to a pawn, so 0 doubles as "no promotion".
    @inline(__always) public var promotion: Kind? {
        let value = UInt8(raw >> 12 & 7)
        return value == 0 ? nil : Kind(rawValue: value)
    }

    /// Long form, such as `e2e4` or `e7e8q`.
    public var uci: String {
        ChessPosition.name(from) + ChessPosition.name(to) + (promotion.map { String($0.letter) } ?? "")
    }

    public var description: String { uci }
}

/// A full chess position with every rule: checks, castling, en passant, promotion and draws.
/// Small value type, so the search copies it instead of undoing moves.
public struct ChessPosition: Equatable, Sendable {
    var white: UInt64 = 0, black: UInt64 = 0
    var pawns: UInt64 = 0, knights: UInt64 = 0, bishops: UInt64 = 0
    var rooks: UInt64 = 0, queens: UInt64 = 0, kings: UInt64 = 0
    public internal(set) var side: Side = .white
    /// Bits: 1 white short, 2 white long, 4 black short, 8 black long.
    public internal(set) var castling: UInt8 = 0
    /// En passant target, kept only when a pawn stands ready to take. -1 when there is none.
    var enPassant: Int = -1
    public internal(set) var halfmoves = 0
    public internal(set) var fullmoves = 1
    /// Equal positions have equal keys, for repetition checks.
    public internal(set) var key: UInt64 = 0

    public static let startFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

    /// The starting position.
    public init() {
        self = ChessPosition(fen: ChessPosition.startFEN) ?? ChessPosition(empty: ())
    }

    private init(empty: Void) {}

    @inline(__always) var occupied: UInt64 { white | black }
    @inline(__always) func pieces(_ side: Side) -> UInt64 { side == .white ? white : black }

    @inline(__always)
    func bitboard(_ kind: Kind) -> UInt64 {
        switch kind {
        case .pawn: return pawns
        case .knight: return knights
        case .bishop: return bishops
        case .rook: return rooks
        case .queen: return queens
        case .king: return kings
        }
    }

    @inline(__always)
    func kind(at bit: UInt64) -> Kind? {
        if pawns & bit != 0 { return .pawn }
        if knights & bit != 0 { return .knight }
        if bishops & bit != 0 { return .bishop }
        if rooks & bit != 0 { return .rook }
        if queens & bit != 0 { return .queen }
        if kings & bit != 0 { return .king }
        return nil
    }

    public func piece(at square: Int) -> (side: Side, kind: Kind)? {
        guard (0..<64).contains(square) else { return nil }
        let bit: UInt64 = 1 << UInt64(square)
        guard let kind = kind(at: bit) else { return nil }
        return (white & bit != 0 ? .white : .black, kind)
    }

    public static func name(_ square: Int) -> String {
        let file = Character(UnicodeScalar(UInt8(97 + square & 7)))
        return "\(file)\(square >> 3 + 1)"
    }

    public static func square(_ name: some StringProtocol) -> Int? {
        let values = Array(name.utf8)
        guard values.count == 2, (97...104).contains(values[0]), (49...56).contains(values[1]) else { return nil }
        return Int(values[1] - 49) * 8 + Int(values[0] - 97)
    }

    // MARK: Attacks

    @inline(__always)
    func isAttacked(_ square: Int, by attacker: Side) -> Bool {
        let tables = Tables.shared
        let theirs = pieces(attacker)
        if tables.pawn[Int(attacker.other.rawValue) * 64 + square] & pawns & theirs != 0 { return true }
        if tables.knight[square] & knights & theirs != 0 { return true }
        if tables.king[square] & kings & theirs != 0 { return true }
        let straight = (rooks | queens) & theirs
        if straight != 0, tables.rook(square, occupied) & straight != 0 { return true }
        let diagonal = (bishops | queens) & theirs
        return diagonal != 0 && tables.bishop(square, occupied) & diagonal != 0
    }

    @inline(__always)
    func kingSquare(_ side: Side) -> Int { (kings & pieces(side)).trailingZeroBitCount }

    /// The side to move is in check.
    public var isCheck: Bool { isAttacked(kingSquare(side), by: side.other) }

    // MARK: Moves

    /// Writes pseudo-legal moves; a move is legal when `isLegal` agrees.
    @inline(__always)
    func generate(into list: UnsafeMutablePointer<ChessMove>, capturesOnly: Bool = false) -> Int {
        let tables = Tables.shared
        var count = 0
        let own = pieces(side), enemy = pieces(side.other), all = own | enemy
        let isWhite = side == .white

        @inline(__always) func add(_ move: ChessMove) {
            list[count] = move
            count += 1
        }
        @inline(__always) func addTargets(_ from: Int, _ kind: Kind, _ targets: UInt64) {
            var takes = targets & enemy
            while takes != 0 {
                let to = takes.trailingZeroBitCount
                takes &= takes - 1
                add(ChessMove(from, to, kind, captured: self.kind(at: 1 << UInt64(to))))
            }
            if capturesOnly { return }
            var quiet = targets & ~all
            while quiet != 0 {
                let to = quiet.trailingZeroBitCount
                quiet &= quiet - 1
                add(ChessMove(from, to, kind))
            }
        }
        @inline(__always) func addPawn(_ from: Int, _ to: Int, _ captured: Kind?) {
            if to >= 56 || to < 8 {
                add(ChessMove(from, to, .pawn, captured: captured, promotion: .queen))
                add(ChessMove(from, to, .pawn, captured: captured, promotion: .knight))
                add(ChessMove(from, to, .pawn, captured: captured, promotion: .rook))
                add(ChessMove(from, to, .pawn, captured: captured, promotion: .bishop))
            } else {
                add(ChessMove(from, to, .pawn, captured: captured))
            }
        }

        var pieces = pawns & own
        while pieces != 0 {
            let from = pieces.trailingZeroBitCount
            pieces &= pieces - 1
            let attacks = tables.pawn[Int(side.rawValue) * 64 + from]
            var takes = attacks & enemy
            while takes != 0 {
                let to = takes.trailingZeroBitCount
                takes &= takes - 1
                addPawn(from, to, kind(at: 1 << UInt64(to)))
            }
            if enPassant >= 0, attacks & 1 << UInt64(enPassant) != 0 {
                add(ChessMove(from, enPassant, .pawn, captured: .pawn, enPassant: true))
            }
            let one = from + (isWhite ? 8 : -8)
            if all & 1 << UInt64(one) == 0 {
                if !capturesOnly || one >= 56 || one < 8 { addPawn(from, one, nil) }
                let homeRank = isWhite ? 1 : 6
                let two = one + (isWhite ? 8 : -8)
                if !capturesOnly, from >> 3 == homeRank, all & 1 << UInt64(two) == 0 {
                    add(ChessMove(from, two, .pawn, double: true))
                }
            }
        }

        pieces = knights & own
        while pieces != 0 {
            let from = pieces.trailingZeroBitCount
            pieces &= pieces - 1
            addTargets(from, .knight, tables.knight[from])
        }
        pieces = bishops & own
        while pieces != 0 {
            let from = pieces.trailingZeroBitCount
            pieces &= pieces - 1
            addTargets(from, .bishop, tables.bishop(from, all))
        }
        pieces = rooks & own
        while pieces != 0 {
            let from = pieces.trailingZeroBitCount
            pieces &= pieces - 1
            addTargets(from, .rook, tables.rook(from, all))
        }
        pieces = queens & own
        while pieces != 0 {
            let from = pieces.trailingZeroBitCount
            pieces &= pieces - 1
            addTargets(from, .queen, tables.rook(from, all) | tables.bishop(from, all))
        }

        let king = kingSquare(side)
        addTargets(king, .king, tables.king[king])

        if !capturesOnly, castling & (isWhite ? 3 : 12) != 0 {
            let home = isWhite ? 4 : 60
            let foe = side.other
            if !isAttacked(home, by: foe) {
                if castling & (isWhite ? 1 : 4) != 0, all & (0x60 << UInt64(home - 4)) == 0,
                   !isAttacked(home + 1, by: foe) {
                    add(ChessMove(home, home + 2, .king, castle: true))
                }
                if castling & (isWhite ? 2 : 8) != 0, all & (0x0E << UInt64(home - 4)) == 0,
                   !isAttacked(home - 1, by: foe) {
                    add(ChessMove(home, home - 2, .king, castle: true))
                }
            }
        }
        return count
    }

    /// The position after `move`, which must come from this position's move list.
    @inline(__always)
    func after(_ move: ChessMove) -> ChessPosition {
        var next = self
        let tables = Tables.shared
        let mover = side
        let offset = Int(mover.rawValue) * 384
        let foeOffset = Int(mover.other.rawValue) * 384
        let from = move.from, to = move.to, kind = move.kind

        if enPassant >= 0 { next.key ^= tables.epKey[enPassant & 7] }
        next.enPassant = -1

        if let captured = move.captured {
            let square = move.isEnPassant ? to + (mover == .white ? -8 : 8) : to
            next.flip(captured, mover.other, 1 << UInt64(square))
            next.key ^= tables.pieceKey[foeOffset + Int(captured.rawValue) * 64 + square]
        }

        next.flip(kind, mover, 1 << UInt64(from))
        next.key ^= tables.pieceKey[offset + Int(kind.rawValue) * 64 + from]
        let landing = move.promotion ?? kind
        next.flip(landing, mover, 1 << UInt64(to))
        next.key ^= tables.pieceKey[offset + Int(landing.rawValue) * 64 + to]

        if move.isCastle {
            let rookFrom = to > from ? from + 3 : from - 4
            let rookTo = to > from ? from + 1 : from - 1
            next.flip(.rook, mover, 1 << UInt64(rookFrom) | 1 << UInt64(rookTo))
            next.key ^= tables.pieceKey[offset + 192 + rookFrom] ^ tables.pieceKey[offset + 192 + rookTo]
        }

        if castling != 0 {
            var rights = castling
            if from == 4 || to == 4 { rights &= ~3 }
            if from == 60 || to == 60 { rights &= ~12 }
            if from == 7 || to == 7 { rights &= ~1 }
            if from == 0 || to == 0 { rights &= ~2 }
            if from == 63 || to == 63 { rights &= ~4 }
            if from == 56 || to == 56 { rights &= ~8 }
            if rights != castling {
                next.key ^= tables.castleKey[Int(castling)] ^ tables.castleKey[Int(rights)]
                next.castling = rights
            }
        }

        if move.isDouble {
            let target = (from + to) / 2
            if tables.pawn[Int(mover.rawValue) * 64 + target] & next.pawns & next.pieces(mover.other) != 0 {
                next.enPassant = target
                next.key ^= tables.epKey[target & 7]
            }
        }

        next.halfmoves = kind == .pawn || move.isCapture ? 0 : halfmoves + 1
        if mover == .black { next.fullmoves += 1 }
        next.side = mover.other
        next.key ^= tables.sideKey
        return next
    }

    @inline(__always)
    private mutating func flip(_ kind: Kind, _ side: Side, _ bits: UInt64) {
        if side == .white { white ^= bits } else { black ^= bits }
        switch kind {
        case .pawn: pawns ^= bits
        case .knight: knights ^= bits
        case .bishop: bishops ^= bits
        case .rook: rooks ^= bits
        case .queen: queens ^= bits
        case .king: kings ^= bits
        }
    }

    /// Passing the turn, used only inside the search.
    func skipped() -> ChessPosition {
        var next = self
        if enPassant >= 0 { next.key ^= Tables.shared.epKey[enPassant & 7] }
        next.enPassant = -1
        next.side = side.other
        next.key ^= Tables.shared.sideKey
        next.halfmoves += 1
        return next
    }

    /// True when the side that just moved left its king in check.
    @inline(__always)
    var leavesKingInCheck: Bool { isAttacked(kingSquare(side.other), by: side) }

    public func legalMoves() -> [ChessMove] {
        withUnsafeTemporaryAllocation(of: ChessMove.self, capacity: 256) { buffer in
            guard let base = buffer.baseAddress else { return [] }
            let count = generate(into: base)
            return (0..<count).map { base[$0] }.filter { !after($0).leavesKingInCheck }
        }
    }

    public func legalMove(uci: String) -> ChessMove? {
        legalMoves().first { $0.uci == uci.lowercased() }
    }

    /// Plays a legal move. Returns nil when the move isn't legal here.
    public func playing(_ move: ChessMove) -> ChessPosition? {
        legalMoves().contains(move) ? after(move) : nil
    }

    public func playing(uci: String) -> ChessPosition? {
        legalMove(uci: uci).map(after)
    }

    public var isCheckmate: Bool { isCheck && legalMoves().isEmpty }
    public var isStalemate: Bool { !isCheck && legalMoves().isEmpty }

    /// Neither side has enough pieces left to give mate.
    public var isInsufficientMaterial: Bool {
        if pawns | rooks | queens != 0 { return false }
        let minors = knights | bishops
        if minors.nonzeroBitCount <= 1 { return true }
        let darkSquares: UInt64 = 0xAA55_AA55_AA55_AA55
        return knights == 0 && (bishops & darkSquares == 0 || bishops & ~darkSquares == 0)
    }

    /// Material in pawns, White minus Black.
    public var materialBalance: Int {
        Kind.allCases.reduce(0) { total, kind in
            let board = bitboard(kind)
            return total + kind.points * ((board & white).nonzeroBitCount - (board & black).nonzeroBitCount)
        }
    }

    /// Counts every line of play to `depth`, to check the rules against published totals.
    public func perft(_ depth: Int) -> Int {
        guard depth > 0 else { return 1 }
        return withUnsafeTemporaryAllocation(of: ChessMove.self, capacity: 256) { buffer in
            guard let base = buffer.baseAddress else { return 0 }
            let count = generate(into: base)
            var total = 0
            for index in 0..<count {
                let next = after(base[index])
                if !next.leavesKingInCheck { total += depth == 1 ? 1 : next.perft(depth - 1) }
            }
            return total
        }
    }

    // MARK: FEN

    public init?(fen: String) {
        let fields = fen.split(separator: " ").map(String.init)
        guard fields.count >= 2 else { return nil }
        let ranks = fields[0].split(separator: "/", omittingEmptySubsequences: false)
        guard ranks.count == 8 else { return nil }
        for (row, text) in ranks.enumerated() {
            var file = 0
            for character in text {
                if let gap = character.wholeNumberValue {
                    guard (1...8).contains(gap) else { return nil }
                    file += gap
                } else {
                    guard file < 8, let kind = Kind(letter: character) else { return nil }
                    flip(kind, character.isUppercase ? .white : .black, 1 << UInt64((7 - row) * 8 + file))
                    file += 1
                }
            }
            guard file == 8 else { return nil }
        }
        guard (kings & white).nonzeroBitCount == 1, (kings & black).nonzeroBitCount == 1,
              pawns & 0xFF00_0000_0000_00FF == 0 else { return nil }

        switch fields[1] {
        case "w": side = .white
        case "b": side = .black
        default: return nil
        }

        if fields.count > 2 {
            func holds(_ king: Int, _ rook: Int, _ mask: UInt64) -> Bool {
                kings & mask & 1 << UInt64(king) != 0 && rooks & mask & 1 << UInt64(rook) != 0
            }
            if fields[2].contains("K"), holds(4, 7, white) { castling |= 1 }
            if fields[2].contains("Q"), holds(4, 0, white) { castling |= 2 }
            if fields[2].contains("k"), holds(60, 63, black) { castling |= 4 }
            if fields[2].contains("q"), holds(60, 56, black) { castling |= 8 }
        }
        if fields.count > 3, let target = ChessPosition.square(fields[3]),
           Tables.shared.pawn[Int(side.other.rawValue) * 64 + target] & pawns & pieces(side) != 0 {
            enPassant = target
        }
        if fields.count > 4 { halfmoves = max(0, Int(fields[4]) ?? 0) }
        if fields.count > 5 { fullmoves = max(1, Int(fields[5]) ?? 1) }

        guard !leavesKingInCheck else { return nil }
        key = computedKey
    }

    var computedKey: UInt64 {
        let tables = Tables.shared
        var value: UInt64 = 0
        for square in 0..<64 {
            if let piece = piece(at: square) {
                value ^= tables.pieceKey[Int(piece.side.rawValue) * 384 + Int(piece.kind.rawValue) * 64 + square]
            }
        }
        value ^= tables.castleKey[Int(castling)]
        if enPassant >= 0 { value ^= tables.epKey[enPassant & 7] }
        if side == .black { value ^= tables.sideKey }
        return value
    }

    public var fen: String {
        var rows: [String] = []
        for rank in (0..<8).reversed() {
            var row = "", gap = 0
            for file in 0..<8 {
                if let piece = piece(at: rank * 8 + file) {
                    if gap > 0 { row += "\(gap)"; gap = 0 }
                    row += piece.side == .white ? piece.kind.letter.uppercased() : String(piece.kind.letter)
                } else {
                    gap += 1
                }
            }
            if gap > 0 { row += "\(gap)" }
            rows.append(row)
        }
        var rights = ""
        if castling & 1 != 0 { rights += "K" }
        if castling & 2 != 0 { rights += "Q" }
        if castling & 4 != 0 { rights += "k" }
        if castling & 8 != 0 { rights += "q" }
        let target = enPassant >= 0 ? ChessPosition.name(enPassant) : "-"
        return "\(rows.joined(separator: "/")) \(side == .white ? "w" : "b") \(rights.isEmpty ? "-" : rights) \(target) \(halfmoves) \(fullmoves)"
    }

    /// Short written form of a legal move, such as `Nf3`, `exd5` or `O-O`.
    public func notation(for move: ChessMove) -> String {
        let next = after(move)
        let suffix = next.isCheckmate ? "#" : next.isCheck ? "+" : ""
        if move.isCastle { return (move.to > move.from ? "O-O" : "O-O-O") + suffix }
        let target = ChessPosition.name(move.to)
        if move.kind == .pawn {
            let start = move.isCapture ? "\(ChessPosition.name(move.from).prefix(1))x" : ""
            let crown = move.promotion.map { "=\($0.letter.uppercased())" } ?? ""
            return start + target + crown + suffix
        }
        let rivals = legalMoves().filter { $0.kind == move.kind && $0.to == move.to && $0.from != move.from }
        var hint = ""
        if !rivals.isEmpty {
            let name = ChessPosition.name(move.from)
            if !rivals.contains(where: { $0.from & 7 == move.from & 7 }) {
                hint = String(name.prefix(1))
            } else if !rivals.contains(where: { $0.from >> 3 == move.from >> 3 }) {
                hint = String(name.suffix(1))
            } else {
                hint = name
            }
        }
        return move.kind.letter.uppercased() + hint + (move.isCapture ? "x" : "") + target + suffix
    }
}

extension ChessPosition {
    /// How many pieces of `side` could take on `square` right now.
    public func attackers(of square: Int, by side: Side) -> Int {
        let tables = Tables.shared
        let theirs = pieces(side)
        return (tables.pawn[Int(side.other.rawValue) * 64 + square] & pawns & theirs).nonzeroBitCount
            + (tables.knight[square] & knights & theirs).nonzeroBitCount
            + (tables.king[square] & kings & theirs).nonzeroBitCount
            + (tables.rook(square, occupied) & (rooks | queens) & theirs).nonzeroBitCount
            + (tables.bishop(square, occupied) & (bishops | queens) & theirs).nonzeroBitCount
    }

    /// The squares those pieces stand on.
    public func attackerSquares(of square: Int, by side: Side) -> [Int] {
        let tables = Tables.shared
        let theirs = pieces(side)
        var found = tables.pawn[Int(side.other.rawValue) * 64 + square] & pawns & theirs
        found |= tables.knight[square] & knights & theirs
        found |= tables.king[square] & kings & theirs
        found |= tables.rook(square, occupied) & (rooks | queens) & theirs
        found |= tables.bishop(square, occupied) & (bishops | queens) & theirs
        return (0..<64).filter { found & 1 << UInt64($0) != 0 }
    }

    /// The square `side`'s king stands on.
    public func king(of side: Side) -> Int { kingSquare(side) }

    public var pieceCount: Int { occupied.nonzeroBitCount }
}
