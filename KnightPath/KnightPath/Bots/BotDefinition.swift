import Foundation

/// What a bot says, by moment.
struct BotLines: Sendable {
    let start: [String]
    let capture: [String]
    let check: [String]
    /// When the bot wins.
    let win: [String]
    /// When the bot loses.
    let lose: [String]
}

/// The face a bot wears. Matches the ends of the picture names.
enum BotMood: String, CaseIterable, Sendable { case neutral, taunt, defeated }

enum BotMoment {
    case start, capture, check, win, lose
}

struct BotDefinition: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let shortName: String
    /// 1 to 6. Sets the rewards and how the difficulty is drawn.
    let tier: Int
    let flavor: String
    let weakness: String
    /// Seconds the bot pretends to think, so replies don't snap back.
    let thinkingDelay: ClosedRange<Double>
    let book: OpeningBook
    let style: BotStyle
    let lines: BotLines
    /// Whose pictures to use, for a boss who is an old rival in disguise.
    var art: String?

    var artID: String { art ?? id }

    func line(for moment: BotMoment) -> String? {
        switch moment {
        case .start: return lines.start.randomElement()
        case .capture: return lines.capture.randomElement()
        case .check: return lines.check.randomElement()
        case .win: return lines.win.randomElement()
        case .lose: return lines.lose.randomElement()
        }
    }

    static func == (lhs: BotDefinition, rhs: BotDefinition) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
