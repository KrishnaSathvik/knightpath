import SwiftUI
import SwiftData

enum HomeDestination: Hashable {
    case passAndPlay
    case practice
    case bot(String)
}

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    
    var onOpenPuzzles: (() -> Void)?
    
    @State private var pathProgress = PathProgressStore()
    @State private var destination: HomeDestination?
    @State private var interruptedGame: GameStateManager.SavedGameState?
    
    private var profile: PlayerProfile {
        if let existing = profiles.first {
            return existing
        }
        let created = PlayerProfile()
        modelContext.insert(created)
        if created.botProgresses.isEmpty {
            let ryan = BotProgress(botId: "ryan")
            created.botProgresses.append(ryan)
        }
        try? modelContext.save()
        return created
    }
    
    private var nextBot: BotDefinition {
        pathProgress.nextAvailableBot ?? BotRoster.rookieRyan
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: KPSpacing.xl) {
                    if let interruptedGame {
                        InterruptedGameBanner(
                            saved: interruptedGame,
                            onResume: {
                                if let botId = interruptedGame.botId {
                                    destination = .bot(botId)
                                }
                                GameStateManager.clearSavedGame()
                                self.interruptedGame = nil
                            },
                            onDiscard: {
                                GameStateManager.clearSavedGame()
                                self.interruptedGame = nil
                            }
                        )
                    }
                    
                    heroCard
                    modeGrid
                }
                .padding()
                .padding(.bottom, 80)
            }
            .background(KPColor.Background.soft)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .navigationDestination(item: $destination) { dest in
                switch dest {
                case .passAndPlay:
                    PassAndPlaySetupView()
                case .practice:
                    PracticeSetupView()
                case .bot(let botId):
                    if let bot = BotRoster.bot(withId: botId) {
                        BotGameView(bot: bot)
                    } else {
                        Text("Bot unavailable")
                    }
                }
            }
            .onAppear {
                pathProgress.applyProgress()
                ensureProfile()
                interruptedGame = GameStateManager.loadSavedGame()
            }
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            HStack(spacing: KPSpacing.sm) {
                AssetPlaceholder("logo-knight-mark", systemIcon: "crown.fill", size: 32)
                Text("KnightPath")
                    .font(KPFont.displaySmall())
                    .foregroundColor(KPColor.Text.primary)
            }
        }
        
        ToolbarItem(placement: .topBarTrailing) {
            HStack(spacing: KPSpacing.sm) {
                KPPill(icon: "bitcoinsign.circle.fill", text: "\(profile.coins)", color: KPColor.Accent.gold)
                
                if profile.currentStreak > 0 {
                    KPPill(icon: "flame.fill", text: "\(profile.currentStreak)", color: KPColor.streak)
                }
            }
        }
        
        ToolbarItem(placement: .topBarLeading) {
            ZStack {
                KPLevelRing(progress: profile.xpProgress, lineWidth: 4)
                    .frame(width: 44, height: 44)
                
                Text("\(profile.level)")
                    .font(KPFont.captionSmall())
                    .fontWeight(.bold)
                    .foregroundColor(KPColor.Text.primary)
            }
            .accessibilityLabel("Level \(profile.level)")
        }
    }
    
    private var heroCard: some View {
        KPCard(background: .soft) {
            VStack(spacing: KPSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: KPSpacing.xs) {
                        Text("Continue Your Path")
                            .font(KPFont.displayMedium())
                            .foregroundColor(KPColor.Text.primary)
                        
                        Text("Next: \(nextBot.name)")
                            .font(KPFont.body())
                            .foregroundColor(KPColor.Text.secondary)
                    }
                    
                    Spacer()
                    
                    AssetPlaceholder("bot-\(nextBot.id)-neutral", systemIcon: "person.circle", size: 60)
                }
                
                KPButton("Challenge", style: .primary) {
                    destination = .bot(nextBot.id)
                }
            }
        }
    }
    
    private var modeGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: KPSpacing.md) {
            modeCard(title: "Pass & Play", icon: "person.2.fill", color: KPColor.Brand.primary, isLocked: false) {
                destination = .passAndPlay
            }
            
            modeCard(title: "Daily Puzzles", icon: "puzzlepiece.fill", color: KPColor.Accent.gold, isLocked: false) {
                onOpenPuzzles?()
            }
            
            modeCard(title: "Practice", icon: "target", color: KPColor.success, isLocked: false) {
                destination = .practice
            }
            
            modeCard(title: "Boss Battles", icon: "crown.fill", color: KPColor.danger, isLocked: true) {}
        }
    }
    
    private func modeCard(title: String, icon: String, color: Color, isLocked: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            KPCard(background: .white) {
                VStack(spacing: KPSpacing.sm) {
                    ZStack {
                        Circle()
                            .fill(color.opacity(0.2))
                            .frame(width: 60, height: 60)
                        
                        Image(systemName: icon)
                            .font(.system(size: 28))
                            .foregroundColor(color)
                    }
                    
                    Text(title)
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                        .multilineTextAlignment(.center)
                    
                    if isLocked {
                        Text("Coming Soon")
                            .font(KPFont.captionSmall())
                            .foregroundColor(KPColor.Text.secondary)
                    }
                }
                .frame(height: 140)
                .opacity(isLocked ? 0.6 : 1.0)
            }
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
        .accessibilityLabel(isLocked ? "\(title), coming soon" : title)
    }
    
    private func ensureProfile() {
        if profiles.isEmpty {
            let created = PlayerProfile()
            modelContext.insert(created)
            created.botProgresses.append(BotProgress(botId: "ryan"))
            try? modelContext.save()
        }
    }
}

extension HomeDestination: Identifiable {
    var id: String {
        switch self {
        case .passAndPlay: return "passAndPlay"
        case .practice: return "practice"
        case .bot(let id): return "bot-\(id)"
        }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: PlayerProfile.self, inMemory: true)
}
