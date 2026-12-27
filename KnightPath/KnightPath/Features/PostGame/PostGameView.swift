import SwiftUI

/// Victory, defeat or draw: stars, pay, the move to be proud of and the one to learn from.
struct PostGameView: View {
    let match: BotGameViewModel
    let result: GameResult
    /// Nil in practice, which doesn't pay.
    let payout: PlayerProgress.Payout?
    let onRematch: () -> Void

    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var review: ReviewStart?
    @State private var explainsWords = false

    private var won: Bool { result.winner == match.playerColor }
    private var isDraw: Bool { result.winner == nil }

    /// The move Review opens at.
    private struct ReviewStart: Identifiable {
        var ply: Int?
        var id: Int { ply ?? 0 }
    }

    var body: some View { GeometryReader { proxy in report(isShort: proxy.size.height < 680, showsBoards: proxy.size.height > 800) } }

    /// A short phone leaves out what the other pages show anyway, so the result, the pay and the moves fit without scrolling.
    private func report(isShort: Bool, showsBoards: Bool) -> some View {
        ZStack {
            KPBackdrop()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: isShort ? 8 : 9) {
                        if !isShort { KPHeader() }
                        VStack(spacing: isShort ? -17 : -13) {
                            BigWord(word: won ? "VICTORY" : isDraw ? "DRAW" : "DEFEAT", isGold: won).zIndex(0)
                            opponent(isShort: isShort).zIndex(1)
                        }
                        if won, let payout {
                            VStack(spacing: 4) {
                                StarReveal(stars: payout.rewards.stars, size: isShort ? 56 : 70, coins: payout.rewards.coins, goals: MatchStars.goals)
                                Text(starNote(payout)).kpText(.label, KPColor.Text.secondary).multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.horizontal, KPSpacing.md)
                            .padding(.top, -12)
                        }
                        if earned != nil || !match.reviews.isEmpty { payRow }
                        extras
                        lesson
                        highlights(showsBoards: showsBoards)
                    }
                    .padding(.top, 2)
                    .padding(.bottom, KPSpacing.sm)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                buttons(isShort: isShort)
            }
            if won { ConfettiView().ignoresSafeArea() }
        }
        // After a win the coins follow the stars; a loss keeps its own quiet notes.
        .coinSound(isDraw ? payout?.rewards.coins ?? 0 : 0, after: .milliseconds(500))
        .fullScreenCover(item: $review) { GameReviewView(reviews: match.reviews, playerColor: match.playerColor, rival: match.bot.shortName, ply: $0.ply) }
        .kpDialog(isPresented: $explainsWords) { .gameWords }
    }

    /// Why the stars came out as they did, and what that means for the best result.
    private func starNote(_ payout: PlayerProgress.Payout) -> String {
        let now = payout.rewards.stars, best = payout.starsBefore
        if payout.isFirstThreeStars { return "Your first three-star win. No hints and no blunders!" }
        if best > now { return "You keep your \(best) stars from before. " + match.stars.note }
        if best > 0, now > best { return "A new best! " + match.stars.note }
        return match.stars.note
    }

    private func opponent(isShort: Bool) -> some View {
        HStack(alignment: .center, spacing: 10) {
            AssetPlaceholder(match.bot.picture(won ? .defeated : isDraw ? .neutral : .taunt), systemIcon: "person.fill",
                             height: isShort ? 92 : 114)
                .fixedSize()
            KPBubble(text: match.closingLine, role: .label).padding(.top, 20)
        }
        .padding(.horizontal, KPSpacing.md)
    }

    // MARK: - Pay

    /// Nil when the game paid nothing: practice, and games the player gave up.
    private var earned: Rewards? { payout.flatMap { $0.rewards.xp > 0 || $0.rewards.coins > 0 ? $0.rewards : nil } }
    private var hasResigned: Bool {
        if case .resignation = result { return true }
        return false
    }

    private var payRow: some View {
        HStack(spacing: 0) {
            if let earned {
                pay(earned.xp, "XP", KPColor.Brand.dark) { XPBadge(size: 46) }
                divider
                pay(earned.coins, "coins", KPColor.Accent.goldText) { CoinView(size: 42) }
            }
            // Nothing judged, nothing to show.
            if !match.reviews.isEmpty {
                if earned != nil { divider }
                Button { explainsWords = true } label: {
                    AccuracyRing(value: match.accuracy)
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "questionmark.circle.fill").font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white, KPColor.Brand.primary).offset(x: 7, y: -3)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KPPressStyle())
                .accessibilityHint("Explains accuracy, mistakes and blunders")
            }
        }
        .padding(.horizontal, KPSpacing.md)
    }

    private var divider: some View { Rectangle().fill(KPColor.Card.border).frame(width: 1, height: 38) }

    private func pay(_ amount: Int, _ unit: String, _ color: Color, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 7) {
            icon()
            VStack(spacing: -3) {
                CountUpText(value: amount).kpText(.button, color)
                Text(unit).kpText(.caption, color).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(amount) \(unit) earned")
    }

    @ViewBuilder
    private var extras: some View {
        if let payout { PayoutExtras(payout: payout).padding(.horizontal, KPSpacing.md) }
        if !won || payout == nil {
            Text(won ? "Nicely done. Beat \(match.bot.shortName) on the Path and it counts for stars." : isDraw ? drawText : lossText)
                .kpText(.label, KPColor.Text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, KPSpacing.lg)
        }
    }

    private var lossText: String {
        if case .outOfMoves = result { return "\(match.boss?.moveLimit ?? 40) moves are up. Try attacking a little sooner." }
        if hasResigned {
            return match.mode == .practice ? "No harm done. Practice is for trying things."
                : "Resigned games don't pay. Play to the end, win or lose, and you'll earn XP and coins."
        }
        if match.mode == .path, player.progress.canBeCoached(against: match.bot) {
            return "Everyone loses their first games, and every one teaches something. Pathy coaches you for free in Practice."
        }
        if match.mode == .path { return "Tricky one? In Practice, Pathy coaches you against \(match.bot.shortName), with free hints and take-backs." }
        if let boss = match.boss { return "A tip for next time: \(boss.bot.weakness)" }
        return match.reviews.isEmpty ? "Every game teaches something." : "Every game teaches something. Have a look below."
    }

    private var drawText: String {
        if case .draw(let reason) = result { return reason.explanation + "." }
        return ""
    }

    // MARK: - Highlights

    /// After a loss: the move that cost the most, in words.
    @ViewBuilder
    private var lesson: some View {
        if !won, let worst = GameHighlights.biggestMistake(match.reviews), let why = MistakeExplainer.explain(worst, rival: match.bot.shortName) {
            HStack(spacing: 4) {
                AssetPlaceholder("pathy-teach", systemIcon: "figure.wave", height: 78)
                KPBubble(text: "Move \(worst.moveNumber): " + [why.problem, why.better].joined(separator: " "), role: .label)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, KPSpacing.md)
            .accessibilityElement(children: .combine)
        }
    }

    /// Each card opens Review at its own move.
    @ViewBuilder
    private func highlights(showsBoards: Bool) -> some View {
        let best = GameHighlights.best(match.reviews), worst = GameHighlights.biggestMistake(match.reviews)
        let layout = showsBoards ? AnyLayout(HStackLayout(alignment: .top, spacing: 10)) : AnyLayout(VStackLayout(spacing: 6))
        if best != nil || worst != nil {
            layout {
                if let best {
                    HighlightCard(title: "Best Move: \(best.notation)", text: best.wasCheckmate ? "Checkmate!" : "The strongest move there was",
                                  review: best, isGood: true, isFlipped: match.playerColor == .black, isAlone: worst == nil, showsBoard: showsBoards) { review = ReviewStart(ply: best.ply) }
                }
                if let worst {
                    HighlightCard(title: "Biggest Mistake: move \(worst.moveNumber)", text: "\(worst.bestNotation) was stronger",
                                  review: worst, isGood: false, isFlipped: match.playerColor == .black, isAlone: best == nil, showsBoard: showsBoards) { review = ReviewStart(ply: worst.ply) }
                }
            }
            .padding(.horizontal, KPSpacing.md)
        }
    }

    // MARK: - Buttons

    private func buttons(isShort: Bool) -> some View {
        HStack(alignment: .bottom, spacing: 4) {
            VStack(spacing: KPSpacing.xs) {
                Button(primaryTitle, action: primary).buttonStyle(.kpPrimary)
                HStack(spacing: KPSpacing.xs) {
                    small("Review", won || canPractice ? nil : "magnifyingglass") { review = ReviewStart() }
                    if won, match.mode != .practice { small("Rematch", nil, onRematch) }
                    if canPractice { small("Practice", nil) { router.spar(with: match.bot) } }
                    small("Home", won || canPractice ? nil : "house.fill") {
                        router.route = nil
                        router.open(.home)
                    }
                }
            }
            if won, !isShort {
                AssetPlaceholder("hero-celebrate", systemIcon: "figure.wave", height: 134).padding(.trailing, -10).padding(.top, -16)
            }
        }
        .padding(.horizontal, KPSpacing.md)
        .padding(.vertical, KPSpacing.xs)
        .background(alignment: .bottom) { Color.white.ignoresSafeArea(edges: .bottom) }
    }

    /// A rival who won can be practiced against, with free hints.
    private var canPractice: Bool { !won && match.mode == .path }

    private var hasMoreBosses: Bool {
        BossRoster.all.contains { player.progress.canBattle($0) && !player.progress.beatenBosses.contains($0.id) }
    }

    private var nextIsBot: Bool { player.currentNode?.botID != nil }

    private var primaryTitle: String {
        guard won, match.mode != .practice else { return "Rematch" }
        if match.mode == .boss { return hasMoreBosses ? "Next Boss" : player.currentNode == nil ? "What's Next" : "Back to Path" }
        if player.currentNode == nil { return "What's Next" }
        return nextIsBot ? "Next Opponent" : "Continue Path"
    }

    private func primary() {
        guard won, match.mode != .practice else { return onRematch() }
        if match.mode == .boss, hasMoreBosses {
            router.route = nil
            router.tab = .home
            router.homePage = .bosses
        } else {
            router.continuePath(for: player)
        }
    }

    /// Three of them share the row after a win, so those go without a picture.
    private func small(_ title: String, _ icon: String?, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon).font(.system(size: 15, weight: .bold)) }
                Text(title).font(.system(size: 16, weight: .bold, design: .rounded))
            }
        }
        .buttonStyle(KPButtonStyle(look: .secondary, height: 46, sidePadding: icon == nil ? KPSpacing.xxs : KPSpacing.md))
    }
}

/// Level-ups, badges and streak news, one line each.
struct PayoutExtras: View {
    let payout: PlayerProgress.Payout

    var body: some View {
        VStack(spacing: 6) {
            if let level = payout.newLevel {
                line(news(of: level)) { XPBadge(size: 26) }
            }
            if payout.isPerfectDay { line("Perfect Day! All five on the first try.") { AssetPlaceholder("icon-trophy", systemIcon: "trophy.fill", size: 26) } }
            if let days = payout.streak {
                line(streakNews(days, bonus: payout.streakBonus)) { FlameView(size: 26) }
            }
            if let boss = payout.openedBoss {
                line("\(boss.bot.name) is waiting in Boss Battles.") { AssetPlaceholder("icon-boss", systemIcon: "crown.fill", size: 28) }
            }
            ForEach(payout.newBadges, id: \.self) { badge in
                line("New badge: \(badge.title)") { BadgeView(kind: badge, isEarned: true, size: 28, sparkles: false) }
            }
        }
    }

    /// Names the title only at the levels that bring a new one.
    private func news(of level: Int) -> String {
        let title = LevelCurve.title(for: level)
        return title == LevelCurve.title(for: level - 1) ? "You reached level \(level)!" : "Level \(level)! You're now \(article(title))."
    }

    private func streakNews(_ days: Int, bonus: Int?) -> String {
        if let bonus { return "\(days) days in a row! +\(bonus) coins" }
        return days == 1 ? "Day 1 of a new streak" : "\(days) days in a row"
    }

    private func article(_ title: String) -> String { ("AEIOU".contains(title.prefix(1)) ? "an " : "a ") + title }

    private func line(_ text: String, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 10) {
            icon()
            Text(text).kpText(.label)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .kpCard(KPColor.Background.gold, border: KPColor.Card.goldBorder, radius: 12, lineWidth: 1)
        .accessibilityElement(children: .combine)
    }
}

struct AccuracyRing: View {
    let value: Double
    var size: CGFloat = 60
    @State private var shown = 0.0

    var body: some View {
        let color = value >= 0.7 ? KPColor.success : value >= 0.5 ? KPColor.Accent.gold : KPColor.danger
        let ink = value >= 0.7 ? KPColor.successText : value >= 0.5 ? KPColor.Accent.goldText : KPColor.dangerText
        ZStack {
            Circle().stroke(KPColor.Card.border, lineWidth: 5)
            Circle().trim(from: 0, to: shown).stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
            VStack(spacing: -2) {
                Text("\(Int((value * 100).rounded()))%").font(.system(size: size * 0.29, weight: .heavy, design: .rounded))
                Text("Accuracy").font(.system(size: size * 0.16, weight: .bold, design: .rounded))
            }
            .foregroundStyle(ink)
        }
        .frame(width: size, height: size)
        .onAppear { withAnimation(.easeOut(duration: 1).delay(0.4)) { shown = value } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Accuracy \(Int((value * 100).rounded())) percent")
    }
}

private struct HighlightCard: View {
    let title: String
    let text: String
    let review: MoveReview
    let isGood: Bool
    let isFlipped: Bool
    /// With no second card beside it, the words sit next to the board.
    var isAlone = false
    /// Left out where the buttons would cut it off. The words are enough of a way in.
    var showsBoard = true
    let action: () -> Void
    @Environment(PlayerStore.self) private var player

    var body: some View {
        Button(action: action) { card.contentShape(Rectangle()) }
            .buttonStyle(KPPressStyle())
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens this move in the review")
    }

    private var card: some View {
        // Enough rows to hold the move, and no more.
        let ranks = [1, 3].compactMap { Array(review.uci).indices.contains($0) ? Array(review.uci)[$0].wholeNumberValue : nil }
        let rows = min(8, max(5, abs((ranks.first ?? 1) - (ranks.last ?? 1)) + 2))
        let layout = isAlone || !showsBoard ? AnyLayout(HStackLayout(alignment: .top, spacing: 14)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 7))
        return layout {
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: isGood ? "star.fill" : "xmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(isGood ? KPColor.success : KPColor.danger))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).kpText(.caption, isGood ? KPColor.successText : KPColor.dangerText).fontWeight(.bold)
                    Text(text).kpText(.tiny).fontWeight(.medium)
                }
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                if isAlone || !showsBoard { Spacer(minLength: 0) }
                if !showsBoard {
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(KPColor.Brand.primary).frame(height: 24)
                }
            }
            if showsBoard {
                if !isAlone { Spacer(minLength: 0) }
                MiniBoard(fen: review.fenBefore, arrow: review.uci, arrowColor: isGood ? KPColor.success : KPColor.danger,
                          theme: player.progress.boardTheme, isFlipped: isFlipped, window: (8, rows))
                    .frame(maxWidth: 176)
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .kpCard(KPColor.softFill, radius: 13)
    }
}

extension KPDialog {
    /// The words of the report and the review, for someone who hasn't met them.
    static var gameWords: KPDialog {
        KPDialog(art: .picture("pathy-teach"), title: "What these words mean", message: """
            Accuracy: how close your moves came to the best ones. 100% means none could be better.

            Slip, mistake, blunder: moves that gave away a little, a lot, or a very big part of your chance to win. Leaving your queen to be taken is a blunder.

            Beginners make plenty. Fewer each week is what counts.
            """, choices: [.init("Got it", look: .primary)])
    }
}
