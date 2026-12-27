import XCTest
import ChessKit
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Why a move isn't allowed, in words someone new to chess can use.
final class MoveExplainerTests: XCTestCase {
    private func why(_ from: String?, _ to: String, _ fen: String) -> String {
        MoveExplainer.reason(from: from.flatMap { Square.fromUCI($0) }, to: Square.fromUCI(to)!, in: GameState(fen: fen)) ?? ""
    }

    func testEachPieceSaysHowItMoves() {
        let start = "4k3/8/8/8/3R4/8/8/4K3 w - - 0 1"
        XCTAssertTrue(why("d4", "e5", start).contains("straight"))
        XCTAssertTrue(why("d4", "e4", "4k3/8/8/8/3B4/8/8/4K3 w - - 0 1").contains("diagonal"))
        XCTAssertTrue(why("d4", "d5", "4k3/8/8/8/3N4/8/8/4K3 w - - 0 1").contains("L"))
        XCTAssertTrue(why("d4", "e7", "4k3/8/8/8/3Q4/8/8/4K3 w - - 0 1").contains("diagonal"))
        XCTAssertTrue(why("e1", "e3", start).contains("one square"))
    }

    func testABlockedPieceNamesWhatIsInTheWay() {
        let fen = "4k3/8/8/p7/P7/8/8/R3K3 w - - 0 1"
        XCTAssertTrue(why("a1", "a7", fen).contains("pawn on a4"))
        XCTAssertTrue(why("a1", "a4", fen).contains("your own"))
        XCTAssertTrue(why("a4", "a5", fen).contains("straight ahead"), "a pawn can't take forward")
    }

    func testPawnRules() {
        let fen = "4k3/8/8/8/8/4P3/3P4/4K3 w - - 0 1"
        XCTAssertTrue(why("e3", "d4", fen).contains("diagonal"), "nothing there to take")
        XCTAssertTrue(why("e3", "e5", fen).contains("first move"))
        XCTAssertTrue(why("e3", "e2", fen).contains("back"))
        XCTAssertTrue(why("e2", "e4", "4k3/8/8/8/8/4n3/4P3/4K3 w - - 0 1").contains("knight on e3"))
    }

    func testKingSafety() {
        XCTAssertTrue(why("e1", "d1", "3rk3/8/8/8/8/8/8/4K3 w - - 0 1").contains("rook on d8"))
        XCTAssertTrue(why("a2", "a3", "4r1k1/8/8/8/8/8/P7/4K3 w - - 0 1").contains("in check"))
        XCTAssertTrue(why("e2", "d3", "4r1k1/8/8/8/8/8/4B3/4K3 w - - 0 1").contains("rook on e8"), "the bishop is all that shields the king")
    }

    func testABoardThatOpensInCheckKnowsIt() {
        XCTAssertTrue(GameState(fen: "4r1k1/8/8/8/8/8/P7/4K3 w - - 0 1").isCheck)
        XCTAssertFalse(GameState(fen: "4r1k1/8/8/8/8/8/P7/5K2 w - - 0 1").isCheck)
        XCTAssertTrue(GameState(fen: "6k1/8/8/8/8/8/8/K5R1 b - - 0 1").isCheck)
        XCTAssertNil(GameState(fen: "7k/5Q2/6K1/8/8/8/8/8 w - - 0 1").result, "Black has no moves, but it's White's turn")
    }

    func testPressingTheOtherSidesPiece() {
        XCTAssertTrue(why(nil, "e8", "4k3/8/8/8/8/8/8/4K3 w - - 0 1").contains("White"))
        XCTAssertEqual(why(nil, "e4", "4k3/8/8/8/8/8/8/4K3 w - - 0 1"), "", "an empty square needs no lecture")
        XCTAssertEqual(why("e1", "e2", "4k3/8/8/8/8/8/8/4K3 w - - 0 1"), "", "a legal move has nothing to explain")
    }

    /// Whatever the position, a refused move always gets a reason and a legal one never does.
    func testEveryRefusalHasAReason() {
        for fen in ["r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 6 5",
                    "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2", "4r1k1/8/8/8/1b6/8/3NB3/R3K2R w KQ - 0 1", "8/2P5/8/8/8/7k/8/K7 w - - 0 1"] {
            let state = GameState(fen: fen)
            for from in Square.allCases where state.piece(at: from)?.color == .white {
                let legal = state.legalMoves(from: from)
                for to in Square.allCases where to != from {
                    let reason = MoveExplainer.reason(from: from, to: to, in: state)
                    XCTAssertEqual(reason == nil, legal.contains(to), "\(fen) \(from.notation)\(to.notation): \(reason ?? "none")")
                }
            }
        }
    }
}

/// The course itself: every step can be done, and every wrong turn gets an answer.
@MainActor
final class BasicsCourseTests: XCTestCase {
    private func wait(_ what: String = "", until done: () -> Bool) async throws {
        for _ in 0..<1500 where !done() { try await Task.sleep(for: .milliseconds(2)) }
        XCTAssertTrue(done(), what)
    }

    private func session(_ lesson: BasicsLesson, step: Int = 0) -> BasicsSession {
        BasicsSession(lesson: lesson, step: step, delay: .milliseconds(1))
    }

    /// Does what the step asks, the way a player would.
    private func solve(_ session: BasicsSession) async throws {
        let step = session.step
        try await wait("demo ends") { session.status == .yourTurn }
        for press in step.solution {
            if press.count == 2 { session.game.tap(Square.fromUCI(press)!) } else { XCTAssertTrue(session.game.play(uci: press), "\(step.say) \(press)") }
        }
    }

    func testTheTwelveLessonsInOrder() {
        XCTAssertEqual(BasicsCourse.lessons.map(\.id), ["board", "pawn", "rook", "bishop", "knight", "queen", "king", "protect", "check", "mate", "match", "ryan"])
    }

    func testEveryStepCanBeSolved() async throws {
        for lesson in BasicsCourse.lessons {
            for index in lesson.steps.indices where lesson.steps[index].goal != .match && lesson.steps[index].goal != .meet {
                let session = session(lesson, step: index)
                session.begin()
                try await solve(session)
                XCTAssertEqual(session.status, .done, "\(lesson.id) \(index)")
                XCTAssertFalse(session.message.isEmpty)
            }
        }
    }

    func testALessonRunsFromItsFirstStepToItsLast() async throws {
        let session = session(BasicsCourse.lesson("rook")!)
        var places: [Int] = []
        session.onPlace = { places.append($0) }
        session.begin()
        for index in session.lesson.steps.indices {
            XCTAssertEqual(session.index, index)
            try await solve(session)
            XCTAssertEqual(session.isLastStep, index == session.lesson.steps.count - 1)
            session.next()
        }
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(places, [1, 2], "each new step is remembered")
    }

    func testEveryBoardIsWhitesTurn() {
        for step in BasicsCourse.lessons.flatMap(\.steps) { XCTAssertEqual(GameState(fen: step.fen).currentPlayer, .white, step.say) }
    }

    /// Short enough to read at a glance.
    func testNothingIsAWallOfText() {
        for step in BasicsCourse.lessons.flatMap(\.steps) {
            XCTAssertLessThanOrEqual(step.say.count, 150, step.say)
            XCTAssertLessThanOrEqual(step.done.count, 130, step.done)
        }
    }

    func testAnIllegalMoveIsExplainedAndCostsNothing() async throws {
        let session = session(BasicsCourse.lesson("rook")!)
        session.begin()
        try await wait { session.status == .yourTurn }
        let before = session.game.gameState.fen
        session.game.tap(.a1)
        session.game.tap(.b2)
        XCTAssertTrue(session.message.contains("straight"), session.message)
        XCTAssertEqual(session.status, .yourTurn)
        XCTAssertEqual(session.game.gameState.fen, before)
    }

    /// Any legal move that isn't the answer is explained and taken back, as often as it takes.
    func testEveryWrongMoveIsExplainedAndTakenBack() async throws {
        for lesson in BasicsCourse.lessons {
            for (index, step) in lesson.steps.enumerated() {
                let answers: Set<String>
                switch step.goal {
                case .moves(let list): answers = Set(list)
                case .check, .mate: answers = Set(step.solution)
                default: continue
                }
                let state = GameState(fen: step.fen)
                let wrong = Square.allCases.filter { state.piece(at: $0)?.color == .white }
                    .flatMap { from in state.legalMoves(from: from).map { from.notation + $0.notation } }
                    .filter { !answers.contains($0) }
                for uci in wrong {
                    let session = session(lesson, step: index)
                    session.begin()
                    try await wait { session.status == .yourTurn }
                    session.game.play(uci: uci)
                    if session.status == .done { continue }
                    XCTAssertEqual(session.status, .wrong, "\(lesson.id) \(index) \(uci)")
                    XCTAssertFalse(session.message.isEmpty)
                    XCTAssertNotEqual(session.message, step.say, uci)
                    try await wait("\(lesson.id) \(index) \(uci) comes back") { session.status == .yourTurn }
                    XCTAssertEqual(session.game.gameState.position.pieces, state.position.pieces)
                    XCTAssertNotEqual(session.message, step.say, "the explanation stays up")
                }
            }
        }
    }

    func testAnUnguardedCaptureIsShownNotJustTold() async throws {
        let index = 1
        let session = session(BasicsCourse.lesson("protect")!, step: index)
        var replies: [String] = []
        session.begin()
        try await wait { session.status == .yourTurn }
        session.game.play(uci: "d1d5")
        XCTAssertTrue(session.message.contains("pawn"))
        try await wait {
            if let last = session.game.lastMove { replies.append(last.from.notation + last.to.notation) }
            return session.status == .yourTurn
        }
        XCTAssertTrue(replies.contains("c6d5"), "\(replies)")
    }

    func testCheckThatIsntMateSaysHowTheKingGetsOut() async throws {
        let session = session(BasicsCourse.lesson("mate")!, step: 0)
        session.begin()
        try await wait { session.status == .yourTurn }
        session.game.play(uci: "g1h1")
        XCTAssertTrue(session.message.contains("g8"), session.message)
    }

    func testStalemateIsNamed() async throws {
        let session = session(BasicsCourse.lesson("mate")!, step: 3)
        session.begin()
        try await wait { session.status == .yourTurn }
        session.game.play(uci: "f1f7")
        XCTAssertTrue(session.message.contains("Stalemate"), session.message)
        try await wait { session.status == .yourTurn }
        session.game.play(uci: "f1f8")
        XCTAssertEqual(session.status, .done)
    }

    /// The knight's star is for the knight, or a pawn would be praised for jumping.
    func testOnlyThePieceOfTheLessonCollectsItsStars() async throws {
        let session = session(BasicsCourse.lesson("knight")!, step: 1)
        session.begin()
        session.game.play(uci: "f2f3")
        XCTAssertEqual(session.status, .wrong)
        XCTAssertEqual(session.message, "That star is for your knight.")
        try await wait { session.status == .yourTurn }
        XCTAssertEqual(session.stars, ["f3"])
        await session.showMe()
        XCTAssertEqual(session.hint?.from, "g1")
        session.game.play(uci: "g1f3")
        XCTAssertEqual(session.status, .done)
    }

    func testShowMeDrawsAMoveThatHelps() async throws {
        for lesson in BasicsCourse.lessons {
            for (index, step) in lesson.steps.enumerated() where step.goal != .match && step.goal != .meet && !step.solution.contains(where: { $0.count == 2 }) {
                let session = session(lesson, step: index)
                session.begin()
                try await wait { session.status == .yourTurn }
                var presses = 0
                while session.status == .yourTurn, presses < 8 {
                    await session.showMe()
                    let hint = try XCTUnwrap(session.hint, "\(lesson.id) \(index)")
                    session.game.play(uci: hint.from + hint.to + (step.goal == .promote ? "q" : ""))
                    presses += 1
                }
                XCTAssertEqual(session.status, .done, "\(lesson.id) \(index)")
            }
        }
    }

    // MARK: - The little match

    func testTheLittleMatchAnswersAndIsRemembered() async throws {
        let session = session(BasicsCourse.lesson("match")!)
        var saved: [String] = []
        session.onMatchMoves = { saved = $0 }
        session.begin()
        XCTAssertLessThan(session.game.pieces.count, 16, "fewer pieces than a whole game")
        session.game.play(uci: "e2e4")
        try await wait { session.game.gameState.history.count == 2 && session.status == .yourTurn }
        XCTAssertEqual(saved.count, 2)
        let back = BasicsSession(lesson: session.lesson, matchMoves: saved, delay: .milliseconds(1))
        back.begin()
        XCTAssertEqual(back.game.gameState.fen, session.game.gameState.fen)
    }

    /// Black making the last move doesn't mean Black won.
    func testADrawByBlackIsntCalledCheckmate() async throws {
        let step = BasicsStep(say: "Win.", fen: "k1K5/7R/8/8/8/8/8/8 w - - 0 1", goal: .match, done: "Won.")
        let session = session(BasicsLesson(id: "test", title: "", summary: "", icon: "", steps: [step]))
        session.begin()
        session.game.play(uci: "h7a7")
        try await wait("the king takes the rook") { session.status == .tryAgain }
        XCTAssertFalse(session.message.contains("Checkmate"), session.message)
        XCTAssertTrue(session.message.contains("draw"), session.message)
    }

    /// Following "Show me" all the way always ends in checkmate.
    func testShowMeCanWinTheLittleMatch() async throws {
        let session = session(BasicsCourse.lesson("match")!)
        session.begin()
        var turns = 0
        while session.status != .done, turns < 60 {
            try await wait { session.status == .yourTurn || session.status == .done }
            guard session.status == .yourTurn else { break }
            await session.showMe()
            let hint = try XCTUnwrap(session.hint)
            if !session.game.play(uci: hint.from + hint.to) { session.game.choosePromotion(.queen) }
            turns += 1
        }
        XCTAssertEqual(session.status, .done, session.game.gameState.fen)
        XCTAssertEqual(session.game.result, .checkmate(winner: .white))
    }
}

/// Where the course is kept, and who is offered it.
final class BasicsProgressTests: XCTestCase {
    func testOnlySomeoneNewIsOfferedTheBasics() {
        for level in ChessLevel.allCases {
            var player = PlayerProgress()
            player.begin(as: level, pool: [])
            player.welcome(as: level)
            XCTAssertEqual(player.basics.isActive, level == .new)
        }
    }

    func testSayingYouKnowMoreEndsTheOfferOfBasics() {
        var player = PlayerProgress()
        player.begin(as: .new, pool: [])
        player.welcome(as: .new)
        player.change(level: .strong, pool: [])
        XCTAssertEqual(HomeStep.next(for: player, saved: []).node?.id, player.currentNode?.id)
    }

    func testAnUpdateDoesntPushAnyoneIntoTheBasics() throws {
        let old = try JSONDecoder().decode(PlayerProgress.self, from: Data(#"{"hasOnboarded":true,"chessLevel":"new","nodeStars":{}}"#.utf8))
        XCTAssertFalse(old.basics.isActive)
        XCTAssertEqual(HomeStep.next(for: old, saved: []).node?.id, "c1-ryan")
    }

    func testAPlaceSurvivesClosingTheApp() throws {
        var player = PlayerProgress()
        player.welcome(as: .new)
        player.basics.finish("board")
        player.basics.keep(lesson: "pawn", step: 2)
        let back = try JSONDecoder().decode(PlayerProgress.self, from: JSONEncoder().encode(player))
        XCTAssertEqual(back.basics.next?.id, "pawn")
        XCTAssertEqual(back.basics.step(in: "pawn"), 2)
        XCTAssertEqual(back.basics.step(in: "rook"), 0)
        XCTAssertEqual(back.basics.finishedCount, 1)
    }

    func testSkippingALessonMovesOnAndReplayingDoesntLosePlace() {
        var basics = BasicsProgress()
        basics.finish("board")
        basics.keep(lesson: "pawn", step: 1)
        basics.keep(lesson: "board", step: 1)
        XCTAssertEqual(basics.next?.id, "pawn")
        XCTAssertEqual(basics.step(in: "pawn"), 1, "looking back at a finished lesson keeps the place")
        BasicsCourse.lessons.forEach { basics.finish($0.id) }
        XCTAssertNil(basics.next)
        XCTAssertTrue(basics.isDone)
    }

    func testHomeOffersTheBasicsUntilTheyAreDoneOrSkipped() {
        var player = PlayerProgress()
        player.begin(as: .new, pool: [])
        player.welcome(as: .new)
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .basics(BasicsCourse.lessons[0], finished: 0))
        player.basics.finish("board")
        XCTAssertEqual(HomeStep.next(for: player, saved: []), .basics(BasicsCourse.lessons[1], finished: 1))
        var skipped = player
        skipped.basics.isActive = false
        XCTAssertEqual(HomeStep.next(for: skipped, saved: []).node?.id, "c1-ryan")
        player.beatenBots.insert("ryan")
        player.nodeStars["c1-ryan"] = 2
        XCTAssertEqual(HomeStep.next(for: player, saved: []).node?.id, "c1-puzzle1", "whoever beat Ryan is past it")
    }
}

/// The rules reference: a few words on each rule, and a board to try it on.
@MainActor
final class RulesTests: XCTestCase {
    func testTheSpecialRulesAreAllThere() {
        XCTAssertTrue(Set(RulesLibrary.topics.map(\.id)).isSuperset(of: ["castling", "en-passant", "promotion", "check", "checkmate", "stalemate", "draws", "values", "notation"]))
        for topic in RulesLibrary.topics { XCTAssertFalse(topic.points.isEmpty, topic.id) }
    }

    func testEveryExampleCanBePlayedAsOftenAsYouLike() async throws {
        for topic in RulesLibrary.topics {
            guard let lesson = topic.lesson else { continue }
            for index in lesson.steps.indices {
                let session = BasicsSession(lesson: lesson, step: index, delay: .milliseconds(1))
                for _ in 0..<2 {
                    XCTAssertEqual(session.status, .yourTurn)
                    lesson.steps[index].solution.forEach { session.game.play(uci: $0) }
                    XCTAssertEqual(session.status, .done, "\(topic.id) \(index)")
                    session.restartStep()
                }
            }
        }
    }
}
