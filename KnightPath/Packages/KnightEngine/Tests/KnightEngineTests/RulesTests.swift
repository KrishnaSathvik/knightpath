import XCTest
@testable import KnightEngine

final class RulesTests: XCTestCase {
    /// Published move counts (chessprogramming.org "Perft Results").
    func testMoveCountsMatchPublishedTotals() {
        let cases: [(String, [Int])] = [
            (ChessPosition.startFEN, [20, 400, 8902, 197_281]),
            ("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", [48, 2039, 97_862]),
            ("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", [14, 191, 2812, 43_238]),
            ("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", [6, 264, 9467]),
            ("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", [44, 1486, 62_379]),
            ("r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10", [46, 2079, 89_890])
        ]
        for (fen, totals) in cases {
            guard let position = ChessPosition(fen: fen) else { return XCTFail("bad position \(fen)") }
            for (index, total) in totals.enumerated() {
                XCTAssertEqual(position.perft(index + 1), total, "\(fen) depth \(index + 1)")
            }
        }
    }

    func testKeysStayInStepWithThePosition() {
        var random = SplitMix64(seed: 7)
        for _ in 0..<40 {
            var position = ChessPosition()
            for _ in 0..<120 {
                guard let move = position.legalMoves().randomElement(using: &random) else { break }
                position = position.after(move)
                XCTAssertEqual(position.key, position.computedKey)
                XCTAssertEqual(ChessPosition(fen: position.fen)?.key, position.key)
            }
        }
    }

    func testEndings() {
        XCTAssertTrue(ChessPosition(fen: "rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3")!.isCheckmate)
        XCTAssertTrue(ChessPosition(fen: "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")!.isStalemate)
        XCTAssertTrue(ChessPosition(fen: "8/8/4k3/8/8/3BK3/8/8 w - - 0 1")!.isInsufficientMaterial)
        XCTAssertFalse(ChessPosition(fen: "8/8/4k3/8/8/3PK3/8/8 w - - 0 1")!.isInsufficientMaterial)
    }

    func testRejectsBrokenPositions() {
        XCTAssertNil(ChessPosition(fen: "hello"))
        XCTAssertNil(ChessPosition(fen: "8/8/8/8/8/8/8/K7 w - - 0 1"))
        XCTAssertNil(ChessPosition(fen: "4k3/8/8/8/8/8/4R3/4K3 w - - 0 1"), "Black can't be in check on White's turn")
        XCTAssertNil(ChessPosition(fen: "rnbqkbnr/ppppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"))
    }

    func testNotation() {
        let position = ChessPosition(fen: "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")!
        XCTAssertEqual(position.notation(for: position.legalMove(uci: "e1g1")!), "O-O")
        XCTAssertEqual(position.notation(for: position.legalMove(uci: "a1a8")!), "Rxa8+")
        let knights = ChessPosition(fen: "4k3/8/8/8/8/5N2/8/1N2K3 w - - 0 1")!
        XCTAssertEqual(knights.notation(for: knights.legalMove(uci: "b1d2")!), "Nbd2")
        let pawn = ChessPosition(fen: "8/P3k3/8/8/8/8/8/4K3 w - - 0 1")!
        XCTAssertEqual(pawn.notation(for: pawn.legalMove(uci: "a7a8q")!), "a8=Q")
    }
}
