import SwiftUI

/// Pick anyone you've met and play without stakes: free hints, take-backs and Pathy's notes.
struct SparringSetupView: View {
    private enum Side: Hashable { case white, black, random }

    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var chosen: String?
    @State private var side = Side.white

    var body: some View {
        let open = player.practiceBots
        let pick = open.first { $0.id == chosen } ?? open.last ?? BotRoster.rookieRyan
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                PageTitle(title: "Spar with a Rival", subtitle: "Coached practice. No XP or coins.") { router.homePage = .main }
                HStack(alignment: .bottom, spacing: 0) {
                    AssetPlaceholder("pathy-teach", systemIcon: "figure.wave", height: 96)
                    KPBubble(text: "Pick anyone you've met. I'll coach every move, and hints and take-backs are free.", role: .label).padding(.bottom, 32)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
                if let game = router.saved(.practice) { ResumeBanner(game: game) }
                VStack(alignment: .leading, spacing: KPSpacing.xs) {
                    Text("Your side").kpText(.heading).accessibilityAddTraits(.isHeader)
                    KPSegments(options: [(Side.white, "White"), (.black, "Black"), (.random, "Surprise me")], selection: $side)
                }
                Text("Your rival").kpText(.heading).accessibilityAddTraits(.isHeader).frame(maxWidth: .infinity, alignment: .leading)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(BotRoster.all) { bot in tile(bot, isOpen: open.contains(bot), isOn: bot == pick) }
                }
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, KPSpacing.xs)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            guard let rival = router.sparringRival else { return }
            chosen = rival
            if PathData.playerColor(against: rival) == .black { side = .black }
            router.sparringRival = nil
        }
        // Always in reach, however long the list is.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Spar with \(pick.shortName)") { start(pick) }
                .buttonStyle(.kpPrimary)
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.xs)
                .background(Color.white.opacity(0.94))
        }
    }

    private func tile(_ bot: BotDefinition, isOpen: Bool, isOn: Bool) -> some View {
        Button { chosen = bot.id } label: {
            VStack(spacing: 5) {
                BotPortrait(bot: bot, size: 74, isRound: true)
                    .saturation(isOpen ? 1 : 0)
                    .opacity(isOpen ? 1 : 0.5)
                    .overlay(alignment: .bottomTrailing) { if !isOpen { LockBadge() } }
                Text(isOpen ? bot.shortName : "???").kpText(.label, isOpen ? KPColor.Text.primary : KPColor.Text.secondary)
                DifficultyPawns(tier: bot.tier, size: 11).opacity(isOpen ? 1 : 0.4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .kpCard(isOn ? KPColor.Background.lavender : .white, border: isOn ? KPColor.Brand.primary : KPColor.Card.border, lineWidth: isOn ? 2.5 : 1)
        }
        .buttonStyle(KPPressStyle())
        .disabled(!isOpen)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isOpen ? "\(bot.name), difficulty \(bot.tier) of 6" : "Locked opponent")
        .accessibilityHint(isOpen ? "" : "Reach them on the path first")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    private func start(_ bot: BotDefinition) {
        let color: PieceColor
        switch side {
        case .white: color = .white
        case .black: color = .black
        case .random: color = Bool.random() ? .white : .black
        }
        router.start(.botGame(bot, mode: .practice, color: color, resuming: nil))
    }
}
