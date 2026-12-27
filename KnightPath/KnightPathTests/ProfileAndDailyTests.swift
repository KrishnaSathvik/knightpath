import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// The profile only counts what was really kept.
final class ProfileTotalsTests: XCTestCase {
    private let pool = Array(RealMistakeTests.puzzles.prefix(40))

    func testANewPlayerHasNothingYet() {
        let totals = ProfileTotals(PlayerProgress(), pool: pool)
        XCTAssertEqual([totals.stops, totals.pathStars, totals.bossStars, totals.badges, totals.puzzles, totals.streak, totals.bestStreak], [0, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual([totals.allStops, totals.allPathStars, totals.allBossStars, totals.allBadges, totals.allPuzzles], [20, 60, 6, 8, 40])
    }

    func testSkippedStopsAreNotCountedAsDone() {
        var player = PlayerProgress()
        player.begin(as: .strong, pool: [])
        XCTAssertEqual(ProfileTotals(player, pool: pool).stops, 0)
        player.nodeStars["c3-sofia"] = 2
        XCTAssertEqual(ProfileTotals(player, pool: pool).stops, 1)
        XCTAssertEqual(ProfileTotals(player, pool: pool).pathStars, 2)
    }

    func testPuzzlesAreCountedOnce() {
        var player = PlayerProgress()
        _ = player.solveExtra(pool[0].id, firstTry: true)
        _ = player.solveExtra(pool[0].id, firstTry: true)
        player.solvedPuzzles.insert("retired")
        player.puzzlesSolved = 90
        XCTAssertEqual(ProfileTotals(player, pool: pool).puzzles, 1, "not the running count, and not ones that left the app")
    }

    func testEverythingDone() {
        var player = PlayerProgress()
        PathData.allNodes.forEach { player.nodeStars[$0.id] = 3 }
        BossRoster.all.forEach { player.beatenBosses.insert($0.id); player.bossStars[$0.id] = 3 }
        player.badges = Set(BadgeKind.allCases)
        pool.forEach { player.solvedPuzzles.insert($0.id) }
        let totals = ProfileTotals(player, pool: pool)
        XCTAssertEqual([totals.stops, totals.pathStars, totals.bossStars, totals.badges, totals.puzzles], [20, 60, 6, 8, 40])
    }
}

/// The page after the daily five says what the whole day paid.
final class DailySummaryTests: XCTestCase {
    private let pool = RealMistakeTests.puzzles

    private func play(missing: Bool, streak: Int = 0) -> (payout: PlayerProgress.Payout, earned: Rewards) {
        var player = PlayerProgress()
        for day in 0..<streak {
            player.refreshDay(today: 100 + day, pool: pool)
            player.daily.puzzleIDs.forEach { _ = player.solveDaily($0) }
        }
        player.refreshDay(today: 100 + streak, pool: pool)
        let coins = player.coins
        var sum = PlayerProgress.Payout(), xp = 0
        for (index, id) in player.daily.puzzleIDs.enumerated() {
            if missing, index == 0 { player.missDaily(id) }
            let payout = player.solveDaily(id)
            xp += payout.rewards.xp
            sum = sum.adding(payout)
        }
        return (player.dailySummary(sum), Rewards(xp: xp, coins: player.coins - coins))
    }

    func testAPerfectDay() {
        let day = play(missing: false)
        XCTAssertEqual(day.payout.rewards.xp, 100)
        XCTAssertEqual(day.payout.rewards.coins, 75)
        XCTAssertEqual(day.payout.rewards, day.earned)
        XCTAssertTrue(day.payout.isPerfectDay)
        XCTAssertEqual(day.payout.streak, 1)
    }

    func testADayWithAMiss() {
        let day = play(missing: true)
        XCTAssertEqual(day.payout.rewards, Rewards(xp: 50, coins: 25))
        XCTAssertEqual(day.payout.rewards, day.earned)
        XCTAssertFalse(day.payout.isPerfectDay)
    }

    func testAWeekBringsItsBonus() {
        let day = play(missing: false, streak: 6)
        XCTAssertEqual(day.payout.streakBonus, 100)
        XCTAssertEqual(day.payout.rewards, day.earned)
    }

    /// Four solved in the morning and one at night: the page still tells the whole day.
    func testADayInTwoSittings() {
        var player = PlayerProgress()
        player.refreshDay(today: 100, pool: pool)
        let ids = player.daily.puzzleIDs
        ids.dropLast().forEach { _ = player.solveDaily($0) }
        let last = player.solveDaily(ids[4])
        XCTAssertEqual(player.dailySummary(last).rewards, Rewards(xp: 100, coins: 75))
    }
}

/// A new idea is always shown from White's side.
final class LessonSideTests: XCTestCase {
    func testLessonsAreMirroredToWhite() throws {
        for lesson in PuzzleLesson.all {
            let original = try XCTUnwrap(PuzzleCatalog.puzzle(id: lesson.puzzleID, from: RealMistakeTests.puzzles))
            let puzzle = original.fromWhite
            XCTAssertTrue(puzzle.playerIsWhite, lesson.puzzleID)
            var position = try XCTUnwrap(ChessPosition(fen: puzzle.fen)), first = try XCTUnwrap(ChessPosition(fen: original.fen))
            if let before = puzzle.before, let played = puzzle.played {
                let after = try XCTUnwrap(ChessPosition(fen: before)?.playing(uci: played))
                XCTAssertEqual(after.fen.split(separator: " ")[0], position.fen.split(separator: " ")[0])
            }
            for (mirrored, uci) in zip(puzzle.solution, original.solution) {
                position = try XCTUnwrap(position.playing(uci: mirrored))
                first = try XCTUnwrap(first.playing(uci: uci))
                XCTAssertEqual(position.materialBalance, first.materialBalance * (original.playerIsWhite ? 1 : -1))
                XCTAssertEqual(position.isCheckmate, first.isCheckmate)
            }
            XCTAssertFalse((lesson.intro + lesson.why).contains("White"), "the words fit either side")
        }
    }
}
