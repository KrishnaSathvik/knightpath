import Foundation

/// One candidate move with the engine's judgement of it.
public struct EngineLine: Sendable, Equatable {
    public let move: ChessMove
    /// Hundredths of a pawn for the side to move. Forced mates sit near ±30,000.
    public let centipawns: Int
    /// Moves until mate: positive when the side to move mates, negative when it gets mated.
    public let mateIn: Int?
    /// The expected play, starting with `move`.
    public let continuation: [ChessMove]
    public let depth: Int
}

public struct SearchLimits: Sendable {
    public var depth: Int
    public var milliseconds: Int?
    public var nodes: Int?

    public init(depth: Int = 64, milliseconds: Int? = nil, nodes: Int? = nil) {
        self.depth = max(1, min(depth, 64))
        self.milliseconds = milliseconds
        self.nodes = nodes
    }
}

/// Alpha-beta search with a hash table. Not thread safe: use one per task, or go through `MoveEngine`.
public final class Searcher {
    static let mate: Int32 = 30_000
    private static let infinity: Int32 = 32_000
    private static let maxPly = 96

    private struct Entry {
        var key: UInt64 = 0
        var move = ChessMove.none
        var score: Int32 = 0
        var depth: Int8 = -1
        /// 0 exact, 1 at least, 2 at most.
        var bound: UInt8 = 0
    }

    private let table: UnsafeMutablePointer<Entry>
    private let tableMask: Int
    private let moves: UnsafeMutablePointer<ChessMove>
    private let ranks: UnsafeMutablePointer<Int32>
    private let killers: UnsafeMutablePointer<ChessMove>
    private let history: UnsafeMutablePointer<Int32>
    private let path: UnsafeMutablePointer<UInt64>
    private var pathCount = 0

    public private(set) var nodes = 0
    private var stopped = false
    private var deadline: DispatchTime?
    private var nodeLimit = Int.max

    public init(tableBits: Int = 17) {
        let size = 1 << tableBits
        table = .allocate(capacity: size)
        table.initialize(repeating: Entry(), count: size)
        tableMask = size - 1
        moves = .allocate(capacity: (Searcher.maxPly + 2) * 256)
        moves.initialize(repeating: .none, count: (Searcher.maxPly + 2) * 256)
        ranks = .allocate(capacity: (Searcher.maxPly + 2) * 256)
        ranks.initialize(repeating: 0, count: (Searcher.maxPly + 2) * 256)
        killers = .allocate(capacity: (Searcher.maxPly + 2) * 2)
        killers.initialize(repeating: .none, count: (Searcher.maxPly + 2) * 2)
        history = .allocate(capacity: 2 * 4096)
        history.initialize(repeating: 0, count: 2 * 4096)
        path = .allocate(capacity: 1024)
        path.initialize(repeating: 0, count: 1024)
    }

    deinit {
        table.deallocate()
        moves.deallocate()
        ranks.deallocate()
        killers.deallocate()
        history.deallocate()
        path.deallocate()
    }

    /// Ranks the best `count` moves. `earlier` holds the game's earlier positions, for repetitions.
    /// Returns an empty list only when the game is over.
    public func search(_ position: ChessPosition, count: Int = 1, limits: SearchLimits,
                       earlier: [ChessPosition] = []) -> [EngineLine] {
        let rootMoves = position.legalMoves()
        guard !rootMoves.isEmpty else { return [] }

        nodes = 0
        stopped = false
        deadline = limits.milliseconds.map { .now() + .milliseconds($0) }
        nodeLimit = limits.nodes ?? .max
        killers.update(repeating: .none, count: (Searcher.maxPly + 2) * 2)
        for index in 0..<(2 * 4096) { history[index] /= 8 }
        pathCount = 0
        for old in earlier.suffix(200) {
            path[pathCount] = old.key
            pathCount += 1
        }

        var order = rootMoves
        var best: [EngineLine] = rootMoves.prefix(1).map {
            EngineLine(move: $0, centipawns: 0, mateIn: nil, continuation: [$0], depth: 0)
        }
        let wanted = min(max(1, count), rootMoves.count)

        for depth in 1...limits.depth {
            var lines: [EngineLine] = []
            var taken = Set<ChessMove>()
            for _ in 0..<wanted {
                var alpha = -Searcher.infinity
                var top: ChessMove?
                for move in order where !taken.contains(move) {
                    let next = position.after(move)
                    path[pathCount] = position.key
                    pathCount += 1
                    var score: Int32
                    if top == nil {
                        score = -negamax(next, depth - 1, 1, -Searcher.infinity, Searcher.infinity, true)
                    } else {
                        score = -negamax(next, depth - 1, 1, -alpha - 1, -alpha, true)
                        if score > alpha, !stopped {
                            score = -negamax(next, depth - 1, 1, -Searcher.infinity, -alpha, true)
                        }
                    }
                    pathCount -= 1
                    if stopped { break }
                    if score > alpha {
                        alpha = score
                        top = move
                    }
                }
                guard !stopped, let top else { break }
                taken.insert(top)
                lines.append(line(top, alpha, depth, from: position))
            }
            // A half-finished depth is only trusted when it ranked every move asked for.
            if lines.count == wanted || depth == 1 && !lines.isEmpty {
                best = lines
                let front = lines.map(\.move)
                order = front + order.filter { !front.contains($0) }
            }
            if stopped { break }
            if let mate = best.first?.mateIn, wanted == 1, abs(mate) * 2 <= depth { break }
            if rootMoves.count == 1, depth >= 6 { break }
        }
        return best
    }

    private func line(_ move: ChessMove, _ score: Int32, _ depth: Int, from position: ChessPosition) -> EngineLine {
        var mateIn: Int?
        if abs(score) > Searcher.mate - 200 {
            let plies = Int(Searcher.mate - abs(score))
            mateIn = score > 0 ? (plies + 1) / 2 : -(plies / 2)
        }
        var continuation = [move]
        var current = position.after(move)
        var seen: Set<UInt64> = [current.key]
        while continuation.count < 8 {
            let entry = table[Int(truncatingIfNeeded: current.key) & tableMask]
            guard entry.key == current.key, current.legalMoves().contains(entry.move) else { break }
            continuation.append(entry.move)
            current = current.after(entry.move)
            guard seen.insert(current.key).inserted else { break }
        }
        return EngineLine(move: move, centipawns: Int(score), mateIn: mateIn, continuation: continuation, depth: depth)
    }

    private func checkClock() {
        if nodes >= nodeLimit || Task.isCancelled { stopped = true }
        if let deadline, DispatchTime.now() >= deadline { stopped = true }
    }

    private func isRepetition(_ position: ChessPosition) -> Bool {
        var index = pathCount - 2
        let floor = max(0, pathCount - position.halfmoves)
        while index >= floor {
            if path[index] == position.key { return true }
            index -= 2
        }
        return false
    }

    private func negamax(_ position: ChessPosition, _ depthIn: Int, _ ply: Int, _ alphaIn: Int32, _ betaIn: Int32,
                         _ allowSkip: Bool) -> Int32 {
        nodes += 1
        if nodes & 1023 == 0 { checkClock() }
        if stopped { return 0 }
        if position.halfmoves >= 100 || position.isInsufficientMaterial || isRepetition(position) { return 0 }

        var alpha = max(alphaIn, -Searcher.mate + Int32(ply))
        let beta = min(betaIn, Searcher.mate - Int32(ply) - 1)
        if alpha >= beta { return alpha }

        let inCheck = position.isCheck
        var depth = inCheck ? depthIn + 1 : depthIn
        if depth <= 0 || ply >= Searcher.maxPly - 1 { return quiesce(position, ply, alpha, beta) }

        let slot = Int(truncatingIfNeeded: position.key) & tableMask
        let entry = table[slot]
        var hashMove = ChessMove.none
        let isWide = beta - alpha > 1
        if entry.key == position.key {
            hashMove = entry.move
            if Int(entry.depth) >= depth, !isWide {
                let score = fromTable(entry.score, ply)
                if entry.bound == 0 || entry.bound == 1 && score >= beta || entry.bound == 2 && score <= alpha {
                    return score
                }
            }
        }

        if !inCheck, !isWide {
            let judged = Evaluator.shared.score(position)
            if depth <= 3, judged - Int32(110 * depth) >= beta, abs(beta) < Searcher.mate - 200 { return judged }
            let hasPieces = position.pieces(position.side) & ~(position.pawns | position.kings) != 0
            if allowSkip, depth >= 3, hasPieces, judged >= beta {
                path[pathCount] = position.key
                pathCount += 1
                let score = -negamax(position.skipped(), depth - 3 - depth / 4, ply + 1, -beta, -beta + 1, false)
                pathCount -= 1
                if stopped { return 0 }
                if score >= beta { return min(score, Searcher.mate - 200) }
            }
        }
        if hashMove == .none, depth >= 5 { depth -= 1 }

        let list = moves + ply * 256
        let rank = ranks + ply * 256
        let count = position.generate(into: list)
        score(position, list, rank, count, hashMove, ply)

        var bestScore = -Searcher.infinity
        var bestMove = ChessMove.none
        var legal = 0
        path[pathCount] = position.key
        pathCount += 1
        defer { pathCount -= 1 }

        for index in 0..<count {
            pick(list, rank, index, count)
            let move = list[index]
            let next = position.after(move)
            if next.leavesKingInCheck { continue }
            legal += 1

            let isQuiet = !move.isCapture && move.promotion == nil
            var score: Int32
            if legal == 1 {
                score = -negamax(next, depth - 1, ply + 1, -beta, -alpha, true)
            } else {
                var trim = 0
                if depth >= 3, legal > 3, isQuiet, !inCheck {
                    trim = legal > 12 ? 2 : 1
                    if depth > 6 { trim += 1 }
                }
                score = -negamax(next, depth - 1 - trim, ply + 1, -alpha - 1, -alpha, true)
                if score > alpha, trim > 0 { score = -negamax(next, depth - 1, ply + 1, -alpha - 1, -alpha, true) }
                if score > alpha, score < beta { score = -negamax(next, depth - 1, ply + 1, -beta, -alpha, true) }
            }
            if stopped { return 0 }

            if score > bestScore {
                bestScore = score
                bestMove = move
            }
            if score > alpha { alpha = score }
            if alpha >= beta {
                if isQuiet {
                    if killers[ply * 2] != move {
                        killers[ply * 2 + 1] = killers[ply * 2]
                        killers[ply * 2] = move
                    }
                    let index = Int(position.side.rawValue) * 4096 + move.from * 64 + move.to
                    history[index] = min(history[index] + Int32(depth * depth), 100_000)
                }
                break
            }
        }

        if legal == 0 { return inCheck ? -Searcher.mate + Int32(ply) : 0 }

        let bound: UInt8 = bestScore >= beta ? 1 : bestScore <= alphaIn ? 2 : 0
        if entry.key != position.key || depth >= Int(entry.depth) || bound == 0 {
            table[slot] = Entry(key: position.key, move: bestMove, score: toTable(bestScore, ply),
                                depth: Int8(clamping: depth), bound: bound)
        }
        return bestScore
    }

    /// Plays out captures so the search never stops in the middle of an exchange.
    private func quiesce(_ position: ChessPosition, _ ply: Int, _ alphaIn: Int32, _ beta: Int32) -> Int32 {
        nodes += 1
        if nodes & 1023 == 0 { checkClock() }
        if stopped { return 0 }
        let standing = Evaluator.shared.score(position)
        if standing >= beta || ply >= Searcher.maxPly { return standing }
        var alpha = max(alphaIn, standing)
        var best = standing

        let list = moves + ply * 256
        let rank = ranks + ply * 256
        let count = position.generate(into: list, capturesOnly: true)
        score(position, list, rank, count, .none, ply)
        for index in 0..<count {
            pick(list, rank, index, count)
            let move = list[index]
            let gain = Evaluator.value[Int((move.captured ?? .pawn).rawValue)]
            if move.promotion == nil, standing + gain + 180 < alpha { continue }
            let next = position.after(move)
            if next.leavesKingInCheck { continue }
            let score = -quiesce(next, ply + 1, -beta, -alpha)
            if stopped { return 0 }
            if score > best { best = score }
            if score > alpha { alpha = score }
            if alpha >= beta { break }
        }
        return best
    }

    @inline(__always)
    private func score(_ position: ChessPosition, _ list: UnsafeMutablePointer<ChessMove>,
                       _ rank: UnsafeMutablePointer<Int32>, _ count: Int, _ hashMove: ChessMove, _ ply: Int) {
        for index in 0..<count {
            let move = list[index]
            if move == hashMove {
                rank[index] = 10_000_000
            } else if let captured = move.captured {
                rank[index] = 1_000_000 + Int32(captured.rawValue) * 1000 - Int32(move.kind.rawValue)
                    + (move.promotion == .queen ? 9000 : 0)
            } else if move.promotion == .queen {
                rank[index] = 900_000
            } else if move == killers[ply * 2] {
                rank[index] = 800_000
            } else if move == killers[ply * 2 + 1] {
                rank[index] = 700_000
            } else {
                rank[index] = history[Int(position.side.rawValue) * 4096 + move.from * 64 + move.to]
            }
        }
    }

    @inline(__always)
    private func pick(_ list: UnsafeMutablePointer<ChessMove>, _ rank: UnsafeMutablePointer<Int32>, _ index: Int, _ count: Int) {
        var best = index
        var other = index + 1
        while other < count {
            if rank[other] > rank[best] { best = other }
            other += 1
        }
        if best != index {
            swap(&list[index], &list[best])
            swap(&rank[index], &rank[best])
        }
    }

    @inline(__always) private func toTable(_ score: Int32, _ ply: Int) -> Int32 {
        score > Searcher.mate - 200 ? score + Int32(ply) : score < -Searcher.mate + 200 ? score - Int32(ply) : score
    }

    @inline(__always) private func fromTable(_ score: Int32, _ ply: Int) -> Int32 {
        score > Searcher.mate - 200 ? score - Int32(ply) : score < -Searcher.mate + 200 ? score + Int32(ply) : score
    }
}
