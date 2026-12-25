import XCTest
@testable import KnightPathLogic

final class ProgressTests: XCTestCase {
    func testOnlyTheFirstStopIsOpenAtTheStart() {
        let states = PathRules.states(stars: [:])
        XCTAssertEqual(states.values.filter { $0 == .current }.count, 1)
        XCTAssertEqual(states["c1-ryan"], .current)
        XCTAssertEqual(states["c2-castle"], .locked, "chapter 2 waits for chapter 1")
    }

    func testFinishingAStopOpensTheNextAcrossChapters() {
        var stars: [String: Int] = [:]
        for node in PathData.chapters[0].nodes { stars[node.id] = 2 }
        let states = PathRules.states(stars: stars)
        XCTAssertEqual(states["c1-trophy"], .done(stars: 2))
        XCTAssertEqual(states["c2-castle"], .current)
        XCTAssertEqual(PathRules.nextBot(stars: stars).id, "castle-king")
        XCTAssertEqual(PathRules.practiceBots(stars: stars).map(\.id), ["ryan", "fiona", "greg", "castle-king"])
    }

    func testEveryStopPointsAtSomethingReal() {
        XCTAssertEqual(Set(PathData.allNodes.map(\.id)).count, PathData.allNodes.count)
        XCTAssertEqual(PathData.allNodes.compactMap(\.botID), BotRoster.all.map(\.id))
        for node in PathData.allNodes {
            if case .drill(let id) = node.type { XCTAssertNotNil(DrillCatalog.drill(id: id)) }
        }
    }

    func testRewardsMatchTheSpecTable() {
        let win = RewardCalculator.botGame(tier: 2, won: true, alreadyBeaten: false, accuracy: 0.9, hintsUsed: 0, firstWinToday: false)
        XCTAssertEqual(win, Rewards(xp: 275, coins: 135, stars: 3), "200 + 50 + 25 XP, 100 + 25 + 10 coins")
        let plain = RewardCalculator.botGame(tier: 1, won: true, alreadyBeaten: false, accuracy: 0.5, hintsUsed: 1, firstWinToday: true)
        XCTAssertEqual(plain, Rewards(xp: 150, coins: 75, stars: 1))
        let loss = RewardCalculator.botGame(tier: 3, won: false, alreadyBeaten: false, accuracy: 0.9, hintsUsed: 0, firstWinToday: true)
        XCTAssertEqual(loss, Rewards(xp: 75, coins: 10, stars: 0))
        let again = RewardCalculator.botGame(tier: 6, won: true, alreadyBeaten: true, accuracy: 0.9, hintsUsed: 0, firstWinToday: false)
        XCTAssertEqual(again, Rewards(xp: 20, coins: 15, stars: 3))
        XCTAssertEqual(RewardCalculator.stars(accuracy: 0.95, hintsUsed: 1), 2, "hints cap it at two stars")
    }

    func testLevels() {
        XCTAssertEqual(LevelCurve.add(199, level: 1, xp: 0).level, 1)
        XCTAssertEqual(LevelCurve.add(200, level: 1, xp: 0).level, 2)
        let far = LevelCurve.add(1_000_000, level: 1, xp: 0)
        XCTAssertEqual(far.level, 50)
        XCTAssertLessThanOrEqual(far.xp, LevelCurve.cost(of: 50))
    }

    func testAccuracy() {
        XCTAssertEqual(AccuracyMath.winChance(centipawns: 0), 50, accuracy: 0.01)
        XCTAssertGreaterThan(AccuracyMath.winChance(centipawns: 300), 70)
        XCTAssertEqual(AccuracyMath.moveAccuracy(before: 60, after: 60), 100, accuracy: 0.1)
        XCTAssertLessThan(AccuracyMath.moveAccuracy(before: 80, after: 30), 15)
        XCTAssertEqual(AccuracyMath.verdict(before: 60, after: 35, playedBest: false), .blunder)
        XCTAssertEqual(AccuracyMath.gameAccuracy([]), 0)
    }

    // MARK: Streaks

    private let pool = PuzzleTests.pool

    private func finish(_ daily: inout DailyPuzzles, on day: Int) {
        daily.refresh(today: day, pool: pool)
        daily.puzzleIDs.forEach { daily.solve($0) }
    }

    func testStreakGrowsDayByDay() {
        var daily = DailyPuzzles()
        for day in 100..<110 { finish(&daily, on: day) }
        XCTAssertEqual(daily.streak, 10)
        XCTAssertEqual(daily.longestStreak, 10)
    }

    func testMissedDayEndsTheStreakUnlessFrozen() {
        var daily = DailyPuzzles()
        finish(&daily, on: 100)
        finish(&daily, on: 101)
        daily.refresh(today: 103, pool: pool)
        XCTAssertEqual(daily.streak, 0)
        XCTAssertEqual(daily.longestStreak, 2)

        var frozen = DailyPuzzles()
        finish(&frozen, on: 100)
        frozen.addFreeze()
        finish(&frozen, on: 102)
        XCTAssertEqual(frozen.streak, 2)
        XCTAssertEqual(frozen.freezes, 0)

        var opened = DailyPuzzles()
        finish(&opened, on: 100)
        opened.refresh(today: 101, pool: pool)
        opened.refresh(today: 102, pool: pool)
        XCTAssertEqual(opened.streak, 0, "opening the app isn't enough")
    }

    func testPerfectDayPaysOnce() {
        var daily = DailyPuzzles()
        finish(&daily, on: 5)
        XCTAssertTrue(daily.claimPerfectDay())
        XCTAssertFalse(daily.claimPerfectDay())
        daily.refresh(today: 6, pool: pool)
        daily.miss(daily.puzzleIDs[0])
        daily.puzzleIDs.forEach { daily.solve($0) }
        XCTAssertFalse(daily.claimPerfectDay())
    }

    func testBadges() {
        XCTAssertEqual(BadgeRules.earned(.init()), [])
        let facts = BadgeRules.Facts(wins: 25, beaten: ["tara"], finishedNodes: ["c1-trophy"], puzzlesSolved: 50, longestStreak: 7)
        XCTAssertEqual(BadgeRules.earned(facts), [.firstVictory, .arenaWarrior, .tacticalMaster, .chapterOne, .puzzleSolver, .weekStreak])
    }
}
