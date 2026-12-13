import SwiftUI

struct InterruptedGameBanner: View {
    let saved: GameStateManager.SavedGameState
    let onResume: () -> Void
    let onDiscard: () -> Void
    
    var body: some View {
        KPCard(background: .white) {
            VStack(alignment: .leading, spacing: KPSpacing.sm) {
                Text("Resume game?")
                    .font(KPFont.displaySmall())
                    .foregroundColor(KPColor.Text.primary)
                
                Text(subtitle)
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
                
                HStack(spacing: KPSpacing.sm) {
                    KPButton("Resume", style: .primary) {
                        onResume()
                    }
                    
                    KPButton("Discard", style: .secondary) {
                        onDiscard()
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
    
    private var subtitle: String {
        if let botId = saved.botId, let bot = BotRoster.bot(withId: botId) {
            return "Unfinished game vs \(bot.name)"
        }
        return "You left a game in progress"
    }
}
