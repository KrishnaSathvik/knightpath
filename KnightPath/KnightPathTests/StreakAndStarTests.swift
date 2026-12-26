import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

private let pool = (0..<8).map { PuzzleDefinition(id: "p\($0)", fen: "", solution: [], rating: 800, theme: .fork) }
private let ryan = BotRoster.rookieRyan

private extension PlayerProgress {
    static func on(_ day: Int) -> PlayerProgress {
        var player = PlayerProgress()
        player.refreshDay(today: day, pool: pool)
        return player
    }

    @discardableResult
    mutating func play(_ won: Bool = true, hints: Int = 0, blunders: Int = 0, day: Int, resigned: Bool = false) -> Payout {
        refreshDay(today: day, pool: pool)
        return finishBotGame(bot: ryan, won: won, accuracy: 0.9, hintsUsed: hints, blunders: blunders, today: day, resigned: resigned)
    }
}

final class StreakTests: XCTestCase {
    func testEachKindOfPlayKeepsTheStreak() throws {
        var rival = PlayerProgress.on(100)
        XCTAssertEqual(rival.play(day: 100).streak, 1)

        var boss = PlayerProgress.on(100)
        XCTAssertEqual(boss.finishBoss(BossRoster.theClock, won: true, accuracy: 0.9, hintsUsed: 2, today: 100).streak, 1)

        for id in ["c1-puzzle1", "c1-drill1", "c1-trophy"] {
            var stop = PlayerProgress.on(100)
            XCTAssertEqual(stop.finishNode(try XCTUnwrap(PathData.node(withId: id)), stars: 1).streak, 1, id)
        }

        var daily = PlayerProgress.on(100)
        let ids = daily.daily.puzzleIDs
        for id in ids.dropLast() { XCTAssertNil(daily.solveDaily(id).streak) }
        XCTAssertEqual(daily.daily.streak, 0, "four of five isn't the set")
        XCTAssertEqual(daily.solveDaily(ids[4]).streak, 1)
    }

    func testLossesResignationsAndLoosePuzzlesDont() {
        var player = PlayerProgress.on(100)
        XCTAssertNil(player.play(false, day: 100).streak)
        player.play(false, day: 100, resigned: true)
        _ = player.finishBoss(BossRoster.theHoarder, won: false, accuracy: 0.5, hintsUsed: 0, today: 100)
        _ = player.solveExtra("p7", firstTry: true)
        XCTAssertEqual(player.daily.streak, 0)
        XCTAssertFalse(player.daily.hasKeptStreak)
    }

    func testADayCountsOnceHoweverMuchIsPlayed() throws {
        var player = PlayerProgress.on(100)
        XCTAssertEqual(player.play(day: 100).streak, 1)
        XCTAssertNil(player.play(day: 100).streak)
        XCTAssertNil(player.finishNode(try XCTUnwrap(PathData.node(withId: "c1-puzzle1")), stars: 3).streak)
        player.daily.puzzleIDs.forEach { XCTAssertNil(player.solveDaily($0).streak) }
        XCTAssertEqual(player.daily.streak, 1)
        XCTAssertEqual(player.daily.finishedDays, [100])
    }

    func testDifferentThingsOnDifferentDaysMakeOneStreak() throws {
        var player = PlayerProgress.on(100)
        player.play(day: 100)
        player.refreshDay(today: 101, pool: pool)
        _ = player.finishNode(try XCTUnwrap(PathData.node(withId: "c1-drill1")), stars: 2)
        player.refreshDay(today: 102, pool: pool)
        player.daily.puzzleIDs.forEach { _ = player.solveDaily($0) }
        XCTAssertEqual(player.play(day: 103).streak, 4)
        XCTAssertEqual(player.daily.longestStreak, 4)
    }

    func testAMissedDayWithoutPuzzlesStillEndsIt() {
        var player = PlayerProgress.on(100)
        player.play(day: 100)
        player.play(day: 101)
        player.refreshDay(today: 102, pool: pool)
        XCTAssertEqual(player.daily.streak, 2, "today isn't missed yet")
        player.refreshDay(today: 103, pool: pool)
        XCTAssertEqual(player.daily.streak, 0)
        XCTAssertEqual(player.streakNews, .ended(days: 2))
        XCTAssertEqual(player.play(day: 103).streak, 1)
        XCTAssertNil(player.streakNews, "said once, then gone")
    }

    func testFreezesCoverDaysKeptByWins() {
        var player = PlayerProgress.on(100)
        player.play(day: 100)
        player.daily.addFreeze()
        player.daily.addFreeze()
        player.refreshDay(today: 103, pool: pool)
        XCTAssertEqual(player.daily.streak, 1)
        XCTAssertEqual(player.daily.freezes, 0)
        XCTAssertEqual(player.streakNews, .saved(days: 1, freezes: 2))
        XCTAssertEqual(player.play(day: 103).streak, 2)
    }

    /// Two freezes can't cover six missed days, so they're no use and stay in the pocket.
    func testFreezesThatCantSaveTheStreakAreKept() {
        var player = PlayerProgress.on(100)
        player.play(day: 100)
        player.play(day: 101)
        player.daily.addFreeze()
        player.daily.addFreeze()
        player.refreshDay(today: 108, pool: pool)
        XCTAssertEqual(player.daily.streak, 0)
        XCTAssertEqual(player.daily.freezes, 2)
        XCTAssertEqual(player.daily.finishedDays, [100, 101], "no missed day is ticked off")
        XCTAssertEqual(player.streakNews, .ended(days: 2))
    }

    func testExactlyEnoughFreezesAreSpentAndOneTooFewAreNot() {
        for (freezes, streak, left) in [(3, 1, 0), (2, 0, 2), (4, 1, 1)] {
            var player = PlayerProgress.on(100)
            player.play(day: 100)
            for _ in 0..<freezes { player.daily.addFreeze() }
            player.refreshDay(today: 104, pool: pool)
            XCTAssertEqual([player.daily.streak, player.daily.freezes], [streak, left], "\(freezes) freezes for three days")
        }
    }

    func testAFreezeIsNotSpentOnADayThatCounted() {
        var player = PlayerProgress.on(100)
        player.daily.addFreeze()
        player.play(day: 100)
        player.play(day: 101)
        XCTAssertEqual(player.daily.freezes, 1)
        XCTAssertNil(player.streakNews)
    }

    func testMilestonesPayWhateverKeptTheStreak() {
        var player = PlayerProgress.on(100)
        for day in 100..<106 { XCTAssertNil(player.play(day: day).streakBonus) }
        let week = player.play(day: 106)
        XCTAssertEqual(week.streakBonus, 100)
        XCTAssertEqual(week.rewards.coins, 15 + 25 + 100, "the replay, the first win of the day and the milestone")
        XCTAssertTrue(week.newBadges.contains(.weekStreak))
        XCTAssertNil(player.play(day: 106).streakBonus)
    }

    func testTheDateGoingBackCantCountADayTwice() {
        var player = PlayerProgress.on(100)
        player.play(day: 100)
        player.play(day: 101)
        for day in [100, 99, 101] { player.play(day: day) }
        XCTAssertEqual(player.daily.finishedDays.filter { $0 == 101 }.count, 1)
        XCTAssertLessThanOrEqual(player.daily.streak, 3)
    }

    /// Saved by the version before, on a day whose five puzzles were done.
    func testAStreakFromAnEarlierVersionGoesOn() throws {
        let old = #"{"daily":{"day":200,"puzzleIDs":["p1","p2"],"solved":["p1","p2"],"missed":[],"perfectDayClaimed":true,"streak":6,"longestStreak":6,"freezes":1,"finishedDays":[198,199,200],"rating":860}}"#
        var player = try JSONDecoder().decode(PlayerProgress.self, from: Data(old.utf8))
        XCTAssertNil(player.play(day: 200).streak, "already counted by the puzzles")
        XCTAssertEqual(player.play(day: 201).streak, 7)
        XCTAssertEqual(player.daily.freezes, 1)
    }
}

final class MatchStarTests: XCTestCase {
    func testWhatEachStarAsksFor() {
        XCTAssertEqual(MatchStars(hintsUsed: 0, blunders: 0).count, 3)
        XCTAssertEqual(MatchStars(hintsUsed: 0, blunders: 1).count, 2)
        XCTAssertEqual(MatchStars(hintsUsed: 1, blunders: 0).count, 1)
        XCTAssertEqual(MatchStars(hintsUsed: 3, blunders: 4).count, 1)
        XCTAssertEqual(MatchStars.goals.count, 3)
    }

    /// The same verdict the review shows, so the two can't disagree.
    func testBlundersComeFromTheReview() {
        func review(_ ply: Int, _ before: Double, _ after: Double, best: Bool = false) -> MoveReview {
            MoveReview(ply: ply, notation: "a3", uci: "a2a3", bestNotation: "e4", bestUCI: best ? "a2a3" : "e2e4", fenBefore: "",
                       chanceBefore: before, chanceAfter: after, wasCheckmate: false)
        }
        XCTAssertEqual(MatchStars(hintsUsed: 0, reviews: [review(1, 50, 35), review(3, 60, 20, best: true)]).count, 3)
        let stars = MatchStars(hintsUsed: 0, reviews: [review(1, 50, 48), review(27, 80, 55), review(29, 60, 30)])
        XCTAssertEqual(stars, MatchStars(hintsUsed: 0, blunders: 2, blunderMove: 14))
        XCTAssertTrue(MatchStars(hintsUsed: 0, blunders: 1, blunderMove: 14).note.contains("move 14"))
    }

    func testReplaysOnlyEverAddStars() {
        var player = PlayerProgress.on(100)
        XCTAssertEqual(player.play(hints: 2, day: 100).rewards.stars, 1)
        let better = player.play(blunders: 1, day: 100)
        XCTAssertEqual([better.starsBefore, better.rewards.stars], [1, 2])
        XCTAssertFalse(better.isFirstPass)
        let best = player.play(day: 100)
        XCTAssertTrue(best.isFirstThreeStars)
        let worse = player.play(hints: 1, day: 100)
        XCTAssertEqual([worse.starsBefore, worse.rewards.stars], [3, 1])
        XCTAssertEqual(player.nodeStars["c1-ryan"], 3)
        player.play(false, day: 100)
        XCTAssertEqual(player.nodeStars["c1-ryan"], 3)
        XCTAssertFalse(player.play(day: 100).isFirstThreeStars, "only once")
    }

    func testBossesKeepTheirBestStars() throws {
        let boss = BossRoster.theHoarder
        var player = PlayerProgress.on(100)
        XCTAssertEqual(player.stars(against: boss), 0)
        _ = player.finishBoss(boss, won: true, accuracy: 0.9, hintsUsed: 0, blunders: 1, today: 100)
        XCTAssertEqual(player.stars(against: boss), 2)
        _ = player.finishBoss(boss, won: true, accuracy: 0.9, hintsUsed: 3, today: 100)
        XCTAssertEqual(player.stars(against: boss), 2)
        _ = player.finishBoss(boss, won: true, accuracy: 0.9, hintsUsed: 0, today: 100)
        XCTAssertEqual(player.stars(against: boss), 3)
        XCTAssertEqual(try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(player)), player)
    }

    func testOlderSavesKeepTheirStarsAndBossWins() throws {
        let old = #"{"nodeStars":{"c1-ryan":3,"c1-puzzle1":2,"c1-fiona":1},"beatenBots":["ryan","fiona"],"beatenBosses":["boss-clock"],"coins":640}"#
        var player = try JSONDecoder().decode(PlayerProgress.self, from: Data(old.utf8))
        XCTAssertEqual(player.stars(against: BossRoster.theClock), 1)
        XCTAssertEqual(player.stars(against: BossRoster.theHoarder), 0)
        XCTAssertNil(player.streakNews)
        let again = player.play(hints: 1, day: 100)
        XCTAssertEqual(again.starsBefore, 3)
        XCTAssertEqual(player.nodeStars, ["c1-ryan": 3, "c1-puzzle1": 2, "c1-fiona": 1])
        XCTAssertEqual(player.coins, 640 + 15 + 25)
    }
}

/// What the player hears about after the moments that matter.
final class MilestoneTests: XCTestCase {
    func testTheBossesAreAnnouncedWhenTheyOpen() {
        var player = PlayerProgress.on(100)
        player.begin(as: .new, pool: [])
        var opened: [String: Int] = [:]
        for (index, node) in PathData.allNodes.enumerated() {
            let payout: PlayerProgress.Payout
            if let bot = node.botID.flatMap(BotRoster.bot(withId:)) {
                payout = player.finishBotGame(bot: bot, won: true, accuracy: 0.9, hintsUsed: 0, today: 100)
            } else {
                payout = player.finishNode(node, stars: 3)
            }
            if let boss = payout.openedBoss { opened[boss.id] = index + 1 }
            XCTAssertEqual(payout.finishesPath, index == PathData.allNodes.count - 1, node.id)
            XCTAssertTrue(payout.isFirstPass)
        }
        XCTAssertEqual(opened, ["boss-clock": 3, "boss-hoarder": 6])
        XCTAssertFalse(player.finishNode(PathData.allNodes[19], stars: 3).finishesPath, "said once")
    }

    func testAfterThePathComesWhateverIsLeft() {
        var player = PlayerProgress.on(100)
        PathData.allNodes.forEach { player.nodeStars[$0.id] = 3 }
        player.nodeStars["c2-gwen"] = 2
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .boss(BossRoster.theClock))
        for boss in BossRoster.all { _ = player.finishBoss(boss, won: true, accuracy: 0.9, hintsUsed: 0, blunders: boss.id == "boss-hoarder" ? 1 : 0, today: 100) }
        XCTAssertEqual(HomeStep.next(for: player, saved: []).node?.id, "c2-gwen")
        player.nodeStars["c2-gwen"] = 3
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .boss(BossRoster.theHoarder), "stars left to win")
        _ = player.finishBoss(BossRoster.theHoarder, won: true, accuracy: 0.9, hintsUsed: 0, today: 100)
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .practice)
    }
}
