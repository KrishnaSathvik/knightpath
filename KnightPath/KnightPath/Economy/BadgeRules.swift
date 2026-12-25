import Foundation

/// The badge wall, in the order the profile shows it.
enum BadgeKind: String, CaseIterable, Codable, Sendable {
    case firstVictory = "first-victory"
    case weekStreak = "7streak"
    case chapterOne = "ch1"
    case tacticalMaster = "tactical"
    case puzzleSolver = "puzzle-solver"
    case arenaWarrior = "arena"
    case streakLegend = "streak-legend"
    case endgameExpert = "endgame"

    var title: String {
        switch self {
        case .firstVictory: return "First Victory"
        case .weekStreak: return "7-Day Streak"
        case .chapterOne: return "Chapter 1 Complete"
        case .tacticalMaster: return "Tactical Master"
        case .puzzleSolver: return "Puzzle Solver"
        case .arenaWarrior: return "Arena Warrior"
        case .streakLegend: return "Streak Legend"
        case .endgameExpert: return "Endgame Expert"
        }
    }

    var howToEarn: String {
        switch self {
        case .firstVictory: return "Win a game on the path"
        case .weekStreak: return "Finish the daily puzzles 7 days in a row"
        case .chapterOne: return "Win the chapter 1 trophy"
        case .tacticalMaster: return "Beat Tactic Tara"
        case .puzzleSolver: return "Solve 50 puzzles"
        case .arenaWarrior: return "Win 25 games"
        case .streakLegend: return "Keep a 30-day streak"
        case .endgameExpert: return "Beat Endgame Eli"
        }
    }
}

enum BadgeRules {
    struct Facts {
        var wins = 0
        var beaten: Set<String> = []
        var finishedNodes: Set<String> = []
        var puzzlesSolved = 0
        var longestStreak = 0
    }

    static func earned(_ facts: Facts) -> Set<BadgeKind> {
        var badges: Set<BadgeKind> = []
        if facts.wins >= 1 { badges.insert(.firstVictory) }
        if facts.wins >= 25 { badges.insert(.arenaWarrior) }
        if facts.longestStreak >= 7 { badges.insert(.weekStreak) }
        if facts.longestStreak >= 30 { badges.insert(.streakLegend) }
        if facts.finishedNodes.contains("c1-trophy") { badges.insert(.chapterOne) }
        if facts.beaten.contains("tara") { badges.insert(.tacticalMaster) }
        if facts.beaten.contains("eli") { badges.insert(.endgameExpert) }
        if facts.puzzlesSolved >= 50 { badges.insert(.puzzleSolver) }
        return badges
    }
}
