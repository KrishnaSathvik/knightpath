import SwiftUI
import SwiftData

struct PassAndPlayGameView: View {
    let player1Name: String
    let player2Name: String
    let flipBoard: Bool
    let timerSeconds: Int?
    
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    @Environment(\.dismiss) private var dismiss
    
    @State private var viewModel = GameViewModel()
    @State private var showPassInterstitial = false
    @State private var rotationAngle: Double = 0
    @State private var whiteRemaining: Int = 0
    @State private var blackRemaining: Int = 0
    @State private var ticker: Timer?
    @State private var rewardsGranted = false
    
    var body: some View {
        ZStack {
            KPColor.Background.base.ignoresSafeArea()
            
            VStack(spacing: KPSpacing.lg) {
                playerHUD(
                    name: player2Name,
                    color: .black,
                    seconds: blackRemaining,
                    mirrored: !flipBoard
                )
                
                BoardView(viewModel: viewModel)
                    .padding(.horizontal, KPSpacing.md)
                    .rotationEffect(.degrees(flipBoard ? rotationAngle : 0))
                    .animation(.easeInOut(duration: 0.4), value: rotationAngle)
                
                playerHUD(
                    name: player1Name,
                    color: .white,
                    seconds: whiteRemaining,
                    mirrored: false
                )
                
                actionButtons
            }
            .padding(.vertical, KPSpacing.lg)
            .opacity(showPassInterstitial ? 0 : 1)
            
            if showPassInterstitial {
                passInterstitial
            }
            
            if case .over(let result) = viewModel.phase {
                gameOverOverlay(result: result)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: {
                    HStack(spacing: KPSpacing.xs) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .foregroundColor(KPColor.Brand.primary)
                }
            }
        }
        .onAppear { startClocksIfNeeded() }
        .onDisappear { ticker?.invalidate() }
        .onChange(of: viewModel.gameState.moveHistory.count) { oldCount, newCount in
            guard newCount > oldCount, case .playing = viewModel.phase else { return }
            if flipBoard {
                showPassInterstitial = true
            }
        }
        .onChange(of: viewModel.phase) { _, phase in
            if case .over = phase {
                ticker?.invalidate()
                grantParticipationRewards()
            }
        }
    }
    
    private func playerHUD(name: String, color: PieceColor, seconds: Int, mirrored: Bool) -> some View {
        let isCurrent = viewModel.gameState.currentPlayer == color
        
        return HStack {
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(name)
                    .font(KPFont.bodyLarge())
                    .fontWeight(isCurrent ? .bold : .regular)
                    .foregroundColor(KPColor.Text.primary)
                
                Text(color == .white ? "White" : "Black")
                    .font(KPFont.captionLarge())
                    .foregroundColor(isCurrent ? KPColor.Brand.primary : KPColor.Text.secondary)
            }
            
            Spacer()
            
            if timerSeconds != nil {
                Text(formatClock(seconds))
                    .font(KPFont.displaySmall())
                    .monospacedDigit()
                    .foregroundColor(seconds <= 30 ? KPColor.danger : KPColor.Text.primary)
                    .padding(.horizontal, KPSpacing.sm)
                    .padding(.vertical, KPSpacing.xxs)
                    .background(
                        RoundedRectangle(cornerRadius: KPRadius.sm)
                            .fill(isCurrent ? KPColor.Brand.primary.opacity(0.15) : KPColor.Background.soft)
                    )
                    .accessibilityLabel("\(name) clock \(formatClock(seconds))")
            }
        }
        .padding(.horizontal, KPSpacing.lg)
        .opacity(isCurrent ? 1.0 : 0.6)
        .rotationEffect(.degrees(mirrored ? 180 : 0))
    }
    
    private var actionButtons: some View {
        HStack(spacing: KPSpacing.md) {
            Button {
                viewModel.reset()
                rewardsGranted = false
                startClocksIfNeeded()
                rotationAngle = 0
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 20))
                    .foregroundColor(KPColor.Text.primary)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(KPColor.Background.base)
                            .shadow(color: KPColor.Card.border, radius: 2)
                    )
            }
            .accessibilityLabel("Reset game")
            
            Spacer()
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private var passInterstitial: some View {
        ZStack {
            KPColor.Brand.primary.opacity(0.95)
                .ignoresSafeArea()
            
            VStack(spacing: KPSpacing.xl) {
                Image(systemName: "arrow.turn.down.right")
                    .font(.system(size: 60))
                    .foregroundColor(.white)
                
                Text("Pass to \(viewModel.gameState.currentPlayer == .white ? player1Name : player2Name)")
                    .font(KPFont.displayLarge())
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Tap when ready")
                    .font(KPFont.body())
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding()
        }
        .onTapGesture {
            withAnimation {
                rotationAngle += 180
                showPassInterstitial = false
            }
        }
        .accessibilityLabel("Pass the device. Tap when ready.")
        .accessibilityAddTraits(.isButton)
    }
    
    private func gameOverOverlay(result: GameResult) -> some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            
            KPCard(background: .white) {
                VStack(spacing: KPSpacing.lg) {
                    Text(resultTitle(result))
                        .font(KPFont.displayLarge())
                        .foregroundColor(KPColor.Text.primary)
                    
                    Text("Both players earned +15 XP and +5 coins")
                        .font(KPFont.body())
                        .foregroundColor(KPColor.Text.secondary)
                        .multilineTextAlignment(.center)
                    
                    KPButton("New Game", style: .primary) {
                        viewModel.reset()
                        rewardsGranted = false
                        rotationAngle = 0
                        startClocksIfNeeded()
                    }
                    
                    KPButton("Back to Menu", style: .secondary) {
                        dismiss()
                    }
                }
                .padding(KPSpacing.xl)
            }
            .padding(KPSpacing.xl)
        }
    }
    
    private func startClocksIfNeeded() {
        ticker?.invalidate()
        guard let timerSeconds else {
            whiteRemaining = 0
            blackRemaining = 0
            return
        }
        whiteRemaining = timerSeconds
        blackRemaining = timerSeconds
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            tickClock()
        }
    }
    
    private func tickClock() {
        guard case .playing = viewModel.phase, timerSeconds != nil else { return }
        
        if viewModel.gameState.currentPlayer == .white {
            whiteRemaining = max(0, whiteRemaining - 1)
            if whiteRemaining == 0 {
                ticker?.invalidate()
                viewModel.resign()
            }
        } else {
            blackRemaining = max(0, blackRemaining - 1)
            if blackRemaining == 0 {
                ticker?.invalidate()
                viewModel.resign()
            }
        }
        
        if whiteRemaining <= 10 || blackRemaining <= 10 {
            HapticsService.shared.tick()
        }
    }
    
    private func grantParticipationRewards() {
        guard !rewardsGranted else { return }
        rewardsGranted = true
        
        let rewards = RewardCalculator.calculateRewards(
            gameType: .passAndPlay,
            result: .draw,
            accuracy: 0,
            hintsUsed: 0,
            playerColor: .white
        )
        
        // Participation for both players — single local profile gets 2× in couch play
        if let profile = profiles.first {
            profile.addXP(rewards.xp * 2)
            profile.addCoins(rewards.coins * 2)
            try? modelContext.save()
        }
    }
    
    private func formatClock(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
    
    private func resultTitle(_ result: GameResult) -> String {
        switch result {
        case .checkmate(let winner), .resignation(let winner):
            return "\(winner == .white ? player1Name : player2Name) Wins!"
        case .stalemate:
            return "Stalemate"
        case .draw:
            return "Draw"
        }
    }
}

#Preview {
    NavigationStack {
        PassAndPlayGameView(player1Name: "Alice", player2Name: "Bob", flipBoard: true, timerSeconds: 300)
    }
    .modelContainer(for: PlayerProfile.self, inMemory: true)
}
