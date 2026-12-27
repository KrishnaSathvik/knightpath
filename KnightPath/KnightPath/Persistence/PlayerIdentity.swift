import Foundation

/// The pictures a player can wear. The raw values are saved, so they never change.
enum PlayerAvatar: String, Codable, CaseIterable, Identifiable, Sendable {
    case hero, pathy, pawn, knight, bishop, rook, queen, king

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hero: return "Young knight"
        case .pathy: return "Pathy"
        default: return rawValue.capitalized
        }
    }
}

enum PlayerName {
    static let limit = 16

    /// One line, no stray spaces, short enough for every screen. Empty means no name.
    static func cleaned(_ text: String) -> String {
        let line = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        return String(line.prefix(limit)).trimmingCharacters(in: .whitespaces)
    }
}

extension PlayerProgress {
    /// The player's name, or their title until they pick one.
    var displayName: String { playerName.isEmpty ? LevelCurve.title(for: level) : playerName }
    /// What the board calls them.
    var boardName: String { playerName.isEmpty ? "You" : playerName }

    mutating func rename(to name: String, avatar: PlayerAvatar) {
        playerName = PlayerName.cleaned(name)
        self.avatar = avatar
    }
}
