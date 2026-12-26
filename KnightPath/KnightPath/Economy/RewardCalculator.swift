import Foundation

struct Rewards: Equatable, Sendable {
    var xp = 0
    var coins = 0
    var stars = 0

    static func + (lhs: Rewards, rhs: Rewards) -> Rewards {
        Rewards(xp: lhs.xp + rhs.xp, coins: lhs.coins + rhs.coins, stars: max(lhs.stars, rhs.stars))
    }
}

/// What every event pays. Practice and two-player matches don't. The numbers are the earning table in the product spec, section 4.5.
enum RewardCalculator {
    static let puzzle = Rewards(xp: 10, coins: 5)
    static let drill = Rewards(xp: 30, coins: 20)
    static let trophy = Rewards(xp: 150, coins: 100)
    static let perfectDay = Rewards(xp: 50, coins: 50)
    static let firstWinOfDay = Rewards(xp: 50, coins: 25)
    /// The player's own moves before a resigned game counts in the statistics. Resigned games never pay.
    static let movesToCount = 10

    static let streakFreezePrice = 50
    static let extraHintPrice = 20

    static func stars(accuracy: Double, hintsUsed: Int) -> Int {
        if accuracy >= 0.85, hintsUsed == 0 { return 3 }
        return accuracy >= 0.75 ? 2 : 1
    }

    /// Pay for a game against a path opponent.
    static func botGame(tier: Int, won: Bool, alreadyBeaten: Bool, accuracy: Double, hintsUsed: Int,
                        firstWinToday: Bool) -> Rewards {
        guard won else { return Rewards(xp: 25 * tier, coins: 10) }
        let stars = stars(accuracy: accuracy, hintsUsed: hintsUsed)
        var total = alreadyBeaten ? Rewards(xp: 20, coins: 15) : Rewards(xp: 100 * tier, coins: 50 * tier)
        if !alreadyBeaten {
            if accuracy >= 0.85 { total = total + Rewards(xp: 50, coins: 25) }
            if hintsUsed == 0 { total = total + Rewards(xp: 25, coins: 10) }
        }
        if firstWinToday { total = total + firstWinOfDay }
        total.stars = stars
        return total
    }

    /// Pay for a boss battle. The prize comes once.
    static func boss(_ boss: BossDefinition, won: Bool, alreadyBeaten: Bool, accuracy: Double, hintsUsed: Int, firstWinToday: Bool) -> Rewards {
        guard won else { return Rewards(xp: 25 * boss.bot.tier, coins: 10) }
        var total = alreadyBeaten ? Rewards(xp: 20, coins: 15) : boss.prize
        if firstWinToday { total = total + firstWinOfDay }
        total.stars = stars(accuracy: accuracy, hintsUsed: hintsUsed)
        return total
    }

    /// Stars for a puzzle set, by how many were solved without a miss.
    static func puzzleSetStars(firstTry: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        if firstTry == total { return 3 }
        return firstTry * 2 >= total ? 2 : 1
    }

    /// Coins for reaching a streak of exactly `days`.
    static func streakMilestone(days: Int) -> Int? { [7: 100, 30: 500, 100: 2000][days] }
}

/// Levels 1 to 50, each a little longer than the last.
enum LevelCurve {
    static let top = 50

    /// XP needed to go from `level` to the next one.
    static func cost(of level: Int) -> Int { 200 + 100 * (level - 1) }

    static func add(_ amount: Int, level: Int, xp: Int) -> (level: Int, xp: Int) {
        var level = level, xp = xp + max(0, amount)
        while level < top, xp >= cost(of: level) {
            xp -= cost(of: level)
            level += 1
        }
        return (level, level == top ? min(xp, cost(of: top)) : xp)
    }

    static func title(for level: Int) -> String {
        switch level {
        case ..<3: return "Squire"
        case ..<6: return "Page of the Board"
        case ..<10: return "Knight Errant"
        case ..<15: return "Knight of the Path"
        case ..<20: return "Castle Guard"
        case ..<30: return "Royal Champion"
        case ..<40: return "Lord of the Files"
        default: return "Crown Bearer"
        }
    }
}
