import SwiftUI

/// Who you're about to play, over the dimmed path.
struct OpponentCard: View {
    let bot: BotDefinition
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            Color(hex: 0x15112F).opacity(0.68)
                .ignoresSafeArea()
                .onTapGesture { close() }
                .accessibilityHidden(true)
                .transition(.opacity)
            ViewThatFits(in: .vertical) {
                card(artHeight: 194)
                card(artHeight: 150)
                card(artHeight: 120)
                // Room above for the crown that rises out of the card.
                ScrollView { card(artHeight: 150).padding(.top, 30) }.scrollIndicators(.hidden)
            }
            .frame(maxWidth: 316)
            .padding(.vertical, KPSpacing.md)
            .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
        .kpModal(onEscape: close)
    }

    private func card(artHeight: CGFloat) -> some View {
        let hasBeaten = player.progress.beatenBots.contains(bot.id)
        let pay = RewardCalculator.botGame(tier: bot.tier, won: true, alreadyBeaten: hasBeaten, accuracy: 0, hintsUsed: 1, firstWinToday: false)
        return VStack(spacing: KPSpacing.xs) {
            AssetPlaceholder("bot-\(bot.artID)-neutral", systemIcon: "person.fill", width: 236, height: artHeight, alignment: .bottom)
                .frame(maxWidth: .infinity)
                .overlay { SparkleField(spots: [(0.04, 0.62, 13), (0.92, 0.36, 13), (0.97, 0.58, 11)]) }
                .padding(.top, -46)
            Text(bot.name).kpText(.hero).lineLimit(1).minimumScaleFactor(0.6).padding(.bottom, -4)
            if PathData.playerColor(against: bot.id) == .black {
                Text("You play Black").kpText(.caption, KPColor.Brand.dark).fontWeight(.bold)
            }
            Text(bot.flavor).kpText(.caption, KPColor.Text.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 7) {
                row("Difficulty") { DifficultyPawns(tier: bot.tier) }
                weakness
                StarGoals(stars: player.stars(for: bot))
                    .padding(.vertical, 7)
                    .padding(.horizontal, 6)
                    .kpCard(KPColor.Background.soft, radius: 11, lineWidth: 1)
                HStack(spacing: 8) {
                    reward("+\(pay.xp) XP", KPColor.Brand.dark) { XPBadge(size: 30) }
                    reward("+\(pay.coins) coins", KPColor.Text.primary) { CoinView(size: 27) }
                }
            }
            .padding(.vertical, 4)
            if let game = router.saved(.path), game.botID == bot.id {
                Button("Resume, move \(game.moveNumber)") { router.resume(game) }.buttonStyle(.kpPrimary)
            } else {
                Button("Challenge \(bot.shortName)") { router.challenge(bot, for: player) }.buttonStyle(.kpPrimary)
            }
            Button { close() } label: {
                Text("Not yet")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(KPColor.Brand.dark)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, KPSpacing.md)
        .padding(.top, KPSpacing.md)
        .padding(.bottom, 6)
        .kpCard(KPColor.softFill, radius: 20)
        .overlay(alignment: .topTrailing) { KPIconButton(systemName: "xmark", label: "Close", size: 36, action: close).padding(10) }
    }

    private var weakness: some View {
        HStack(spacing: 10) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 19))
                .foregroundStyle(KPColor.goldFill)
                .frame(width: 34, height: 34)
                .kpCard(radius: 9, lineWidth: 1)
            VStack(alignment: .leading, spacing: 1) {
                Text("Weakness").kpText(.caption, KPColor.Brand.dark).fontWeight(.bold)
                Text(bot.weakness).kpText(.caption).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous).fill(KPColor.Background.lavender)
                .overlay { RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(KPColor.Brand.mist.opacity(0.6), lineWidth: 1) }
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ title: String, @ViewBuilder value: () -> some View) -> some View {
        HStack {
            Text(title).kpText(.caption).fontWeight(.semibold)
            Spacer()
            value()
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 34)
        .kpCard(KPColor.Background.soft, radius: 11, lineWidth: 1)
        .accessibilityElement(children: .combine)
    }

    private func reward(_ text: String, _ color: Color, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 8) {
            icon()
            Text(text).kpText(.label, color).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .kpCard(KPColor.Background.soft, radius: 11, lineWidth: 1)
        .accessibilityElement(children: .combine)
    }

    private func close() { router.opponent = nil }
}
