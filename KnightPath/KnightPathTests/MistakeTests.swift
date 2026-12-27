import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Every explanation has to be true of the board it's about.
final class MistakeExplainerTests: XCTestCase {
    private func explain(_ fen: String, _ played: String, best: String, reply: [String]? = nil, bestLine: [String]? = nil,
                         before: Double = 60, after: Double = 20) throws -> MistakeExplanation {
        let position = try XCTUnwrap(ChessPosition(fen: fen)), move = try XCTUnwrap(position.legalMove(uci: played), played)
        let better = try XCTUnwrap(position.legalMove(uci: best), best)
        let review = MoveReview(ply: 9, notation: position.notation(for: move), uci: played, bestNotation: position.notation(for: better), bestUCI: best,
                                fenBefore: fen, chanceBefore: before, chanceAfter: after, wasCheckmate: false, reply: reply, bestLine: bestLine)
        return try XCTUnwrap(MistakeExplainer.explain(review, rival: "Ryan"))
    }

    /// The example from the brief: the knight guarded the bishop, and moved away.
    func testAGuardThatLeaves() throws {
        let note = try explain("q3k3/8/8/8/2B5/8/3N4/4K3 w - - 0 1", "d2f3", best: "c4e2", reply: ["a8c6"])
        XCTAssertNotEqual(note.kind, .guardLeft, "the queen on a8 doesn't attack c4")
        let left = try explain("2q1k3/8/8/8/2B5/8/3N4/4K3 w - - 0 1", "d2f3", best: "c4e2", reply: ["c8c4"])
        XCTAssertEqual(left.kind, .guardLeft)
        XCTAssertEqual(left.problem, "Moving your knight left your bishop on c4 without a guard.")
        XCTAssertEqual(left.consequence, "Ryan could take it with the queen.")
        XCTAssertEqual(left.better, "Moving your bishop to e2 would have kept it safe.")
    }

    func testAPieceMovedIntoDanger() throws {
        let note = try explain("4k3/8/4p3/8/8/2N5/8/4K3 w - - 0 1", "c3d5", best: "c3e4", reply: ["e6d5"])
        XCTAssertEqual(note.kind, .intoDanger)
        XCTAssertEqual(note.problem, "You moved your knight to d5, where it can be taken.")
        XCTAssertEqual(note.consequence, "Ryan could take it with the pawn, and nothing of yours could take back.")
        XCTAssertEqual(note.better, "Your knight would have been safe on e4.")
    }

    func testAThreatThatWasMissed() throws {
        let note = try explain("4k3/8/8/3p4/2B5/8/7P/4K3 w - - 0 1", "h2h3", best: "c4b3", reply: ["d5c4"])
        XCTAssertEqual(note.kind, .threatIgnored)
        XCTAssertEqual(note.problem, "Your bishop on c4 was already under attack, and this move left it there.")
        XCTAssertEqual(note.better, "Moving your bishop to b3 would have kept it safe.")
    }

    func testALineThatOpens() throws {
        let note = try explain("4r1k1/8/8/8/8/4P3/8/4R1K1 w - - 0 1", "e3e4", best: "g1f2", reply: ["g8g7"])
        XCTAssertNotEqual(note.kind, .lineOpened, "the pawn still blocks from e4")
        let open = try explain("3r2k1/8/8/3P1p2/8/3Q4/8/6K1 w - - 0 1", "d5d6", best: "d3f5", reply: ["g8g7"])
        XCTAssertNotEqual(open.kind, .lineOpened)
        let bishop = try explain("3r4/7k/8/3B4/8/3R4/8/6K1 w - - 0 1", "d5b7", best: "g1f2", reply: ["d8d3"])
        XCTAssertEqual(bishop.kind, .lineOpened)
        XCTAssertEqual(bishop.problem, "Moving your bishop opened the line to your rook on d3.")
    }

    func testAForkByTheRival() throws {
        let note = try explain("6k1/8/8/8/3n4/8/P7/R3K3 w Q - 0 1", "a2a3", best: "e1d2", reply: ["d4c2", "e1d2", "c2a1"])
        XCTAssertEqual(note.kind, .fork)
        XCTAssertEqual(note.consequence, "Ryan could play knight to c2, attacking your king and your rook on a1 at the same time.")
    }

    func testCheckmates() throws {
        let allowed = try explain("rnbqkbnr/pppp1ppp/8/4p3/8/5P2/PPPPP1PP/RNBQKBNR w KQkq - 0 2", "g2g4", best: "e2e4", reply: ["d8h4"])
        XCTAssertEqual(allowed.kind, .allowedMate)
        XCTAssertEqual(allowed.consequence, "Ryan could play queen to h4, and your king has no way out.")
        XCTAssertEqual(allowed.better, "Pawn to e4 would have prevented it.")
        let missed = try explain("6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", "a1b1", best: "a1a8")
        XCTAssertEqual(missed.kind, .missedMate)
        XCTAssertEqual(missed.better, "Rook to a8 was checkmate.")
    }

    /// The new queen is taken, but she was a pawn a move ago, so nothing much is lost.
    func testAPromotionThatIsTakenIsntAHeavyLoss() throws {
        let note = try explain("r3k3/2P5/8/8/8/8/6P1/2R3K1 w - - 0 1", "c7c8q", best: "c1e1", reply: ["a8c8", "c1c8"], bestLine: ["c1e1"], before: 95, after: 70)
        XCTAssertNotEqual(note.kind, .lineLoses, note.consequence ?? "")
    }

    func testStalemateIsNamed() throws {
        let note = try explain("7k/8/5KQ1/8/8/8/8/8 w - - 0 1", "g6f7", best: "g6g7", after: 50)
        XCTAssertNotEqual(note.kind, .fallback)
        let stale = try explain("7k/8/4K3/8/8/8/8/6Q1 w - - 0 1", "g1g6", best: "e6f7", after: 50)
        XCTAssertEqual(stale.kind, .stalemate)
    }

    func testSomethingFreeThatWasLeft() throws {
        let note = try explain("3r2k1/8/8/8/7B/8/P7/6K1 w - - 0 1", "a2a3", best: "h4d8", before: 90, after: 60)
        XCTAssertEqual(note.kind, .missedWin)
        XCTAssertEqual(note.better, "Your bishop could have taken the rook on d8.")
    }

    /// With nothing certain to say, only the numbers speak.
    func testNothingIsMadeUp() throws {
        let note = try explain("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", "a2a3", best: "e2e4", before: 55, after: 45)
        XCTAssertEqual(note.kind, .fallback)
        XCTAssertEqual(note.problem, "Your chance of winning went from 55% to 45%.")
        XCTAssertEqual(note.better, "Pawn to e4 was stronger.")
    }

    func testGoodMovesNeedNoExplaining() {
        let review = MoveReview(ply: 1, notation: "e4", uci: "e2e4", bestNotation: "e4", bestUCI: "e2e4", fenBefore: ChessPosition.startFEN,
                                chanceBefore: 53, chanceAfter: 53, wasCheckmate: false)
        XCTAssertNil(MistakeExplainer.explain(review, rival: "Ryan"))
    }

    func testReviewsFromOlderSavesStillOpen() throws {
        let old = #"{"ply":7,"notation":"Nc3","uci":"b1c3","bestNotation":"h3","bestUCI":"h2h3","fenBefore":"rn1qkbnr/ppp2ppp/3p4/4p3/2B1P1b1/5N2/PPPP1PPP/RNBQK2R w KQkq - 2 4","chanceBefore":64,"chanceAfter":50,"wasCheckmate":false}"#
        let review = try JSONDecoder().decode(MoveReview.self, from: Data(old.utf8))
        XCTAssertNil(review.reply)
        XCTAssertNotNil(MistakeExplainer.explain(review, rival: "Greg"))
    }
}

/// The puzzles come from real games, right after someone's mistake. Hundreds of them, each with the answer known.
final class RealMistakeTests: XCTestCase {
    static let puzzles: [PuzzleDefinition] = {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("KnightPath/Resources/puzzles.json")
        return (try? JSONDecoder().decode(PuzzleCatalogFile.self, from: Data(contentsOf: file)).puzzles) ?? PuzzleCatalog.all
    }()

    func testEveryRealMistakeGetsAnExplanationThatHolds() throws {
        var kinds: [MistakeExplanation.Kind: Int] = [:], total = 0
        for puzzle in Self.puzzles {
            guard let fen = puzzle.before, let played = puzzle.played, let position = ChessPosition(fen: fen),
                  let move = position.legalMove(uci: played), let other = position.legalMoves().first(where: { $0 != move }) else { continue }
            let review = MoveReview(ply: 9, notation: "", uci: played, bestNotation: "", bestUCI: other.uci, fenBefore: fen,
                                    chanceBefore: 60, chanceAfter: 10, wasCheckmate: false, reply: puzzle.solution, bestLine: nil)
            let note = try XCTUnwrap(MistakeExplainer.explain(review, rival: "Greg"), puzzle.id)
            kinds[note.kind, default: 0] += 1
            total += 1
            let after = try XCTUnwrap(position.playing(move)), reply = try XCTUnwrap(after.legalMove(uci: puzzle.solution[0]))
            switch note.kind {
            case .allowedMate: XCTAssertTrue(after.legalMoves().contains { after.playing($0)?.isCheckmate == true }, puzzle.id)
            case .guardLeft, .intoDanger, .threatIgnored, .lineOpened, .leftOpen:
                XCTAssertTrue(reply.isCapture, puzzle.id)
                XCTAssertTrue(note.consequence?.contains(reply.kind.spokenName) == true, puzzle.id)
            case .fork: XCTAssertTrue(note.consequence?.contains(ChessPosition.name(reply.to)) == true, puzzle.id)
            default: break
            }
            if ProcessInfo.processInfo.environment["SHOW"] != nil { print("NOTE", puzzle.id, note.kind, "|", fen, played, puzzle.solution, "|", note.text) }
        }
        print("KINDS", kinds, total)
        XCTAssertGreaterThan(total, 400)
        XCTAssertLessThan(Double(kinds[.fallback, default: 0]) / Double(total), 0.15, "most have a reason worth telling")
    }

    func testEverySolvedPuzzleSaysWhyItWorked() throws {
        var plain = 0
        for puzzle in Self.puzzles {
            let reason = PuzzleReason.text(for: puzzle)
            if ProcessInfo.processInfo.environment["SHOW"] != nil { print("WHY", puzzle.id, puzzle.theme, "|", puzzle.fen, puzzle.solution, "|", reason ?? "-") }
            guard let reason else { plain += 1; continue }
            var position = try XCTUnwrap(ChessPosition(fen: puzzle.fen))
            for uci in puzzle.solution { position = try XCTUnwrap(position.playing(uci: uci), puzzle.id) }
            XCTAssertEqual(reason.localizedCaseInsensitiveContains("checkmate"), position.isCheckmate, puzzle.id)
            XCTAssertLessThan(reason.count, 150, reason)
        }
        XCTAssertLessThan(Double(plain) / Double(Self.puzzles.count), 0.1)
    }
}
