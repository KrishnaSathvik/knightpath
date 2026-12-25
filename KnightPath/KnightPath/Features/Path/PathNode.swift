import Foundation

enum PuzzleTheme: String, Codable, Sendable {
    case fork, pin, skewer, mateIn1, mateIn2, mate, discoveredAttack, backRankMate, endgame, mixed

    /// The job, in plain words.
    var task: String {
        switch self {
        case .fork: return "Find the fork"
        case .pin: return "Pin the piece"
        case .skewer: return "Skewer it"
        case .mateIn1: return "Mate in 1"
        case .mateIn2: return "Mate in 2"
        case .mate: return "Checkmate"
        case .discoveredAttack: return "Discovered attack"
        case .backRankMate: return "Back-rank mate"
        case .endgame: return "Win the endgame"
        case .mixed: return "Find the best move"
        }
    }
}

enum NodeType: Equatable, Sendable {
    case bot(id: String)
    case puzzles(title: String, themes: [PuzzleTheme], count: Int)
    case drill(id: String)
    case trophy
}

enum NodeState: Equatable, Sendable {
    case locked
    case current
    case done(stars: Int)

    var isOpen: Bool { self != .locked }
    var stars: Int {
        if case .done(let stars) = self { return stars }
        return 0
    }
}

struct PathNode: Identifiable, Equatable, Sendable {
    let id: String
    let type: NodeType

    var title: String {
        switch type {
        case .bot(let id): return BotRoster.bot(withId: id)?.name ?? "Opponent"
        case .puzzles(let title, _, _): return title
        case .drill(let id): return DrillCatalog.drill(id: id)?.title ?? "Drill"
        case .trophy: return "Chapter Trophy"
        }
    }

    var botID: String? {
        if case .bot(let id) = type { return id }
        return nil
    }
}

struct Chapter: Identifiable, Sendable {
    let id: Int
    let name: String
    let nodes: [PathNode]
}

enum PathData {
    static let chapters: [Chapter] = [
        Chapter(id: 1, name: "First Steps", nodes: [
            PathNode(id: "c1-ryan", type: .bot(id: "ryan")),
            PathNode(id: "c1-puzzle1", type: .puzzles(title: "Forks", themes: [.fork], count: 3)),
            PathNode(id: "c1-fiona", type: .bot(id: "fiona")),
            PathNode(id: "c1-drill1", type: .drill(id: "checkmate-basic")),
            PathNode(id: "c1-greg", type: .bot(id: "greg")),
            PathNode(id: "c1-puzzle2", type: .puzzles(title: "Quick Mates", themes: [.mateIn1], count: 3)),
            PathNode(id: "c1-trophy", type: .trophy)
        ]),
        Chapter(id: 2, name: "Castle Walls", nodes: [
            PathNode(id: "c2-castle", type: .bot(id: "castle-king")),
            PathNode(id: "c2-puzzle1", type: .puzzles(title: "Pins & Skewers", themes: [.pin, .skewer], count: 3)),
            PathNode(id: "c2-gwen", type: .bot(id: "gwen")),
            PathNode(id: "c2-drill1", type: .drill(id: "endgame-pawns")),
            PathNode(id: "c2-tara", type: .bot(id: "tara")),
            PathNode(id: "c2-puzzle2", type: .puzzles(title: "Surprise Attacks", themes: [.discoveredAttack], count: 3)),
            PathNode(id: "c2-trophy", type: .trophy)
        ]),
        Chapter(id: 3, name: "The Crown", nodes: [
            PathNode(id: "c3-sofia", type: .bot(id: "sofia")),
            PathNode(id: "c3-drill1", type: .drill(id: "tactical-sequence")),
            PathNode(id: "c3-eli", type: .bot(id: "eli")),
            PathNode(id: "c3-puzzle1", type: .puzzles(title: "Mate in 2", themes: [.mateIn2], count: 3)),
            PathNode(id: "c3-grandmaster", type: .bot(id: "grandmaster")),
            PathNode(id: "c3-trophy", type: .trophy)
        ])
    ]

    static var allNodes: [PathNode] { chapters.flatMap(\.nodes) }

    static func nodeID(forBot botID: String) -> String? {
        allNodes.first { $0.botID == botID }?.id
    }

    static func chapter(ofNode id: String) -> Chapter? {
        chapters.first { chapter in chapter.nodes.contains { $0.id == id } }
    }

    /// The trophy mixes everything its chapter taught.
    static func trophyThemes(chapter: Int) -> [PuzzleTheme] {
        let themes = chapters.first { $0.id == chapter }?.nodes.flatMap { node -> [PuzzleTheme] in
            if case .puzzles(_, let themes, _) = node.type { return themes }
            return []
        } ?? []
        return themes.isEmpty ? [.mixed] : themes
    }
}

/// Which stops are open. One rule: finish a stop to open the next, across chapters.
enum PathRules {
    static func states(stars: [String: Int], chapters: [Chapter] = PathData.chapters) -> [String: NodeState] {
        var states: [String: NodeState] = [:]
        var open = true
        for node in chapters.flatMap(\.nodes) {
            if let earned = stars[node.id], earned > 0 {
                states[node.id] = .done(stars: earned)
            } else {
                states[node.id] = open ? .current : .locked
                open = false
            }
        }
        return states
    }

    static func currentNode(stars: [String: Int]) -> PathNode? {
        PathData.allNodes.first { (stars[$0.id] ?? 0) == 0 }
    }

    /// The next opponent to face, or the last one when the path is finished.
    static func nextBot(stars: [String: Int]) -> BotDefinition {
        let node = PathData.allNodes.first { $0.botID != nil && (stars[$0.id] ?? 0) == 0 }
        return node?.botID.flatMap(BotRoster.bot(withId:)) ?? BotRoster.theGrandmaster
    }

    /// Opponents open for practice: everyone met so far, plus the one you're facing.
    static func practiceBots(stars: [String: Int]) -> [BotDefinition] {
        let states = states(stars: stars)
        return BotRoster.all.filter { bot in
            PathData.nodeID(forBot: bot.id).flatMap { states[$0]?.isOpen } ?? false
        }
    }
}
