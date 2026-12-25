import SwiftUI

struct HomeView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var saved = SavedGame.load()

    var body: some View {
        switch router.homePage {
        case .main: home
        case .passAndPlay: PassAndPlaySetupView()
        case .practice: PracticeSetupView()
        }
    }

    private var home: some View {
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                KPHeader()
                VStack(spacing: KPSpacing.sm) {
                    if let saved, let bot = BotRoster.bot(withId: saved.botID) { resumeBanner(saved, bot) }
                    hero
                    HStack(spacing: KPSpacing.sm) {
                        ModeCard(title: "Pass & Play", art: "icon-passplay", action: { router.homePage = .passAndPlay }) {
                            Text("Play with a friend").kpText(.caption, KPColor.Text.secondary)
                        }
                        ModeCard(title: "Daily Puzzles", art: "icon-puzzles", action: { router.open(.puzzles) }) { dailyCount }
                    }
                    HStack(spacing: KPSpacing.sm) {
                        ModeCard(title: "Practice", art: "icon-practice", action: { router.homePage = .practice }) {
                            Text("Sharpen your skills").kpText(.caption, KPColor.Text.secondary)
                        }
                        ModeCard(title: "Boss Battles", art: "icon-boss", isLocked: true, action: {}) {
                            Text("Coming soon").kpText(.caption, KPColor.Text.secondary)
                        }
                    }
                }
                .padding(.horizontal, KPSpacing.md)
            }
            .padding(.top, 2)
            .padding(.bottom, KPSpacing.sm)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: router.route == nil) { _, isClosed in
            if isClosed { saved = SavedGame.load() }
        }
    }

    private var dailyCount: some View {
        let done = player.daily.solved.count, total = max(1, player.daily.puzzleIDs.count)
        return HStack(spacing: 6) {
            HStack(spacing: 4) {
                CheckBadge(size: 14)
                Text("\(done)/\(total)").kpText(.tiny).monospacedDigit()
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background { Capsule().fill(.white).overlay { Capsule().strokeBorder(KPColor.Card.border, lineWidth: 1) } }
            KPProgressBar(progress: Double(done) / Double(total), height: 8, fill: AnyShapeStyle(KPColor.success))
        }
        .padding(.trailing, 34)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(done) of \(total) solved")
    }

    // MARK: - Hero

    private var hero: some View {
        let bot = player.nextBot
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Image(systemName: "crown.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                Text("Continue Your Path").kpText(.heading, KPColor.Brand.deep)
                Text("Face your next opponent\nand level up!").kpText(.caption, KPColor.Text.secondary)
                HStack(spacing: 8) {
                    line.frame(width: 22)
                    Text("NEXT OPPONENT").kpText(.tiny, KPColor.Text.secondary).kerning(0.8).fixedSize()
                    line.frame(width: 22)
                }
                .padding(.top, 10)
                Text(bot.name).kpText(.title, KPColor.Brand.deep).lineLimit(1).minimumScaleFactor(0.7)
                HStack(spacing: 8) {
                    Text("Difficulty").kpText(.caption, KPColor.Text.secondary)
                    DifficultyPawns(tier: bot.tier)
                }
            }
            .frame(maxWidth: 205, alignment: .leading)
            .padding(.bottom, KPSpacing.sm)
            Button { router.challenge(bot) } label: {
                HStack(spacing: 10) {
                    CrossedSwords(size: 26)
                    Text("Challenge")
                }
            }
            .buttonStyle(.kpPrimary)
            .accessibilityLabel("Challenge \(bot.name)")
        }
        .padding(KPSpacing.md)
        .background(alignment: .bottomTrailing) { heroArt(bot).padding(.bottom, 74) }
        .kpCard(LinearGradient(colors: [Color(hex: 0xF4EFFF), .white], startPoint: .topLeading, endPoint: .bottomTrailing))
        .padding(.top, KPSpacing.xs)
    }

    private var line: some View { Rectangle().fill(KPColor.Brand.mist).frame(height: 1) }

    private func heroArt(_ bot: BotDefinition) -> some View {
        ZStack(alignment: .bottom) {
            RadialGradient(colors: [KPColor.Brand.light.opacity(0.28), .clear], center: .bottom, startRadius: 0, endRadius: 150)
                .frame(width: 220, height: 190)
            ghost("king", 170).offset(x: -78)
            ghost("queen", 150).offset(x: 84)
            AssetPlaceholder("bot-\(bot.id)-neutral", systemIcon: "person.fill", width: 190, height: 212)
                .frame(width: 190, height: 212, alignment: .bottom)
        }
        .frame(width: 200)
        .overlay { SparkleField(spots: [(0.02, 0.45, 12), (0.95, 0.12, 13)], color: KPColor.Brand.mist) }
        .accessibilityHidden(true)
    }

    private func ghost(_ kind: String, _ height: CGFloat) -> some View {
        AssetPlaceholder("piece-w-\(kind)", systemIcon: "crown", height: height).colorMultiply(KPColor.Brand.mist).opacity(0.3)
    }

    // MARK: - Unfinished game

    private func resumeBanner(_ game: SavedGame, _ bot: BotDefinition) -> some View {
        HStack(spacing: KPSpacing.sm) {
            BotPortrait(bot: bot, size: 48, isRound: true)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(bot.shortName) is waiting").kpText(.label)
                Text("Move \(game.moves.count / 2 + 1)").kpText(.caption, KPColor.Text.secondary)
            }
            Spacer()
            Button("Drop") {
                SavedGame.clear()
                withAnimation { saved = nil }
            }
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(KPColor.Text.secondary)
            .frame(minWidth: 48, minHeight: 44)
            Button("Resume") { router.route = .botGame(bot, mode: .path, color: game.playerColor, resuming: game) }
                .buttonStyle(KPButtonStyle(height: 38, fillsWidth: false))
        }
        .padding(KPSpacing.sm)
        .kpCard(KPColor.Background.gold, border: KPColor.Card.goldBorder)
        .padding(.top, KPSpacing.xs)
    }
}

/// One of the four big cards on Home.
struct ModeCard<Detail: View>: View {
    let title: String
    let art: String
    var isLocked = false
    let action: () -> Void
    @ViewBuilder let detail: Detail

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                AssetPlaceholder(art, systemIcon: "square.grid.2x2.fill", height: 74)
                    .frame(maxWidth: .infinity)
                    .background(alignment: .bottom) { floor }
                    .overlay {
                        SparkleField(spots: [(0.12, 0.2, 8), (0.88, 0.45, 10), (0.78, 0.08, 7)],
                                     color: isLocked ? KPColor.Accent.goldLight : KPColor.Brand.mist)
                    }
                Text(title)
                    .kpText(.heading, isLocked ? KPColor.Text.secondary : KPColor.Text.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.top, 4)
                detail.frame(minHeight: 22, alignment: .center)
            }
            .padding(12)
            .overlay(alignment: .bottomTrailing) {
                if !isLocked { KPCircleIcon(systemName: "chevron.right", size: 28).padding(10) }
            }
            .overlay(alignment: .topTrailing) {
                if isLocked { LockBadge(size: 30).padding(8) }
            }
            .kpCard(KPColor.softFill)
        }
        .buttonStyle(KPPressStyle())
        .disabled(isLocked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var floor: some View {
        Ellipse().fill(KPColor.Background.lavender).frame(height: 20).padding(.horizontal, 10).offset(y: 5)
    }
}
