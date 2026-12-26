import Foundation
import Observation

/// Help drawn on the board: first the piece to move, then the move itself.
struct BoardHint: Equatable, Sendable {
    let from: String
    let to: String
    /// False while only the piece is lit up.
    var showsMove: Bool

    /// Reads a move in long form, such as `g1f3`.
    init?(uci: String, showsMove: Bool) {
        guard uci.count >= 4 else { return nil }
        from = String(uci.prefix(2))
        to = String(uci.dropFirst(2).prefix(2))
        self.showsMove = showsMove
    }
}

/// Counts hints. `limit` is nil in practice, where hints are free.
@Observable
final class HintSystem {

    let limit: Int?
    private(set) var used = 0
    private(set) var extra = 0
    private(set) var current: BoardHint?

    init(limit: Int?, used: Int = 0, extra: Int = 0) {
        self.limit = limit
        self.used = used
        self.extra = extra
    }

    var left: Int? { limit.map { max(0, $0 + extra - used) } }
    var canUse: Bool { left.map { $0 > 0 } ?? true }

    func show(uci: String) {
        guard canUse, let hint = BoardHint(uci: uci, showsMove: true) else { return }
        current = hint
        used += 1
    }

    /// One more hint, bought with coins.
    func addOne() { extra += 1 }
    func clear() { current = nil }

    func reset() {
        used = 0
        extra = 0
        current = nil
    }
}
