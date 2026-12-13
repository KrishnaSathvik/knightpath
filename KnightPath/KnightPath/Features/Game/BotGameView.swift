import SwiftUI
import SwiftData
import ChessKit

struct BotGameView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    @Environment(\.dismiss) private var dismiss
    
    @State private var viewModel: BotGameViewModel
    @State private var showPostGame = false
    @State private var postAccuracy: Double = 0
    @State private var postStars: Int = 0
    @State private var postXP: Int = 0
    @State private var postCoins: Int = 0
    @State private var bestLabel: String?
    @State private var worstLabel: String?
    @State private var bestPly: Int?
    @State private var worstPly: Int?
    @State private var reviewMoves: [MoveReviewItem] = []
    @State private var pathStore = PathProgressStore()
    
    init(bot: BotDefinition, playerColor: PieceColor = .white) {
        self._viewModel = State(initialValue: BotGameViewModel(bot: bot, playerColor: playerColor))
    }
    
    var body: some View {
        ZStack {
            KPColor.Background.base.ignoresSafeArea()
            
            VStack(spacing: KPSpacing.lg) {
                botHUD
                
                ZStack {
                    BoardView(viewModel: viewModel.gameViewModel)
                        .padding(.horizontal, KPSpacing.md)
                        .overlay(hintOverlay)
                        .onChange(of: viewModel.gameViewModel.gameState.moveHistory.count) { oldCount, newCount in
                            if newCount > oldCount {
                                // Ensure bot responds even when BoardView mutates GameViewModel directly
                                Task { await viewModel.handleExternalMoveIfNeeded() }
                            }
                        }
                    
                    if case .promotion(_, let pieces) = viewModel.gameViewModel.phase {
                        VStack {
                            Spacer()
                            PromotionPicker(availablePieces: pieces) { kind in
                                viewModel.gameViewModel.promoteTopiece(kind)
                            }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                }
                
                playerHUD
                actionButtons
            }
            .padding(.vertical, KPSpacing.lg)
            .padding(.bottom, 24)
            
            if viewModel.isThinking {
                thinkingOverlay
            }
            
            if showPostGame {
                PostGameView(
                    result: currentResult,
                    playerColor: viewModel.playerColor,
                    botName: viewModel.bot.name,
                    accuracy: postAccuracy,
                    stars: postStars,
                    xpEarned: postXP,
                    coinsEarned: postCoins,
                    hintsUsed: viewModel.hintSystem.hintsUsed,
                    bestMoveLabel: bestLabel,
                    worstMoveLabel: worstLabel,
                    reviewMoves: reviewMoves,
                    bestPlyIndex: bestPly,
                    worstPlyIndex: worstPly,
                    onDismiss: {
                        showPostGame = false
                        dismiss()
                    },
                    onRematch: {
                        showPostGame = false
                        viewModel.reset()
                    }
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.bot.name)
                    .font(KPFont.displaySmall())
                    .foregroundColor(KPColor.Text.primary)
            }
        }
        .onChange(of: viewModel.gameViewModel.phase) { _, phase in
            if case .over = phase {
                GameStateManager.clearSavedGame()
                Task { await presentPostGame() }
            }
        }
        .onDisappear {
            if case .playing = viewModel.gameViewModel.phase {
                viewModel.persistInterruptedGame()
            }
        }
    }
    
    private var currentResult: GameResult {
        if case .over(let result) = viewModel.gameViewModel.phase {
            return result
        }
        return .draw
    }
    
    private var botHUD: some View {
        HStack {
            AssetPlaceholder("bot-\(viewModel.bot.id)-neutral", systemIcon: "person.circle", size: 50)
            
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(viewModel.bot.name)
                    .font(KPFont.bodyLarge())
                    .fontWeight(.bold)
                    .foregroundColor(KPColor.Text.primary)
                
                HStack(spacing: KPSpacing.xxs) {
                    ForEach(0..<viewModel.bot.difficultyTier, id: \.self) { _ in
                        Circle()
                            .fill(KPColor.Brand.primary)
                            .frame(width: 6, height: 6)
                    }
                }
            }
            
            Spacer()
            
            if let taunt = viewModel.currentTaunt {
                speechBubble(text: taunt)
            }
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private var playerHUD: some View {
        HStack {
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text("You")
                    .font(KPFont.bodyLarge())
                    .fontWeight(.bold)
                    .foregroundColor(KPColor.Text.primary)
                
                Text(viewModel.playerColor == .white ? "White" : "Black")
                    .font(KPFont.captionLarge())
                    .foregroundColor(KPColor.Text.secondary)
                
                let diff = viewModel.gameViewModel.materialDiff
                let shown = viewModel.playerColor == .white ? diff : -diff
                if shown != 0 {
                    Text(shown > 0 ? "+\(shown)" : "\(shown)")
                        .font(KPFont.captionLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(shown > 0 ? KPColor.success : KPColor.danger)
                        .accessibilityLabel("Material \(shown > 0 ? "up" : "down") \(abs(shown))")
                }
            }
            
            Spacer()
            
            KPPill(
                icon: "lightbulb.fill",
                text: "\(viewModel.hintSystem.hintsAvailable)",
                color: viewModel.hintSystem.canUseHint() ? KPColor.Accent.gold : KPColor.Text.secondary
            )
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private var actionButtons: some View {
        HStack(spacing: KPSpacing.md) {
            Button {
                viewModel.reset()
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
            .accessibilityLabel("Reset")
            
            Button {
                Task { await viewModel.requestHint() }
            } label: {
                HStack(spacing: KPSpacing.xs) {
                    Image(systemName: "lightbulb.fill")
                    Text("Hint")
                        .font(KPFont.bodySmall())
                }
                .foregroundColor(viewModel.hintSystem.canUseHint() ? KPColor.Accent.gold : KPColor.Text.secondary)
                .padding(.horizontal, KPSpacing.md)
                .frame(minHeight: 44)
                .background(
                    Capsule()
                        .fill(KPColor.Background.base)
                        .shadow(color: KPColor.Card.border, radius: 2)
                )
            }
            .disabled(!viewModel.hintSystem.canUseHint())
            
            Spacer()
            
            Button {
                viewModel.gameViewModel.apply(.draw)
            } label: {
                Text("Draw")
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.Text.secondary)
                    .padding(.horizontal, KPSpacing.sm)
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("Offer draw")
            
            Button {
                viewModel.resign()
            } label: {
                HStack(spacing: KPSpacing.xs) {
                    Image(systemName: "flag.fill")
                    Text("Resign")
                        .font(KPFont.bodySmall())
                }
                .foregroundColor(KPColor.danger)
                .padding(.horizontal, KPSpacing.md)
                .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private var hintOverlay: some View {
        GeometryReader { geometry in
            if let hint = viewModel.hintSystem.currentHint {
                let squareSize = geometry.size.width / 8
                let fromX = CGFloat(fileIndex(hint.from)) * squareSize + squareSize / 2
                let fromY = CGFloat(7 - rankIndex(hint.from)) * squareSize + squareSize / 2
                let toX = CGFloat(fileIndex(hint.to)) * squareSize + squareSize / 2
                let toY = CGFloat(7 - rankIndex(hint.to)) * squareSize + squareSize / 2
                
                Path { path in
                    path.move(to: CGPoint(x: fromX, y: fromY))
                    path.addLine(to: CGPoint(x: toX, y: toY))
                }
                .stroke(KPColor.Accent.gold, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                
                Circle()
                    .fill(KPColor.Accent.gold)
                    .frame(width: 16, height: 16)
                    .position(x: toX, y: toY)
            }
        }
        .allowsHitTesting(false)
    }
    
    private var thinkingOverlay: some View {
        VStack {
            HStack {
                Spacer()
                HStack(spacing: KPSpacing.xs) {
                    ProgressView()
                        .tint(KPColor.Brand.primary)
                    Text("Thinking...")
                        .font(KPFont.bodySmall())
                        .foregroundColor(KPColor.Text.primary)
                }
                .padding(KPSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: KPRadius.md)
                        .fill(KPColor.Background.base)
                        .shadow(color: .black.opacity(0.2), radius: 8)
                )
                .padding(.trailing, KPSpacing.lg)
            }
            Spacer()
        }
        .allowsHitTesting(false)
    }
    
    private func speechBubble(text: String) -> some View {
        Text(text)
            .font(KPFont.captionLarge())
            .foregroundColor(KPColor.Text.primary)
            .padding(.horizontal, KPSpacing.sm)
            .padding(.vertical, KPSpacing.xs)
            .background(
                Capsule()
                    .fill(KPColor.Background.base)
                    .shadow(color: KPColor.Card.border, radius: 2)
            )
    }
    
    private func presentPostGame() async {
        let accuracy = await viewModel.getAccuracy()
        let labels = await viewModel.bestAndWorstLabels()
        let reviews = await viewModel.reviewItems()
        
        let rewards = RewardCalculator.calculateRewards(
            gameType: .pathBotMatch(tier: viewModel.bot.difficultyTier, isReplay: false),
            result: currentResult,
            accuracy: accuracy,
            hintsUsed: viewModel.hintSystem.hintsUsed,
            playerColor: viewModel.playerColor
        )
        
        if let profile = profiles.first {
            profile.addXP(rewards.xp)
            profile.addCoins(rewards.coins)
            
            let won: Bool = {
                switch currentResult {
                case .checkmate(let w), .resignation(let w):
                    return w == viewModel.playerColor
                default:
                    return false
                }
            }()
            
            if won {
                let nodeId = PathData.nodeId(forBotId: viewModel.bot.id)
                pathStore.completeNode(
                    id: nodeId ?? "c1-ryan",
                    stars: max(1, rewards.stars),
                    profile: profile,
                    context: modelContext
                )
            }
            
            try? modelContext.save()
        }
        
        await MainActor.run {
            postAccuracy = accuracy
            postStars = rewards.stars
            postXP = rewards.xp
            postCoins = rewards.coins
            bestLabel = labels.best
            worstLabel = labels.worst
            bestPly = labels.bestPly
            worstPly = labels.worstPly
            reviewMoves = reviews
            showPostGame = true
        }
    }
    
    private func fileIndex(_ square: Square) -> Int {
        square.file.rawValue
    }
    
    private func rankIndex(_ square: Square) -> Int {
        square.rank.rawValue - 1
    }
}

#Preview {
    NavigationStack {
        BotGameView(bot: BotRoster.rookieRyan)
    }
    .modelContainer(for: PlayerProfile.self, inMemory: true)
}
