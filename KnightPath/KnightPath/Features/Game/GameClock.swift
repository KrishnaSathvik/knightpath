import Foundation
import Observation

/// Time per side. Counts down from a limit, or up when there is none.
@MainActor
@Observable
final class GameClock {
    let limit: TimeInterval?
    private(set) var used: [PieceColor: TimeInterval] = [.white: 0, .black: 0]
    private(set) var running: PieceColor?

    @ObservationIgnored var onFlag: ((PieceColor) -> Void)?
    @ObservationIgnored private var since = Date()
    @ObservationIgnored private var ticker: Task<Void, Never>?

    init(limit: TimeInterval?, used: [Double] = []) {
        self.limit = limit
        if used.count == 2 { self.used = [.white: used[0], .black: used[1]] }
    }

    func start(_ side: PieceColor) {
        settle()
        running = side
        guard ticker == nil else { return }
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                self?.settle()
            }
        }
    }

    func pause() {
        settle()
        running = nil
        ticker?.cancel()
        ticker = nil
    }

    func reset() {
        pause()
        used = [.white: 0, .black: 0]
    }

    /// Seconds to show for a side: left when counting down, spent when counting up.
    func shown(_ side: PieceColor) -> Int {
        let spent = used[side] ?? 0
        return Int((limit.map { max(0, $0 - spent).rounded(.up) }) ?? spent)
    }

    func text(_ side: PieceColor) -> String {
        let seconds = shown(side)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    func isLow(_ side: PieceColor) -> Bool { limit != nil && shown(side) <= 30 }

    private func settle(now: Date = Date()) {
        defer { since = now }
        guard let side = running else { return }
        used[side, default: 0] += now.timeIntervalSince(since)
        if let limit, (used[side] ?? 0) >= limit {
            pause()
            onFlag?(side)
        }
    }
}
