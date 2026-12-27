import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

final class BotTests: XCTestCase {
    private let shelf = GameShelf.forTest()
    func testOpeningBookIsLegal() throws {
        for line in OpeningBook.allLines {
            var position = ChessPosition()
            for move in line.split(separator: " ") { position = try XCTUnwrap(position.playing(uci: String(move)), "\(line): \(move)") }
        }
    }

    func testEveryBotAlwaysHasALegalMove() async throws {
        let engine = MoveEngine()
        let fens = [
            ChessPosition.startFEN,
            "r1bqk2r/ppp2ppp/2n2n2/2bpp3/2B1P3/2PP1N2/PP3PPP/RNBQ1RK1 b kq - 0 6",
            "8/5pk1/6p1/8/3R4/6PK/5r2/8 w - - 0 1",
            "7k/P7/8/8/8/8/8/K7 w - - 0 1"
        ]
        for bot in BotRoster.all {
            for fen in fens {
                let choice = await BotBrain(bot: bot).chooseMove(fen: fen, moves: nil, earlier: [], engine: engine)
                XCTAssertNotNil(ChessPosition(fen: fen)?.legalMove(uci: try XCTUnwrap(choice)), "\(bot.name) \(fen)")
            }
        }
    }

    func testEveryBotFinishesAMateInOne() async {
        let engine = MoveEngine()
        for bot in BotRoster.all {
            let choice = await BotBrain(bot: bot).chooseMove(fen: "6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1", moves: nil,
                                                             earlier: [], engine: engine)
            XCTAssertEqual(choice, "e1e8", bot.name)
        }
    }

    /// Measured with full games: see docs/reference/gameplay-audit.md. Each rival slips no more often, and no worse, than the one before.
    func testRivalsGetHarderAlongThePath() {
        for (easier, harder) in zip(BotRoster.all, BotRoster.all.dropFirst()) {
            XCTAssertGreaterThanOrEqual(easier.style.slipRate, harder.style.slipRate, harder.name)
            XCTAssertGreaterThanOrEqual(easier.style.slipLimit, harder.style.slipLimit - 10, harder.name)
            XCTAssertLessThanOrEqual(easier.style.depth, harder.style.depth, harder.name)
        }
        XCTAssertTrue(BotRoster.all.allSatisfy { $0.style.slipRate > 0 }, "everyone can be beaten")
    }

    /// Greg should grab the loose pawn far more often than a neutral player at the same depth.
    func testGregIsGreedy() async throws {
        let fen = "r1bqkbnr/ppp2ppp/2n5/3pp3/4P3/3P1N2/PPP2PPP/RNBQKB1R w KQkq - 0 4"
        let position = try XCTUnwrap(ChessPosition(fen: fen))
        let engine = MoveEngine()
        let style = BotRoster.greedyGreg.style
        let lines = await engine.analyze(fen: fen, count: 250, limits: SearchLimits(depth: style.depth))
        var plain = style
        plain.taste = { _ in 0 }
        func grabs(_ style: BotStyle) -> Int {
            var random = SplitMix64(seed: 11)
            return (0..<300).filter { _ in style.choose(from: lines, in: position, using: &random)?.isCapture ?? false }.count
        }
        XCTAssertGreaterThan(grabs(style), grabs(plain) + 40)
    }

    @MainActor
    func testAFullTurnAgainstABot() async throws {
        let model = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: shelf)
        model.start()
        try await Task.sleep(for: .milliseconds(100))
        model.game.play(uci: "e2e4")
        for _ in 0..<60 where !model.isPlayersTurn { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertEqual(model.game.gameState.history.count, 2, "the bot answered")
        XCTAssertEqual(model.reviews.count, 1, "the player's move was judged")
        XCTAssertGreaterThan(model.accuracy, 0.8)
        await model.hint()
        XCTAssertNotNil(model.hints.current)
        XCTAssertEqual(model.hints.left, 2)
        model.leave()
        let saved = try XCTUnwrap(shelf.load(.path))
        let resumed = BotGameViewModel(bot: BotRoster.rookieRyan, resuming: saved, shelf: shelf)
        XCTAssertEqual(resumed.game.gameState.fen, model.game.gameState.fen)
        XCTAssertEqual(resumed.hints.left, 2)
    }

    @MainActor
    func testTheBotSulksWhenItLosesAndGloatsWhenItWins() async {
        let scholarsMate = ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7"]
        for (color, face) in [(PieceColor.white, BotMood.defeated), (.black, .taunt)] {
            let saved = SavedGame(botID: "greg", playerColor: color, moves: scholarsMate, hintsUsed: 0, reviews: [], secondsUsed: [])
            let model = BotGameViewModel(bot: BotRoster.greedyGreg, resuming: saved, shelf: shelf)
            XCTAssertEqual(model.mood, .neutral)
            model.speechEnabled = false
            model.start()
            XCTAssertEqual(model.mood, face, "even with taunts off")
        }
    }

    @MainActor
    func testDrillsCanBeWon() async throws {
        let session = DrillSession(drill: try XCTUnwrap(DrillCatalog.drill(id: "endgame-pawns")))
        let helper = MoveEngine()
        for _ in 0..<14 where session.outcome == nil {
            let fen = session.game.gameState.fen
            let line = await helper.analyze(fen: fen, limits: SearchLimits(depth: 20, milliseconds: 300)).first
            session.game.play(uci: try XCTUnwrap(line).move.uci)
            for _ in 0..<40 where session.outcome == nil && session.game.currentPlayer == .black {
                try await Task.sleep(for: .milliseconds(25))
            }
        }
        guard case .passed = session.outcome else { return XCTFail("\(String(describing: session.outcome))") }
    }
}
