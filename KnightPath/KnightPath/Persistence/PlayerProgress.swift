import Foundation

/// Everything the player has earned and chosen. Plain data, so the rules can be tested without a phone.
struct PlayerProgress: Codable, Equatable, Sendable {
    var xp = 0
    var level = 1
    var coins = 100

    var gamesPlayed = 0
    var wins = 0
    var puzzlesSolved = 0
    /// Accuracy of recent bot games, 0 to 1, newest last.
    var recentAccuracy: [Double] = []
    /// Best stars for each finished stop on the path.
    var nodeStars: [String: Int] = [:]
    var beatenBots: Set<String> = []
    var badges: Set<BadgeKind> = []
    var daily = DailyPuzzles()
    var lastWinDay = 0

    var hasOnboarded = false
    var soundOn = true
    var hapticsOn = true
    var tauntsOn = true
    var evalBarOn = false
    var boardTheme = BoardTheme.meadow

    init() {}

    /// Fields added in later versions start at their defaults, so an update never wipes a save.
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, _ fallback: Value) -> Value {
            (try? saved.decodeIfPresent(Value.self, forKey: key)) ?? fallback
        }
        xp = read(.xp, xp)
        level = read(.level, level)
        coins = read(.coins, coins)
        gamesPlayed = read(.gamesPlayed, gamesPlayed)
        wins = read(.wins, wins)
        puzzlesSolved = read(.puzzlesSolved, puzzlesSolved)
        recentAccuracy = read(.recentAccuracy, recentAccuracy)
        nodeStars = read(.nodeStars, nodeStars)
        beatenBots = read(.beatenBots, beatenBots)
        badges = read(.badges, badges)
        daily = read(.daily, daily)
        lastWinDay = read(.lastWinDay, lastWinDay)
        hasOnboarded = read(.hasOnboarded, hasOnboarded)
        soundOn = read(.soundOn, soundOn)
        hapticsOn = read(.hapticsOn, hapticsOn)
        tauntsOn = read(.tauntsOn, tauntsOn)
        evalBarOn = read(.evalBarOn, evalBarOn)
        boardTheme = read(.boardTheme, boardTheme)
    }

    /// What an event paid, for the screen that celebrates it.
    struct Payout: Equatable, Sendable {
        var rewards = Rewards()
        var newBadges: [BadgeKind] = []
        var newLevel: Int?
        var streakBonus: Int?
        var isPerfectDay = false
    }

    // MARK: - Events

    mutating func finishBotGame(bot: BotDefinition, won: Bool, accuracy: Double, hintsUsed: Int, today: Int) -> Payout {
        let node = PathData.nodeID(forBot: bot.id)
        gamesPlayed += 1
        recentAccuracy = (recentAccuracy + [accuracy]).suffix(12)
        let rewards = RewardCalculator.botGame(
            tier: bot.tier, won: won, alreadyBeaten: beatenBots.contains(bot.id), accuracy: accuracy, hintsUsed: hintsUsed,
            firstWinToday: won && lastWinDay != today
        )
        if won {
            wins += 1
            lastWinDay = today
            beatenBots.insert(bot.id)
            if let node { nodeStars[node] = max(nodeStars[node] ?? 0, rewards.stars) }
        }
        return pay(rewards)
    }

    /// Puzzle sets, drills and trophies. They pay the first time; after that only the stars can improve.
    mutating func finishNode(_ node: PathNode, stars: Int) -> Payout {
        let isFirst = nodeStars[node.id] == nil
        nodeStars[node.id] = max(nodeStars[node.id] ?? 0, stars)
        var rewards = Rewards(stars: stars)
        switch node.type {
        case .puzzles(_, _, let count):
            puzzlesSolved += count
            if isFirst { rewards.xp = RewardCalculator.puzzle.xp * count; rewards.coins = RewardCalculator.puzzle.coins * count }
        case .drill where isFirst:
            rewards = rewards + RewardCalculator.drill
        case .trophy where isFirst:
            rewards = rewards + RewardCalculator.trophy
        default:
            break
        }
        return pay(rewards)
    }

    /// A daily puzzle, plus whatever finishing the set brings.
    mutating func solveDaily(_ id: String) -> Payout {
        guard daily.puzzleIDs.contains(id), !daily.solved.contains(id) else { return Payout() }
        puzzlesSolved += 1
        var rewards = RewardCalculator.puzzle
        var bonus: Int?
        var perfect = false
        if daily.solve(id) {
            if daily.claimPerfectDay() {
                perfect = true
                rewards = rewards + RewardCalculator.perfectDay
            }
            bonus = RewardCalculator.streakMilestone(days: daily.streak)
            rewards.coins += bonus ?? 0
        }
        var payout = pay(rewards)
        payout.streakBonus = bonus
        payout.isPerfectDay = perfect
        return payout
    }

    /// Both players share the phone, so both shares land here.
    mutating func finishPassAndPlay() -> Payout {
        pay(RewardCalculator.passAndPlay + RewardCalculator.passAndPlay)
    }

    mutating func buyFreeze() -> Bool {
        guard spend(RewardCalculator.streakFreezePrice) else { return false }
        daily.addFreeze()
        return true
    }

    mutating func buyHint() -> Bool { spend(RewardCalculator.extraHintPrice) }

    // MARK: - Private

    private mutating func spend(_ amount: Int) -> Bool {
        guard coins >= amount else { return false }
        coins -= amount
        return true
    }

    private mutating func pay(_ rewards: Rewards) -> Payout {
        let before = level
        (level, xp) = LevelCurve.add(rewards.xp, level: level, xp: xp)
        coins += rewards.coins
        let earned = BadgeRules.earned(.init(wins: wins, beaten: beatenBots, finishedNodes: Set(nodeStars.keys),
                                             puzzlesSolved: puzzlesSolved, longestStreak: daily.longestStreak))
        let new = BadgeKind.allCases.filter { earned.contains($0) && !badges.contains($0) }
        badges.formUnion(earned)
        return Payout(rewards: rewards, newBadges: new, newLevel: level > before ? level : nil)
    }
}
