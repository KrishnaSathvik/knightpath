#if DEBUG
import ChessKit
import Foundation

/// Opens the app on one screen with sample progress, for screenshots:
/// `xcrun simctl launch booted <bundle id> -demo victory`. Not in release builds.
enum DemoScreen: String, CaseIterable {
    case splash, onboarding, home, path, opponent, game, victory, puzzles, puzzle, passplay, match, practice, profile, drill

    @MainActor static var requested: DemoScreen? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-demo"), arguments.indices.contains(flag + 1) else { return nil }
        return DemoScreen(rawValue: arguments[flag + 1])
    }

    @MainActor var player: PlayerStore {
        var sample = PlayerProgress()
        sample.level = 7
        sample.xp = 624
        sample.coins = 1250
        sample.gamesPlayed = 142
        sample.wins = 82
        sample.puzzlesSolved = 34
        sample.recentAccuracy = [0.62, 0.71, 0.69, 0.83, 0.76, 0.84]
        sample.hasOnboarded = self != .splash && self != .onboarding
        let finished: [String: Int] = self == .home
            ? ["c1-ryan": 3, "c1-puzzle1": 3, "c1-fiona": 2, "c1-drill1": 3, "c1-greg": 2, "c1-puzzle2": 3, "c1-trophy": 3,
               "c2-castle": 2, "c2-puzzle1": 3, "c2-gwen": 2, "c2-drill1": 2]
            : ["c1-ryan": 3, "c1-puzzle1": 3, "c1-fiona": 3, "c1-drill1": 3]
        sample.nodeStars = finished
        sample.beatenBots = Set(finished.keys.compactMap { id in PathData.allNodes.first { $0.id == id }?.botID })
        sample.badges = [.firstVictory, .weekStreak, .chapterOne]
        if self == .victory {
            // Nothing else to announce, so the picture shows the report itself.
            sample.xp = 40
            sample.badges = Set(BadgeKind.allCases)
        }
        let pool = PuzzleCatalog.all, today = PlayerStore.today
        for day in (today - 12)...today {
            sample.daily.refresh(today: day, pool: pool)
            for id in sample.daily.puzzleIDs.prefix(day == today ? 3 : 5) { sample.daily.solve(id) }
        }
        sample.daily.addFreeze()
        sample.daily.addFreeze()
        return PlayerStore(progress: sample)
    }

    @MainActor var router: AppRouter {
        let router = AppRouter()
        switch self {
        case .splash, .onboarding, .home: break
        case .path: router.tab = .path
        case .opponent:
            router.tab = .path
            router.opponent = BotRoster.greedyGreg
        case .game: router.route = .botGame(BotRoster.greedyGreg, mode: .path, color: .white, resuming: Self.midGame)
        case .victory: router.route = .botGame(BotRoster.greedyGreg, mode: .path, color: .white, resuming: Self.won)
        case .puzzles: router.tab = .puzzles
        case .puzzle:
            router.tab = .puzzles
            if let id = player.daily.puzzleIDs.dropFirst(3).first { router.route = .dailyPuzzle(id: id) }
        case .passplay: router.homePage = .passAndPlay
        case .match: router.route = .passAndPlay(PassAndPlaySetup())
        case .practice: router.homePage = .practice
        case .profile: router.tab = .profile
        case .drill: if let node = PathData.allNodes.first(where: { $0.id == "c1-drill1" }) { router.open(node) }
        }
        return router
    }

    /// The knight held up in the game picture.
    static var posedSquare: Square? { Square.fromUCI("c3") }

    private static let midGame = SavedGame(
        botID: "greg", playerColor: .white,
        moves: ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "d2d4", "e5d4", "e1g1", "f6e4", "f1e1", "d7d5", "c4d5", "d8d5", "b1c3", "d5a5"],
        hintsUsed: 0, reviews: [], secondsUsed: [94, 71]
    )

    /// Ends in mate, so the report opens by itself.
    private static let won = SavedGame(
        botID: "greg", playerColor: .white,
        moves: ["e2e4", "e7e5", "g1f3", "d7d6", "f1c4", "c8g4", "b1c3", "g7g6", "f3e5", "g4d1", "c4f7", "e8e7", "c3d5"],
        hintsUsed: 0,
        reviews: [
            MoveReview(ply: 1, notation: "e4", uci: "e2e4", bestNotation: "e4", bestUCI: "e2e4",
                       fenBefore: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", chanceBefore: 53, chanceAfter: 53, wasCheckmate: false),
            MoveReview(ply: 7, notation: "Nc3", uci: "b1c3", bestNotation: "h3", bestUCI: "h2h3",
                       fenBefore: "rn1qkbnr/ppp2ppp/3p4/4p3/2B1P1b1/5N2/PPPP1PPP/RNBQK2R w KQkq - 2 4", chanceBefore: 64, chanceAfter: 55, wasCheckmate: false),
            MoveReview(ply: 9, notation: "Nxe5", uci: "f3e5", bestNotation: "Nxe5", bestUCI: "f3e5",
                       fenBefore: "rn1qkbnr/ppp2p1p/3p2p1/4p3/2B1P1b1/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 0 5", chanceBefore: 88, chanceAfter: 88, wasCheckmate: false),
            MoveReview(ply: 11, notation: "Bxf7+", uci: "c4f7", bestNotation: "Bxf7+", bestUCI: "c4f7",
                       fenBefore: "rn1qkbnr/ppp2p1p/3p2p1/4N3/2B1P3/2N5/PPPP1PPP/R1BbK2R w KQkq - 0 6", chanceBefore: 95, chanceAfter: 95, wasCheckmate: false),
            MoveReview(ply: 13, notation: "Nd5#", uci: "c3d5", bestNotation: "Nd5#", bestUCI: "c3d5",
                       fenBefore: "rn1q1bnr/ppp1kB1p/3p2p1/4N3/4P3/2N5/PPPP1PPP/R1BbK2R w KQ - 1 7", chanceBefore: 100, chanceAfter: 100, wasCheckmate: true)
        ],
        secondsUsed: [112, 84]
    )
}
#endif
