import ChessKit
import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Which sound each event gets. Nothing here listens to audio.
@MainActor
final class SoundTests: XCTestCase {
    private let shelf = GameShelf.forTest()
    private final class Ear {
        var cues: [SoundCue] = []
        var files: [String] = []
    }

    /// Collects every sound the app starts during a test.
    private func listen() -> Ear {
        let ear = Ear()
        SoundService.shared.isEnabled = false // Drops an ending still waiting from an earlier test.
        SoundService.shared.isEnabled = true
        SoundService.shared.onPlay = { cue, file in
            ear.cues.append(cue)
            ear.files.append(file)
        }
        addTeardownBlock { @MainActor in SoundService.shared.onPlay = nil }
        return ear
    }

    private func sounds(of moves: String, from fen: String? = nil) -> [SoundCue] {
        let ear = listen()
        let game = GameViewModel(fen: fen)
        for move in moves.split(separator: " ") { XCTAssertTrue(game.play(uci: String(move)), "\(move)") }
        return ear.cues
    }

    private func afterEnding() async throws { try await Task.sleep(for: SoundService.endingDelay + .milliseconds(150)) }

    func testEveryMoveGetsOneSound() async {
        XCTAssertEqual(sounds(of: "e2e4 d7d5 e4d5"), [.move, .move, .capture])
        XCTAssertEqual(sounds(of: "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1").last, .castle)
        XCTAssertEqual(sounds(of: "e2e4 a7a6 e4e5 d7d5 e5d6").last, .capture, "en passant")
        XCTAssertEqual(sounds(of: "b7b8q", from: "8/1P6/8/6k1/8/8/8/K7 w - - 0 1"), [.promote])
    }

    func testCheckBeatsEverythingElse() async {
        XCTAssertEqual(sounds(of: "e2e4 f7f6 d1h5"), [.move, .move, .check])
        XCTAssertEqual(sounds(of: "h5f7", from: "rnbqkbnr/pppp1ppp/8/4p2Q/4P3/8/PPPP1PPP/RNB1KBNR w KQkq - 0 1"), [.check], "a capture")
        XCTAssertEqual(sounds(of: "b7b8q", from: "7k/1P6/8/8/8/8/8/K7 w - - 0 1"), [.check], "a new queen")
        XCTAssertEqual(sounds(of: "e1c1", from: "3k4/8/8/8/8/8/8/R3K3 w Q - 0 1"), [.check], "castling")
    }

    func testTheLastMoveKeepsToWood() async {
        XCTAssertEqual(sounds(of: "f2f3 e7e5 g2g4 d8h4").last, .move, "mate")
        XCTAssertEqual(sounds(of: "e2e4 e7e5 d1h5 b8c6 f1c4 g8f6 h5f7").last, .capture, "mate by taking")
        XCTAssertEqual(sounds(of: "g5g6", from: "7k/5Q2/8/6K1/8/8/8/8 w - - 0 1"), [.move], "stalemate")
        XCTAssertEqual(sounds(of: "a7a8q", from: "6k1/P4ppp/8/8/8/8/8/K7 w - - 0 1"), [.move], "mate by promoting")
    }

    func testMovesTakeTurnsBetweenThreeTaps() async {
        let ear = listen()
        for _ in 0..<7 { SoundService.shared.play(.move) }
        XCTAssertEqual(Set(ear.files.prefix(3)), ["move-1", "move-2", "move-3"])
        XCTAssertEqual(ear.files.prefix(4), ear.files.suffix(4))
    }

    func testThePlayersSettingSilencesEverything() async throws {
        let ear = listen()
        SoundService.shared.isEnabled = false
        SoundService.shared.play(.move)
        SoundService.shared.playEnding(.win)
        await SoundService.shared.playCoins(5, after: .zero)
        try await afterEnding()
        XCTAssertEqual(ear.cues, [])
        SoundService.shared.isEnabled = true
    }

    func testOnlyAWinnerGetsTheFanfareAndOnlyABotDealsALoss() async throws {
        let scholarsMate = ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6"]
        for (color, ending) in [(PieceColor.white, SoundCue.win), (.black, .loss)] {
            let saved = SavedGame(botID: "greg", playerColor: color, moves: scholarsMate, hintsUsed: 0, reviews: [], secondsUsed: [])
            let model = BotGameViewModel(bot: BotRoster.greedyGreg, resuming: saved, shelf: shelf)
            let ear = listen()
            model.game.play(uci: "h5f7")
            try await afterEnding()
            XCTAssertEqual(ear.cues, [.capture, ending])
        }
        let ear = listen()
        let resigned = BotGameViewModel(bot: BotRoster.greedyGreg, shelf: shelf)
        resigned.resign()
        try await afterEnding()
        XCTAssertEqual(ear.cues, [.loss])
        let drawn = BotGameViewModel(bot: BotRoster.greedyGreg, shelf: shelf)
        drawn.game.apply(.agreeDraw)
        try await afterEnding()
        XCTAssertEqual(ear.cues, [.loss], "draws end quietly")
        XCTAssertEqual(SoundCue.forEnding(.timeout(winner: .black), player: .white), .loss)
    }

    func testPuzzleSounds() async throws {
        let puzzle = PuzzleDefinition(id: "back-rank", fen: "6k1/5ppp/8/8/8/8/PP3PPP/4R1K1 w - - 0 1", solution: ["e1e8"], rating: 600,
                                      theme: .backRankMate)
        let session = PuzzleSession(puzzle: puzzle, replyDelay: .milliseconds(5))
        let ear = listen()
        session.game.play(uci: "a2a3")
        XCTAssertEqual(ear.cues, [.wrong], "in place of the move's own sound")
        try await Task.sleep(for: .milliseconds(80))
        session.game.play(uci: puzzle.solution[0])
        XCTAssertTrue(session.isSolved)
        try await afterEnding()
        XCTAssertEqual(ear.cues, [.wrong, .move, .puzzle])
    }

    func testCrowningThePawnEndsTheDrillWithTheFanfare() async throws {
        let drill = DrillDefinition(id: "crown", title: "", objective: "", tip: "", fen: "8/1P6/8/6k1/8/8/8/K7 w - - 0 1",
                                    goal: .promote, moveLimit: 3, timeLimitSeconds: nil)
        let session = DrillSession(drill: drill)
        let ear = listen()
        session.game.play(uci: "b7b8q")
        try await afterEnding()
        XCTAssertEqual(ear.cues, [.move, .win])
    }

    func testCoinsJingleOnlyWhenPaid() async {
        let ear = listen()
        await SoundService.shared.playCoins(0, after: .zero)
        XCTAssertEqual(ear.cues, [])
        await SoundService.shared.playCoins(10, after: .zero)
        XCTAssertEqual(ear.cues, [.coins])
        let left = Task { await SoundService.shared.playCoins(10, after: .milliseconds(200)) }
        left.cancel()
        await left.value
        XCTAssertEqual(ear.cues, [.coins], "the player left the page")
    }

    func testTheTickRule() async {
        var low = LowTime()
        XCTAssertFalse(low.ticks(.white, secondsLeft: 11))
        XCTAssertTrue(low.ticks(.white, secondsLeft: 10))
        XCTAssertFalse(low.ticks(.white, secondsLeft: 10), "once a second")
        XCTAssertTrue(low.ticks(.black, secondsLeft: 10), "each side has its own")
        XCTAssertFalse(low.ticks(.white, secondsLeft: 10), "back again within the same second")
        XCTAssertEqual((0...9).reversed().filter { low.ticks(.white, secondsLeft: $0) }, Array((1...9).reversed()))
    }

    func testTheClockTicksWhileItRunsAndThenStops() async throws {
        let clock = GameClock(limit: 60, used: [58, 0])
        var ticks = 0, flagged = false
        clock.onLowSecond = { ticks += 1 }
        clock.onFlag = { _ in flagged = true }
        clock.start(.black)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(ticks, 0, "the other side has a minute")
        clock.start(.white)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(ticks, 1)
        clock.pause()
        try await Task.sleep(for: .milliseconds(1200))
        XCTAssertEqual(ticks, 1, "paused")
        clock.start(.white)
        try await Task.sleep(for: .milliseconds(1900))
        XCTAssertEqual(ticks, 2, "two seconds, two ticks")
        XCTAssertTrue(flagged)

        let untimed = GameClock(limit: nil)
        untimed.onLowSecond = { XCTFail("nothing to run out of") }
        untimed.start(.white)
        try await Task.sleep(for: .milliseconds(1300))
        untimed.pause()
    }

    /// Reads the app's own folder, so a missing or renamed file fails here.
    func testEverySoundHasItsFile() async throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("KnightPath/Resources/Sounds")
        let wanted = SoundCue.allFiles
        for name in wanted {
            let data = try Data(contentsOf: folder.appendingPathComponent(name + ".wav"))
            XCTAssertEqual(data.prefix(4), Data("RIFF".utf8), name)
        }
        let present = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".wav") }
        XCTAssertEqual(Set(present), Set(wanted.map { $0 + ".wav" }), "no leftovers")
    }

    #if canImport(UIKit)
    func testEverySoundIsLoadedAheadOfTime() async {
        await SoundService.shared.prepare()
        XCTAssertEqual(SoundService.shared.loadedFiles, Set(SoundCue.allFiles))
    }
    #endif
}
