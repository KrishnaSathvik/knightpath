import Foundation

/// The nine opponents, in the order you meet them.
enum BotRoster {
    static let all: [BotDefinition] = [
        rookieRyan,
        fastFiona,
        greedyGreg,
        castleKing,
        gambitGwen,
        tacticTara,
        silentSofia,
        endgameEli,
        theGrandmaster
    ]

    static func bot(withId id: String) -> BotDefinition? {
        all.first { $0.id == id }
    }

    static let rookieRyan = BotDefinition(
        id: "ryan",
        name: "Rookie Ryan",
        shortName: "Ryan",
        tier: 1,
        flavor: "Plays first, thinks later.\nHaving a great time either way.",
        weakness: "Watch for loose pieces. He leaves plenty.",
        thinkingDelay: 0.5...1.2,
        book: .none,
        style: BotStyle(depth: 2, milliseconds: 250, breadth: nil, looseness: 110, tolerance: 250, slipRate: 0.68, slipLimit: 900) { _ in 0 },
        lines: BotLines(
            start: ["Let's see what happens!", "I'm ready to learn!", "This will be fun!"],
            capture: ["Got one!", "Nice piece!", "Oooh shiny!"],
            check: ["Check!", "Did I do that right?", "Your king looks worried!"],
            win: ["I won? I actually won!", "Beginner's luck!", "That was awesome!"],
            lose: ["Oh no. I did not see that!", "Good game! Teach me that one?"]
        )
    )

    static let fastFiona = BotDefinition(
        id: "fiona",
        name: "Fast Fiona",
        shortName: "Fiona",
        tier: 2,
        flavor: "Attacks at full speed.\nBrakes are for other people.",
        weakness: "Defend calmly. Her attack runs out of steam.",
        thinkingDelay: 0.3...0.7,
        book: .common,
        style: BotStyle(depth: 2, milliseconds: 300, breadth: nil, looseness: 75, tolerance: 170, slipRate: 0.5, slipLimit: 650) {
            ($0.givesCheck ? 45 : 0) + ($0.taken > 0 ? 25 : 0) + Double($0.advance) * 6 - ($0.advance < 0 ? 15 : 0)
        },
        lines: BotLines(
            start: ["Speed chess is my game!", "Let's make this quick!", "No time to waste!"],
            capture: ["Too slow!", "Gotcha!", "Keep up!"],
            check: ["Check! Time's ticking!", "Under pressure!", "Fast and dangerous!"],
            win: ["Speed wins!", "Blitz victory!", "Too fast for you!"],
            lose: ["Too fast. Way too fast.", "I need a slow lane..."]
        )
    )

    static let greedyGreg = BotDefinition(
        id: "greg",
        name: "Greedy Greg",
        shortName: "Greg",
        tier: 2,
        flavor: "Grabs every pawn he sees.\nLoves shiny things a little too much.",
        weakness: "Leave bait. He can't resist poisoned pawns.",
        thinkingDelay: 0.6...1.3,
        book: .common,
        style: BotStyle(depth: 3, milliseconds: 350, breadth: nil, looseness: 58, tolerance: 150, slipRate: 0.42, slipLimit: 560) {
            $0.taken > 0 ? 50 + Double($0.taken) * 8 : 0
        },
        lines: BotLines(
            start: ["I'll take everything!", "More pieces, more power!", "Let's see what you've got!"],
            capture: ["Free pawn? Don't mind if I do.", "Mine now!", "I'll take that!"],
            check: ["Check, and I'm winning material!", "Your king's in trouble!", "Checkmate coming!"],
            win: ["Greed is good!", "Too much material!", "I took it all!"],
            lose: ["My pawns... my precious pawns...", "It looked so shiny..."]
        )
    )

    static let castleKing = BotDefinition(
        id: "castle-king",
        name: "Castle King",
        shortName: "Castle King",
        tier: 3,
        flavor: "Builds walls before breakfast.\nThen more walls.",
        weakness: "Take your time. He rarely comes out to fight.",
        thinkingDelay: 0.7...1.6,
        book: .castleEarly,
        style: BotStyle(depth: 3, milliseconds: 450, breadth: nil, looseness: 45, tolerance: 120, slipRate: 0.3, slipLimit: 450) {
            ($0.castles ? 90 : 0) - ($0.losesCastling ? 60 : 0) - ($0.opensOwnKing ? 35 : 0)
                + ($0.develops ? 18 : 0) - ($0.advance > 2 ? 15 : 0)
        },
        lines: BotLines(
            start: ["Safety first!", "My king is well protected!", "Defense wins games!"],
            capture: ["A calculated risk", "Defense doesn't mean passive", "Controlled aggression"],
            check: ["Even defense can attack!", "Check from safety!", "Calculated pressure!"],
            win: ["Solid defense prevails!", "Safety brings victory!", "Fortress unbreached!"],
            lose: ["My walls! My lovely walls!", "I should have built a moat."]
        )
    )

    static let gambitGwen = BotDefinition(
        id: "gwen",
        name: "Gambit Gwen",
        shortName: "Gwen",
        tier: 3,
        flavor: "Gives you a pawn with a smile.\nCount your fingers after.",
        weakness: "Take the gift, then give it back at the right time.",
        thinkingDelay: 0.6...1.5,
        book: .gambits,
        style: BotStyle(depth: 3, milliseconds: 500, breadth: nil, looseness: 45, tolerance: 120, slipRate: 0.28, slipLimit: 440) {
            ($0.offersPiece && $0.moveNumber < 25 ? 45 : 0) + ($0.givesCheck ? 20 : 0) + Double($0.advance) * 4
        },
        lines: BotLines(
            start: ["Let's get creative!", "Expect the unexpected!", "Time for tricks!"],
            capture: ["Calculated chaos!", "All part of the plan!", "Complications incoming!"],
            check: ["Did you see this coming?", "Surprise!", "Tactical chaos!"],
            win: ["Tricks and tactics win!", "Gambits pay off!", "Creativity triumphs!"],
            lose: ["You kept the pawn? Rude.", "That trick usually works."]
        )
    )

    static let tacticTara = BotDefinition(
        id: "tara",
        name: "Tactic Tara",
        shortName: "Tara",
        tier: 4,
        flavor: "Sees the fork three moves out.\nHopes you don't.",
        weakness: "Keep it quiet. She goes looking for fireworks.",
        thinkingDelay: 0.7...1.6,
        book: .common,
        style: BotStyle(depth: 3, milliseconds: 600, breadth: nil, looseness: 46, tolerance: 130, slipRate: 0.28, slipLimit: 450) {
            ($0.givesCheck ? 16 : 0) + ($0.taken > 0 && !$0.trades ? 10 : 0)
        },
        lines: BotLines(
            start: ["Let's see your tactics!", "Combinations everywhere!", "Think carefully!"],
            capture: ["Tactical precision!", "Combination executed!", "Calculated perfectly!"],
            check: ["Tactical check!", "Fork incoming!", "Pin and win!"],
            win: ["Tactics triumph!", "Combinations win games!", "Calculated victory!"],
            lose: ["You saw that coming? Impressive.", "Fine. That was a good one."]
        )
    )

    static let silentSofia = BotDefinition(
        id: "sofia",
        name: "Silent Sofia",
        shortName: "Sofia",
        tier: 4,
        flavor: "Says little. Improves every move.\nYou notice too late.",
        weakness: "Shake things up early, before she settles in.",
        thinkingDelay: 0.9...1.9,
        book: .common,
        style: BotStyle(depth: 3, milliseconds: 700, breadth: nil, looseness: 39, tolerance: 120, slipRate: 0.245, slipLimit: 420) {
            ($0.trades ? -12 : 0) - ($0.givesCheck ? 6 : 0) - ($0.opensOwnKing ? 12 : 0)
        },
        lines: BotLines(
            start: ["Patience wins", "Small advantages add up", "Quiet strength"],
            capture: ["When necessary", "Calculated exchange", "Improving my position"],
            check: ["Quiet but deadly", "Pressure building", "Inevitable"],
            win: ["Positional mastery", "Slow and steady", "The squeeze worked"],
            lose: ["...Well played.", "Hm. Quietly impressive."]
        )
    )

    static let endgameEli = BotDefinition(
        id: "eli",
        name: "Endgame Eli",
        shortName: "Eli",
        tier: 5,
        flavor: "Swaps everything off,\nthen shows you why.",
        weakness: "Keep the queens on. He hates a messy middlegame.",
        thinkingDelay: 0.8...1.8,
        book: .common,
        style: BotStyle(depth: 4, milliseconds: 1200, breadth: nil, looseness: 32, tolerance: 110, slipRate: 0.215, slipLimit: 395) {
            $0.trades ? ($0.piecesLeft > 14 ? 20 : 8) : 0
        },
        lines: BotLines(
            start: ["Let's trade into the endgame", "I excel in simplified positions", "Endgame advantage"],
            capture: ["Trading pieces!", "Simplifying!", "One step closer to the endgame!"],
            check: ["Endgame tactics!", "King and pawns!", "Technical precision!"],
            win: ["Endgame mastery!", "Technique wins!", "Simplification worked!"],
            lose: ["Beaten in my own endgame. Lovely.", "I must write this one down."]
        )
    )

    static let theGrandmaster = BotDefinition(
        id: "grandmaster",
        name: "The Grandmaster",
        shortName: "the Grandmaster",
        tier: 6,
        flavor: "The last crown on the path.\nHas never been in a hurry.",
        weakness: "If you find one, tell us.",
        thinkingDelay: 0.4...1.0,
        book: .common,
        style: BotStyle(depth: 4, milliseconds: 2200, breadth: nil, looseness: 29, tolerance: 105, slipRate: 0.195, slipLimit: 380) { _ in 0 },
        lines: BotLines(
            start: ["Let's play proper chess", "Show me what you've learned", "This will be instructive"],
            capture: ["Inevitable", "Calculated", "Precision"],
            check: ["Check", "Your king's position is compromised", "Technique"],
            win: ["Well played", "Better luck next time", "Study and return"],
            lose: ["Impressive. You've earned this.", "The crown is yours."]
        )
    )
}
