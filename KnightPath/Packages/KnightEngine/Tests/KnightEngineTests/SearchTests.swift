import XCTest
@testable import KnightEngine

final class SearchTests: XCTestCase {
    private func best(_ fen: String, depth: Int = 6) -> EngineLine? {
        guard let position = ChessPosition(fen: fen) else { return nil }
        return Searcher().search(position, limits: SearchLimits(depth: depth, milliseconds: 5000)).first
    }

    func testFindsForcedMates() {
        XCTAssertEqual(best("6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1")?.move.uci, "e1e8")
        XCTAssertEqual(best("6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1")?.mateIn, 1)
        // Philidor's smothered mate: Qg8+ Rxg8 Nf7#.
        let smothered = best("5r1k/6pp/7N/8/8/1Q6/6PP/6K1 w - - 0 1")
        XCTAssertEqual(smothered?.move.uci, "b3g8")
        XCTAssertEqual(smothered?.mateIn, 2)
        // Morphy at the opera: Qb8+ Nxb8 Rd8#.
        XCTAssertEqual(best("4kb1r/p2n1ppp/4q3/4p1B1/4P3/1Q6/PPP2PPP/2KR4 w k - 1 1")?.move.uci, "b3b8")
        XCTAssertEqual(best("k7/7R/8/8/8/8/8/K5R1 b - - 0 1")?.mateIn, -1)
    }

    func testWinsMaterialAndKnowsDraws() {
        XCTAssertEqual(best("3q3k/8/8/4N3/8/8/8/6K1 w - - 0 1")?.move.uci, "e5f7", "knight forks king and queen")
        // Stalemate is a draw, so the side a queen down should find it.
        let stalemate = best("7k/8/5K2/6Q1/8/8/8/8 b - - 0 1", depth: 4)
        XCTAssertNotNil(stalemate)
        XCTAssertEqual(best("4k3/8/8/8/8/8/8/4KB2 w - - 0 1")?.centipawns, 0, "a lone bishop can't win")
    }

    func testRanksSeveralMovesInOrder() {
        let lines = Searcher().search(ChessPosition(), count: 5, limits: SearchLimits(depth: 5))
        XCTAssertEqual(lines.count, 5)
        XCTAssertEqual(Set(lines.map(\.move)).count, 5)
        XCTAssertEqual(lines.map(\.centipawns), lines.map(\.centipawns).sorted(by: >))
        XCTAssertLessThan(abs(lines[0].centipawns), 80, "the start is about even")
    }

    func testStopsOnTime() {
        let start = Date()
        _ = Searcher().search(ChessPosition(), limits: SearchLimits(milliseconds: 200))
        XCTAssertLessThan(Date().timeIntervalSince(start), 0.5)
    }

    func testMatesWithKingAndRook() {
        var position = ChessPosition(fen: "8/8/8/4k3/8/8/8/4K2R w - - 0 1")!
        let searcher = Searcher()
        var game: [ChessPosition] = []
        for _ in 0..<80 where !position.legalMoves().isEmpty {
            let line = searcher.search(position, limits: SearchLimits(milliseconds: 60), earlier: game)
            game.append(position)
            position = position.after(line[0].move)
        }
        XCTAssertTrue(position.isCheckmate, position.fen)
    }
}
