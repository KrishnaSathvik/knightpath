import Observation
import SwiftUI

/// Where the player is. Screens ask it to open things, so any button can reach any place.
@MainActor
@Observable
final class AppRouter {
    enum Tab: String, CaseIterable, Hashable {
        case home, path, puzzles, profile
        var title: String { rawValue.capitalized }
    }

    /// Setup pages that sit inside the Home tab.
    enum HomePage { case main, passAndPlay, practice, bosses }

    /// Things that take over the whole screen.
    enum Route: Identifiable {
        case botGame(BotDefinition, mode: BotGameMode, color: PieceColor, resuming: SavedGame?)
        case passAndPlay(PassAndPlaySetup)
        case puzzleSet(PathNode)
        case drill(PathNode, DrillDefinition)
        case dailyPuzzle(id: String)
        case puzzleRun(PuzzleRun)
        case boss(BossDefinition)

        var id: String {
            switch self {
            case .botGame(let bot, _, _, _): return "bot-\(bot.id)"
            case .passAndPlay: return "pass-and-play"
            case .puzzleSet(let node), .drill(let node, _): return node.id
            case .dailyPuzzle(let id): return "daily-\(id)"
            case .puzzleRun(let run): return "run-\(run.id)"
            case .boss(let boss): return boss.id
            }
        }
    }

    var tab = Tab.home
    var homePage = HomePage.main
    var route: Route?
    /// The opponent card floating over the path.
    var opponent: BotDefinition?

    func open(_ tab: Tab) {
        if tab == .home { homePage = .main }
        self.tab = tab
    }

    /// A new path game that would take the place of a saved one, waiting for the player's word.
    struct Replacement {
        let newBot: BotDefinition
        let saved: SavedGame
        let savedBot: BotDefinition
    }
    var replacement: Replacement?

    func challenge(_ bot: BotDefinition) {
        if let saved = SavedGame.load(), let savedBot = BotRoster.bot(withId: saved.botID) {
            replacement = Replacement(newBot: bot, saved: saved, savedBot: savedBot)
        } else {
            begin(bot)
        }
    }

    func begin(_ bot: BotDefinition) {
        opponent = nil
        route = .botGame(bot, mode: .path, color: PathData.playerColor(against: bot.id), resuming: nil)
    }

    func resume(_ saved: SavedGame, with bot: BotDefinition) {
        opponent = nil
        route = .botGame(bot, mode: .path, color: saved.playerColor, resuming: saved)
    }

    /// Opens a stop on the path.
    func open(_ node: PathNode) {
        switch node.type {
        case .bot(let id): opponent = BotRoster.bot(withId: id)
        case .puzzles, .trophy: route = .puzzleSet(node)
        case .drill(let id): if let drill = DrillCatalog.drill(id: id) { route = .drill(node, drill) }
        }
    }

    /// Back to the path from a finished stop. Shows the next opponent if one is up.
    func continuePath(to node: PathNode?) {
        route = nil
        open(.path)
        guard let node, node.botID != nil else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            open(node)
        }
    }
}
