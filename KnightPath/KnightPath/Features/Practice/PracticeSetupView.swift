import SwiftUI

/// Pick anyone you've met and play without stakes: free hints, take-backs and Pathy's notes.
struct PracticeSetupView: View {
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
                PageTitle(title: "Practice", subtitle: "Free hints, take-backs and tips. No stakes.") { router.homePage = .main }
                HStack(alignment: .bottom, spacing: 0) {
                    AssetPlaceholder("pathy-teach", systemIcon: "figure.wave", height: 96)
                    KPBubble(text: "Work on one idea, or spar with a rival. I'll whisper tips.", role: .label).padding(.bottom, 32)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
                ideas
                VStack(alignment: .leading, spacing: KPSpacing.xs) {
                    Text("Play a rival").kpText(.heading).accessibilityAddTraits(.isHeader)
                    Text("Your side").kpText(.body).fontWeight(.bold)
                    KPSegments(options: [(Side.white, "White"), (.black, "Black"), (.random, "Surprise me")], selection: $side)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(BotRoster.all) { bot in tile(bot, isOpen: open.contains(bot), isOn: bot == pick) }
                }
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, KPSpacing.xs)
        }
        .scrollIndicators(.hidden)
        // Always in reach, however long the list is.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Practice with \(pick.shortName)") { start(pick) }
                .buttonStyle(.kpPrimary)
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.xs)
                .background(Color.white.opacity(0.94))
        }
    }

    /// Puzzles on one idea, as many as they like.
    private var ideas: some View {
        let missed = player.missedPuzzles.count
        return VStack(alignment: .leading, spacing: KPSpacing.xs) {
            Text("Work on an idea").kpText(.heading).accessibilityAddTraits(.isHeader)
            if missed > 0 {
                idea("Try the ones you missed", icon: "arrow.counterclockwise", detail: "\(missed)") { router.route = .puzzleRun(.missed) }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                ForEach(PuzzleTheme.ideas, id: \.self) { theme in
                    idea(theme.idea, icon: theme.icon) { router.route = .puzzleRun(.idea(theme)) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func idea(_ title: String, icon: String, detail: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(KPColor.primaryFill))
                Text(title).kpText(.label).lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                if let detail { Text(detail).kpText(.label, KPColor.Brand.dark).monospacedDigit() }
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 50)
            .kpCard(KPColor.softFill)
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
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
        router.route = .botGame(bot, mode: .practice, color: color, resuming: nil)
    }
}

private extension PuzzleTheme {
    var icon: String {
        switch self {
        case .fork: return "arrow.triangle.branch"
        case .pin: return "pin.fill"
        case .skewer: return "arrow.right.to.line"
        case .mateIn1: return "1.circle.fill"
        case .mateIn2: return "2.circle.fill"
        case .discoveredAttack: return "sparkles"
        case .backRankMate: return "square.stack.3d.down.right.fill"
        case .endgame: return "flag.checkered"
        case .mate, .mixed: return "crown.fill"
        }
    }
}
