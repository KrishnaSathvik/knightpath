import XCTest
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

/// Home and the map always show the way on, whatever else is lying around unfinished.
final class WayFindingTests: XCTestCase {
    private let sparring = SavedGame(mode: .practice, botID: "ryan", moves: ["e2e4", "e7e5"])
    private let ryan = SavedGame(mode: .path, botID: "ryan", moves: ["e2e4", "e7e5"])
    private let battle = SavedGame(mode: .boss, botID: BossRoster.theClock.id, moves: ["e2e4", "e7e5"])
    private let twoPlayers = SavedGame(mode: .passAndPlay, moves: ["e2e4", "e7e5"], setup: PassAndPlaySetup())

    private func node(_ id: String) throws -> PathNode { try XCTUnwrap(PathData.node(withId: id)) }

    private var pastRyan: PlayerProgress {
        var player = PlayerProgress()
        player.nodeStars["c1-ryan"] = 3
        player.beatenBots = ["ryan"]
        return player
    }

    func testACasualGameLeavesThePathOnHome() {
        for game in [sparring, twoPlayers] {
            XCTAssertEqual(HomeStep.next(for: PlayerProgress(), saved: [game]).node?.id, "c1-ryan", game.mode.rawValue)
        }
        var beginner = PlayerProgress()
        beginner.welcome(as: .new)
        XCTAssertEqual(HomeStep.next(for: beginner, saved: [sparring]), .basics(BasicsCourse.lessons[0], finished: 0))
    }

    func testAPathGameIsResumedEvenWhenACasualOneIsNewer() {
        XCTAssertEqual(HomeStep.next(for: PlayerProgress(), saved: [sparring, ryan]), .resume(ryan))
        XCTAssertEqual(HomeStep.next(for: PlayerProgress(), saved: [twoPlayers, battle]), .resume(battle))
    }

    /// Playing a beaten rival again is for fun, so it doesn't hide the next stop either.
    func testAReplayLeavesTheNextStopOnHome() {
        XCTAssertEqual(HomeStep.next(for: pastRyan, saved: [ryan]).node?.id, "c1-puzzle1")
    }

    func testWithThePathDoneAnyUnfinishedGameComesFirst() {
        var player = PlayerProgress()
        PathData.allNodes.forEach { player.nodeStars[$0.id] = 3 }
        XCTAssertEqual(HomeStep.next(for: player, saved: [sparring]), .resume(sparring))
    }

    func testALockedStopSaysWhatOpensIt() throws {
        let states = pastRyan.pathStates
        XCTAssertNil(PathRules.unlockText(for: try node("c1-ryan"), in: states))
        XCTAssertNil(PathRules.unlockText(for: try node("c1-puzzle1"), in: states))
        XCTAssertEqual(PathRules.unlockText(for: try node("c1-fiona"), in: states), "Finish the Forks puzzles to open this stop.")
        XCTAssertEqual(PathRules.unlockText(for: try node("c1-greg"), in: states), "3 stops to go. Next, finish the Forks puzzles.")
        XCTAssertEqual(PathRules.unlockText(for: try node("c1-trophy"), in: states), "5 stops to go. Next, finish the Forks puzzles.")
    }

    func testEveryKindOfStopCanBeTheOneInTheWay() throws {
        var player = PlayerProgress()
        for (index, node) in PathData.allNodes.enumerated().dropLast() {
            let text = try XCTUnwrap(PathRules.unlockText(for: PathData.allNodes[index + 1], in: player.pathStates))
            XCTAssertTrue(text.hasSuffix("to open this stop."), text)
            switch node.type {
            case .bot: XCTAssertTrue(text.hasPrefix("Beat \(node.title)"), text)
            case .puzzles, .drill: XCTAssertTrue(text.contains(node.title), text)
            case .trophy: XCTAssertTrue(text.contains("trophy"), text)
            }
            player.nodeStars[node.id] = 1
        }
    }
}
