import SwiftData
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Finished games are kept, can be seen again, and never pay twice.
@MainActor
final class GameHistoryTests: XCTestCase {
    private let shelf = GameShelf.forTest()
    private let mate = ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6"]

    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<1500 where !done() { try await Task.sleep(for: .milliseconds(10)) }
    }

    private func sample(_ id: UUID = UUID(), at time: TimeInterval = 0, _ ending: GameResult = .checkmate(winner: .white)) -> GameRecord {
        GameRecord(summary: GameSummary(id: id, playedAt: Date(timeIntervalSince1970: time), rivalID: "greg", rivalName: "Greedy Greg", rivalArt: "greg",
                                        ending: ending.code, halfMoves: 7, accuracy: 0.9, stars: 3),
                   details: GameRecord.Details(moves: mate + ["h5f7"]))
    }

    // MARK: Which games are kept

    func testAWonPathGameIsKeptOnceWithItsStarsAndNotes() async throws {
        let history = GameHistory.inMemory()
        var player = PlayerProgress(), payouts = 0
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: SavedGame(botID: "ryan", moves: mate), shelf: shelf)
        match.settle = { match, result in
            payouts += 1
            return player.finishBotGame(bot: match.bot, won: result.winner == .white, accuracy: match.accuracy, hintsUsed: match.hints.used, today: 1)
        }
        match.keep = history.add
        match.start()
        // The engine has a look first, so the move gets its note.
        try await Task.sleep(for: .milliseconds(900))
        match.game.play(uci: "h5f7")
        try await wait { match.finished != nil }

        let game = try XCTUnwrap(history.games.first)
        XCTAssertEqual(history.games.count, 1)
        XCTAssertEqual(game.title, "Rookie Ryan")
        XCTAssertEqual(game.endingText, "Won by checkmate")
        XCTAssertEqual(game.outcome, .won)
        XCTAssertEqual(game.moveCount, 4)
        XCTAssertEqual(game.stars, match.payout?.rewards.stars)
        let record = try XCTUnwrap(history.record(game.id))
        XCTAssertEqual(record.details.moves, mate + ["h5f7"])
        XCTAssertEqual(record.details.reviews, match.reviews)
        XCTAssertEqual(record.details.reviews.last?.wasCheckmate, true)

        // Looking back, stepping through and trying again leave the player as they were.
        let before = player
        _ = record.replay()
        _ = RetrySession(review: try XCTUnwrap(record.details.reviews.last))
        history.delete(game.id)
        XCTAssertEqual(player, before)
        XCTAssertEqual(payouts, 1)
    }

    func testLossesPracticeAndBossesAreKept() async throws {
        let history = GameHistory.inMemory()
        let practice = BotGameViewModel(bot: BotRoster.fastFiona, mode: .practice, resuming: SavedGame(mode: .practice, botID: "fiona", moves: mate), shelf: shelf)
        practice.keep = history.add
        practice.start()
        practice.resign()
        try await wait { practice.finished != nil }
        XCTAssertEqual(history.games.first?.mode, .practice)
        XCTAssertEqual(history.games.first?.endingText, "Lost: you resigned")
        XCTAssertNil(history.games.first?.stars)

        let boss = BossRoster.theHoarder
        let battle = BotGameViewModel(boss: boss, resuming: SavedGame(mode: .boss, botID: boss.id, moves: ["e2e4", "e7e5"]), shelf: shelf)
        battle.keep = history.add
        battle.start()
        battle.resign()
        try await wait { battle.finished != nil }
        let game = try XCTUnwrap(history.games.first)
        XCTAssertEqual(game.bot?.id, boss.id)
        let record = try XCTUnwrap(history.record(game.id))
        XCTAssertEqual(record.details.startFEN, boss.startFEN)
        XCTAssertEqual(record.details.rule, boss.rule)
        XCTAssertTrue(try XCTUnwrap(record.replay().first).fenBefore.hasPrefix("rnbqkbnr/pppppppp/2n5"), "the extra knight is there")
        XCTAssertEqual(record.replay().count, 2)
    }

    func testAbandonedAndUnstartedGamesAreNot() async throws {
        let history = GameHistory.inMemory()
        let left = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: SavedGame(botID: "ryan", moves: mate), shelf: shelf)
        left.keep = history.add
        left.start()
        left.leave()
        left.abandon()
        let unstarted = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: shelf)
        unstarted.keep = history.add
        unstarted.start()
        unstarted.resign()
        try await wait { unstarted.finished != nil }
        XCTAssertTrue(history.games.isEmpty)
    }

    func testARematchIsAnotherGame() async throws {
        let history = GameHistory.inMemory()
        let match = PassAndPlayMatch(setup: PassAndPlaySetup(white: "Maya", black: "Leo"), shelf: shelf)
        match.keep = history.add
        for _ in 0..<2 {
            match.start()
            (mate + ["h5f7"]).forEach { match.game.play(uci: $0) }
            match.again()
        }
        XCTAssertEqual(history.games.count, 2)
        let game = try XCTUnwrap(history.games.first)
        XCTAssertEqual(game.title, "Maya vs Leo")
        XCTAssertEqual(game.endingText, "Maya won by checkmate")
        XCTAssertEqual(game.outcome, .decided, "neither person is the player")
        XCTAssertNil(game.accuracy)
        XCTAssertNil(game.stars)
        XCTAssertEqual(history.record(game.id)?.details.reviews, [])
    }

    // MARK: The store

    func testGamesAreThereAfterARestart() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "history-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func open() throws -> GameHistory {
            GameHistory(container: try ModelContainer(for: PlayedGame.self, configurations: ModelConfiguration(url: folder.appending(path: "games.store"))))
        }
        let first = sample(at: 10), second = sample(at: 20)
        try autoreleasepool {
            let history = try open()
            XCTAssertTrue(history.games.isEmpty, "nothing is made up for the time before there was a history")
            history.add(first)
            history.add(second)
        }
        let back = try open()
        XCTAssertEqual(back.games, [second.summary, first.summary], "newest first")
        XCTAssertEqual(back.record(first.summary.id), first)
        back.delete(second.summary.id)
        XCTAssertEqual(try open().games, [first.summary])
        back.deleteAll()
        XCTAssertTrue(try open().games.isEmpty)
    }

    func testTheSameGameTwiceIsOneGameAndTheOldestMakeRoom() {
        let history = GameHistory.inMemory(limit: 3)
        let id = UUID()
        history.add(sample(id, at: 1))
        history.add(sample(id, at: 1))
        XCTAssertEqual(history.games.count, 1)
        let more = (2...4).map { sample(at: Double($0)) }
        more.forEach(history.add)
        XCTAssertEqual(history.games.map(\.id), more.reversed().map(\.summary.id))
        XCTAssertNil(history.record(id))
    }

    /// 300 long games stay small, and the limit the app states is the real one.
    func testALongGameStaysSmall() throws {
        let line = Array(repeating: "e2e4", count: 8), fen = "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4"
        let reviews = (1...40).map { MoveReview(ply: $0 * 2 - 1, notation: "Qxf7", uci: "h5f7", bestNotation: "Nf3", bestUCI: "g1f3", fenBefore: fen,
                                               chanceBefore: 51.23456789, chanceAfter: 48.3456789, wasCheckmate: false, reply: line, bestLine: line) }
        let size = try JSONEncoder().encode(GameRecord.Details(moves: Array(repeating: "e2e4", count: 80), reviews: reviews)).count
        XCTAssertLessThan(size, 25_000)
        XCTAssertEqual(GameHistory.limit, 300)
    }

    /// The list is read as the app opens, so a full one mustn't hold it up.
    func testAFullHistoryOpensQuickly() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "full-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func open() throws -> GameHistory {
            GameHistory(container: try ModelContainer(for: PlayedGame.self, configurations: ModelConfiguration(url: folder.appending(path: "games.store"))))
        }
        try autoreleasepool {
            let history = try open()
            for index in 0..<GameHistory.limit { history.add(sample(at: Double(index))) }
        }
        let start = Date()
        XCTAssertEqual(try open().games.count, GameHistory.limit)
        let seconds = Date().timeIntervalSince(start)
        print("A full history opened in \(Int(seconds * 1000)) ms")
        XCTAssertLessThan(seconds, 0.5)
    }

    // MARK: Words

    func testEveryEndingReadsBackAndSaysSo() {
        let endings: [GameResult] = PieceColor.allCases.flatMap { [.checkmate(winner: $0), .resignation(winner: $0), .timeout(winner: $0), .outOfMoves(winner: $0)] }
            + [DrawReason.stalemate, .fiftyMoves, .repetition, .insufficientMaterial, .agreement].map { .draw($0) }
        for ending in endings {
            XCTAssertEqual(GameResult(code: ending.code), ending)
            XCTAssertFalse(sample(.init(), ending).summary.endingText.isEmpty)
        }
        XCTAssertNil(GameResult(code: "nonsense"))
        XCTAssertNil(GameResult(code: "checkmate_green"))
        XCTAssertEqual(sample(.init(), .outOfMoves(winner: .black)).summary.endingText, "Lost: out of moves")
        XCTAssertEqual(sample(.init(), .draw(.agreement)).summary.outcome, .drawn)
    }

    func testARivalWhoLeftTheAppStillHasANameInTheHistory() {
        var game = sample().summary
        game.rivalID = "someone-gone"
        XCTAssertNil(game.bot)
        XCTAssertEqual(game.title, "Greedy Greg")
    }
}

private extension GameHistoryTests {
    func sample(_ id: UUID, _ ending: GameResult) -> GameRecord { sample(id, at: 0, ending) }
}

/// The player's name and picture.
final class PlayerIdentityTests: XCTestCase {
    func testSomeoneNewHasAPictureAndATitle() {
        let player = PlayerProgress()
        XCTAssertEqual(player.avatar, .hero)
        XCTAssertEqual(player.displayName, LevelCurve.title(for: 1))
        XCTAssertEqual(player.boardName, "You")
        XCTAssertGreaterThanOrEqual(PlayerAvatar.allCases.count, 8)
    }

    func testANameIsTidiedAndKept() throws {
        var player = PlayerProgress()
        player.rename(to: "  Robin \n  of   Oak ", avatar: .queen)
        XCTAssertEqual(player.playerName, "Robin of Oak")
        XCTAssertEqual(player.boardName, "Robin of Oak")
        let back = try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(player))
        XCTAssertEqual(back, player)
        player.rename(to: String(repeating: "👨‍👩‍👧", count: 30), avatar: .king)
        XCTAssertEqual(player.playerName.count, PlayerName.limit)
        player.rename(to: "   ", avatar: .king)
        XCTAssertEqual(player.displayName, LevelCurve.title(for: 1), "no name is fine")
        XCTAssertEqual(player.passAndPlay, PassAndPlaySetup(), "two-player names are their own")
    }

    /// A save from before there were names, and one with a picture this version doesn't have.
    func testOlderAndNewerSavesOpen() throws {
        var old = PlayerProgress()
        old.coins = 777
        old.hasOnboarded = true
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as? [String: Any])
        json["playerName"] = nil
        json["avatar"] = nil
        XCTAssertEqual(try JSONDecoder().decode(PlayerProgress.self, from: JSONSerialization.data(withJSONObject: json)), old)
        json["avatar"] = "dragon"
        XCTAssertEqual(try JSONDecoder().decode(PlayerProgress.self, from: JSONSerialization.data(withJSONObject: json)), old)
    }

    @MainActor
    func testTheNameIsThereAfterARestart() throws {
        let container = try ModelContainer(for: PlayerProfile.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        PlayerStore(container: container).update { $0.rename(to: "Robin", avatar: .rook) }
        let back = PlayerStore(container: container)
        XCTAssertEqual(back.progress.playerName, "Robin")
        XCTAssertEqual(back.progress.avatar, .rook)
    }
}
