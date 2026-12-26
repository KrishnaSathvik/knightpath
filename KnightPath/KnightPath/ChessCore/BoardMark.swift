import Foundation

/// A verdict drawn on the square a piece just landed on.
struct BoardMark: Equatable, Sendable {
    let square: String
    let isRight: Bool
}
