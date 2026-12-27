import Foundation

/// What happened to the streak while the player was away. Home says it once, until they've played.
enum StreakNews: Codable, Equatable, Sendable {
    case saved(days: Int, freezes: Int)
    case ended(days: Int)

    /// What keeps a streak going, wherever the app explains it.
    static let rule = "Beat a rival or a boss, finish a Path stop or a Basics lesson, or solve all five daily puzzles."

    var title: String {
        switch self {
        case .saved(let days, _): return "Your \(days)-day streak is safe"
        case .ended: return "Welcome back!"
        }
    }

    var text: String {
        switch self {
        case .saved(_, let freezes):
            return "\(freezes == 1 ? "A Streak Freeze" : "\(freezes) Streak Freezes") covered for you. Play today to keep it going."
        case .ended(let days): return "Your \(days)-day streak ended, but everything else is still here. Start a new one today."
        }
    }
}
