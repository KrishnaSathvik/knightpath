import ChessKit
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Boss battles, another go at a mistake, and the squares a king can't step on.
@MainActor
final class BossTests: XCTestCase {
    private let shelf = GameShelf.forTest()
    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<1200 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(done())
    }

    func testTheHoarderHasAnExtraKnight() async throws {
        let match = BotGameViewModel(boss: BossRoster.theHoarder, shelf: shelf)
        let knights = match.game.pieces.filter { $0.piece.kind == .knight }
        XCTAssertEqual(knights.filter { $0.piece.side == .black }.count, 3)
        XCTAssertEqual(knights.filter { $0.piece.side == .white }.count, 2)
        XCTAssertNil(match.movesLeft)
        match.start()
        match.game.play(uci: "e2e4")
        try await wait { match.game.gameState.history.count == 2 }
        match.leave()
        match.restart()
        XCTAssertEqual(match.game.pieces.filter { $0.piece.kind == .knight }.count, 5, "a rematch brings it back")
        match.leave()
    }

    func testTheClockEndsTheBattleAtItsLimit() async throws {
        let quick = BossDefinition(id: "quick", bot: BossRoster.theClock.bot, rule: "", stopsNeeded: 0, moveLimit: 2, prize: Rewards(xp: 1))
        let match = BotGameViewModel(boss: quick, shelf: shelf)
        match.start()
        XCTAssertEqual(match.movesLeft, 2)
        match.game.play(uci: "a2a3")
        XCTAssertEqual(match.movesLeft, 1)
        try await wait { match.game.gameState.history.count == 2 }
        match.game.play(uci: "a3a4")
        XCTAssertEqual(match.game.result, .outOfMoves(winner: .black))
        try await wait { match.finished != nil }
        XCTAssertFalse(match.playerWon)
        XCTAssertEqual(match.reviews.count, 2, "the last move is still judged")
        XCTAssertEqual(match.game.gameState.history.count, 3, "the boss doesn't reply")
    }

    func testMateOnTheLastMoveWins() async throws {
        let quick = BossDefinition(id: "quick", bot: BossRoster.theClock.bot, rule: "", stopsNeeded: 0, moveLimit: 1,
                                   startFEN: "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1", prize: Rewards(xp: 1))
        let match = BotGameViewModel(boss: quick, shelf: shelf)
        match.start()
        match.game.play(uci: "a1a8")
        XCTAssertEqual(match.game.result, .checkmate(winner: .white))
        try await wait { match.finished != nil }
        XCTAssertTrue(match.playerWon)
    }

    func testABossBattleLeavesTheSavedGameAlone() async throws {
        shelf.save(SavedGame(botID: "ryan", playerColor: .white, moves: ["e2e4", "e7e5"], hintsUsed: 0, reviews: [], secondsUsed: [1, 1]))
        let match = BotGameViewModel(boss: BossRoster.theHoarder, shelf: shelf)
        match.start()
        match.game.play(uci: "e2e4")
        try await wait { match.game.gameState.history.count == 2 }
        match.resign()
        match.leave()
        XCTAssertEqual(shelf.load(.path)?.botID, "ryan")
    }

    func testThePrizeComesOnce() async {
        var player = PlayerProgress()
        let boss = BossRoster.theClock
        let loss = player.finishBoss(boss, won: false, accuracy: 0.6, hintsUsed: 0, today: 5)
        XCTAssertEqual(loss.rewards, Rewards(xp: 75, coins: 10))
        XCTAssertTrue(player.beatenBosses.isEmpty)
        let win = player.finishBoss(boss, won: true, accuracy: 0.9, hintsUsed: 0, today: 5)
        XCTAssertEqual(win.rewards, Rewards(xp: 450, coins: 225, stars: 3), "the prize and the first win of the day")
        XCTAssertEqual(player.beatenBosses, [boss.id])
        XCTAssertEqual(player.finishBoss(boss, won: true, accuracy: 0.5, hintsUsed: 1, today: 5).rewards, Rewards(xp: 20, coins: 15, stars: 1))
        XCTAssertTrue(player.nodeStars.isEmpty, "the path doesn't move")
    }

    func testBossesHaveLinesPicturesAndGrowingDemands() async {
        XCTAssertEqual(BossRoster.all.map(\.stopsNeeded), BossRoster.all.map(\.stopsNeeded).sorted())
        for boss in BossRoster.all {
            XCTAssertNil(BotRoster.bot(withId: boss.bot.artID), "has a face of its own")
            XCTAssertNil(BotRoster.bot(withId: boss.bot.id), "and never mixes with the path")
            XCTAssertNotNil(boss.bot.line(for: .win))
            if let fen = boss.startFEN { XCTAssertNotNil(Position(fen: fen)) }
        }
    }

    func testEveryRivalAndBossHasAPictureInTheCatalog() {
        let bots = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "KnightPath/Assets.xcassets/Bots")
        for bot in BotRoster.all + BossRoster.all.map(\.bot) {
            let picture = bots.appending(path: "bot-\(bot.artID)-neutral.imageset/bot-\(bot.artID)-neutral.png")
            XCTAssertTrue(FileManager.default.fileExists(atPath: picture.path), bot.id)
        }
    }

    // MARK: Try again

    /// White can take a loose queen, and moved a pawn instead.
    private let missed = MoveReview(ply: 9, notation: "h3", uci: "h2h3", bestNotation: "Rxd5", bestUCI: "d1d5",
                                    fenBefore: "6k1/5ppp/8/3q4/8/8/5PPP/3R2K1 w - - 0 1", chanceBefore: 90, chanceAfter: 10, wasCheckmate: false)

    func testTryAgainWantsTheBetterMove() async throws {
        let retry = RetrySession(review: missed, takeBackDelay: .milliseconds(5))
        retry.game.play(uci: "h2h3")
        try await wait { retry.missCount == 1 && !retry.game.isLocked }
        XCTAssertEqual(retry.game.gameState.history.count, 0, "taken back")
        retry.game.play(uci: "g2g3")
        try await wait { retry.missCount == 2 && !retry.game.isLocked }
        XCTAssertTrue(retry.canHint)
        retry.showHint()
        XCTAssertEqual(retry.hint, BoardHint(uci: "d1d5", showsMove: false))
        retry.showHint()
        XCTAssertEqual(retry.hint?.showsMove, true)
        XCTAssertFalse(retry.canHint)
        retry.game.play(uci: "d1d5")
        try await wait { retry.isDone }
        XCTAssertEqual(retry.status, .right(isBest: true))
        XCTAssertEqual(retry.mark, BoardMark(square: "d5", isRight: true))
    }

    func testTryAgainTakesAMoveThatIsJustAsGood() async throws {
        // Either rook can take the queen.
        let review = MoveReview(ply: 9, notation: "h3", uci: "h2h3", bestNotation: "Rdxd5", bestUCI: "d1d5",
                                fenBefore: "6k1/5ppp/8/R2q4/8/8/5PPP/3R2K1 w - - 0 1", chanceBefore: 97, chanceAfter: 30, wasCheckmate: false)
        let retry = RetrySession(review: review, takeBackDelay: .milliseconds(5))
        retry.game.play(uci: "a5d5")
        try await wait { retry.isDone }
        XCTAssertEqual(retry.status, .right(isBest: false))
    }

    // MARK: King safety

    func testALiftedKingShowsTheSquaresHeCantStepOn() async {
        let game = GameViewModel(fen: "4k3/8/8/8/8/8/r7/4K3 w - - 0 1")
        game.select(.e1)
        XCTAssertEqual(Set(game.unsafeSquares), [.d2, .e2, .f2])
        XCTAssertEqual(Set(game.legalMoves), [.d1, .f1])
        game.deselect()
        XCTAssertTrue(game.unsafeSquares.isEmpty)
        let other = GameViewModel()
        other.select(.e1)
        XCTAssertTrue(other.unsafeSquares.isEmpty, "his own pieces aren't a danger")
        other.select(.g1)
        XCTAssertTrue(other.unsafeSquares.isEmpty)
    }
}
