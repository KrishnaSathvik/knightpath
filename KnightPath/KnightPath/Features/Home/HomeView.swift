import SwiftUI

/// Answers one question: what should I play now? One big card for that, and three smaller ways to play below it.
struct HomeView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        switch router.homePage {
        case .main: GeometryReader { proxy in home(isShort: proxy.size.height < 640) }
        case .passAndPlay: PassAndPlaySetupView()
        case .sparring: SparringSetupView()
        case .bosses: BossesView()
        }
    }

    /// On a short phone everything sits closer, so all three ways to play still show.
    private func home(isShort: Bool) -> some View {
        let step = HomeStep.next(for: player.progress, saved: router.saved)
        return ScrollView {
            VStack(alignment: .leading, spacing: isShort ? 10 : KPSpacing.sm) {
                KPHeader(showsSettings: true)
                Group {
                    if let news = player.progress.streakNews { StreakNewsCard(news: news) }
                    HomeStepCard(step: step, isShort: isShort)
                    // A rival played again has no row of its own below.
                    if let replay = router.saved(.path), step != .resume(replay) { ResumeBanner(game: replay) }
                    DailyRow()
                    Text("Play your way").kpText(.heading).accessibilityAddTraits(.isHeader).padding(.top, isShort ? 0 : KPSpacing.xxs)
                    VStack(spacing: isShort ? 7 : 8) {
                        ModeRow(title: "Spar with a Rival", isShort: isShort, detail: waiting(.practice) ?? "Pathy coaches every move, for free", art: "icon-practice",
                                onResume: resume(.practice, besides: step)) {
                            router.homePage = .sparring
                        }
                        ModeRow(title: "Pass & Play", isShort: isShort, detail: waiting(.passAndPlay) ?? "Two players, one phone", art: "icon-passplay",
                                onResume: resume(.passAndPlay, besides: step)) {
                            router.homePage = .passAndPlay
                        }
                        ModeRow(title: "Boss Battles", isShort: isShort, detail: waiting(.boss) ?? bossDetail, art: "icon-boss", isLocked: bossStopsLeft > 0,
                                onResume: resume(.boss, besides: step)) {
                            router.homePage = .bosses
                        }
                    }
                }
                .padding(.horizontal, KPSpacing.md)
            }
            .padding(.top, 2)
            .padding(.bottom, isShort ? KPSpacing.xs : KPSpacing.md)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { router.refreshSaves() }
    }

    /// A game of this kind that's still going.
    private func waiting(_ mode: GameMode) -> String? {
        router.saved(mode).map { "Unfinished: \($0.title)" }
    }

    /// Straight back into that game, unless the big card already offers it.
    private func resume(_ mode: GameMode, besides step: HomeStep) -> (() -> Void)? {
        guard let game = router.saved(mode), step != .resume(game) else { return nil }
        return { router.resume(game) }
    }

    private var bossStopsLeft: Int { max(0, BossRoster.theClock.stopsNeeded - player.stopsPassed) }

    private var bossDetail: String {
        if bossStopsLeft > 0 { return "Pass \(bossStopsLeft) more path \(bossStopsLeft == 1 ? "stop" : "stops") to open" }
        return "\(player.progress.beatenBosses.count) of \(BossRoster.all.count) beaten"
    }
}

/// The big card: what's next, how far along it is, and one button.
struct HomeStepCard: View {
    let step: HomeStep
    var isShort = false
    @State private var confirmsAbandon = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    /// With very large text the words take the whole card.
    private var showsArt: Bool { !typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: isShort ? KPSpacing.sm : KPSpacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text(eyebrow).kpText(.caption, KPColor.Brand.primary).fontWeight(.heavy)
                Text(title).kpText(.title, KPColor.Brand.deep).fixedSize(horizontal: false, vertical: true)
                Text(detail).kpText(.label, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
                if case .rival(_, let bot) = step {
                    DifficultyPawns(tier: bot.tier).padding(.top, 2)
                }
                if case .replay(_, let stars) = step {
                    StarRow(stars: stars, size: 24, spacing: 5)
                }
            }
            .frame(maxWidth: showsArt ? 186 : .infinity, minHeight: isShort ? 116 : 132, alignment: .leading)
            if case .rival(_, let bot) = step { StarGoals(stars: player.stars(for: bot), size: isShort ? 20 : 24) }
            if case .boss(let boss) = step { StarGoals(stars: player.progress.stars(against: boss), size: isShort ? 20 : 24) }
            if let node = step.node, let place = place(of: node) { place }
            if case .basics(_, let finished) = step {
                KPProgressBar(progress: Double(finished) / Double(BasicsCourse.lessons.count))
            }
            Button(step.action, action: go).buttonStyle(.kpPrimary)
            if case .resume(let game) = step {
                quietButton("Abandon Game") { confirmsAbandon = true }
                    .confirmAbandon($confirmsAbandon) { withAnimation { router.abandon(game) } }
            }
            if case .basics = step {
                quietButton("Skip to Ryan") {
                    player.update { $0.basics.isActive = false }
                    router.opponent = BotRoster.rookieRyan
                }
            }
        }
        .padding(KPSpacing.md)
        .background(alignment: .topTrailing) {
            if showsArt { art.padding(.top, KPSpacing.sm).padding(.trailing, KPSpacing.sm).accessibilityHidden(true) }
        }
        .kpCard(LinearGradient(colors: [Color(hex: 0xF0E9FF), .white], startPoint: .topLeading, endPoint: .bottomTrailing))
        .accessibilityElement(children: .contain)
    }

    /// The way out, said softly under the main button.
    private func quietButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(KPColor.Text.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .padding(.vertical, -KPSpacing.sm)
    }

    private func go() {
        switch step {
        case .resume(let game): router.resume(game)
        case .basics: router.route = .basics
        // Who they are comes first, just as on the map.
        case .rival(_, let bot): router.opponent = bot
        case .lesson(let node), .puzzles(let node, _, _), .drill(let node, _), .replay(let node, _):
            router.open(node, for: player)
        case .boss(let boss): router.battle(boss, for: player)
        case .practice: router.homePage = .sparring
        }
    }

    // MARK: - Words

    private var eyebrow: String {
        switch step {
        case .resume: return "Unfinished game"
        case .basics: return "Chess Basics"
        case .rival: return "Your next rival"
        case .lesson: return "Learn something new"
        case .puzzles(let node, _, _): return node.type == .trophy ? "Win the trophy" : "Your next stop"
        case .drill(_, let isUnderway): return isUnderway ? "Unfinished drill" : "Your next drill"
        case .boss, .replay, .practice: return "Path complete!"
        }
    }

    private var title: String {
        switch step {
        case .resume(let game): return game.title
        case .basics(let lesson, _): return lesson.title
        case .rival(_, let bot): return bot.name
        case .boss(let boss): return boss.bot.name
        case .puzzles(let node, _, _) where node.type == .trophy:
            return "Chapter\u{a0}\(PathData.chapter(ofNode: node.id)?.id ?? 1) Trophy"
        case .replay(let node, _) where node.type == .trophy:
            return "Chapter\u{a0}\(PathData.chapter(ofNode: node.id)?.id ?? 1) Trophy"
        case .lesson(let node), .puzzles(let node, _, _), .drill(let node, _), .replay(let node, _): return node.title
        case .practice: return "Every star is yours"
        }
    }

    private var detail: String {
        switch step {
        case .resume(let game): return "\(game.mode.name), move \(game.moveNumber)"
        case .basics(let lesson, _): return "Lesson \(BasicsCourse.number(of: lesson)) of \(BasicsCourse.lessons.count). \(lesson.summary)."
        case .rival(_, let bot): return PathData.playerColor(against: bot.id) == .black ? "You play Black" : "You play White"
        case .lesson(let node):
            guard case .puzzles(_, _, let count) = node.type else { return "A short lesson first" }
            return "A short lesson, then \(count) puzzles"
        case .puzzles(_, let solved, let total): return solved == 0 ? "\(total) puzzles to solve" : "\(solved) of \(total) solved"
        case .drill(let node, _):
            guard case .drill(let id) = node.type else { return "" }
            return DrillCatalog.drill(id: id)?.objective ?? ""
        case .boss(let boss): return boss.rule
        case .replay: return "Go back for the stars you're missing"
        case .practice: return "Keep sharp against any rival"
        }
    }

    /// "Chapter 1, stop 2 of 7", and one short bar for each stop.
    private func place(of node: PathNode) -> AnyView? {
        guard let chapter = PathData.chapter(ofNode: node.id), let index = chapter.nodes.firstIndex(of: node), player.currentNode != nil else { return nil }
        let states = player.nodeStates
        return AnyView(VStack(alignment: .leading, spacing: 6) {
            Text("Chapter \(chapter.id), stop \(index + 1) of \(chapter.nodes.count)").kpText(.caption, KPColor.Brand.dark)
            HStack(spacing: 4) {
                ForEach(chapter.nodes) { stop in
                    Capsule()
                        .fill((states[stop.id]?.stars ?? 0) > 0 ? KPColor.Brand.primary : stop == node ? KPColor.Brand.light.opacity(0.55) : Color(hex: 0xDDD4F7))
                        .frame(height: 7)
                }
            }
            .accessibilityHidden(true)
        })
    }

    // MARK: - Picture

    @ViewBuilder
    private var art: some View {
        switch step {
        case .resume(let game):
            if let bot = game.bot { portrait(bot) } else { picture("icon-passplay", 104) }
        case .rival(_, let bot): portrait(bot)
        case .boss(let boss): portrait(boss.bot)
        case .lesson, .basics: picture("pathy-teach", 150)
        case .puzzles(let node, _, _): node.type == .trophy ? picture("icon-trophy-shield", 124) : picture("icon-puzzles", 116)
        case .drill: picture("icon-practice", 116)
        case .replay(let node, _):
            if let bot = node.botID.flatMap(BotRoster.bot(withId:)) { portrait(bot) } else { picture("icon-trophy-shield", 124) }
        case .practice: picture("hero-celebrate", 150)
        }
    }

    /// Ends where the words do, so the stars below stay clear.
    private var artHeight: CGFloat { isShort ? 120 : 136 }

    private func portrait(_ bot: BotDefinition) -> some View {
        AssetPlaceholder("bot-\(bot.artID)-neutral", systemIcon: "person.fill", width: isShort ? 124 : 140, height: artHeight, alignment: .bottomTrailing)
    }

    private func picture(_ name: String, _ height: CGFloat) -> some View {
        AssetPlaceholder(name, systemIcon: "crown.fill", height: min(artHeight, isShort ? height * 0.86 : height)).frame(width: 140, height: artHeight)
    }
}

/// What happened to the streak while the player was away.
private struct StreakNewsCard: View {
    let news: StreakNews

    var body: some View {
        HStack(spacing: KPSpacing.sm) {
            if case .saved = news { AssetPlaceholder("icon-freeze", systemIcon: "snowflake", size: 38) } else { FlameView(size: 36, isLit: false) }
            VStack(alignment: .leading, spacing: 1) {
                Text(news.title).kpText(.label)
                Text(news.text).kpText(.caption, KPColor.Text.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(KPSpacing.sm)
        .kpCard(KPColor.Background.gold, border: KPColor.Card.goldBorder)
        .accessibilityElement(children: .combine)
    }
}

extension GameMode {
    var name: String {
        switch self {
        case .path: return "On your path"
        case .practice: return "Sparring"
        case .boss: return "Boss battle"
        case .passAndPlay: return "Pass & Play"
        }
    }
}

/// Today's five in one slim line. The Puzzles tab has the rest.
private struct DailyRow: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        let daily = player.daily
        if !daily.puzzleIDs.isEmpty {
            Button { router.open(.puzzles) } label: {
                HStack(spacing: KPSpacing.xs) {
                    PuzzleShape().fill(KPColor.primaryFill).frame(width: 20, height: 20)
                    Text("Daily Puzzles").kpText(.label).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    HStack(spacing: 4) {
                        ForEach(daily.puzzleIDs, id: \.self) { id in
                            Circle().fill(daily.solved.contains(id) ? KPColor.success : Color(hex: 0xDDD4F7)).frame(width: 10, height: 10)
                        }
                    }
                    Text(daily.isFinished ? "Done" : "\(daily.left) left").kpText(.caption, daily.isFinished ? KPColor.successText : KPColor.Text.secondary)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                }
                .padding(.horizontal, KPSpacing.md)
                .frame(maxWidth: .infinity, minHeight: 44)
                .kpCard(KPColor.softFill)
                .contentShape(Rectangle())
            }
            .buttonStyle(KPPressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Daily Puzzles, \(daily.solved.count) of \(daily.puzzleIDs.count) solved")
            .accessibilityAddTraits(.isButton)
        }
    }
}

/// One of the smaller ways to play.
private struct ModeRow: View {
    let title: String
    let isShort: Bool
    let detail: String
    let art: String
    var isLocked = false
    /// Set while a game of this kind is unfinished.
    var onResume: (() -> Void)?
    let action: () -> Void

    var body: some View {
        row.overlay(alignment: .trailing) {
            if let onResume {
                Button("Resume", action: onResume)
                    .buttonStyle(KPButtonStyle(height: 38, fillsWidth: false))
                    .padding(.trailing, KPSpacing.sm)
                    .accessibilityLabel("Resume \(title)")
            }
        }
    }

    private var row: some View {
        Button(action: action) {
            HStack(spacing: KPSpacing.sm) {
                AssetPlaceholder(art, systemIcon: "square.grid.2x2.fill", size: isShort ? 42 : 46)
                    .saturation(isLocked ? 0.2 : 1)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).kpText(.body).fontWeight(.heavy)
                    Text(detail).kpText(.caption, KPColor.Text.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if isLocked {
                    LockBadge(size: 26)
                } else if onResume != nil {
                    // Room for the button on top.
                    Color.clear.frame(width: 92, height: 1)
                } else {
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                }
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, isShort ? 5 : 7)
            .frame(maxWidth: .infinity, minHeight: isShort ? 56 : 62)
            .kpCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// An unfinished game at the top of the page it belongs to.
struct ResumeBanner: View {
    let game: SavedGame
    @State private var confirmsAbandon = false
    @Environment(AppRouter.self) private var router

    var body: some View {
        // The buttons drop below the words when there isn't room for both.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: KPSpacing.sm) {
                words.frame(minWidth: 168, alignment: .leading)
                Spacer(minLength: 0)
                abandon
                resume(fillsWidth: false).fixedSize()
            }
            VStack(spacing: KPSpacing.xs) {
                words.frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: KPSpacing.sm) {
                    abandon.padding(.horizontal, KPSpacing.md)
                    resume(fillsWidth: true)
                }
            }
        }
        .padding(KPSpacing.sm)
        .kpCard(KPColor.Background.gold, border: KPColor.Card.goldBorder)
        .confirmAbandon($confirmsAbandon) { withAnimation { router.abandon(game) } }
    }

    private var words: some View {
        HStack(spacing: KPSpacing.sm) {
            if let bot = game.bot { BotPortrait(bot: bot, size: 48, isRound: true) }
            VStack(alignment: .leading, spacing: 1) {
                Text(game.title).kpText(.label).lineLimit(2).minimumScaleFactor(0.8)
                Text("Unfinished, move \(game.moveNumber)").kpText(.caption, KPColor.Text.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var abandon: some View {
        Button { confirmsAbandon = true } label: {
            Text("Abandon")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(KPColor.Text.secondary)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 48, minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private func resume(fillsWidth: Bool) -> some View {
        Button("Resume") { router.resume(game) }.buttonStyle(KPButtonStyle(height: 38, fillsWidth: fillsWidth))
    }
}

extension View {
    /// The one question asked before an unfinished game is thrown away.
    func confirmAbandon(_ isPresented: Binding<Bool>, action: @escaping () -> Void) -> some View {
        kpDialog(isPresented: isPresented) {
            KPDialog(art: .picture("pathy-think"), title: "Abandon this game?", message: "You can't go back to it.", choices: [
                .init("Keep it", look: .primary),
                .init("Abandon Game", look: .danger, action: action)
            ])
        }
    }
}
