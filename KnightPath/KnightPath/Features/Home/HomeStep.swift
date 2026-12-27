import Foundation

/// The one thing Home offers to play. Works from the same path rules as the map, so the two always agree.
enum HomeStep: Equatable {
    case resume(SavedGame)
    /// Someone new to chess, on their way to the first rival.
    case basics(BasicsLesson, finished: Int)
    case rival(PathNode, BotDefinition)
    /// A puzzle stop that opens with a guided puzzle for a new idea.
    case lesson(PathNode)
    case puzzles(PathNode, solved: Int, total: Int)
    case drill(PathNode, isUnderway: Bool)
    /// The path is finished, and this boss isn't beaten or still has stars to win.
    case boss(BossDefinition)
    /// The path is finished, and this stop still has stars to win.
    case replay(PathNode, stars: Int)
    /// The path and the bosses are finished, with every star.
    case practice

    static func next(for player: PlayerProgress, saved: [SavedGame]) -> HomeStep {
        if let game = saved.first(where: { leads(player, $0) }) { return .resume(game) }
        if player.basics.isActive, !player.beatenBots.contains(BotRoster.rookieRyan.id), let lesson = player.basics.next {
            return .basics(lesson, finished: player.basics.finishedCount)
        }
        guard let node = player.currentNode else {
            // Someone new comes before anything played again.
            if let boss = BossRoster.all.first(where: { !player.beatenBosses.contains($0.id) }) { return .boss(boss) }
            let weakest = PathData.allNodes.map { ($0, player.nodeStars[$0.id] ?? 0) }.min { $0.1 < $1.1 }
            if let (node, stars) = weakest, stars < 3 { return .replay(node, stars: stars) }
            if let boss = BossRoster.all.first(where: { player.stars(against: $0) < 3 }) { return .boss(boss) }
            return .practice
        }
        switch node.type {
        case .bot(let id): return BotRoster.bot(withId: id).map { .rival(node, $0) } ?? .practice
        case .drill: return .drill(node, isUnderway: player.drillPlaces[node.id]?.isUnderway ?? false)
        case .trophy: return puzzles(node, count: 5, player)
        case .puzzles(_, let themes, let count):
            let hasLesson = player.puzzleStops[node.id].map { !$0.lessons.isEmpty }
                ?? themes.contains { theme in PuzzleLesson.all.contains { $0.theme == theme } }
            return hasLesson ? .lesson(node) : puzzles(node, count: count, player)
        }
    }

    /// Whether an unfinished game is the next thing to play. While there's a path to walk, sparring, two-player matches
    /// and replays wait to one side.
    private static func leads(_ player: PlayerProgress, _ game: SavedGame) -> Bool {
        guard let next = player.currentNode else { return true }
        switch game.mode {
        case .boss: return true
        case .path: return next.botID == game.botID || !player.beatenBots.contains(game.botID)
        case .practice, .passAndPlay: return false
        }
    }

    private static func puzzles(_ node: PathNode, count: Int, _ player: PlayerProgress) -> HomeStep {
        let stop = player.puzzleStops[node.id]
        return .puzzles(node, solved: stop?.index ?? 0, total: stop.map(\.ids.count).flatMap { $0 > 0 ? $0 : nil } ?? count)
    }

    /// The stop this step opens, when it's one on the path.
    var node: PathNode? {
        switch self {
        case .rival(let node, _), .lesson(let node), .puzzles(let node, _, _), .drill(let node, _), .replay(let node, _): return node
        case .resume, .basics, .boss, .practice: return nil
        }
    }

    /// The words on the button.
    var action: String {
        switch self {
        case .resume: return "Resume Game"
        case .basics(_, let finished): return finished == 0 ? "Start Learning" : "Continue Learning"
        case .rival(_, let bot): return "Play \(bot.shortName)"
        case .lesson: return "Start Lesson"
        case .puzzles: return "Solve Puzzles"
        case .drill(_, let isUnderway): return isUnderway ? "Continue Practice" : "Start Practice"
        case .boss(let boss): return "Battle \(boss.bot.shortName)"
        case .replay: return "Replay for Stars"
        case .practice: return "Spar with a Rival"
        }
    }
}
