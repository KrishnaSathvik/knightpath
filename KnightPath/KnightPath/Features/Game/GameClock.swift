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
    /// Called once for each of a side's last ten seconds, while its clock runs.
    @ObservationIgnored var onLowSecond: (() -> Void)?
    @ObservationIgnored private var lowTime = LowTime()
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
                try? await Task.sleep(for: self?.nextLook ?? .milliseconds(250))
                guard !Task.isCancelled else { return }
                self?.settle()
                self?.tickIfLow()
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
        lowTime = LowTime()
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

    private func tickIfLow() {
        guard limit != nil, let side = running, lowTime.ticks(side, secondsLeft: shown(side)) else { return }
        onLowSecond?()
    }

    /// Four looks a second, and one right as the shown time changes, so the ticks come evenly.
    private var nextLook: Duration {
        guard let limit, let side = running else { return .milliseconds(250) }
        let left = limit - (used[side] ?? 0)
        let toChange = left - left.rounded(.down)
        return .seconds(toChange > 0 ? min(0.25, toChange + 0.002) : 0.25)
    }

    private func settle(now: Date = Date()) {
        defer { since = now }
        guard let side = running else { return }
        used[side, default: 0] += now.timeIntervalSince(since)
        if let limit, (used[side] ?? 0) >= limit {
            // Stopped before pausing, which settles again: with the side still running, the two would call each other forever.
            running = nil
            pause()
            onFlag?(side)
        }
    }
}
