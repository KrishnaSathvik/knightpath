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

extension PuzzleTheme {
    /// The ideas to practice, in the order the path teaches them.
    static let ideas: [PuzzleTheme] = [.fork, .mateIn1, .pin, .skewer, .discoveredAttack, .mateIn2, .backRankMate, .endgame]

    /// The idea's name on a button.
    var idea: String {
        switch self {
        case .fork: return "Forks"
        case .pin: return "Pins"
        case .skewer: return "Skewers"
        case .mateIn1: return "Mate in 1"
        case .mateIn2: return "Mate in 2"
        case .mate: return "Checkmates"
        case .discoveredAttack: return "Surprise Attacks"
        case .backRankMate: return "Back-Rank Mates"
        case .endgame: return "Endgames"
        case .mixed: return "A Bit of Everything"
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
    /// The one stop to play next, on the map and on Home.
    case current
    /// Reached already, but an earlier stop is up first. Happens when the player picks an easier level later on.
    case open
    /// Finished, or skipped at the start, which leaves no stars.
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

    /// The name under its place on the map.
    var shortTitle: String {
        let name = botID.flatMap(BotRoster.bot(withId:))?.shortName ?? title
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    /// What finishing it takes, as an order.
    var task: String {
        switch type {
        case .bot: return "Beat \(title)"
        case .puzzles: return "Finish the \(title) puzzles"
        case .drill: return "Pass the \(title) drill"
        case .trophy: return "Win the Chapter \(PathData.chapter(ofNode: id)?.id ?? 1) trophy"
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

    /// The player has White against everyone in chapter 1, and learns the other side from chapter 2.
    static func playerColor(against botID: String) -> PieceColor { ["gwen", "sofia"].contains(botID) ? .black : .white }

    static func node(withId id: String) -> PathNode? { allNodes.first { $0.id == id } }

    /// How far along the path a stop is. No stop means the very beginning.
    static func index(of id: String?) -> Int { id.flatMap { id in allNodes.firstIndex { $0.id == id } } ?? 0 }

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

/// How much chess the player knows, asked once. It decides where on the path they start.
enum ChessLevel: String, CaseIterable, Codable, Sendable {
    case new, rules, regular, strong

    var title: String {
        switch self {
        case .new: return "I'm new to chess"
        case .rules: return "I know the rules"
        case .regular: return "I play now and then"
        case .strong: return "I'm a strong player"
        }
    }

    var detail: String {
        switch self {
        case .new: return "Learn every move, then play Rookie Ryan"
        case .rules: return "Start against Fast Fiona"
        case .regular: return "Start at chapter 2, against Castle King"
        case .strong: return "Start at chapter 3, against Sofia"
        }
    }

    /// The stop the path opens at. Nil is the first one.
    var startNode: String? {
        switch self {
        case .new: return nil
        case .rules: return "c1-fiona"
        case .regular: return "c2-castle"
        case .strong: return "c3-sofia"
        }
    }

    /// How hard the first daily puzzles are.
    var puzzleRating: Int {
        switch self {
        case .new: return 600
        case .rules: return 800
        case .regular: return 1000
        case .strong: return 1300
        }
    }
}

/// Which stops are open, and which one is next. Every screen asks here, so Home and the map always agree.
/// One rule: finish a stop to open the next, across chapters. Stops before `start` were skipped: open, with no stars yet.
/// `from` is where to look for the next stop, when the player has gone back to an easier level.
enum PathRules {
    static func states(stars: [String: Int], start: String? = nil, from: String? = nil) -> [String: NodeState] {
        let nodes = PathData.allNodes
        let skipped = PathData.index(of: start)
        func isFinished(_ index: Int) -> Bool { (stars[nodes[index].id] ?? 0) > 0 }
        // The furthest stop that's open, and the one to play next, which is never past it.
        let furthest = nodes.indices.first { $0 >= skipped && !isFinished($0) }
        let next = nodes.indices.first { $0 >= min(PathData.index(of: from ?? start), skipped) && !isFinished($0) }
        var states: [String: NodeState] = [:]
        for (index, node) in nodes.enumerated() {
            if isFinished(index) {
                states[node.id] = .done(stars: stars[node.id] ?? 0)
            } else if index == next {
                states[node.id] = .current
            } else if index < skipped {
                states[node.id] = .done(stars: 0)
            } else {
                states[node.id] = index == furthest ? .open : .locked
            }
        }
        return states
    }

    static func currentNode(stars: [String: Int], start: String? = nil, from: String? = nil) -> PathNode? {
        let states = states(stars: stars, start: start, from: from)
        return PathData.allNodes.first { states[$0.id] == .current }
    }

    /// What opens a locked stop, for the player who presses it. Nil when it's open.
    static func unlockText(for node: PathNode, in states: [String: NodeState]) -> String? {
        let nodes = PathData.allNodes
        guard states[node.id] == .locked, let index = nodes.firstIndex(of: node) else { return nil }
        let left = nodes[..<index].filter { [.locked, .current, .open].contains(states[$0.id] ?? .locked) }
        guard let first = left.first else { return nil }
        return left.count == 1 ? "\(first.task) to open this stop." : "\(left.count) stops to go. Next, \(first.task.prefix(1).lowercased() + first.task.dropFirst())."
    }

    /// Stops behind the player, which is what opens the bosses.
    static func stopsPassed(stars: [String: Int], start: String? = nil) -> Int {
        let skipped = PathData.index(of: start)
        return PathData.allNodes.enumerated().filter { $0.offset < skipped || (stars[$0.element.id] ?? 0) > 0 }.count
    }

    /// Opponents open for practice: everyone met so far, plus the one you're facing.
    static func practiceBots(stars: [String: Int], start: String? = nil) -> [BotDefinition] {
        let states = states(stars: stars, start: start)
        return BotRoster.all.filter { bot in
            PathData.nodeID(forBot: bot.id).flatMap { states[$0]?.isOpen } ?? false
        }
    }
}
