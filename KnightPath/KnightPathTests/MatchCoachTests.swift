import XCTest
import KnightEngine
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// What a run of captures on one square is worth.
final class ExchangeMathTests: XCTestCase {
    private func gain(_ uci: String, _ fen: String) -> Int {
        let position = ChessPosition(fen: fen)!
        return ExchangeMath.gain(of: position.legalMove(uci: uci)!, in: position)
    }

    func testFreeGuardedAndTradedPieces() {
        XCTAssertEqual(gain("d1d5", "4k3/8/8/3n4/8/8/8/3QK3 w - - 0 1"), 3)
        XCTAssertEqual(gain("d1d5", "4k3/8/2p5/3n4/8/8/8/3QK3 w - - 0 1"), -6)
        XCTAssertEqual(gain("c3d5", "4k3/8/2p5/3n4/8/2N5/8/4K3 w - - 0 1"), 0)
        XCTAssertEqual(gain("e1e8", "4r1k1/8/8/8/8/8/8/4R1K1 w - - 0 1"), 5)
    }

    /// The only guard is pinned to its king, so it guards nothing.
    func testAPinnedGuardDoesntCount() {
        XCTAssertEqual(gain("d1d5", "4k3/8/2b5/3n4/B7/8/8/3QK3 w - - 0 1"), 3)
    }
}

/// Pathy's tips in the first match: the right one, at the right time, and not all the time.
final class MatchCoachTests: XCTestCase {
    private func tip(_ fen: String, ply: Int = 12) -> CoachTip? {
        var coach = MatchCoach()
        return coach.tip(fen: fen, ply: ply)
    }

    func testTheFirstTurnSaysHowToMove() {
        let tip = tip("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", ply: 0)
        XCTAssertEqual(tip?.kind, .start)
    }

    func testCheckComesBeforeEverything() {
        XCTAssertEqual(tip("4r1k1/8/8/8/8/8/3n4/4K2R w K - 0 1")?.kind, .check)
    }

    func testCheckOnlyListsWaysOutThatExist() throws {
        let alone = try XCTUnwrap(tip("4r1k1/8/8/8/8/8/8/4K3 w - - 0 1")).text
        XCTAssertFalse(alone.contains("block") || alone.contains("take"), alone)
        let choices = try XCTUnwrap(tip("4r1k1/8/8/8/B7/8/8/4K2R w - - 0 1")).text
        XCTAssertTrue(choices.contains("take"), choices)
    }

    func testAMateOnTheBoardIsAnnouncedNotSolved() throws {
        let fen = "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"
        let tip = try XCTUnwrap(tip(fen))
        XCTAssertEqual(tip.kind, .mate)
        XCTAssertFalse(tip.text.contains("a8") || tip.text.lowercased().contains("rook"), "that would be the answer")
    }

    func testAPieceInDangerIsNamed() throws {
        let tip = try XCTUnwrap(tip("4r1k1/5ppp/8/8/4N3/8/5PPP/6K1 w - - 0 1"))
        XCTAssertEqual(tip.kind, .threat)
        XCTAssertTrue(tip.text.contains("knight on e4"), tip.text)
        XCTAssertTrue(tip.text.contains("rook"), tip.text)
    }

    /// A guard doesn't help a queen against a pawn, so it isn't offered.
    func testGuardingIsOnlyOfferedWhereItHelps() throws {
        let queen = try XCTUnwrap(tip("6k1/5pp1/2p4p/3Q4/8/8/5PPP/6K1 w - - 0 1"))
        XCTAssertEqual(queen.kind, .threat)
        XCTAssertFalse(queen.text.contains("guard"), queen.text)
        let knight = try XCTUnwrap(tip("4r1k1/5ppp/8/8/4N3/8/5PPP/6K1 w - - 0 1"))
        XCTAssertTrue(knight.text.contains("guard it"), knight.text)
    }

    func testAFreeCapture() throws {
        let tip = try XCTUnwrap(tip("6k1/5ppp/8/3n4/8/8/5PPP/3R2K1 w - - 0 1"))
        XCTAssertEqual(tip.kind, .capture)
        XCTAssertFalse(tip.text.contains("d5"), "finding it is the player's part")
    }

    func testSpecialRulesComeUpWhenTheyDo() {
        XCTAssertEqual(tip("4k3/pppppppp/8/8/8/8/5PPP/4K2R w K - 0 1")?.kind, .castle)
        XCTAssertEqual(tip("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2")?.kind, .enPassant)
        XCTAssertEqual(tip("8/4P3/8/2k5/8/8/8/4K3 w - - 0 1")?.kind, .promotion)
        XCTAssertEqual(tip("7k/8/8/8/4K3/8/8/6Q1 w - - 0 1")?.kind, .stalemate)
    }

    /// The same quiet board again and again: a tip once, then room to think.
    func testItDoesntTalkEveryMove() {
        var coach = MatchCoach()
        let fen = "6k1/5ppp/8/3n4/8/8/5PPP/3R2K1 w - - 0 1"
        let tips = (0..<20).compactMap { coach.tip(fen: fen, ply: 10 + $0 * 2) }
        XCTAssertGreaterThanOrEqual(tips.count, 1)
        XCTAssertLessThanOrEqual(tips.count, 3)
    }

    func testAQuietPositionGetsNoTip() {
        XCTAssertNil(tip("r1bqkb1r/pppp1ppp/2n2n2/4p3/4P3/2N2N2/PPPP1PPP/R1BQKB1R w KQ - 4 4"))
    }

    func testWhoIsCoached() {
        var player = PlayerProgress()
        player.begin(as: .new, pool: [])
        let ryan = BotRoster.rookieRyan
        XCTAssertTrue(player.coaches(ryan))
        XCTAssertFalse(player.coaches(BotRoster.fastFiona))
        var off = player
        off.coachOn = false
        XCTAssertFalse(off.coaches(ryan))
        var beaten = player
        beaten.beatenBots.insert("ryan")
        XCTAssertFalse(beaten.coaches(ryan))
        player.begin(as: .regular, pool: [])
        XCTAssertFalse(player.coaches(ryan))
    }
}

/// The coached match through the real game.
@MainActor
final class CoachedMatchTests: XCTestCase {
    private func wait(until done: () -> Bool) async throws {
        for _ in 0..<1500 where !done() { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(done())
    }

    func testTipsAreFreeAndGoAwayWithAMove() async throws {
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: .forTest())
        match.isCoached = true
        match.start()
        try await wait { match.tip != nil }
        XCTAssertEqual(match.tip?.kind, .start)
        XCTAssertEqual(match.hints.left, 3)
        XCTAssertNil(match.hints.current, "a tip never draws a move")
        match.game.play(uci: "e2e4")
        XCTAssertNil(match.tip)
        XCTAssertEqual(match.hints.used, 0)
        match.leave()
    }

    func testAnIllegalMoveIsExplainedOnlyWhenCoached() async throws {
        for coached in [true, false] {
            let match = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: .forTest())
            match.isCoached = coached
            match.start()
            match.game.tap(.a1)
            match.game.tap(.a4)
            XCTAssertEqual(match.tip?.kind == .illegal, coached)
            XCTAssertEqual(match.hints.left, 3)
            match.leave()
        }
    }

    /// Screens can come and go before the first move, and the app can be put away.
    func testTheTipOfThisTurnIsStillThereAfterComingBack() async throws {
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: .forTest())
        match.isCoached = true
        match.start()
        let first = try XCTUnwrap(match.tip)
        match.leave()
        match.start()
        XCTAssertEqual(match.tip, first)
        match.closeTip()
        match.leave()
        match.start()
        XCTAssertNil(match.tip, "a closed one stays closed")
        match.leave()
    }

    func testATipCanBeClosedAndCoachingTurnedOff() async throws {
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: .forTest())
        match.isCoached = true
        match.start()
        try await wait { match.tip != nil }
        match.closeTip()
        XCTAssertNil(match.tip)
        match.isCoached = false
        match.game.tap(.a1)
        match.game.tap(.a4)
        XCTAssertNil(match.tip)
        match.leave()
    }
}

/// Offering a draw always gets an answer.
@MainActor
final class DrawOfferTests: XCTestCase {
    func testARefusalShowsWithTauntsOff() async throws {
        let match = BotGameViewModel(bot: BotRoster.rookieRyan, shelf: .forTest())
        match.speechEnabled = false
        match.start()
        XCTAssertNil(match.speech)
        match.offerDraw()
        XCTAssertNotNil(match.speech)
        XCTAssertNil(match.game.result)
        match.leave()
    }
}
