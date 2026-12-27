import Observation
import SwiftUI

/// Where the player is. Screens ask it to open things, so any button can reach any place,
/// and it checks that the place is open first.
@MainActor
@Observable
final class AppRouter {
    enum Tab: String, CaseIterable, Hashable {
        case home, path, puzzles, profile
        var title: String { rawValue.capitalized }
    }

    /// Setup pages that sit inside the Home tab.
    enum HomePage { case main, passAndPlay, sparring, bosses }

    /// Things that take over the whole screen.
    enum Route: Identifiable {
        case botGame(BotDefinition, mode: BotGameMode, color: PieceColor, resuming: SavedGame?)
        case passAndPlay(PassAndPlaySetup, resuming: SavedGame?)
        case puzzleSet(PathNode)
        case drill(PathNode, DrillDefinition)
        case dailyPuzzle(id: String)
        case puzzleRun(PuzzleRun)
        case boss(BossDefinition, resuming: SavedGame?)
        /// Chess Basics, where the player left off.
        case basics

        var id: String {
            switch self {
            case .botGame(let bot, _, _, _): return "bot-\(bot.id)"
            case .passAndPlay: return "pass-and-play"
            case .puzzleSet(let node), .drill(let node, _): return node.id
            case .dailyPuzzle(let id): return "daily-\(id)"
            case .puzzleRun(let run): return "run-\(run.id)"
            case .boss(let boss, _): return boss.id
            case .basics: return "basics"
            }
        }

        /// The kind of saved game this one would take the place of.
        var saveMode: GameMode? {
            switch self {
            case .botGame(_, let mode, _, _): return mode.saveMode
            case .passAndPlay: return .passAndPlay
            case .boss: return .boss
            case .puzzleSet, .drill, .dailyPuzzle, .puzzleRun, .basics: return nil
            }
        }
    }

    var tab = Tab.home
    var homePage = HomePage.main
    var route: Route? {
        didSet { if route == nil { refreshSaves() } }
    }
    /// The opponent card floating over the path.
    var opponent: BotDefinition?
    var showsSettings = false
    /// The rival to pick first when sparring opens. Set after a loss, so help is one tap away.
    var sparringRival: String?

    private let shelf: GameShelf

    init(shelf: GameShelf = .standard) {
        self.shelf = shelf
        refreshSaves()
    }

    func open(_ tab: Tab) {
        if tab == .home { homePage = .main }
        self.tab = tab
    }

    // MARK: - Unfinished games

    /// Every unfinished game, the latest first.
    private(set) var saved: [SavedGame] = []

    func saved(_ mode: GameMode) -> SavedGame? { saved.first { $0.mode == mode } }

    /// Games save themselves as they go, so the list is read again whenever one closes.
    func refreshSaves() { saved = shelf.games }

    func abandon(_ game: SavedGame) {
        shelf.clear(game.mode)
        refreshSaves()
    }

    func resume(_ game: SavedGame) {
        opponent = nil
        replacement = nil
        switch game.mode {
        case .passAndPlay:
            if let setup = game.setup { route = .passAndPlay(setup, resuming: game) }
        case .boss:
            if let boss = game.boss { route = .boss(boss, resuming: game) }
        case .path, .practice:
            if let bot = game.bot { route = .botGame(bot, mode: game.mode == .path ? .path : .practice, color: game.playerColor, resuming: game) }
        }
    }

    /// A new game that would take the place of a saved one, waiting for the player's word.
    struct Replacement: Identifiable {
        let id = UUID()
        let route: Route
        let saved: SavedGame
    }
    var replacement: Replacement?

    /// Starts a new game, or asks first when an unfinished one of its kind is waiting.
    func start(_ new: Route) {
        if let mode = new.saveMode, let game = saved(mode) {
            replacement = Replacement(route: new, saved: game)
        } else {
            begin(new)
        }
    }

    func begin(_ new: Route) {
        opponent = nil
        route = new
    }

    /// Free practice against one rival, from the page after a loss.
    func spar(with bot: BotDefinition) {
        sparringRival = bot.id
        route = nil
        tab = .home
        homePage = .sparring
    }

    // MARK: - The path

    /// After the first pages: lessons for someone new, and for everyone else the rival their path starts with.
    func welcome(_ player: PlayerStore) {
        open(.home)
        if player.progress.basics.isActive { route = .basics } else { meetNextRival(for: player, on: .home) }
    }

    /// From the Basics to the first match, once the lesson is off the screen.
    /// Someone who skipped the lessons hasn't met Ryan yet, so his card comes first.
    func playRyan(for player: PlayerStore, hasMet: Bool) {
        route = nil
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            guard route == nil else { return }
            if let game = saved(.path), game.botID == BotRoster.rookieRyan.id { return resume(game) }
            guard hasMet else { return opponent = BotRoster.rookieRyan }
            challenge(BotRoster.rookieRyan, for: player)
        }
    }

    /// Shows the card of the next rival, if a rival is what comes next.
    private func meetNextRival(for player: PlayerStore, on expected: Tab) {
        guard let node = player.currentNode, node.botID != nil else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            guard tab == expected, route == nil else { return }
            open(node, for: player)
        }
    }

    func challenge(_ bot: BotDefinition, for player: PlayerStore) {
        guard player.progress.canChallenge(bot) else { return }
        start(.botGame(bot, mode: .path, color: PathData.playerColor(against: bot.id), resuming: nil))
    }

    func battle(_ boss: BossDefinition, for player: PlayerStore) {
        guard player.progress.canBattle(boss) else { return }
        start(.boss(boss, resuming: nil))
    }

    /// Opens a stop on the path. Locked ones stay shut, wherever they were asked for.
    func open(_ node: PathNode, for player: PlayerStore) {
        guard player.progress.isOpen(node) else { return }
        switch node.type {
        case .bot(let id): opponent = BotRoster.bot(withId: id)
        case .puzzles, .trophy: route = .puzzleSet(node)
        case .drill(let id): if let drill = DrillCatalog.drill(id: id) { route = .drill(node, drill) }
        }
    }

    /// Back to the path from a finished stop. Shows the next opponent if one is up.
    /// With the whole path done, Home says what's left.
    func continuePath(for player: PlayerStore) {
        route = nil
        guard player.currentNode != nil else { return open(.home) }
        open(.path)
        meetNextRival(for: player, on: .path)
    }
}
