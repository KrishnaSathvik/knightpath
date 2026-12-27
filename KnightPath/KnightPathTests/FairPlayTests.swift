import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// The path has one answer to "what's next?", and every route to a stop follows it.
final class PathOrderTests: XCTestCase {
    /// Home, the map and the locks all have to say the same thing.
    private func check(_ player: PlayerProgress, is id: String?, _ note: String, line: UInt = #line) {
        XCTAssertEqual(player.currentNode?.id, id, note, line: line)
        XCTAssertEqual(player.pathStates.filter { $0.value == .current }.map(\.key), id.map { [$0] } ?? [], note, line: line)
        let step = HomeStep.next(for: player, saved: [])
        if let id { XCTAssertEqual(step.node?.id, id, note, line: line) }
    }

    func testTheWholePathOneStopAtATime() {
        var player = PlayerProgress()
        player.begin(as: .new, pool: [])
        for (index, node) in PathData.allNodes.enumerated() {
            check(player, is: node.id, "stop \(index)")
            for later in PathData.allNodes.dropFirst(index + 1) {
                XCTAssertFalse(player.isOpen(later), "\(later.id) opens before \(node.id)")
                if let bot = later.botID.flatMap(BotRoster.bot(withId:)) { XCTAssertFalse(player.canChallenge(bot)) }
            }
            if let bot = node.botID.flatMap(BotRoster.bot(withId:)) {
                XCTAssertTrue(player.canChallenge(bot))
                _ = player.finishBotGame(bot: bot, won: false, accuracy: 0.9, hintsUsed: 0, today: index)
                check(player, is: node.id, "a loss doesn't open the next stop")
                _ = player.finishBotGame(bot: bot, won: true, accuracy: 0.9, hintsUsed: 0, today: index)
            } else {
                _ = player.finishNode(node, stars: 3)
            }
        }
        check(player, is: nil, "finished")
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .boss(BossRoster.theClock), "then the bosses")
        XCTAssertEqual(player.stopsPassed, PathData.allNodes.count)
        XCTAssertTrue(PathData.allNodes.allSatisfy(player.isOpen), "everything stays open to replay")
    }

    func testAfterRyanComeThePuzzlesAndNotFiona() throws {
        var player = PlayerProgress()
        _ = player.finishBotGame(bot: BotRoster.rookieRyan, won: true, accuracy: 0.9, hintsUsed: 0, today: 1)
        let forks = try XCTUnwrap(PathData.node(withId: "c1-puzzle1"))
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .lesson(forks))
        XCTAssertFalse(player.canChallenge(BotRoster.fastFiona))
        _ = player.finishNode(forks, stars: 1)
        XCTAssertEqual(HomeStep.next(for: player, saved: []).action, "Play Fiona")
        XCTAssertTrue(player.canChallenge(BotRoster.fastFiona))
    }

    /// Earlier versions let a player beat rivals ahead of the stops between them. The skipped stops come first now.
    func testAnOlderSaveWithSkippedStopsGoesBackToThem() {
        var player = PlayerProgress()
        for node in PathData.allNodes where node.botID != nil && node.botID != "grandmaster" { player.nodeStars[node.id] = 3 }
        check(player, is: "c1-puzzle1", "the first one skipped")
        XCTAssertFalse(player.canChallenge(BotRoster.bot(withId: "grandmaster")!))
        XCTAssertTrue(player.canChallenge(BotRoster.fastFiona), "beaten rivals can always be replayed")
        XCTAssertEqual(player.nodeStars.count, 8, "no stars are lost")
    }

    func testEveryKindOfStopHasItsOwnButton() throws {
        var player = PlayerProgress()
        func step(at id: String) -> HomeStep {
            player.nodeStars = Dictionary(uniqueKeysWithValues: PathData.allNodes.prefix { $0.id != id }.map { ($0.id, 3) })
            return HomeStep.next(for: player, saved: [])
        }
        XCTAssertEqual(step(at: "c1-ryan").action, "Play Ryan")
        XCTAssertEqual(step(at: "c1-puzzle1").action, "Start Lesson")
        XCTAssertEqual(step(at: "c1-drill1").action, "Start Practice")
        XCTAssertEqual(step(at: "c1-trophy").action, "Solve Puzzles")
        player.nodeStars["c1-trophy"] = nil
        player.puzzleStops["c1-trophy"] = PuzzleStop(ids: ["a", "b", "c", "d", "e"], index: 2)
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .puzzles(try XCTUnwrap(PathData.node(withId: "c1-trophy")), solved: 2, total: 5))
    }

    func testAFinishedPathOffersTheMissingStars() {
        var player = PlayerProgress()
        PathData.allNodes.forEach { player.nodeStars[$0.id] = 3 }
        BossRoster.all.forEach { player.beatenBosses.insert($0.id) }
        player.nodeStars["c2-gwen"] = 1
        XCTAssertEqual(HomeStep.next(for: player, saved: []).node?.id, "c2-gwen")
        XCTAssertEqual(HomeStep.next(for: player, saved: []).action, "Replay for Stars")
    }

    func testAnUnfinishedGameComesFirst() {
        let game = SavedGame(mode: .boss, botID: BossRoster.theClock.id, moves: ["e2e4", "e7e5"])
        XCTAssertEqual(HomeStep.next(for: PlayerProgress(), saved: [game]), .resume(game))
        XCTAssertEqual(HomeStep.resume(game).action, "Resume Game")
    }

    // MARK: - Changing the level

    func testAChangedLevelKeepsEverything() {
        var player = PlayerProgress()
        player.begin(as: .rules, pool: [])
        _ = player.finishBotGame(bot: BotRoster.fastFiona, won: true, accuracy: 0.9, hintsUsed: 0, today: 1)
        let before = player
        player.change(level: .strong, pool: [])
        XCTAssertEqual(player.currentNode?.id, "c3-sofia")
        XCTAssertGreaterThanOrEqual(player.stopsPassed, before.stopsPassed)
        player.change(level: .new, pool: [])
        XCTAssertEqual(player.currentNode?.id, "c1-ryan", "a lower level starts over from the first stop not yet done")
        XCTAssertTrue(player.canChallenge(BotRoster.bot(withId: "sofia")!), "what was open stays open")
        XCTAssertEqual(player.nodeStars, before.nodeStars)
        XCTAssertEqual([player.xp, player.level, player.coins, player.wins], [before.xp, before.level, before.coins, before.wins])
        XCTAssertEqual(player.badges, before.badges)
        XCTAssertTrue(BossRoster.all.allSatisfy { !before.canBattle($0) || player.canBattle($0) })
        XCTAssertEqual(player.knownLevel, .new)
    }

    func testANewLevelDoesntReplaceDailyPuzzlesAlreadyBegun() {
        let pool = (0..<60).map { PuzzleDefinition(id: "p\($0)", fen: "", solution: [], rating: 500 + $0 * 20, theme: .fork) }
        var player = PlayerProgress()
        player.daily.refresh(today: 9, pool: pool)
        _ = player.solveDaily(player.daily.puzzleIDs[0])
        let ids = player.daily.puzzleIDs
        player.change(level: .strong, pool: pool)
        XCTAssertEqual(player.daily.puzzleIDs, ids)
        XCTAssertEqual(player.daily.left, 4)
    }

    func testOlderSavesKnowTheirLevel() throws {
        let old = try JSONDecoder().decode(PlayerProgress.self, from: Data(#"{"startNode":"c2-castle","hasOnboarded":true}"#.utf8))
        XCTAssertEqual(old.knownLevel, .regular)
        XCTAssertEqual(old.currentNode?.id, "c2-castle")
    }
}

/// Nothing pays except playing. Each test is a way the old version could be farmed.
final class NoFreeRewardsTests: XCTestCase {
    private let grandmaster = BotRoster.bot(withId: "grandmaster")!

    func testResigningTenTimesAgainstTheGrandmasterEarnsNothing() {
        var player = PlayerProgress()
        let before = player
        for day in 0..<10 {
            let payout = player.finishBotGame(bot: grandmaster, won: false, accuracy: 0, hintsUsed: 0, today: day, resigned: true, movesPlayed: 0)
            XCTAssertEqual(payout, PlayerProgress.Payout())
        }
        XCTAssertEqual(player, before, "not even the statistics move")
    }

    func testALongGameResignedIsALossThatDoesntPay() {
        var player = PlayerProgress()
        let payout = player.finishBotGame(bot: grandmaster, won: false, accuracy: 0.7, hintsUsed: 0, today: 1, resigned: true, movesPlayed: 25)
        XCTAssertEqual(payout, PlayerProgress.Payout())
        XCTAssertEqual([player.gamesPlayed, player.wins, player.xp], [1, 0, 0])
        XCTAssertEqual(player.coins, PlayerProgress().coins)
    }

    func testResignedBossBattlesDontPay() {
        var player = PlayerProgress()
        let before = player
        for _ in 0..<10 {
            _ = player.finishBoss(BossRoster.theHoarder, won: false, accuracy: 0, hintsUsed: 0, today: 1, resigned: true, movesPlayed: 1)
        }
        XCTAssertEqual(player, before)
    }

    func testAGamePlayedToTheEndStillPays() {
        var player = PlayerProgress()
        let loss = player.finishBotGame(bot: BotRoster.rookieRyan, won: false, accuracy: 0.6, hintsUsed: 0, today: 1, movesPlayed: 22)
        XCTAssertGreaterThan(loss.rewards.xp, 0)
        XCTAssertGreaterThan(loss.rewards.coins, 0)
    }

    /// Hint, close, open again: the second look isn't a first try.
    func testClosingARunDoesntWipeOutAMiss() throws {
        var player = PlayerProgress()
        player.openRunPuzzle("p1", in: .endless, rating: 800)
        player.missInRun(.endless)
        player = try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(player))
        XCTAssertEqual(player.puzzleRuns[PuzzleRun.endless.id], PuzzleRunPlace(puzzleID: "p1", hasMissed: true, rating: 800))
        XCTAssertEqual(player.solveInRun(.endless).rewards, RewardCalculator.puzzle)
        XCTAssertEqual(player.missedPuzzles, ["p1"], "still waiting for a clean solve")
        XCTAssertEqual(player.solveInRun(.endless), PlayerProgress.Payout(), "pays once")
        player.openRunPuzzle("p1", in: .missed, rating: 800)
        _ = player.solveInRun(.missed)
        XCTAssertTrue(player.missedPuzzles.isEmpty)
    }

    /// Flying west moves the date back a day. The five puzzles mustn't start over and pay again.
    func testTheDateGoingBackDoesntRestartTheDay() {
        let pool = (0..<8).map { PuzzleDefinition(id: "p\($0)", fen: "", solution: [], rating: 800, theme: .fork) }
        var player = PlayerProgress()
        player.daily.refresh(today: 100, pool: pool)
        player.daily.puzzleIDs.forEach { _ = player.solveDaily($0) }
        let before = player
        player.daily.refresh(today: 99, pool: pool)
        player.daily.refresh(today: 100, pool: pool)
        XCTAssertEqual(player, before)
        XCTAssertEqual(player.daily.left, 0, "no badge on the tab")
        player.daily.refresh(today: 101, pool: pool)
        XCTAssertEqual(player.daily.left, 5)
    }
}

/// Unfinished games: one of each kind, kept through a closed app, and gone once they're over.
@MainActor
final class SavedGameTests: XCTestCase {
    private let shelf = GameShelf.forTest()

    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<1500 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(done())
    }

    func testEachKindKeepsItsOwnGame() {
        shelf.save(SavedGame(botID: "ryan", moves: ["e2e4", "e7e5"]))
        shelf.save(SavedGame(mode: .practice, botID: "ryan", moves: ["d2d4", "d7d5"]))
        shelf.save(SavedGame(mode: .boss, botID: BossRoster.theClock.id, moves: ["c2c4", "c7c5"]))
        shelf.save(SavedGame(mode: .passAndPlay, moves: ["b2b3"], setup: PassAndPlaySetup()))
        XCTAssertEqual(shelf.games.map(\.mode), [.passAndPlay, .boss, .practice, .path], "the latest first")
        shelf.clear(.boss)
        XCTAssertNil(shelf.load(.boss))
        XCTAssertEqual(shelf.games.count, 3)
        XCTAssertEqual(shelf.load(.path)?.moves, ["e2e4", "e7e5"])
    }

    func testAGameSavedByAnEarlierVersionStillOpens() throws {
        let old = #"{"botID":"ryan","playerColor":"white","moves":["e2e4","e7e5","g1f3"],"hintsUsed":1,"reviews":[],"secondsUsed":[9,4]}"#
        shelf.defaults.set(Data(old.utf8), forKey: "savedGame")
        let game = try XCTUnwrap(shelf.games.first)
        XCTAssertEqual(game.mode, .path)
        XCTAssertEqual(game.title, "Rookie Ryan")
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: game, shelf: shelf)
        XCTAssertEqual(model.game.gameState.history.count, 3)
        XCTAssertEqual(model.hints.left, 2)
    }

    /// Leaving right after a move used to lose the note on it, and a blunder with it.
    func testAMoveLeftUnjudgedIsJudgedOnReturn() async throws {
        let game = SavedGame(botID: "ryan", moves: ["e2e4", "e7e5", "f1a6"])
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: game, shelf: shelf)
        model.start()
        try await wait { model.isPlayersTurn }
        XCTAssertEqual(model.reviews.map(\.ply), [3])
        XCTAssertEqual(model.reviews.first?.verdict, .blunder)
        model.leave()
    }

    func testAGameWithSomeoneTheAppNoLongerKnowsIsntOffered() {
        shelf.save(SavedGame(botID: "retired", moves: ["e2e4", "e7e5"]))
        XCTAssertTrue(shelf.games.isEmpty)
    }

    /// Nothing calls `leave` here, as when the phone kills the app in the middle of a game.
    func testABossBattleSurvivesTheAppBeingKilled() async throws {
        let match = BotGameViewModel(boss: BossRoster.theClock, shelf: shelf)
        match.start()
        match.game.play(uci: "e2e4")
        try await wait { match.isPlayersTurn && match.reviews.count == 1 }
        match.addHint()
        match.isFlipped = true
        match.leave()
        let saved = try XCTUnwrap(shelf.load(.boss))
        let back = BotGameViewModel(boss: try XCTUnwrap(saved.boss), resuming: saved, shelf: shelf)
        XCTAssertEqual(back.game.gameState.fen, match.game.gameState.fen)
        XCTAssertEqual(back.game.gameState.history.map(\.uci), match.game.gameState.history.map(\.uci))
        XCTAssertEqual(back.movesLeft, match.movesLeft)
        XCTAssertEqual(back.hints.left, 4, "the bought hint is still there")
        XCTAssertEqual(back.whiteChance, match.whiteChance)
        XCTAssertTrue(back.isFlipped)
        XCTAssertNil(shelf.load(.path))
    }

    func testMovesAreSavedAsTheyArePlayed() async throws {
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, mode: .practice, shelf: shelf)
        match.start()
        match.game.play(uci: "e2e4")
        try await wait { match.game.gameState.history.count == 2 }
        XCTAssertEqual(shelf.load(.practice)?.moves, match.game.gameState.history.map(\.uci))
        match.abandon()
        XCTAssertNil(shelf.load(.practice))
        match.leave()
        XCTAssertNil(shelf.load(.practice), "it doesn't come back when the screen closes")
    }

    func testAFinishedGameSettlesOnceAndIsGone() async throws {
        let mating = SavedGame(botID: "greg", moves: ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6"])
        shelf.save(mating)
        let match = BotGameViewModel(bot: BotRoster.greedyGreg, resuming: mating, shelf: shelf)
        var settled = 0
        match.settle = { _, _ in settled += 1; return PlayerProgress.Payout() }
        match.start()
        match.game.play(uci: "h5f7")
        XCTAssertNil(shelf.load(.path), "gone as soon as it's over")
        match.leave()
        match.start()
        try await wait { match.finished != nil }
        match.start()
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertEqual(settled, 1)
        XCTAssertTrue(shelf.games.isEmpty)
    }

    // MARK: - Two players

    func testAPassAndPlayGameComesBackWithItsClocks() throws {
        let setup = PassAndPlaySetup(white: "Ana", black: "Bo", minutes: 5, flipsEachTurn: true)
        let match = PassAndPlayMatch(setup: setup, shelf: shelf)
        match.start()
        match.game.play(uci: "e2e4")
        match.leave()
        var saved = try XCTUnwrap(shelf.load(.passAndPlay))
        XCTAssertEqual(saved.title, "Ana vs Bo")
        saved.secondsUsed = [30, 12]
        let back = PassAndPlayMatch(setup: PassAndPlaySetup(), resuming: saved, shelf: shelf)
        XCTAssertEqual(back.setup, setup)
        XCTAssertEqual(back.game.currentPlayer, .black)
        XCTAssertTrue(back.isFlipped, "it's Black's turn")
        XCTAssertEqual(back.clock.used[.white] ?? 0, 30, accuracy: 0.1)
        XCTAssertEqual(back.clock.used[.black] ?? 0, 12, accuracy: 0.1)
    }

    func testAnAbandonedOrFinishedPassAndPlayGameIsGone() {
        let match = PassAndPlayMatch(setup: PassAndPlaySetup(), shelf: shelf)
        match.start()
        match.game.play(uci: "e2e4")
        XCTAssertNotNil(shelf.load(.passAndPlay), "saved without leaving")
        match.abandon()
        match.leave()
        XCTAssertNil(shelf.load(.passAndPlay))

        let quick = PassAndPlayMatch(setup: PassAndPlaySetup(), shelf: shelf)
        var ends = 0
        quick.onEnd = { _ in ends += 1 }
        quick.start()
        ["f2f3", "e7e5", "g2g4", "d8h4"].forEach { quick.game.play(uci: $0) }
        XCTAssertEqual(quick.game.result, .checkmate(winner: .black))
        quick.leave()
        XCTAssertEqual(ends, 1)
        XCTAssertNil(shelf.load(.passAndPlay))
        quick.again()
        quick.game.play(uci: "d2d4")
        XCTAssertEqual(shelf.load(.passAndPlay)?.moves, ["d2d4"], "a rematch is a new game")
        quick.leave()
    }
}
