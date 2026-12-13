import Foundation

struct PuzzleCatalogFile: Codable {
    let version: Int
    let source: String
    let count: Int
    let puzzles: [PuzzleDefinition]
}

struct PuzzleDefinition: Codable, Identifiable, Hashable {
    let id: String
    let fen: String
    let solution: [String]
    let rating: Int
    let themes: [String]
}

enum PuzzleCatalog {
    private static var cached: [PuzzleDefinition]?
    
    static func allPuzzles() -> [PuzzleDefinition] {
        if let cached { return cached }
        
        if let url = Bundle.main.url(forResource: "puzzles", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let file = try? JSONDecoder().decode(PuzzleCatalogFile.self, from: data) {
            cached = file.puzzles
            return file.puzzles
        }
        
        // Fallback when JSON is not yet copied into the app bundle.
        let fallback = embeddedFallbackPuzzles()
        cached = fallback
        return fallback
    }
    
    static func puzzles(matchingThemes themes: [String]) -> [PuzzleDefinition] {
        let all = allPuzzles()
        guard !themes.isEmpty else { return all }
        return all.filter { puzzle in
            !Set(puzzle.themes).isDisjoint(with: Set(themes))
        }
    }
    
    /// Deterministic daily-5 selection seeded by calendar day + optional rating band.
    static func dailyPuzzles(for date: Date = Date(), playerRating: Int = 1200) -> [PuzzleDefinition] {
        let all = allPuzzles().sorted { $0.id < $1.id }
        guard !all.isEmpty else { return [] }
        
        let calendar = Calendar.current
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        var generator = SeededGenerator(seed: UInt64(day) &* 1_000_003 &+ UInt64(playerRating))
        
        let bandMin = max(400, playerRating - 300)
        let bandMax = playerRating + 400
        let inBand = all.filter { $0.rating >= bandMin && $0.rating <= bandMax }
        let pool = inBand.count >= 5 ? inBand : all
        
        var picks: [PuzzleDefinition] = []
        var used = Set<String>()
        var safety = 0
        while picks.count < 5 && safety < pool.count * 3 {
            safety += 1
            let index = Int.random(in: 0..<pool.count, using: &generator)
            let puzzle = pool[index]
            if used.insert(puzzle.id).inserted {
                picks.append(puzzle)
            }
        }
        
        if picks.count < 5 {
            for puzzle in all where picks.count < 5 && !used.contains(puzzle.id) {
                picks.append(puzzle)
                used.insert(puzzle.id)
            }
        }
        
        return picks
    }
    
    private static func embeddedFallbackPuzzles() -> [PuzzleDefinition] {
        [
            PuzzleDefinition(id: "fb001", fen: "6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1", solution: ["e1e8"], rating: 800, themes: ["mate", "backRank"]),
            PuzzleDefinition(id: "fb002", fen: "6k1/5ppp/8/8/8/8/5PPP/3Q2K1 w - - 0 1", solution: ["d1d8"], rating: 900, themes: ["mate"]),
            PuzzleDefinition(id: "fb003", fen: "4k3/8/8/8/3q4/8/4N3/4K3 w - - 0 1", solution: ["e2c3"], rating: 1200, themes: ["fork", "knight"]),
            PuzzleDefinition(id: "fb004", fen: "4k3/8/8/8/8/4q3/8/R3K3 w - - 0 1", solution: ["a1a8"], rating: 1350, themes: ["skewer"]),
            PuzzleDefinition(id: "fb005", fen: "6K1/5PPP/8/8/8/8/5ppp/4r1k1 b - - 0 1", solution: ["e1e8"], rating: 800, themes: ["mate", "backRank"]),
            PuzzleDefinition(id: "fb006", fen: "7k/8/8/8/8/8/7Q/4K3 w - - 0 1", solution: ["h2h8"], rating: 900, themes: ["mate"]),
            PuzzleDefinition(id: "fb007", fen: "k7/8/8/8/8/8/Q7/4K3 w - - 0 1", solution: ["a2a8"], rating: 900, themes: ["mate"]),
            PuzzleDefinition(id: "fb008", fen: "4k3/8/8/8/4q3/8/3N4/4K3 w - - 0 1", solution: ["d2c4"], rating: 1200, themes: ["fork", "knight"]),
            PuzzleDefinition(id: "fb009", fen: "6k1/5ppp/8/8/8/5Q2/5PPP/6K1 w - - 0 1", solution: ["f3e8"], rating: 1000, themes: ["mate"]),
            PuzzleDefinition(id: "fb010", fen: "5rk1/5ppp/8/8/8/5Q2/5PPP/6K1 w - - 0 1", solution: ["f3a8"], rating: 1300, themes: ["mate"])
        ]
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    
    init(seed: UInt64) {
        self.state = seed == 0 ? 0xDEADBEEF : seed
    }
    
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
