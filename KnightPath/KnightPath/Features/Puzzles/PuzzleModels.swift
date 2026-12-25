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

    var playerIsWhite: Bool { fen.split(separator: " ").dropFirst().first == "w" }
}

enum PuzzleCatalog {
    static let all: [PuzzleDefinition] = load()

    static func load(from bundle: Bundle = .main) -> [PuzzleDefinition] {
        guard let url = bundle.url(forResource: "puzzles", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(PuzzleCatalogFile.self, from: data) else { return [] }
        return file.puzzles
    }

    /// `count` puzzles on the given themes, easiest first, leaving out `skipping` while enough remain.
    static func pick(_ count: Int, themes: [PuzzleTheme], skipping: Set<String> = [],
                     from pool: [PuzzleDefinition] = all, using random: inout some RandomNumberGenerator) -> [PuzzleDefinition] {
        let matching = themes.contains(.mixed) ? pool : pool.filter { themes.contains($0.theme) }
        let fresh = matching.filter { !skipping.contains($0.id) }
        let source = fresh.count >= count ? fresh : matching
        return Array(source.shuffled(using: &random).prefix(count)).sorted { $0.rating < $1.rating }
    }

    /// The same five puzzles for everyone at this level on a given day, easiest first.
    static func daily(day: Int, rating: Int, from pool: [PuzzleDefinition] = all) -> [PuzzleDefinition] {
        var random = SeededGenerator(seed: UInt64(bitPattern: Int64(day)) &* 1_000_003)
        let sorted = pool.sorted { $0.id < $1.id }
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
