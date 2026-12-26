import ChessKit
import KnightEngine
import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

@MainActor
final class GameTests: XCTestCase {
    private func play(_ moves: String, from fen: String? = nil) -> GameViewModel {
        let game = GameViewModel(fen: fen)
        for move in moves.split(separator: " ") { XCTAssertTrue(game.play(uci: String(move)), "\(move)") }
        return game
    }

    func testCheckmateEndsTheGame() async {
        let game = play("f2f3 e7e5 g2g4 d8h4")
        XCTAssertEqual(game.result, .checkmate(winner: .black))
        XCTAssertFalse(game.play(uci: "e2e4"), "no moves after the end")
        XCTAssertEqual(game.gameState.history.last?.notation, "Qh4#")
    }

    func testEveryKindOfDraw() async {
        XCTAssertEqual(play("f7f6", from: "7k/5Q2/8/6K1/8/8/8/8 w - - 0 1").result, nil)
        XCTAssertEqual(play("g5g6", from: "7k/5Q2/8/6K1/8/8/8/8 w - - 0 1").result, .draw(.stalemate))
        XCTAssertEqual(play("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8").result, .draw(.repetition))
        XCTAssertEqual(play("e4d5", from: "4k3/8/8/3p4/4K3/8/8/8 w - - 0 1").result, .draw(.insufficientMaterial))
        XCTAssertEqual(play("a1a2", from: "4k3/8/8/8/8/8/8/R3K3 w - - 99 80").result, .draw(.fiftyMoves))
    }

    func testRepetitionSurvivesTakingBack() async {
        let game = play("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1")
        game.apply(.undo)
        game.play(uci: "f3g1")
        game.play(uci: "f6g8")
        XCTAssertEqual(game.result, .draw(.repetition))
    }

    func testCastlingEnPassantAndPromotion() async {
        let castled = play("e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1")
        XCTAssertEqual(castled.gameState.piece(at: .f1)?.kind, .rook)
        XCTAssertEqual(castled.gameState.history.last?.notation, "O-O")

        let passed = play("e2e4 a7a6 e4e5 d7d5 e5d6")
        XCTAssertNil(passed.gameState.piece(at: .d5))
        XCTAssertEqual(passed.captures(by: .white), [.pawn])

        let crown = GameViewModel(fen: "7k/P7/8/8/8/8/8/K7 w - - 0 1")
        crown.tap(.a7)
        crown.tap(.a8)
        XCTAssertEqual(crown.phase, .promotion(square: "a8"))
        crown.cancelPromotion()
        XCTAssertEqual(crown.phase, .playing)
        crown.tap(.a7)
        crown.tap(.a8)
        crown.choosePromotion(.knight)
        XCTAssertEqual(crown.gameState.piece(at: .a8)?.kind, .knight)
        XCTAssertEqual(crown.result, .draw(.insufficientMaterial), "a lone knight can't win")
    }

    func testOnlyTheRightSideCanTouch() async {
        let game = GameViewModel()
        game.playableSides = [.white]
        game.tap(.e7)
        XCTAssertNil(game.selectedSquare)
        game.tap(.e2)
        XCTAssertEqual(Set(game.legalMoves), [.e3, .e4])
        game.tap(.e4)
        XCTAssertEqual(game.currentPlayer, .black)
        game.tap(.e7)
        XCTAssertNil(game.selectedSquare, "that's the bot's piece")
    }

    func testPiecesKeepTheirIdentity() async {
        let game = GameViewModel()
        let knight = game.pieces.first { $0.square == .g1 }?.id
        game.play(uci: "g1f3")
        XCTAssertEqual(game.pieces.first { $0.square == .f3 }?.id, knight)
        game.apply(.undo)
        XCTAssertEqual(game.pieces.first { $0.square == .g1 }?.id, knight)
        XCTAssertEqual(game.pieces.count, 32)
    }

    func testATakenPieceStaysForTheBoardToClear() async {
        let game = play("e2e4 d7d5 e4d5")
        XCTAssertEqual(game.fallen?.square, .d5)
        XCTAssertEqual(game.fallen?.piece.color, .black)
        XCTAssertEqual(game.pieces.count, 31, "off the board itself at once")
        game.play(uci: "g8f6")
        XCTAssertNil(game.fallen)
        XCTAssertEqual(play("e2e4 a7a6 e4e5 d7d5 e5d6").fallen?.square, .d5, "en passant")
        let undone = play("e2e4 d7d5 e4d5")
        undone.apply(.undo)
        XCTAssertNil(undone.fallen)
        XCTAssertEqual(undone.pieces.count, 32)
    }

    func testResignAndFlag() async {
        let game = GameViewModel()
        game.apply(.resign(.white))
        XCTAssertEqual(game.result, .resignation(winner: .black))
        let timed = GameViewModel()
        timed.apply(.flagFell(.black))
        XCTAssertEqual(timed.result, .timeout(winner: .white))
    }

    /// The engine thinks with its own fast rules; ChessKit rules the real board. They must agree.
    func testEngineRulesMatchChessKit() async throws {
        var random = SplitMix64(seed: 2026)
        var compared = 0
        for _ in 0..<14 {
            var ours = ChessPosition()
            let state = GameState()
            for _ in 0..<110 {
                var theirs: Set<String> = []
                for square in Square.allCases {
                    for target in state.legalMoves(from: square) where state.piece(at: square)?.side == state.currentPlayer {
                        theirs.insert(square.notation + target.notation)
                    }
                }
                let moves = ours.legalMoves()
                XCTAssertEqual(Set(moves.map { String($0.uci.prefix(4)) }), theirs, ours.fen)
                compared += 1
                guard state.result == nil, let move = moves.randomElement(using: &random),
                      let from = Square.fromUCI(move.uci.prefix(2)),
                      let to = Square.fromUCI(move.uci.dropFirst(2).prefix(2)) else { break }
                let played = try state.makeMove(from: from, to: to,
                                                promotion: Piece.Kind.promotion(uciLetter: String(move.uci.dropFirst(4))))
                XCTAssertEqual(played.notation, ours.notation(for: move), ours.fen)
                ours = try XCTUnwrap(ours.playing(move))
                // Castling rights are left out: ChessKit still lists them after a rook is captured at home.
                XCTAssertEqual(ours.fen.split(separator: " ").prefix(2), state.fen.split(separator: " ").prefix(2))
            }
        }
        XCTAssertGreaterThan(compared, 800)
    }
}
