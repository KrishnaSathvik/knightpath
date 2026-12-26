import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

final class PuzzleTests: XCTestCase {
    /// Read straight from the app's resources folder, so tests check the file that ships.
    static let pool: [PuzzleDefinition] = {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("KnightPath/Resources/puzzles.json")
        guard let data = try? Data(contentsOf: file),
              let catalog = try? JSONDecoder().decode(PuzzleCatalogFile.self, from: data) else { return [] }
        return catalog.puzzles
    }()

    func testEveryPuzzleIsLegalAndEndsOnThePlayersMove() throws {
        XCTAssertGreaterThan(Self.pool.count, 200)
        XCTAssertEqual(Set(Self.pool.map(\.id)).count, Self.pool.count)
        XCTAssertEqual(Set(Self.pool.map(\.fen)).count, Self.pool.count, "no repeats")
        for puzzle in Self.pool {
            var position = try XCTUnwrap(ChessPosition(fen: puzzle.fen), puzzle.id)
            XCTAssertEqual(puzzle.solution.count % 2, 1, puzzle.id)
            for move in puzzle.solution { position = try XCTUnwrap(position.playing(uci: move), "\(puzzle.id) \(move)") }
            if [.mateIn1, .mateIn2, .backRankMate].contains(puzzle.theme) { XCTAssertTrue(position.isCheckmate, puzzle.id) }
            if puzzle.theme == .mateIn1 { XCTAssertEqual(puzzle.solution.count, 1) }
            if puzzle.theme == .mateIn2 { XCTAssertEqual(puzzle.solution.count, 3) }
        }
    }

    func testThemesOnThePathHaveEnoughPuzzles() {
        for theme in [PuzzleTheme.fork, .pin, .skewer, .mateIn1, .mateIn2, .discoveredAttack] {
            XCTAssertGreaterThanOrEqual(Self.pool.filter { $0.theme == theme }.count, 7, theme.rawValue)
        }
    }

    func testDailyPicksAreStableAndDifferent() {
        let today = PuzzleCatalog.daily(day: 20_812, rating: 900, from: Self.pool)
        XCTAssertEqual(today.count, 5)
        XCTAssertEqual(today, PuzzleCatalog.daily(day: 20_812, rating: 900, from: Self.pool))
        XCTAssertNotEqual(today, PuzzleCatalog.daily(day: 20_813, rating: 900, from: Self.pool))
        XCTAssertEqual(Set(today.map(\.theme)).count, 5, "five different kinds of task")
    }

    @MainActor
    func testSolvingAPuzzle() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.solution.count == 3 })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.status, .correct)
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(session.status, .yourMove)
        session.game.play(uci: puzzle.solution[2])
        XCTAssertTrue(session.isSolved)
        XCTAssertFalse(session.hadMiss)
    }

    @MainActor
    func testAWrongMoveIsTakenBack() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.theme == .fork })
        let position = try XCTUnwrap(ChessPosition(fen: puzzle.fen))
        let wrong = try XCTUnwrap(position.legalMoves().first {
            $0.uci != puzzle.solution[0] && !(position.playing($0)?.isCheckmate ?? true)
        })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        var misses = 0
        session.onMiss = { misses += 1 }
        session.game.play(uci: wrong.uci)
        XCTAssertEqual(session.status, .wrong)
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(session.game.gameState.history.count, 0)
        session.game.play(uci: wrong.uci)
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(misses, 1, "one puzzle counts as one miss")
        XCTAssertEqual(session.missCount, 2)
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.status, puzzle.solution.count == 1 ? .solved : .correct)
    }

    @MainActor
    func testAHintAfterAWrongMoveClearsTheWrongMessage() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.theme == .fork })
        let position = try XCTUnwrap(ChessPosition(fen: puzzle.fen))
        let wrong = try XCTUnwrap(position.legalMoves().first {
            $0.uci != puzzle.solution[0] && !(position.playing($0)?.isCheckmate ?? true)
        })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        session.game.play(uci: wrong.uci)
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(session.status, .wrong)
        session.showHint()
        XCTAssertEqual(session.status, .yourMove)
        XCTAssertEqual(session.hintSquare, String(puzzle.solution[0].prefix(2)))
    }

    @MainActor
    func testNoHintWhileTheReplyIsComing() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.solution.count == 3 })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.status, .correct)
        session.showHint()
        XCTAssertNil(session.hintSquare)
        XCTAssertFalse(session.hadMiss)
        try await Task.sleep(for: .milliseconds(80))
        session.showHint()
        XCTAssertEqual(session.hintSquare, String(puzzle.solution[2].prefix(2)), "hints work again on the player's move")
    }
}
