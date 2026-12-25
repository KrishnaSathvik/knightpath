import Foundation
import Observation

/// Counts hints. `limit` is nil in practice, where hints are free.
@Observable
final class HintSystem {
    struct Hint: Equatable {
        let from: String
        let to: String
    }

    let limit: Int?
    private(set) var used = 0
    private(set) var extra = 0
    private(set) var current: Hint?

    init(limit: Int?, used: Int = 0) {
        self.limit = limit
        self.used = used
    }

    var left: Int? { limit.map { max(0, $0 + extra - used) } }
    var canUse: Bool { left.map { $0 > 0 } ?? true }

    func show(uci: String) {
        guard canUse, uci.count >= 4 else { return }
        current = Hint(from: String(uci.prefix(2)), to: String(uci.dropFirst(2).prefix(2)))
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
