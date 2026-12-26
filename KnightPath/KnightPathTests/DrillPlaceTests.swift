import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Leaving a drill and coming back to it.
@MainActor
final class DrillPlaceTests: XCTestCase {
    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<800 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(done())
    }

    /// The place after going through a save file.
    private func stored(_ place: DrillPlace) throws -> DrillPlace {
        var player = PlayerProgress()
        player.drillPlaces["c3-drill1"] = place
        let data = try JSONEncoder().encode(player)
        return try XCTUnwrap(JSONDecoder().decode(PlayerProgress.self, from: data).drillPlaces["c3-drill1"])
    }

    func testADrillKeepsItsBoardMovesAndHint() async throws {
        let drill = try XCTUnwrap(DrillCatalog.drill(id: "tactical-sequence"))
        let session = DrillSession(drill: drill)
        var saved = DrillPlace()
        session.onPlace = { saved = $0 }
        session.start()
        await session.showHint()
        XCTAssertTrue(saved.hasUsedHint, "a hint is remembered before any move")
        for expected in [2, 4] {
            session.game.play(uci: expected == 2 ? "a1a5" : "e1e2")
            try await wait { session.game.gameState.history.count == expected }
        }
        let back = DrillSession(drill: drill, resuming: try stored(saved))
        XCTAssertEqual(back.game.gameState.fen, session.game.gameState.fen)
        XCTAssertEqual(back.movesUsed, 2)
        XCTAssertEqual(back.movesLeft, 23)
        XCTAssertTrue(back.hasUsedHint, "leaving doesn't wash a hint away")
        XCTAssertNil(back.outcome)
    }

    func testTheClockPicksUpWhereItStopped() async throws {
        let drill = try XCTUnwrap(DrillCatalog.drill(id: "checkmate-basic"))
        let session = DrillSession(drill: drill, resuming: DrillPlace(moves: ["d1d3", "e5f4"], secondsLeft: 41))
        XCTAssertEqual(session.secondsLeft, 41)
        try await Task.sleep(for: .milliseconds(1200))
        XCTAssertEqual(session.secondsLeft, 41, "it waits for the player")
        session.start()
        try await wait { session.secondsLeft < 41 }
        session.leave()
        let left = session.secondsLeft
        try await Task.sleep(for: .milliseconds(1200))
        XCTAssertEqual(session.secondsLeft, left)
        XCTAssertEqual(session.place.secondsLeft, left)
    }

    func testTheReplyStillComesAfterLeavingOnTheirTurn() async throws {
        let drill = try XCTUnwrap(DrillCatalog.drill(id: "tactical-sequence"))
        let session = DrillSession(drill: drill, resuming: DrillPlace(moves: ["a1a5"]))
        XCTAssertEqual(session.game.currentPlayer, .black)
        session.start()
        try await wait { session.game.currentPlayer == .white }
        XCTAssertEqual(session.movesUsed, 1)
    }

    func testAGuidedRunComesBackGuided() throws {
        let drill = try XCTUnwrap(DrillCatalog.drill(id: "checkmate-basic"))
        XCTAssertTrue(DrillSession(drill: drill, resuming: DrillPlace(moves: ["d1d3", "e5f4"], isGuided: true)).isGuided)
        XCTAssertFalse(DrillSession(drill: drill, resuming: DrillPlace(isGuided: true)).isGuided, "nothing to pick up")
    }

    func testFailedTriesAreKeptAndPassingClearsThePlace() throws {
        let drill = DrillDefinition(id: "short", title: "", objective: "", tip: "", fen: "8/8/3k4/8/8/8/8/R3K3 w - - 0 1",
                                    goal: .checkmate, moveLimit: 1, timeLimitSeconds: nil)
        let session = DrillSession(drill: drill)
        var saved = DrillPlace()
        session.onPlace = { saved = $0 }
        for count in 1...2 {
            session.game.play(uci: "a1a5")
            XCTAssertEqual(saved.failedTries, count)
            XCTAssertFalse(saved.isUnderway, "a lost try has nothing to go back to")
            session.retry()
        }
        XCTAssertEqual(try stored(saved).failedTries, 2)

        let node = try XCTUnwrap(PathData.node(withId: "c1-drill1"))
        var player = PlayerProgress()
        player.nodeStars = ["c1-ryan": 3, "c1-puzzle1": 3, "c1-fiona": 3]
        XCTAssertEqual(HomeStep.next(for: player, saved: []).action, "Start Practice")
        player.drillPlaces[node.id] = DrillPlace(moves: ["d1d3", "e5f4"], secondsLeft: 30)
        XCTAssertEqual(HomeStep.next(for: player, saved: []).action, "Continue Practice")
        _ = player.finishNode(node, stars: 2)
        XCTAssertNil(player.drillPlaces[node.id])
    }
}
