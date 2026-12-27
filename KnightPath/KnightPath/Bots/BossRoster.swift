import Foundation

/// A battle with one rule bent. Opens as the player moves along the path.
struct BossDefinition: Identifiable, Equatable, Sendable {
    let id: String
    let bot: BotDefinition
    /// The bent rule, in one line.
    let rule: String
    /// Path stops to pass before it opens.
    let stopsNeeded: Int
    /// The player has to win within this many moves.
    var moveLimit: Int?
    /// Where the battle starts, when it isn't the usual setup.
    var startFEN: String?
    let prize: Rewards
}

enum BossRoster {
    static let all = [theClock, theHoarder]

    static func boss(withId id: String) -> BossDefinition? { all.first { $0.id == id } }

    static let theClock = BossDefinition(
        id: "boss-clock",
        bot: BotDefinition(
            id: "boss-clock",
            name: "The Clock",
            shortName: "The Clock",
            tier: 3,
            flavor: "All walls, no hurry.\nWaiting is how he wins.",
            weakness: "Open lines early. Quiet moves are his friends.",
            thinkingDelay: 0.6...1.3,
            book: .castleEarly,
            style: BotStyle(depth: 2, milliseconds: 300, breadth: nil, looseness: 80, tolerance: 190, slipRate: 0.55, slipLimit: 750) {
                ($0.castles ? 70 : 0) - ($0.opensOwnKing ? 25 : 0) - ($0.trades ? 10 : 0)
            },
            lines: BotLines(
                start: ["Forty moves. Tick, tock.", "Take your time. Please."],
                capture: ["That cost you a move.", "Tick.", "Time well spent."],
                check: ["Careful. The minutes fly.", "Tock!"],
                win: ["Time's up. It always is.", "The clock never loses."],
                lose: ["You beat me with time to spare!", "Stopped. Well, I never."]
            ),
            art: "the-clock"
        ),
        rule: "Checkmate him within 40 moves",
        stopsNeeded: 3,
        moveLimit: 40,
        prize: Rewards(xp: 400, coins: 200)
    )

    static let theHoarder = BossDefinition(
        id: "boss-hoarder",
        bot: BotDefinition(
            id: "boss-hoarder",
            name: "The Hoarder",
            shortName: "The Hoarder",
            tier: 4,
            flavor: "Brought a spare knight.\nWon't say where he got it.",
            weakness: "Swap pieces when you can win one back.",
            thinkingDelay: 0.6...1.4,
            book: .none,
            style: BotStyle(depth: 3, milliseconds: 350, breadth: nil, looseness: 57, tolerance: 150, slipRate: 0.38, slipLimit: 540) {
                $0.taken > 0 ? 45 + Double($0.taken) * 8 : 0
            },
            lines: BotLines(
                start: ["Three knights. Two felt stingy.", "Oh, this one? Found it."],
                capture: ["Into the pile!", "One more for the shelf.", "Mine, mine, mine."],
                check: ["Your king would look nice on my shelf.", "Check! Can I keep it?"],
                win: ["My collection grows!", "You can never have too many."],
                lose: ["Fine. Take them all back.", "I should have brought four."]
            ),
            art: "the-hoarder"
        ),
        rule: "He starts with an extra knight",
        stopsNeeded: 6,
        startFEN: "rnbqkbnr/pppppppp/2n5/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
        prize: Rewards(xp: 600, coins: 300)
    )
}
