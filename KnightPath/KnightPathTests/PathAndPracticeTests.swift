import ChessKit
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Puzzle stops, the guided puzzles and drills, starting further along, and practice by idea.
final class PathAndPracticeTests: XCTestCase {
    private let pool = PuzzleTests.pool

    private func node(_ id: String) throws -> PathNode { try XCTUnwrap(PathData.allNodes.first { $0.id == id }) }

    // MARK: Difficulty

    func testPuzzlesGetHarderByChapter() throws {
        for id in ["c1-puzzle1", "c1-puzzle2", "c2-puzzle1", "c2-puzzle2", "c3-puzzle1", "c1-trophy", "c2-trophy", "c3-trophy"] {
            let chapter = try XCTUnwrap(PathData.chapter(ofNode: id)?.id), range = PuzzleCatalog.ratings(chapter: chapter)
            for seed in 0..<40 {
                var player = PlayerProgress(), random = SeededGenerator(seed: UInt64(seed))
                let stop = player.openStop(try node(id), pool: pool, using: &random)
                let ratings = stop.ids.compactMap { id in pool.first { $0.id == id }?.rating }
                XCTAssertTrue(ratings.allSatisfy(range.contains), "\(id): \(ratings)")
                XCTAssertEqual(ratings, ratings.sorted())
            }
        }
    }

    func testPicksReachForTheNearestWhenTheChapterRunsDry() {
        var random = SeededGenerator(seed: 3)
        let easy = Set(pool.filter { $0.theme == .fork && $0.rating <= 950 }.map(\.id))
        let picks = PuzzleCatalog.pick(3, themes: [.fork], ratings: 400...950, skipping: easy, from: pool, using: &random)
        XCTAssertEqual(picks.count, 3)
        XCTAssertTrue(picks.allSatisfy { !easy.contains($0.id) && $0.rating < 1050 }, "\(picks.map(\.rating))")
    }

    // MARK: Stops

    func testAStopKeepsItsPlaceAndNeverRepeats() throws {
        var player = PlayerProgress(), random = SeededGenerator(seed: 1)
        let forks = try node("c1-puzzle1")
        let first = player.openStop(forks, pool: pool, using: &random)
        XCTAssertEqual(first.lessons, [.fork], "a new idea starts with a guided puzzle")
        XCTAssertNil(first.currentID)
        player.solveInStop(forks.id)
        player.solveInStop(forks.id)
        player.missInStop(forks.id)
        let back = player.openStop(forks, pool: pool, using: &random)
        XCTAssertEqual(back.ids, first.ids)
        XCTAssertEqual(back.index, 1)
        XCTAssertTrue(back.hasMissed, "leaving doesn't wipe a miss")
        player.solveInStop(forks.id)
        player.solveInStop(forks.id)
        XCTAssertEqual(player.puzzleStops[forks.id]?.isFinished, true)
        XCTAssertEqual(player.puzzleStops[forks.id]?.firstTries, 2)
        _ = player.finishNode(forks, stars: 2)
        XCTAssertNil(player.puzzleStops[forks.id])
        XCTAssertEqual(player.missedPuzzles, [first.ids[1]])

        let again = player.openStop(forks, pool: pool, using: &random)
        XCTAssertEqual(again.lessons, [.fork], "playing it again starts with the idea again")
        let coins = player.coins
        player.skipLesson(in: forks.id)
        XCTAssertEqual(player.puzzleStops[forks.id]?.lessons, [], "but it can be skipped")
        XCTAssertEqual(player.puzzleStops[forks.id]?.index, 0)
        XCTAssertEqual(player.coins, coins)
        XCTAssertTrue(Set(again.ids).isDisjoint(with: first.ids), "solved ones don't come back")
        XCTAssertFalse(again.ids.contains("52KJA"), "nor does the guided one")
    }

    func testAStopWithPuzzlesThatLeftTheAppStartsFresh() throws {
        var player = PlayerProgress(), random = SeededGenerator(seed: 1)
        player.puzzleStops["c1-puzzle1"] = PuzzleStop(ids: ["gone1", "gone2"], index: 1)
        let stop = player.openStop(try node("c1-puzzle1"), pool: pool, using: &random)
        XCTAssertEqual(stop.index, 0)
        XCTAssertEqual(stop.ids.count, 3)
    }

    func testEveryIdeaOnThePathHasAGuidedPuzzle() throws {
        for node in PathData.allNodes {
            guard case .puzzles(_, let themes, _) = node.type else { continue }
            for theme in themes {
                let lesson = try XCTUnwrap(PuzzleLesson.lesson(for: theme, pool: pool), theme.rawValue)
                let puzzle = try XCTUnwrap(PuzzleCatalog.puzzle(id: lesson.puzzleID, from: pool))
                XCTAssertEqual(puzzle.theme, theme)
                XCTAssertNotNil(puzzle.before)
                XCTAssertLessThanOrEqual(try XCTUnwrap(Position(fen: puzzle.fen)).pieces.count, 16, "few pieces")
            }
        }
    }

    @MainActor
    func testTheGuidedPuzzleDrawsEveryMoveAndNeverCountsAsAMiss() async throws {
        for lesson in PuzzleLesson.all {
            let puzzle = try XCTUnwrap(PuzzleCatalog.puzzle(id: lesson.puzzleID, from: pool))
            let session = PuzzleSession(puzzle: puzzle, showsLastMove: true, isGuided: true, replyDelay: .milliseconds(2))
            session.onMiss = { XCTFail("guided puzzles don't count") }
            await session.begin()
            while !session.isSolved {
                XCTAssertEqual(session.hint?.showsMove, true, lesson.puzzleID)
                XCTAssertFalse(session.canHint)
                let to = try XCTUnwrap(session.hint.flatMap { Square.fromUCI($0.to) })
                session.game.tap(to)
                for _ in 0..<100 where session.status == .correct { try await Task.sleep(for: .milliseconds(5)) }
            }
            XCTAssertFalse(session.hadMiss)
        }
    }

    @MainActor
    func testAPuzzleOpensWithTheOpponentsLastMove() async throws {
        let puzzle = try XCTUnwrap(pool.first { $0.before != nil && $0.solution.count == 3 && $0.theme == .fork })
        let session = PuzzleSession(puzzle: puzzle, showsLastMove: true, replyDelay: .milliseconds(5))
        XCTAssertEqual(session.status, .opening)
        XCTAssertFalse(session.canHint)
        XCTAssertFalse(session.game.canTouch)
        await session.begin()
        XCTAssertEqual(session.status, .yourMove)
        XCTAssertEqual(session.game.lastMove?.to.notation, puzzle.played.map { String($0.dropFirst(2).prefix(2)) })
        XCTAssertEqual(session.game.currentPlayer, puzzle.playerIsWhite ? .white : .black)
        let wrong = try XCTUnwrap(ChessKit.Square.allCases.lazy.compactMap { from -> (Square, Square)? in
            guard session.game.gameState.piece(at: from)?.side == session.game.currentPlayer else { return nil }
            return session.game.gameState.legalMoves(from: from).first { from.notation + $0.notation != puzzle.solution[0] }.map { (from, $0) }
        }.first)
        session.game.apply(.play(from: wrong.0, to: wrong.1, promotion: .queen))
        XCTAssertEqual(session.status, .wrong)
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(session.game.gameState.history.count, 1, "only the wrong move goes, not theirs")
        session.game.play(uci: puzzle.solution[0])
        XCTAssertEqual(session.status, .correct)
    }

    // MARK: Guided drills

    @MainActor
    private func followArrows(_ id: String) async throws {
        let drill = try XCTUnwrap(DrillCatalog.drill(id: id))
        let session = DrillSession(drill: drill, isGuided: true)
        session.start()
        XCTAssertFalse(session.canHint)
        XCTAssertNil(session.movesLeft)
        for _ in 0..<6000 where session.outcome == nil {
            if let hint = session.hint, session.game.currentPlayer == .white, let to = Square.fromUCI(hint.to), session.game.selectedSquare != nil {
                XCTAssertTrue(hint.showsMove)
                session.game.tap(to)
                if session.game.phase.isPromotion { session.game.choosePromotion(.queen) }
            }
            try await Task.sleep(for: .milliseconds(5))
        }
        XCTAssertEqual(session.outcome, .passed(stars: 1), id)
        XCTAssertEqual(session.secondsLeft, drill.timeLimitSeconds ?? 0, "the clock never ran")
        session.startForStars()
        XCTAssertFalse(session.isGuided)
        XCTAssertNil(session.outcome)
        XCTAssertEqual(session.movesLeft, drill.moveLimit)
        XCTAssertTrue(session.canHint)
        session.stop()
    }

    @MainActor func testArrowsMateWithTheQueen() async throws { try await followArrows("checkmate-basic") }
    @MainActor func testArrowsCrownThePawn() async throws { try await followArrows("endgame-pawns") }
    @MainActor func testArrowsMateWithTheRook() async throws { try await followArrows("tactical-sequence") }

    // MARK: Starting further along

    func testStrongerPlayersStartFurtherAlong() {
        XCTAssertEqual(PathRules.currentNode(stars: [:])?.id, "c1-ryan")
        XCTAssertEqual(PathRules.currentNode(stars: [:], start: "c2-castle")?.id, "c2-castle")
        let states = PathRules.states(stars: [:], start: "c2-castle")
        XCTAssertEqual(states["c1-ryan"], .done(stars: 0), "open to go back to, with no stars yet")
        XCTAssertEqual(states["c2-puzzle1"], .locked)
        XCTAssertEqual(PathRules.practiceBots(stars: [:], start: "c2-castle").count, 4)
        XCTAssertEqual(PathRules.stopsPassed(stars: [:], start: "c2-castle"), 7)
        for level in ChessLevel.allCases {
            var player = PlayerProgress()
            player.daily.refresh(today: 20_000, pool: pool)
            player.begin(as: level, pool: pool)
            XCTAssertTrue(player.badges.isEmpty)
            if let start = level.startNode { XCTAssertTrue(PathData.allNodes.contains { $0.id == start }) }
            let ratings = player.daily.puzzleIDs.compactMap { id in pool.first { $0.id == id }?.rating }
            XCTAssertEqual(ratings.count, 5)
            XCTAssertTrue(ratings.allSatisfy { abs($0 - level.puzzleRating) <= 250 }, "\(level): \(ratings)")
        }
    }

    func testThePlayerGetsBlackFromChapterTwo() {
        for bot in PathData.chapters[0].nodes.compactMap(\.botID) { XCTAssertEqual(PathData.playerColor(against: bot), .white) }
        let later = PathData.chapters.dropFirst().flatMap(\.nodes).compactMap(\.botID).map(PathData.playerColor(against:))
        XCTAssertTrue(later.contains(.black) && later.contains(.white))
    }

    // MARK: Practice by idea

    func testARunStaysOnItsIdeaAndNearTheLevel() throws {
        for theme in PuzzleTheme.ideas {
            var random = SeededGenerator(seed: 5), seen: Set<String> = []
            for _ in 0..<12 {
                let next = try XCTUnwrap(PuzzleCatalog.next(in: .idea(theme), rating: 800, seen: seen, solved: [], missed: [], from: pool, using: &random))
                XCTAssertEqual(next.theme, theme)
                XCTAssertTrue(seen.insert(next.id).inserted, "no repeats")
            }
        }
        var random = SeededGenerator(seed: 5)
        let next = try XCTUnwrap(PuzzleCatalog.next(in: .endless, rating: 900, seen: [], solved: [], missed: [], from: pool, using: &random))
        XCTAssertLessThan(abs(next.rating - 900), 60)
    }

    func testSolvedPuzzlesComeBackOnlyWhenNothingNewIsLeft() throws {
        let pins = pool.filter { $0.theme == .pin }.map(\.id)
        var random = SeededGenerator(seed: 5)
        let last = try XCTUnwrap(PuzzleCatalog.next(in: .idea(.pin), rating: 800, seen: [], solved: Set(pins.dropLast()), missed: [], from: pool, using: &random))
        XCTAssertEqual(last.id, pins.last)
        XCTAssertNotNil(PuzzleCatalog.next(in: .idea(.pin), rating: 800, seen: [], solved: Set(pins), missed: [], from: pool, using: &random))
    }

    func testMissedPuzzlesWaitUntilSolvedCleanly() throws {
        var player = PlayerProgress()
        let ids = pool.prefix(3).map(\.id)
        ids.forEach { player.remember(missed: $0) }
        player.remember(missed: ids[0])
        XCTAssertEqual(player.missedPuzzles, ids)
        var random = SeededGenerator(seed: 5)
        XCTAssertEqual(PuzzleCatalog.next(in: .missed, rating: 0, seen: [], solved: Set(ids), missed: ids, from: pool, using: &random)?.id, ids[0])
        XCTAssertNil(PuzzleCatalog.next(in: .missed, rating: 0, seen: Set(ids), solved: [], missed: ids, from: pool, using: &random))
        let coins = player.coins
        XCTAssertEqual(player.solveExtra(ids[0], firstTry: false).rewards, RewardCalculator.puzzle)
        XCTAssertEqual(player.missedPuzzles, ids, "still a miss")
        XCTAssertEqual(player.solveExtra(ids[0], firstTry: true).rewards, Rewards(), "pays once")
        XCTAssertEqual(player.coins, coins + RewardCalculator.puzzle.coins)
        XCTAssertEqual(player.missedPuzzles, Array(ids.dropFirst()))
    }

    /// A save from the version before all this still loads, with its place on the path.
    func testAnOlderSaveKeepsEverything() throws {
        let old = """
        {"xp":120,"level":4,"coins":333,"gamesPlayed":9,"wins":5,"puzzlesSolved":21,"recentAccuracy":[0.5,0.7],
         "nodeStars":{"c1-ryan":3,"c1-puzzle1":2},"beatenBots":["ryan"],"badges":["first-victory"],"lastWinDay":20447,
         "daily":{"day":20447,"puzzleIDs":["1ym60","7SUkZ"],"solved":["1ym60"],"missed":[],"perfectDayClaimed":false,"streak":3,
                  "longestStreak":4,"freezes":1,"finishedDays":[20446],"rating":860},
         "hasOnboarded":true,"soundOn":false,"hapticsOn":true,"tauntsOn":true,"evalBarOn":true,"boardTheme":"meadow"}
        """
        let player = try JSONDecoder().decode(PlayerProgress.self, from: Data(old.utf8))
        XCTAssertEqual([player.xp, player.level, player.coins, player.wins, player.daily.streak, player.daily.freezes], [120, 4, 333, 5, 3, 1])
        XCTAssertEqual(player.daily.solved, ["1ym60"], "today's puzzles are kept")
        XCTAssertTrue(pool.contains { $0.id == "1ym60" })
        XCTAssertEqual(PathRules.currentNode(stars: player.nodeStars, start: player.startNode)?.id, "c1-fiona")
        XCTAssertFalse(player.soundOn)
        XCTAssertTrue(player.missedPuzzles.isEmpty)
        let again = try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(player))
        XCTAssertEqual(again, player)
    }
}
