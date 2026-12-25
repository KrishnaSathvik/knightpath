import Foundation

/// A bot game the player walked away from. Kept until it's finished, resumed or dropped.
struct SavedGame: Codable, Equatable {
    let botID: String
    let playerColor: PieceColor
    /// Every move in long form, so the whole game can be replayed with its history.
    let moves: [String]
    let hintsUsed: Int
    let reviews: [MoveReview]
    let secondsUsed: [Double]

    private static let key = "savedGame"

    static func load(from defaults: UserDefaults = .standard) -> SavedGame? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(SavedGame.self, from: $0) }
    }

    func save(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: SavedGame.key) }
    }

    static func clear(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }
}
