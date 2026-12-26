import ChessKit
import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Hints in matches, practice and drills, and the saved game they must not disturb.
@MainActor
final class HintTests: XCTestCase {
    private let shelf = GameShelf.forTest()
    private let ryansGame = SavedGame(botID: "ryan", playerColor: .white, moves: ["e2e4", "e7e5", "g1f3"], hintsUsed: 1, reviews: [], secondsUsed: [9, 4])

    private func wait(_ tries: Int = 80, until isTrue: () -> Bool) async throws {
        for _ in 0..<tries where !isTrue() { try await Task.sleep(for: .milliseconds(50)) }
    }

    // MARK: - Matches

    func testAHintIsOnlyOfferedWhenItCanShow() async throws {
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: shelf)
        model.start()
        XCTAssertTrue(model.canAskForHint)
        await model.hint()
        XCTAssertEqual(model.hints.current?.showsMove, true)
        XCTAssertFalse(model.canAskForHint, "one is showing, so none can be asked for or sold")
        await model.hint()
        XCTAssertEqual(model.hints.left, 2, "a second press costs nothing")
        model.game.play(uci: "e2e4")
        XCTAssertNil(model.hints.current)
        XCTAssertFalse(model.canAskForHint, "the bot's turn")
        await model.hint()
        XCTAssertEqual(model.hints.left, 2)
        try await wait { model.isPlayersTurn && !model.isThinking }
        XCTAssertTrue(model.canAskForHint)
        model.resign()
        XCTAssertFalse(model.canAskForHint, "the game is over")
        model.leave()
    }

    func testAHintAfterComingBackAndAfterRunningOut() async throws {
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: SavedGame(
            botID: "ryan", playerColor: .white, moves: ["e2e4", "e7e5"], hintsUsed: 3, reviews: [], secondsUsed: []), shelf: shelf)
        model.start()
        model.leave()
        model.start()
        XCTAssertFalse(model.hints.canUse)
        await model.hint()
        XCTAssertNil(model.hints.current)
        model.hints.addOne()
        await model.hint()
        XCTAssertNotNil(model.hints.current, "a bought hint shows at once")
        model.leave()
    }

    func testAHintStillComesWhenTheStudyNeverRan() async {
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: shelf)
        await model.hint()
        XCTAssertNotNil(model.hints.current)
    }

    // MARK: - Practice

    func testShowMeTakesTheMoveBackAndDrawsTheBetterOne() async throws {
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, mode: .practice, resuming: SavedGame(
            botID: "ryan", playerColor: .white, moves: ["e2e4", "e7e5", "d1h5", "b8c6"], hintsUsed: 0, reviews: [], secondsUsed: []), shelf: shelf)
        model.start()
        let before = model.game.gameState.fen
        model.game.play(uci: "h5f7") // Loses the queen for a pawn.
        try await wait { model.coach != nil }
        XCTAssertEqual(model.coach?.verdict, .blunder)
        let better = try XCTUnwrap(model.coach?.betterMove)
        try await wait { model.isPlayersTurn && !model.isThinking }
        model.showBetterMove()
        XCTAssertEqual(model.game.gameState.fen, before)
        XCTAssertEqual(model.hints.current, BoardHint(uci: better, showsMove: true))
        XCTAssertNil(model.coach)
        XCTAssertTrue(model.reviews.isEmpty)
        XCTAssertTrue(model.game.play(uci: better), "and it can be played")
        model.leave()
    }

    func testOnlyABetterMoveGetsAShowMe() async {
        func note(_ played: String, after: Double) -> CoachNote? {
            BotGameViewModel.note(for: MoveReview(ply: 1, notation: "", uci: played, bestNotation: "Nf3", bestUCI: "g1f3", fenBefore: "",
                                                  chanceBefore: 60, chanceAfter: after, wasCheckmate: false))
        }
        XCTAssertNil(note("g1f3", after: 60)?.betterMove)
        for after in [52.0, 45, 20] { XCTAssertEqual(note("a2a3", after: after)?.betterMove, "g1f3") }
    }

    // MARK: - Drills

    func testDrillHintsShowThePieceThenItsMove() async throws {
        let session = DrillSession(drill: try XCTUnwrap(DrillCatalog.drill(id: "checkmate-basic")))
        await session.showHint()
        let first = try XCTUnwrap(session.hint)
        XCTAssertFalse(first.showsMove)
        XCTAssertEqual(session.game.selectedSquare?.notation, first.from)
        await session.showHint()
        XCTAssertEqual(session.hint?.showsMove, true)
        XCTAssertEqual(session.hint?.to, first.to)
        XCTAssertFalse(session.canHint)
        session.game.play(uci: first.from + first.to)
        XCTAssertNil(session.hint)
        XCTAssertFalse(session.canHint, "the defender's turn")
        session.retry()
        XCTAssertFalse(session.hasUsedHint)
        session.stop()
    }

    private func followHints(in id: String) async throws -> DrillSession.Outcome? {
        let session = DrillSession(drill: try XCTUnwrap(DrillCatalog.drill(id: id)))
        for _ in 0..<40 where session.outcome == nil {
            await session.showHint()
            await session.showHint()
            let hint = try XCTUnwrap(session.hint)
            if let to = Square.fromUCI(hint.to) { session.game.tap(to) }
            if session.game.phase.isPromotion { session.game.choosePromotion(.queen) }
            try await wait { session.outcome != nil || session.game.currentPlayer == .white }
        }
        return session.outcome
    }

    func testHintsAloneMateWithTheQueen() async throws {
        let outcome = try await followHints(in: "checkmate-basic")
        XCTAssertEqual(outcome, .passed(stars: 2), "help keeps the third star back")
    }

    func testHintsAloneCrownThePawn() async throws {
        guard case .passed(let stars) = try await followHints(in: "endgame-pawns") else { return XCTFail("not passed") }
        XCTAssertLessThanOrEqual(stars, 2)
    }

    func testHintsAloneMateWithTheRook() async throws {
        guard case .passed(let stars) = try await followHints(in: "tactical-sequence") else { return XCTFail("not passed") }
        XCTAssertLessThanOrEqual(stars, 2)
    }

    // MARK: - The saved game

    func testPracticeLeavesTheSavedGameAlone() async {
        shelf.save(ryansGame)
        let stored = shelf.load(.path)
        let resigned = BotGameViewModel(bot: BotRoster.fastFiona, mode: .practice, shelf: shelf)
        resigned.start()
        resigned.resign()
        resigned.leave()
        XCTAssertEqual(shelf.load(.path), stored)
        let left = BotGameViewModel(bot: BotRoster.fastFiona, mode: .practice, shelf: shelf)
        left.start()
        left.game.play(uci: "e2e4")
        left.leave()
        XCTAssertEqual(shelf.load(.path), stored)
    }

    func testAPathGameThatNeverStartedLeavesTheSavedGameAlone() async {
        shelf.save(ryansGame)
        let stored = shelf.load(.path)
        let peek = BotGameViewModel(bot: BotRoster.fastFiona, shelf: shelf)
        peek.start()
        peek.leave()
        XCTAssertEqual(shelf.load(.path), stored)
    }

    func testAFinishedPathGameIsNoLongerSaved() async throws {
        shelf.save(ryansGame)
        let resumed = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: ryansGame, shelf: shelf)
        resumed.start()
        resumed.leave()
        XCTAssertEqual(shelf.load(.path)?.moves, ryansGame.moves, "kept while it's still on")
        resumed.start()
        resumed.resign()
        resumed.leave()
        XCTAssertNil(shelf.load(.path))
    }
}
