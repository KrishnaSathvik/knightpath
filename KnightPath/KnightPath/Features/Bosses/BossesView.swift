import SwiftUI

/// The boss battles: who's open, the bent rule, and the prize.
struct BossesView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                PageTitle(title: "Boss Battles", subtitle: "One rule is different. The prize is big.") { router.homePage = .main }
                ForEach(BossRoster.all) { boss in card(boss, isOpen: player.progress.canBattle(boss)) }
                Text(MatchStars.explanation).kpText(.caption, KPColor.Text.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, KPSpacing.xs)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func card(_ boss: BossDefinition, isOpen: Bool) -> some View {
        let isBeaten = player.progress.beatenBosses.contains(boss.id)
        return VStack(alignment: .leading, spacing: KPSpacing.sm) {
            HStack(alignment: .top, spacing: KPSpacing.sm) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(boss.bot.name).kpText(.title).lineLimit(1).minimumScaleFactor(0.7)
                        if isBeaten { CheckBadge(size: 22) }
                    }
                    Text(boss.bot.flavor).kpText(.caption, KPColor.Text.secondary)
                    HStack(spacing: 8) {
                        Text("Difficulty").kpText(.caption, KPColor.Text.secondary)
                        DifficultyPawns(tier: boss.bot.tier)
                    }
                }
                Spacer(minLength: 0)
                AssetPlaceholder("bot-\(boss.bot.artID)-taunt", systemIcon: "person.fill", height: 112)
                    .saturation(isOpen ? 1 : 0)
                    .opacity(isOpen ? 1 : 0.55)
                    .fixedSize()
            }
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(KPColor.Accent.gold)
                Text(boss.rule).kpText(.label).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(10)
            .kpCard(KPColor.Background.gold, border: KPColor.Card.goldBorder, radius: KPRadius.md)
            if isOpen { StarGoals(stars: player.progress.stars(against: boss)) }
            HStack(spacing: KPSpacing.md) {
                if isBeaten {
                    Text("Prize won").kpText(.label, KPColor.successText)
                } else {
                    HStack(spacing: 6) { XPBadge(size: 26); Text("+\(boss.prize.xp) XP").kpText(.label, KPColor.Brand.dark) }
                    HStack(spacing: 6) { CoinView(size: 24); Text("+\(boss.prize.coins)").kpText(.label, KPColor.Accent.goldText) }
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            if isOpen {
                if let game = router.saved(.boss), game.botID == boss.id {
                    ResumeBanner(game: game)
                } else {
                    Button(isBeaten ? "Battle again" : "Battle \(boss.bot.shortName)") { router.battle(boss, for: player) }.buttonStyle(.kpPrimary)
                }
            } else {
                HStack(spacing: 8) {
                    LockBadge(size: 28)
                    Text("Pass \(boss.stopsNeeded - player.stopsPassed) more path \(boss.stopsNeeded - player.stopsPassed == 1 ? "stop" : "stops") to open")
                        .kpText(.label, KPColor.Text.secondary)
                }
                .frame(minHeight: 44)
            }
        }
        .padding(KPSpacing.md)
        .kpCard(KPColor.softFill)
    }
}
