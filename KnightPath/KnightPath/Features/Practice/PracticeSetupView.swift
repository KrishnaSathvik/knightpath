import SwiftUI
import SwiftData

struct PracticeSetupView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    
    @State private var selectedBotIndex = 0
    @State private var selectedColorIndex = 0
    @State private var showGame = false
    
    private var profile: PlayerProfile {
        profiles.first ?? PlayerProfile()
    }
    
    private var unlockedBots: [BotDefinition] {
        let unlockedIds = Set(profile.botProgresses.filter(\.isUnlocked).map(\.botId))
        let bots = BotRoster.all.filter { unlockedIds.contains($0.id) || $0.id == "ryan" }
        return bots.isEmpty ? [BotRoster.rookieRyan] : bots
    }
    
    private var selectedBot: BotDefinition {
        let bots = unlockedBots
        guard selectedBotIndex < bots.count else { return BotRoster.rookieRyan }
        return bots[selectedBotIndex]
    }
    
    private var playerColor: PieceColor {
        selectedColorIndex == 0 ? .white : .black
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.xl) {
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    Text("Choose Opponent")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    
                    ForEach(Array(unlockedBots.enumerated()), id: \.element.id) { index, bot in
                        Button {
                            selectedBotIndex = index
                            HapticsService.shared.move()
                        } label: {
                            KPCard(background: selectedBotIndex == index ? .soft : .white) {
                                HStack(spacing: KPSpacing.md) {
                                    AssetPlaceholder("bot-\(bot.id)-neutral", systemIcon: "person.circle", size: 48)
                                    
                                    VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                                        Text(bot.name)
                                            .font(KPFont.bodyLarge())
                                            .fontWeight(.semibold)
                                            .foregroundColor(KPColor.Text.primary)
                                        
                                        Text(bot.persona)
                                            .font(KPFont.captionLarge())
                                            .foregroundColor(KPColor.Text.secondary)
                                            .lineLimit(2)
                                    }
                                    
                                    Spacer()
                                    
                                    if selectedBotIndex == index {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(KPColor.Brand.primary)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    Text("Your Color")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    
                    KPChip(options: ["White", "Black"], selectedIndex: $selectedColorIndex)
                }
                
                KPCard(background: .white) {
                    VStack(alignment: .leading, spacing: KPSpacing.xs) {
                        Label("Unlimited takebacks", systemImage: "arrow.uturn.backward")
                        Label("Coach overlay on", systemImage: "bubble.left.fill")
                        Label("Eval bar on", systemImage: "chart.bar.fill")
                    }
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                KPButton("Start Practice", style: .primary) {
                    showGame = true
                }
            }
            .padding()
        }
        .background(KPColor.Background.soft)
        .navigationTitle("Practice")
        .navigationDestination(isPresented: $showGame) {
            PracticeGameView(bot: selectedBot, playerColor: playerColor)
        }
    }
}

#Preview {
    NavigationStack {
        PracticeSetupView()
    }
    .modelContainer(for: PlayerProfile.self, inMemory: true)
}
