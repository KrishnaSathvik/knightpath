import ChessKit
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
        XCTAssertGreaterThan(Self.pool.count, 700)
        XCTAssertEqual(Set(Self.pool.map(\.id)).count, Self.pool.count)
        XCTAssertEqual(Set(Self.pool.map(\.fen)).count, Self.pool.count, "no repeats")
        for puzzle in Self.pool {
            var position = try XCTUnwrap(ChessPosition(fen: puzzle.fen), puzzle.id)
            if let before = puzzle.before, let played = puzzle.played {
                let earlier = try XCTUnwrap(ChessPosition(fen: before), puzzle.id)
                XCTAssertEqual(earlier.playing(uci: played)?.fen.split(separator: " ").prefix(3), puzzle.fen.split(separator: " ").prefix(3), puzzle.id)
            }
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
        XCTAssertEqual(session.hint?.from, String(puzzle.solution[0].prefix(2)))
    }

    @MainActor
    func testNoHintWhileTheReplyIsComing() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.solution.count == 3 })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.status, .correct)
        session.showHint()
        XCTAssertNil(session.hint)
        XCTAssertFalse(session.hadMiss)
        try await Task.sleep(for: .milliseconds(80))
        session.showHint()
        XCTAssertEqual(session.hint?.from, String(puzzle.solution[2].prefix(2)), "hints work again on the player's move")
    }

    @MainActor
    func testHintsShowThePieceThenItsMove() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.solution.count == 3 && $0.theme == .fork })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        var misses = 0
        session.onMiss = { misses += 1 }
        XCTAssertTrue(session.canHint)
        session.showHint()
        XCTAssertEqual(session.hint?.showsMove, false)
        XCTAssertEqual(session.game.selectedSquare?.notation, String(puzzle.solution[0].prefix(2)), "lifted, so its moves show")
        XCTAssertTrue(session.canHint, "the second press is still to come")
        session.showHint()
        XCTAssertEqual(session.hint, BoardHint(uci: puzzle.solution[0], showsMove: true))
        XCTAssertFalse(session.canHint)
        XCTAssertEqual(misses, 1, "two presses, one miss")
        session.game.play(uci: puzzle.solution[0])
        XCTAssertNil(session.hint, "gone once the move is played")
    }

    /// Nobody gets stuck: two presses a move always reach the end.
    @MainActor
    func testHintsAloneSolveEveryKindOfPuzzle() async throws {
        for theme in [PuzzleTheme.fork, .pin, .skewer, .mateIn1, .mateIn2, .backRankMate, .discoveredAttack, .endgame] {
            let puzzle = try XCTUnwrap(Self.pool.first { $0.theme == theme })
            let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(2))
            for _ in 0..<8 where !session.isSolved {
                session.showHint()
                session.showHint()
                let hint = try XCTUnwrap(session.hint, puzzle.id)
                let from = try XCTUnwrap(Square.fromUCI(hint.from)), to = try XCTUnwrap(Square.fromUCI(hint.to))
                session.game.tap(to) // The first hint already picked the piece up.
                if session.game.phase.isPromotion { session.game.choosePromotion(.queen) }
                XCTAssertNil(session.game.gameState.piece(at: from), puzzle.id)
                for _ in 0..<100 where session.status == .correct { try await Task.sleep(for: .milliseconds(5)) }
            }
            XCTAssertTrue(session.isSolved, puzzle.id)
        }
    }

    @MainActor
    func testMovesAreMarkedAndHintsOutlastAMiss() async throws {
        let puzzle = try XCTUnwrap(Self.pool.first { $0.solution.count == 3 && $0.theme == .fork })
        let position = try XCTUnwrap(ChessPosition(fen: puzzle.fen))
        let wrong = try XCTUnwrap(position.legalMoves().first {
            $0.uci.prefix(2) != puzzle.solution[0].prefix(2) && !(position.playing($0)?.isCheckmate ?? true)
        })
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(20))
        session.showHint()
        session.game.play(uci: wrong.uci)
        XCTAssertEqual(session.mark, BoardMark(square: String(wrong.uci.dropFirst(2).prefix(2)), isRight: false))
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertNil(session.mark)
        XCTAssertNotNil(session.hint, "still there to help")
        XCTAssertEqual(session.game.selectedSquare?.notation, String(puzzle.solution[0].prefix(2)))
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.mark, BoardMark(square: String(puzzle.solution[0].dropFirst(2).prefix(2)), isRight: true))
        try await Task.sleep(for: .milliseconds(120))
        XCTAssertNil(session.mark, "cleared for the reply")
        session.game.play(uci: puzzle.solution[2])
        XCTAssertEqual(session.mark?.isRight, true)
        XCTAssertFalse(session.canHint)
    }
}
