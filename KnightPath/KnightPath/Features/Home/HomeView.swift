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
        case .bosses: BossesView()
        }
    }

    private var home: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: KPSpacing.sm) {
                    KPHeader().fixedSize(horizontal: false, vertical: true)
                    cards
                }
                .padding(.top, 2)
                .padding(.bottom, 10)
                // The four small cards take up the slack on tall phones.
                .frame(minHeight: proxy.size.height)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .onChange(of: router.route == nil) { _, isClosed in
            if isClosed { saved = SavedGame.load() }
        }
    }

    private var cards: some View {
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
                ModeCard(title: "Boss Battles", art: "icon-boss", isLocked: !hasBoss, action: { router.homePage = .bosses }) {
                    Text(hasBoss ? "\(player.progress.beatenBosses.count) of \(BossRoster.all.count) beaten" : "Pass \(BossRoster.theClock.stopsNeeded) path stops")
                        .kpText(.caption, KPColor.Text.secondary)
                }
            }
        }
        .padding(.horizontal, KPSpacing.md)
    }

    private var hasBoss: Bool { player.stopsPassed >= BossRoster.theClock.stopsNeeded }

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
                    .lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: 180, alignment: .leading)
                Text("Face your next opponent\nand level up!").kpText(.caption, KPColor.Text.secondary)
                HStack(spacing: 8) {
                    line.frame(width: 22)
                    Text("NEXT OPPONENT").kpText(.tiny, KPColor.Text.secondary).kerning(0.8).fixedSize()
                    line.frame(width: 22)
                }
                .padding(.top, 10)
                Text(bot.name).kpText(.title, KPColor.Brand.deep).lineLimit(1).minimumScaleFactor(0.55).frame(maxWidth: 150, alignment: .leading)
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
        .fixedSize(horizontal: false, vertical: true)
        .background(alignment: .bottomTrailing) {
            AssetPlaceholder("bot-\(bot.artID)-neutral", systemIcon: "person.fill", width: 172, height: 208, alignment: .bottomTrailing)
                .padding(.bottom, 75)
                .accessibilityHidden(true)
        }
        .background { heroScene.clipShape(RoundedRectangle(cornerRadius: KPRadius.card, style: .continuous)) }
        .kpCard(LinearGradient(colors: [Color(hex: 0xF3EDFF), .white], startPoint: .topLeading, endPoint: .bottomTrailing))
        .padding(.top, 6)
    }

    private var line: some View { Rectangle().fill(KPColor.Brand.mist).frame(height: 1) }

    /// A hall of tall pieces in purple mist, behind the opponent.
    private var heroScene: some View {
        Color.clear.overlay(alignment: .bottomTrailing) {
            ZStack(alignment: .bottomTrailing) {
                FloorTiles(columns: 10, rows: 4)
                    .fill(LinearGradient(colors: [KPColor.Brand.mist.opacity(0), KPColor.Brand.mist.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 380, height: 92)
                    .offset(x: 60)
                ghost("ghost-king", 178, 0.42).offset(x: -150, y: -70)
                ghost("ghost-darkqueen", 172, 0.62).offset(x: 6, y: -78)
                RadialGradient(colors: [KPColor.Brand.light.opacity(0.42), KPColor.Brand.light.opacity(0)], center: .center, startRadius: 0, endRadius: 130)
                    .frame(width: 330, height: 190)
                    .offset(x: 70, y: -20)
            }
        }
        .overlay { SparkleField(spots: [(0.5, 0.36, 15), (0.94, 0.09, 15), (0.56, 0.62, 10)], color: KPColor.Brand.mist) }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func ghost(_ name: String, _ height: CGFloat, _ strength: Double) -> some View {
        AssetPlaceholder(name, systemIcon: "crown", height: height)
            .colorMultiply(Color(hex: 0xB9A5F2))
            .mask { LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom) }
            .opacity(strength)
    }

    // MARK: - Unfinished game

    private func resumeBanner(_ game: SavedGame, _ bot: BotDefinition) -> some View {
        HStack(spacing: KPSpacing.sm) {
            BotPortrait(bot: bot, size: 48, isRound: true)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(bot.shortName) is waiting").kpText(.label).lineLimit(2).minimumScaleFactor(0.8)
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
            Button("Resume") { router.resume(game, with: bot) }
                .buttonStyle(KPButtonStyle(height: 38, fillsWidth: false))
                .fixedSize()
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
                Color.clear
                    .frame(minHeight: 60, idealHeight: 60, maxHeight: 84)
                    .overlay { AssetPlaceholder(art, systemIcon: "square.grid.2x2.fill").frame(maxHeight: 84) }
                    .background(alignment: .bottom) { floor }
                    .overlay {
                        SparkleField(spots: [(0.09, 0.2, 10), (0.92, 0.5, 13), (0.84, 0.08, 9), (0.14, 0.68, 11)],
                                     color: isLocked ? KPColor.Accent.glint : KPColor.Brand.mist)
                    }
                Text(title)
                    .kpText(.heading, isLocked ? KPColor.Text.secondary : KPColor.Text.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.top, 4)
                detail.frame(minHeight: 20, alignment: .center)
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
        FloorTiles(columns: 8, rows: 3)
            .fill(LinearGradient(colors: [KPColor.Background.lavender.opacity(0.2), KPColor.Background.lavender], startPoint: .top, endPoint: .bottom))
            .frame(height: 38)
            .offset(y: 4)
    }
}
