#if DEBUG
import ChessKit
import SwiftUI

/// Opens the app on one screen with sample progress, for screenshots:
/// `xcrun simctl launch booted <bundle id> -demo victory`. Not in release builds.
enum DemoScreen: String, CaseIterable {
    case splash, onboarding, home, path, opponent, game, victory, puzzles, puzzle, passplay, match, practice, profile, drill, defeat, cast,
         levels, lesson, bosses, clock, hoarder, review, run, alldone, clockwon, clocklost, hoarderwon, kingwalk,
         settings, resume, finished, returned, frozen,
         history, nohistory, savedgame, editprofile

    @MainActor static var requested: DemoScreen? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-demo"), arguments.indices.contains(flag + 1) else { return nil }
        return DemoScreen(rawValue: arguments[flag + 1])
    }

    /// `-bot <id>` puts another opponent on the screen, with everyone before them beaten.
    @MainActor static var bot: BotDefinition? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-bot"), arguments.indices.contains(flag + 1) else { return nil }
        return BotRoster.bot(withId: arguments[flag + 1])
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
        sample.hasOnboarded = self != .splash && self != .onboarding && self != .levels
        let earlier = Self.bot.map { bot in PathData.allNodes.prefix { $0.botID != bot.id } }
        let finished: [String: Int] = if let earlier {
            Dictionary(uniqueKeysWithValues: earlier.map { ($0.id, 3) })
        } else if self == .home {
            ["c1-ryan": 3, "c1-puzzle1": 3, "c1-fiona": 2, "c1-drill1": 3, "c1-greg": 2, "c1-puzzle2": 3, "c1-trophy": 3,
               "c2-castle": 2, "c2-puzzle1": 3, "c2-gwen": 2, "c2-drill1": 2]
        } else {
            ["c1-ryan": 3, "c1-puzzle1": 3, "c1-fiona": 3, "c1-drill1": 3]
        }
        sample.nodeStars = finished
        if self == .finished { PathData.allNodes.forEach { sample.nodeStars[$0.id] = $0.id == "c2-gwen" ? 2 : 3 } }
        if self == .lesson { ["c1-greg", "c1-puzzle2", "c1-trophy", "c2-castle"].forEach { sample.nodeStars[$0] = 2 } }
        // Not played yet, so it opens with the practice run.
        if self == .drill { sample.nodeStars["c1-drill1"] = nil }
        if self == .practice || self == .puzzles || self == .alldone { sample.missedPuzzles = PuzzleCatalog.all.prefix(3).map(\.id) }
        sample.beatenBots = Set(finished.keys.compactMap { id in PathData.allNodes.first { $0.id == id }?.botID })
        if self == .editprofile || self == .savedgame { sample.rename(to: "Robin", avatar: .queen) }
        sample.badges = [.firstVictory, .weekStreak, .chapterOne]
        if self == .victory || self == .defeat {
            // Nothing else to announce, so the picture shows the report itself.
            sample.xp = 40
            sample.badges = Set(BadgeKind.allCases)
        }
        let pool = PuzzleCatalog.all, today = PlayerStore.today
        for day in (today - 12)...today {
            sample.daily.refresh(today: day, pool: pool)
            for id in sample.daily.puzzleIDs.prefix(day == today && self != .alldone ? 3 : 5) { sample.daily.solve(id) }
        }
        sample.daily.addFreeze()
        sample.daily.addFreeze()
        if self == .returned { sample.streakNews = .ended(days: 13) }
        if self == .frozen { sample.streakNews = .saved(days: 13, freezes: 1) }
        return PlayerStore(progress: sample)
    }

    /// A few finished games of every kind.
    @MainActor var history: GameHistory {
        let history = GameHistory.inMemory()
        guard self != .nohistory else { return history }
        func add(_ hoursAgo: Double, _ mode: GameMode, _ bot: BotDefinition?, _ ending: GameResult, _ game: SavedGame, setup: PassAndPlaySetup? = nil,
                 stars: Int? = nil, accuracy: Double? = nil) {
            history.add(GameRecord(
                summary: GameSummary(playedAt: Date(timeIntervalSinceNow: -hoursAgo * 3600), mode: mode, rivalID: bot?.id ?? "", rivalName: bot?.name ?? "",
                                     rivalArt: bot?.artID ?? "", setup: setup, playerColor: game.playerColor, ending: ending.code,
                                     halfMoves: game.moves.count, accuracy: accuracy, stars: stars),
                details: GameRecord.Details(moves: game.moves, reviews: game.reviews)
            ))
        }
        add(1, .path, BotRoster.greedyGreg, .checkmate(winner: .white), Self.won, stars: 3, accuracy: 0.91)
        add(3, .passAndPlay, nil, .timeout(winner: .black), Self.midGame, setup: PassAndPlaySetup(white: "Maya", black: "Leo"))
        add(26, .boss, BossRoster.theClock.bot, .outOfMoves(winner: .black), Self.midGame, accuracy: 0.64)
        add(28, .practice, BotRoster.fastFiona, .draw(.repetition), Self.midGame, accuracy: 0.72)
        add(75, .path, BotRoster.greedyGreg, .checkmate(winner: .white), Self.lost, accuracy: 0.47)
        add(76, .path, BotRoster.fastFiona, .checkmate(winner: .white), Self.won, stars: 2, accuracy: 0.8)
        return history
    }

    @MainActor var router: AppRouter {
        let shelf = GameShelf.standard
        GameMode.allCases.forEach(shelf.clear)
        if self == .resume { shelf.save(Self.midGame) }
        let router = AppRouter(shelf: shelf)
        let bot = Self.bot ?? BotRoster.greedyGreg
        switch self {
        case .splash, .onboarding, .home, .cast, .levels, .resume, .finished, .returned, .frozen: break
        case .settings: router.showsSettings = true
        case .kingwalk: router.route = .boss(Self.staged(BossRoster.theHoarder, moves: nil, fen: "4k3/8/8/8/8/8/r7/4K2R w - - 0 1"), resuming: nil)
        case .lesson:
            router.tab = .path
            if let node = PathData.allNodes.first(where: { $0.id == "c2-puzzle1" }) { router.open(node, for: player) }
        case .bosses: router.homePage = .bosses
        case .clock: router.route = .boss(BossRoster.theClock, resuming: nil)
        case .hoarder: router.route = .boss(BossRoster.theHoarder, resuming: nil)
        case .alldone: router.tab = .puzzles
        case .clockwon: router.route = .boss(Self.staged(BossRoster.theClock, moves: 1), resuming: nil)
        case .clocklost: router.route = .boss(Self.staged(BossRoster.theClock, moves: 1), resuming: nil)
        case .hoarderwon: router.route = .boss(Self.staged(BossRoster.theHoarder, moves: nil), resuming: nil)
        case .run: router.route = .puzzleRun(.idea(.fork))
        case .review: router.route = .botGame(bot, mode: .path, color: .white, resuming: Self.won)
        case .path: router.tab = .path
        case .opponent:
            router.tab = .path
            router.opponent = bot
        case .game: router.route = .botGame(bot, mode: .path, color: .white, resuming: Self.midGame)
        case .victory: router.route = .botGame(bot, mode: .path, color: .white, resuming: Self.won)
        case .defeat: router.route = .botGame(bot, mode: .path, color: .black, resuming: Self.lost)
        case .puzzles: router.tab = .puzzles
        case .puzzle:
            router.tab = .puzzles
            if let id = player.daily.puzzleIDs.dropFirst(3).first { router.route = .dailyPuzzle(id: id) }
        case .passplay: router.homePage = .passAndPlay
        case .match: router.route = .passAndPlay(PassAndPlaySetup(white: "Maya", black: "Leo"), resuming: nil)
        case .practice: router.homePage = .sparring
        case .profile, .history, .nohistory, .savedgame, .editprofile: router.tab = .profile
        case .drill: if let node = PathData.allNodes.first(where: { $0.id == "c1-drill1" }) { router.open(node, for: player) }
        }
        return router
    }

    /// A battle one move from its end: Ra8 mates, anything else runs the clock out.
    private static func staged(_ boss: BossDefinition, moves: Int?, fen: String = "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1") -> BossDefinition {
        var copy = boss
        copy.startFEN = fen
        copy.moveLimit = moves
        return copy
    }

    /// The knight held up in the game picture.
    static var posedSquare: Square? { Square.fromUCI("c3") }

    private static let midGame = SavedGame(
        botID: "greg", playerColor: .white,
        moves: ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "d2d4", "e5d4", "e1g1", "f6e4", "f1e1", "d7d5", "c4d5", "d8d5", "b1c3", "d5a5"],
        hintsUsed: 0, reviews: [], secondsUsed: [94, 71]
    )

    /// The same game from the other side of the board.
    private static let lost = SavedGame(
        botID: "greg", playerColor: .black, moves: won.moves, hintsUsed: 0,
        reviews: [
            MoveReview(ply: 2, notation: "e5", uci: "e7e5", bestNotation: "e5", bestUCI: "e7e5",
                       fenBefore: "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1", chanceBefore: 47, chanceAfter: 47, wasCheckmate: false),
            MoveReview(ply: 10, notation: "Bxd1", uci: "g4d1", bestNotation: "dxe5", bestUCI: "d6e5",
                       fenBefore: "rn1qkbnr/ppp2p1p/3p2p1/4N3/2B1P1b1/2N5/PPPP1PPP/R1BQK2R b KQkq - 0 5", chanceBefore: 20, chanceAfter: 0, wasCheckmate: false)
        ],
        secondsUsed: [84, 112]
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

/// Every character picture as the app draws it, on one page.
struct CastPage: View {
    private let pathy = ["pathy-cheer", "pathy-think", "pathy-wince"]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(BotRoster.all + BossRoster.all.map(\.bot), id: \.id) { bot in
                row(BotMood.allCases.map(bot.picture))
            }
            row(pathy)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KPColor.Background.lavender)
    }

    private func row(_ names: [String]) -> some View {
        HStack(spacing: 4) {
            ForEach(names, id: \.self) { name in
                AssetPlaceholder(name, systemIcon: "person.fill").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}
#endif
