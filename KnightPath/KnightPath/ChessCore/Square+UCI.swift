import ChessKit

extension Square {
    /// Parses a two-character UCI square (`e2`). Returns nil for garbage input.
    static func fromUCI(_ text: String) -> Square? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.count == 2 else { return nil }
        let file = trimmed[trimmed.startIndex]
        let rank = trimmed[trimmed.index(after: trimmed.startIndex)]
        guard ("a"..."h").contains(file), ("1"..."8").contains(rank) else { return nil }
        return Square(trimmed)
    }
}
