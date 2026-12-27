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

    /// Where the path began, when the player skipped ahead at the start.
    var startNode: String?
    /// The latest answer to "How much chess do you know?". Missing in saves from before it could be changed.
    var chessLevel: ChessLevel?
    /// Every puzzle solved anywhere, so the path and practice bring new ones.
    var solvedPuzzles: Set<String> = []
    /// Puzzles that took a hint or more than one try, oldest first.
    var missedPuzzles: [String] = []
    /// Puzzle stops left halfway.
    var puzzleStops: [String: PuzzleStop] = [:]
    /// Drills left halfway, and how often each has been tried, by stop.
    var drillPlaces: [String: DrillPlace] = [:]
    var beatenBosses: Set<String> = []
    /// Best stars against each boss. A boss beaten before these were kept has one.
    var bossStars: [String: Int] = [:]
    /// What to tell the player about their streak after days away.
    var streakNews: StreakNews?
    /// Where each run of extra puzzles was left, by run.
    var puzzleRuns: [String: PuzzleRunPlace] = [:]
    /// Names and choices from the last two-player match.
    var passAndPlay = PassAndPlaySetup()

    /// Chess Basics: how far along, and whether Home offers them.
    var basics = BasicsProgress()
    /// Pathy's tips in the first match of someone new.
    var coachOn = true

    /// Empty until they choose one.
    var playerName = ""
    var avatar = PlayerAvatar.hero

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
        startNode = (try? saved.decodeIfPresent(String.self, forKey: .startNode)) ?? nil
        chessLevel = (try? saved.decodeIfPresent(ChessLevel.self, forKey: .chessLevel)) ?? nil
        solvedPuzzles = read(.solvedPuzzles, solvedPuzzles)
        missedPuzzles = read(.missedPuzzles, missedPuzzles)
        puzzleStops = read(.puzzleStops, puzzleStops)
        drillPlaces = read(.drillPlaces, drillPlaces)
        beatenBosses = read(.beatenBosses, beatenBosses)
        bossStars = read(.bossStars, bossStars)
        streakNews = (try? saved.decodeIfPresent(StreakNews.self, forKey: .streakNews)) ?? nil
        puzzleRuns = read(.puzzleRuns, puzzleRuns)
        passAndPlay = read(.passAndPlay, passAndPlay)
        basics = read(.basics, basics)
        coachOn = read(.coachOn, coachOn)
        playerName = PlayerName.cleaned(read(.playerName, playerName))
        avatar = read(.avatar, avatar)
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
        /// The streak's length, when this is what kept it going today.
        var streak: Int?
        /// Best stars here before this game.
        var starsBefore = 0
        /// The first match ever won with all three.
        var isFirstThreeStars = false
        /// The first time this stop was passed.
        var isFirstPass = false
        /// This finished the last stop of the path.
        var finishesPath = false
        /// A boss this opened.
        var openedBoss: BossDefinition?

        /// This and what came after it, told as one.
        func adding(_ next: Payout) -> Payout {
            var sum = next
            sum.rewards = rewards + next.rewards
            sum.newBadges = newBadges + next.newBadges.filter { !newBadges.contains($0) }
            sum.newLevel = next.newLevel ?? newLevel
            sum.streakBonus = next.streakBonus ?? streakBonus
            sum.isPerfectDay = isPerfectDay || next.isPerfectDay
            sum.streak = next.streak ?? streak
            sum.finishesPath = finishesPath || next.finishesPath
            sum.openedBoss = next.openedBoss ?? openedBoss
            return sum
        }
    }

    // MARK: - The path

    var pathStates: [String: NodeState] { PathRules.states(stars: nodeStars, start: startNode, from: recommendedStart) }
    /// The stop to play next, or nil when the path is finished.
    var currentNode: PathNode? { PathRules.currentNode(stars: nodeStars, start: startNode, from: recommendedStart) }
    var stopsPassed: Int { PathRules.stopsPassed(stars: nodeStars, start: startNode) }

    func isOpen(_ node: PathNode) -> Bool { pathStates[node.id]?.isOpen ?? false }

    func canChallenge(_ bot: BotDefinition) -> Bool { PathData.nodeID(forBot: bot.id).flatMap { pathStates[$0]?.isOpen } ?? false }

    func canBattle(_ boss: BossDefinition) -> Bool { stopsPassed >= boss.stopsNeeded }

    /// The level in use, worked out from the start of the path in older saves.
    var knownLevel: ChessLevel { chessLevel ?? ChessLevel.allCases.first { $0.startNode == startNode } ?? .new }

    private var recommendedStart: String? { PathData.allNodes[PathData.index(of: knownLevel.startNode)].id }

    /// Best stars against a boss.
    func stars(against boss: BossDefinition) -> Int { bossStars[boss.id] ?? (beatenBosses.contains(boss.id) ? 1 : 0) }

    /// Rivals and bosses only. Puzzle sets and drills have stars of their own kind.
    private var hasWonThreeStars: Bool {
        bossStars.values.contains(3) || PathData.allNodes.contains { $0.botID != nil && nodeStars[$0.id] == 3 }
    }

    // MARK: - The day

    /// Starts a new day when the date has moved on, and notes what that did to the streak.
    mutating func refreshDay(today: Int, pool: [PuzzleDefinition]) {
        let before = daily
        daily.refresh(today: today, pool: pool)
        guard daily.day != before.day else { return }
        if daily.streak > 0, daily.freezes < before.freezes {
            streakNews = .saved(days: daily.streak, freezes: before.freezes - daily.freezes)
        } else if daily.streak == 0, before.streak > 1 {
            streakNews = .ended(days: before.streak)
        } else {
            streakNews = nil
        }
    }

    // MARK: - Events

    /// `resigned` games don't pay, and ones given up in the first moves don't count at all.
    mutating func finishBotGame(bot: BotDefinition, won: Bool, accuracy: Double, hintsUsed: Int, blunders: Int = 0, today: Int,
                                resigned: Bool = false, movesPlayed: Int = .max) -> Payout {
        if resigned { return giveUp(accuracy: accuracy, movesPlayed: movesPlayed) }
        let before = self
        let node = PathData.nodeID(forBot: bot.id)
        gamesPlayed += 1
        recentAccuracy = (recentAccuracy + [accuracy]).suffix(12)
        let rewards = RewardCalculator.botGame(
            tier: bot.tier, won: won, alreadyBeaten: beatenBots.contains(bot.id), accuracy: accuracy, hintsUsed: hintsUsed,
            blunders: blunders, firstWinToday: won && lastWinDay != today
        )
        if won {
            wins += 1
            lastWinDay = today
            beatenBots.insert(bot.id)
            if let node { nodeStars[node] = max(nodeStars[node] ?? 0, rewards.stars) }
            daily.keepStreak()
        }
        var payout = pay(rewards, since: before)
        payout.starsBefore = node.flatMap { before.nodeStars[$0] } ?? 0
        payout.isFirstPass = won && payout.starsBefore == 0
        payout.isFirstThreeStars = won && rewards.stars == 3 && !before.hasWonThreeStars
        return payout
    }

    /// Boss battles pay one big prize, then a little for each win after it.
    mutating func finishBoss(_ boss: BossDefinition, won: Bool, accuracy: Double, hintsUsed: Int, blunders: Int = 0, today: Int,
                             resigned: Bool = false, movesPlayed: Int = .max) -> Payout {
        if resigned { return giveUp(accuracy: accuracy, movesPlayed: movesPlayed) }
        let before = self
        gamesPlayed += 1
        recentAccuracy = (recentAccuracy + [accuracy]).suffix(12)
        let rewards = RewardCalculator.boss(boss, won: won, alreadyBeaten: beatenBosses.contains(boss.id),
                                            hintsUsed: hintsUsed, blunders: blunders, firstWinToday: won && lastWinDay != today)
        if won {
            wins += 1
            lastWinDay = today
            bossStars[boss.id] = max(stars(against: boss), rewards.stars)
            beatenBosses.insert(boss.id)
            daily.keepStreak()
        }
        var payout = pay(rewards, since: before)
        payout.starsBefore = before.stars(against: boss)
        payout.isFirstPass = won && payout.starsBefore == 0
        payout.isFirstThreeStars = won && rewards.stars == 3 && !before.hasWonThreeStars
        return payout
    }

    /// A resigned game is a loss in the numbers once it was a real game, and never pays.
    private mutating func giveUp(accuracy: Double, movesPlayed: Int) -> Payout {
        if movesPlayed >= RewardCalculator.movesToCount {
            gamesPlayed += 1
            recentAccuracy = (recentAccuracy + [accuracy]).suffix(12)
        }
        return Payout()
    }

    // MARK: - Puzzles

    /// The puzzles of a stop: the ones left halfway, or a new set that fits the chapter.
    mutating func openStop(_ node: PathNode, pool: [PuzzleDefinition], using random: inout some RandomNumberGenerator) -> PuzzleStop {
        let known = Set(pool.map(\.id))
        if let saved = puzzleStops[node.id], !saved.ids.isEmpty, saved.ids.allSatisfy(known.contains) { return saved }
        let chapter = PathData.chapter(ofNode: node.id)?.id ?? 1
        let themes: [PuzzleTheme], count: Int
        switch node.type {
        case .puzzles(_, let own, let size): (themes, count) = (own, size)
        case .trophy: (themes, count) = (PathData.trophyThemes(chapter: chapter), 5)
        default: return PuzzleStop()
        }
        let lessons = node.type != .trophy ? themes.filter { PuzzleLesson.lesson(for: $0, pool: pool) != nil } : []
        let picks = PuzzleCatalog.pick(count, themes: themes, ratings: PuzzleCatalog.ratings(chapter: chapter),
                                       skipping: solvedPuzzles.union(PuzzleLesson.all.map(\.puzzleID)), from: pool, using: &random)
        let stop = PuzzleStop(ids: picks.map(\.id), lessons: lessons)
        puzzleStops[node.id] = stop
        return stop
    }

    /// Records a solve at a stop, so leaving never loses it.
    mutating func solveInStop(_ nodeID: String) {
        guard var stop = puzzleStops[nodeID] else { return }
        if !stop.lessons.isEmpty {
            stop.lessons.removeFirst()
        } else if let id = stop.currentID {
            solvedPuzzles.insert(id)
            if !stop.hasMissed { stop.firstTries += 1 }
            stop.index += 1
            stop.hasMissed = false
        }
        puzzleStops[nodeID] = stop
    }

    /// Past the guided puzzle, for someone playing the stop again.
    mutating func skipLesson(in nodeID: String) {
        guard puzzleStops[nodeID]?.lessons.isEmpty == false else { return }
        puzzleStops[nodeID]?.lessons.removeFirst()
    }

    mutating func missInStop(_ nodeID: String) {
        guard let id = puzzleStops[nodeID]?.currentID else { return }
        puzzleStops[nodeID]?.hasMissed = true
        remember(missed: id)
    }

    mutating func missDaily(_ id: String) {
        daily.miss(id)
        remember(missed: id)
    }

    mutating func remember(missed id: String) {
        guard !missedPuzzles.contains(id) else { return }
        missedPuzzles = (missedPuzzles + [id]).suffix(60)
    }

    /// Keeps the puzzle on the board of a run, so closing it doesn't skip it or wipe out a miss.
    mutating func openRunPuzzle(_ id: String, in run: PuzzleRun, rating: Int) {
        puzzleRuns[run.id] = PuzzleRunPlace(puzzleID: id, rating: rating)
    }

    mutating func missInRun(_ run: PuzzleRun) {
        guard let id = puzzleRuns[run.id]?.puzzleID else { return }
        puzzleRuns[run.id]?.hasMissed = true
        remember(missed: id)
    }

    /// The puzzle on the board of a run is solved.
    mutating func solveInRun(_ run: PuzzleRun) -> Payout {
        guard let place = puzzleRuns.removeValue(forKey: run.id) else { return Payout() }
        return solveExtra(place.puzzleID, firstTry: !place.hasMissed)
    }

    /// A puzzle from practice or Keep Solving. New ones pay; one solved cleanly leaves the missed pile.
    mutating func solveExtra(_ id: String, firstTry: Bool) -> Payout {
        if firstTry { missedPuzzles.removeAll { $0 == id } }
        guard solvedPuzzles.insert(id).inserted else { return Payout() }
        puzzlesSolved += 1
        return pay(RewardCalculator.puzzle, since: self)
    }

    /// The answer to "How much chess do you know?".
    mutating func begin(as level: ChessLevel, pool: [PuzzleDefinition]) {
        chessLevel = level
        startNode = level.startNode
        daily.begin(rating: level.puzzleRating, pool: pool)
    }

    /// The end of the first pages. Only someone new is offered the Basics, and only here, so an update never sends anyone back to them.
    mutating func welcome(as level: ChessLevel) {
        basics.isActive = level == .new
        hasOnboarded = true
    }

    /// A lesson of the Basics. It pays nothing, but learning keeps a streak alive like any other step forward.
    mutating func finishBasics(_ lessonID: String) -> Payout {
        guard !basics.finished.contains(lessonID) else { return Payout() }
        let before = self
        basics.finish(lessonID)
        daily.keepStreak()
        return pay(Rewards(), since: before)
    }

    /// Whether Pathy gives tips in a match: against Ryan, until someone new to chess has beaten him.
    func coaches(_ bot: BotDefinition) -> Bool { coachOn && canBeCoached(against: bot) }
    func canBeCoached(against bot: BotDefinition) -> Bool {
        bot.id == BotRoster.rookieRyan.id && knownLevel == .new && !beatenBots.contains(bot.id)
    }

    /// The same question, answered again later. Stars, rewards and open stops all stay:
    /// a higher level opens more of the path, and a lower one only moves the next stop back.
    mutating func change(level: ChessLevel, pool: [PuzzleDefinition]) {
        guard level != knownLevel else { return }
        chessLevel = level
        if level != .new { basics.isActive = false }
        if PathData.index(of: level.startNode) > PathData.index(of: startNode) { startNode = level.startNode }
        daily.begin(rating: level.puzzleRating, pool: pool)
    }

    /// Puzzle sets, drills and trophies. They pay the first time; after that only the stars can improve.
    mutating func finishNode(_ node: PathNode, stars: Int) -> Payout {
        let before = self, isFirst = nodeStars[node.id] == nil
        daily.keepStreak()
        nodeStars[node.id] = max(nodeStars[node.id] ?? 0, stars)
        puzzleStops[node.id] = nil
        drillPlaces[node.id] = nil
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
        var payout = pay(rewards, since: before)
        payout.starsBefore = before.nodeStars[node.id] ?? 0
        payout.isFirstPass = isFirst
        return payout
    }

    /// A daily puzzle, plus whatever finishing the set brings.
    mutating func solveDaily(_ id: String) -> Payout {
        guard daily.puzzleIDs.contains(id), !daily.solved.contains(id) else { return Payout() }
        let before = self
        puzzlesSolved += 1
        solvedPuzzles.insert(id)
        var rewards = RewardCalculator.puzzle
        var perfect = false
        if daily.solve(id), daily.claimPerfectDay() {
            perfect = true
            rewards = rewards + RewardCalculator.perfectDay
        }
        var payout = pay(rewards, since: before)
        payout.isPerfectDay = perfect
        return payout
    }

    /// What today's five paid in all, however many sittings they took. `latest` is what this sitting brought.
    func dailySummary(_ latest: Payout) -> Payout {
        var sum = latest
        sum.rewards = Rewards(xp: RewardCalculator.puzzle.xp * daily.puzzleIDs.count,
                              coins: RewardCalculator.puzzle.coins * daily.puzzleIDs.count + (latest.streakBonus ?? 0))
        if latest.isPerfectDay { sum.rewards = sum.rewards + RewardCalculator.perfectDay }
        return sum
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

    /// Adds everything up. `before` is the player as they were, so what's new can be told: the streak, a boss, the end of the path.
    private mutating func pay(_ rewards: Rewards, since before: PlayerProgress) -> Payout {
        var rewards = rewards
        let keptStreak = daily.streak > before.daily.streak
        let bonus = keptStreak ? RewardCalculator.streakMilestone(days: daily.streak) : nil
        rewards.coins += bonus ?? 0
        if keptStreak { streakNews = nil }
        (level, xp) = LevelCurve.add(rewards.xp, level: level, xp: xp)
        coins += rewards.coins
        let earned = BadgeRules.earned(.init(wins: wins, beaten: beatenBots, finishedNodes: Set(nodeStars.keys),
                                             puzzlesSolved: puzzlesSolved, longestStreak: daily.longestStreak))
        let new = BadgeKind.allCases.filter { earned.contains($0) && !badges.contains($0) }
        badges.formUnion(earned)
        return Payout(rewards: rewards, newBadges: new, newLevel: level > before.level ? level : nil, streakBonus: bonus,
                      streak: keptStreak ? daily.streak : nil,
                      finishesPath: currentNode == nil && before.currentNode != nil,
                      openedBoss: BossRoster.all.first { canBattle($0) && !before.canBattle($0) })
    }
}
