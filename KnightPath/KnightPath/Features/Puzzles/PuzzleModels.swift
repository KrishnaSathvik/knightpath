import Foundation

struct PuzzleCatalogFile: Codable {
    let version: Int
    let source: String
    let puzzles: [PuzzleDefinition]
}

struct PuzzleDefinition: Codable, Identifiable, Hashable, Sendable {
    let id: String
    /// The position with the player to move.
    let fen: String
    /// The whole line in long form: player, reply, player, and so on.
    let solution: [String]
    let rating: Int
    let theme: PuzzleTheme
    /// The position one move earlier, and the opponent's move that led here. Missing for the oldest puzzles.
    var before: String?
    var played: String?

    var playerIsWhite: Bool { fen.split(separator: " ").dropFirst().first == "w" }

    /// The same puzzle with the player as White: the board turned top to bottom, and the colors swapped.
    var fromWhite: PuzzleDefinition {
        guard !playerIsWhite else { return self }
        func swapped(_ text: some StringProtocol) -> String { String(text.map { $0.isUppercase ? Character($0.lowercased()) : Character($0.uppercased()) }) }
        func flip(_ uci: String) -> String { String(uci.map { $0.wholeNumberValue.map { Character(String(9 - $0)) } ?? $0 }) }
        func turn(_ fen: String) -> String {
            var fields = fen.split(separator: " ").map(String.init)
            guard fields.count >= 4 else { return fen }
            fields[0] = swapped(fields[0].split(separator: "/").reversed().joined(separator: "/"))
            fields[1] = fields[1] == "w" ? "b" : "w"
            // White's rights are written first.
            if fields[2] != "-" { fields[2] = String(swapped(fields[2]).sorted { "KQkq".firstIndex(of: $0)! < "KQkq".firstIndex(of: $1)! }) }
            if fields[3] != "-" { fields[3] = flip(fields[3]) }
            return fields.joined(separator: " ")
        }
        return PuzzleDefinition(id: id, fen: turn(fen), solution: solution.map(flip), rating: rating, theme: theme, before: before.map(turn), played: played.map(flip))
    }
}

/// Puzzles for as long as the player likes.
enum PuzzleRun: Hashable, Sendable {
    case endless
    case idea(PuzzleTheme)
    /// The ones that took more than one try.
    case missed

    var id: String {
        switch self {
        case .endless: return "endless"
        case .idea(let theme): return theme.rawValue
        case .missed: return "missed"
        }
    }

    var title: String {
        switch self {
        case .endless: return "Keep Solving"
        case .idea(let theme): return theme.idea
        case .missed: return "Second Chances"
        }
    }

    /// Where the difficulty goes after each puzzle.
    static func rating(after rating: Int, firstTry: Bool) -> Int { min(1500, max(450, rating + (firstTry ? 40 : -40))) }
}

/// Where a run was left: the puzzle on the board, and whether it had already taken a hint or a wrong move.
struct PuzzleRunPlace: Codable, Equatable, Sendable {
    var puzzleID: String
    var hasMissed = false
    var rating: Int
}

enum PuzzleCatalog {
    static let all: [PuzzleDefinition] = load()

    /// How many puzzles there are on each theme.
    static let counts: [PuzzleTheme: Int] = all.reduce(into: [:]) { $0[$1.theme, default: 0] += 1 }

    static func solvedCount(_ theme: PuzzleTheme, solved: Set<String>, from pool: [PuzzleDefinition] = all) -> Int {
        pool.reduce(0) { $0 + ($1.theme == theme && solved.contains($1.id) ? 1 : 0) }
    }

    static func load(from bundle: Bundle = .main) -> [PuzzleDefinition] {
        guard let url = bundle.url(forResource: "puzzles", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(PuzzleCatalogFile.self, from: data) else { return [] }
        return file.puzzles
    }

    static func puzzle(id: String, from pool: [PuzzleDefinition] = all) -> PuzzleDefinition? { pool.first { $0.id == id } }

    /// How hard the puzzles are in each chapter of the path.
    static func ratings(chapter: Int) -> ClosedRange<Int> {
        switch chapter {
        case ...1: return 400...950
        case 2: return 750...1150
        default: return 950...1500
        }
    }

    /// `count` puzzles on the given themes, easiest first. Stays inside `ratings` and leaves out `skipping`
    /// while enough remain, then takes the nearest ones.
    static func pick(_ count: Int, themes: [PuzzleTheme], ratings: ClosedRange<Int> = 0...4000, skipping: Set<String> = [],
                     from pool: [PuzzleDefinition] = all, using random: inout some RandomNumberGenerator) -> [PuzzleDefinition] {
        let matching = themes.contains(.mixed) ? pool : pool.filter { themes.contains($0.theme) }
        let fresh = matching.filter { !skipping.contains($0.id) }
        func gap(_ puzzle: PuzzleDefinition) -> Int {
            max(0, ratings.lowerBound - puzzle.rating, puzzle.rating - ratings.upperBound)
        }
        // Shuffled first, so puzzles that fit equally well come in any order.
        let ranked = (fresh.count >= count ? fresh : matching).shuffled(using: &random).enumerated().sorted {
            (gap($0.element), $0.element.before == nil ? 1 : 0, $0.offset) < (gap($1.element), $1.element.before == nil ? 1 : 0, $1.offset)
        }
        return ranked.prefix(count).map(\.element).sorted { $0.rating < $1.rating }
    }

    /// The next puzzle in a run without an end: new ones first, close to the player's level.
    static func next(in run: PuzzleRun, rating: Int, seen: Set<String>, solved: Set<String>, missed: [String],
                     from pool: [PuzzleDefinition] = all, using random: inout some RandomNumberGenerator) -> PuzzleDefinition? {
        let open: [PuzzleDefinition]
        switch run {
        case .missed: return missed.first { !seen.contains($0) }.flatMap { puzzle(id: $0, from: pool) }
        case .endless: open = pool.filter { !seen.contains($0.id) }
        case .idea(let theme): open = pool.filter { $0.theme == theme && !seen.contains($0.id) }
        }
        let fresh = open.filter { !solved.contains($0.id) }
        let near = (fresh.isEmpty ? open : fresh).sorted { (abs($0.rating - rating), $0.id) < (abs($1.rating - rating), $1.id) }
        return near.prefix(8).randomElement(using: &random)
    }

    /// The same five puzzles for everyone at this level on a given day, easiest first.
    static func daily(day: Int, rating: Int, from pool: [PuzzleDefinition] = all) -> [PuzzleDefinition] {
        var random = SeededGenerator(seed: UInt64(bitPattern: Int64(day)) &* 1_000_003)
        // Only puzzles that can show the opponent's last move, where there are plenty.
        let ready = pool.filter { $0.before != nil }
        let sorted = (ready.count >= 50 ? ready : pool).sorted { $0.id < $1.id }
        let near = sorted.filter { abs($0.rating - rating) <= 250 }
        var source = (near.count >= 25 ? near : sorted).shuffled(using: &random)
        var picks: [PuzzleDefinition] = []
        // Five different kinds of task where the pool allows.
        for _ in 0..<5 {
            guard let index = source.firstIndex(where: { puzzle in !picks.contains { $0.theme == puzzle.theme } })
                ?? source.indices.first else { break }
            picks.append(source.remove(at: index))
        }
        return picks.sorted { $0.rating < $1.rating }
    }
}

/// Repeatable random numbers, so a day's puzzles don't change when the app restarts.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
