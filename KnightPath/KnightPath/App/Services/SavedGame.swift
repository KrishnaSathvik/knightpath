import Foundation

/// The kinds of game that can be put down and picked up again. Each keeps one unfinished game.
enum GameMode: String, Codable, CaseIterable, Sendable {
    case path, practice, boss, passAndPlay
}

/// A game the player walked away from. Kept until it's finished, resumed or abandoned.
struct SavedGame: Codable, Equatable, Sendable {
    var mode = GameMode.path
    /// The opponent, or the boss in a battle. Empty between two people.
    var botID = ""
    var playerColor = PieceColor.white
    /// Every move in long form, so the whole game can be replayed with its history.
    var moves: [String]
    var hintsUsed = 0
    /// Hints bought with coins during this game.
    var extraHints = 0
    var reviews: [MoveReview] = []
    /// White's time, then Black's.
    var secondsUsed: [Double] = []
    /// Missing in older saves, where the player's own side was always at the bottom.
    var isFlipped: Bool?
    /// Names, clock and board turning, between two people.
    var setup: PassAndPlaySetup?
    var savedAt = Date(timeIntervalSince1970: 0)

    var moveNumber: Int { moves.count / 2 + 1 }

    /// The opponent, for every mode against a bot.
    var bot: BotDefinition? { mode == .boss ? boss?.bot : BotRoster.bot(withId: botID) }
    var boss: BossDefinition? { mode == .boss ? BossRoster.boss(withId: botID) : nil }

    /// Whether the app still knows who was playing.
    var canResume: Bool { !moves.isEmpty && (mode == .passAndPlay ? setup != nil : bot != nil) }

    /// Who is playing, in a few words.
    var title: String {
        if let setup { return "\(setup.white) vs \(setup.black)" }
        return bot?.name ?? "Your game"
    }
}

extension SavedGame {
    /// Games saved by earlier versions were all from the path, and know nothing of the newer fields.
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        moves = try saved.decode([String].self, forKey: .moves)
        mode = try saved.decodeIfPresent(GameMode.self, forKey: .mode) ?? .path
        botID = try saved.decodeIfPresent(String.self, forKey: .botID) ?? ""
        playerColor = try saved.decodeIfPresent(PieceColor.self, forKey: .playerColor) ?? .white
        hintsUsed = try saved.decodeIfPresent(Int.self, forKey: .hintsUsed) ?? 0
        extraHints = try saved.decodeIfPresent(Int.self, forKey: .extraHints) ?? 0
        reviews = try saved.decodeIfPresent([MoveReview].self, forKey: .reviews) ?? []
        secondsUsed = try saved.decodeIfPresent([Double].self, forKey: .secondsUsed) ?? []
        isFlipped = try saved.decodeIfPresent(Bool.self, forKey: .isFlipped)
        setup = try saved.decodeIfPresent(PassAndPlaySetup.self, forKey: .setup)
        savedAt = try saved.decodeIfPresent(Date.self, forKey: .savedAt) ?? Date(timeIntervalSince1970: 0)
    }
}

/// Where unfinished games wait: one place for each mode, so one kind never replaces another.
struct GameShelf {
    static let standard: GameShelf = {
        #if DEBUG
        // Screenshot screens have their own shelf, so they never touch a real game.
        if ProcessInfo.processInfo.arguments.contains("-demo"), let demo = UserDefaults(suiteName: "demo") { return GameShelf(defaults: demo) }
        #endif
        return GameShelf(defaults: .standard)
    }()

    let defaults: UserDefaults

    func load(_ mode: GameMode) -> SavedGame? {
        defaults.data(forKey: key(mode)).flatMap { try? JSONDecoder().decode(SavedGame.self, from: $0) }
    }

    func save(_ game: SavedGame) {
        var game = game
        game.savedAt = Date()
        if let data = try? JSONEncoder().encode(game) { defaults.set(data, forKey: key(game.mode)) }
    }

    func clear(_ mode: GameMode) { defaults.removeObject(forKey: key(mode)) }

    /// Every game that can still be resumed, the latest first.
    var games: [SavedGame] {
        GameMode.allCases.compactMap(load).filter(\.canResume).sorted { $0.savedAt > $1.savedAt }
    }

    /// Path games keep the name they had when they were the only ones.
    private func key(_ mode: GameMode) -> String { mode == .path ? "savedGame" : "savedGame.\(mode.rawValue)" }
}
