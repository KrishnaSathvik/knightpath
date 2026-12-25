import Foundation

/// Board colors the player can pick in the profile.
enum BoardTheme: String, CaseIterable, Codable, Identifiable, Sendable {
    case meadow, royal, walnut, ocean

    var id: String { rawValue }
    var name: String { rawValue.capitalized }
}
