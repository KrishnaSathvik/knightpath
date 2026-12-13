import SwiftUI
import SwiftData

struct DailyPuzzlesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    
    @State private var service = DailyPuzzleService()
    @State private var activePuzzle: PuzzleDefinition?
    
    private var profile: PlayerProfile {
        profiles.first ?? PlayerProfile()
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: KPSpacing.xl) {
                    streakHeader
                    freezeRow
                    puzzlesList
                }
                .padding()
                .padding(.bottom, 80)
            }
            .background(KPColor.Background.soft)
            .navigationTitle("Daily Puzzles")
            .navigationDestination(item: $activePuzzle) { puzzle in
                PuzzlePlayerScreen(puzzle: puzzle, service: service)
            }
            .overlay {
                if service.showPerfectDay {
                    perfectDayOverlay
                }
            }
            .onAppear {
                service.refreshDailySetIfNeeded(playerRating: 1200)
            }
        }
    }
    
    private var streakHeader: some View {
        KPCard(background: .white) {
            HStack(spacing: KPSpacing.lg) {
                VStack(alignment: .leading, spacing: KPSpacing.xs) {
                    HStack(spacing: KPSpacing.xs) {
                        Image(systemName: "flame.fill")
                            .foregroundColor(KPColor.streak)
                        Text("\(service.currentStreak) Day Streak")
                            .font(KPFont.displaySmall())
                            .fontWeight(.bold)
                            .foregroundColor(KPColor.Text.primary)
                    }
                    
                    Text("\(service.completedCount)/5 completed today")
                        .font(KPFont.body())
                        .foregroundColor(KPColor.Text.secondary)
                    
                    Text("\(PuzzleCatalog.allPuzzles().count) puzzles in bank")
                        .font(KPFont.captionLarge())
                        .foregroundColor(KPColor.Text.secondary)
                }
                
                Spacer()
                
                CircularProgressView(progress: Double(service.completedCount) / 5.0)
            }
        }
    }
    
    private var freezeRow: some View {
        KPCard(background: .white) {
            HStack {
                VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                    Text("Streak Freeze")
                        .font(KPFont.bodyLarge())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Text.primary)
                    Text("Owned: \(service.streakFreezes) · Cost 50 coins")
                        .font(KPFont.captionLarge())
                        .foregroundColor(KPColor.Text.secondary)
                }
                
                Spacer()
                
                Button {
                    _ = service.buyStreakFreeze(profile: profile, context: modelContext)
                    HapticsService.shared.tick()
                } label: {
                    Text("Buy")
                        .font(KPFont.bodySmall())
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, KPSpacing.md)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(KPColor.Brand.primary))
                }
                .disabled(profile.coins < 50)
            }
        }
    }
    
    private var puzzlesList: some View {
        VStack(spacing: KPSpacing.md) {
            ForEach(Array(service.todaysPuzzles.enumerated()), id: \.element.id) { index, puzzle in
                puzzleCard(index: index + 1, puzzle: puzzle)
            }
        }
    }
    
    private func puzzleCard(index: Int, puzzle: PuzzleDefinition) -> some View {
        let isCompleted = service.completedIDs.contains(puzzle.id)
        
        return Button {
            activePuzzle = puzzle
        } label: {
            KPCard(background: .white) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(isCompleted ? KPColor.success.opacity(0.2) : KPColor.Brand.primary.opacity(0.2))
                            .frame(width: 50, height: 50)
                        
                        if isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(KPColor.success)
                        } else {
                            Text("\(index)")
                                .font(KPFont.displaySmall())
                                .fontWeight(.bold)
                                .foregroundColor(KPColor.Brand.primary)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                        Text("Puzzle \(index)")
                            .font(KPFont.bodyLarge())
                            .fontWeight(.semibold)
                            .foregroundColor(KPColor.Text.primary)
                        
                        Text(isCompleted ? "Completed · \(puzzle.themes.joined(separator: ", "))" : "\(puzzle.themes.joined(separator: ", ")) · \(puzzle.rating)")
                            .font(KPFont.body())
                            .foregroundColor(KPColor.Text.secondary)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(KPColor.Text.secondary)
                }
                .frame(minHeight: 44)
            }
        }
        .buttonStyle(.plain)
    }
    
    private var perfectDayOverlay: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            
            KPCard(background: .white) {
                VStack(spacing: KPSpacing.lg) {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(KPColor.Accent.gold)
                    
                    Text("Perfect Day!")
                        .font(KPFont.displayLarge())
                        .foregroundColor(KPColor.Text.primary)
                    
                    Text("5/5 first-try. Bonus +50 XP and +50 coins.")
                        .font(KPFont.body())
                        .foregroundColor(KPColor.Text.secondary)
                        .multilineTextAlignment(.center)
                    
                    KPButton("Claim Bonus", style: .primary) {
                        service.consumePerfectDayBonus(into: profile, context: modelContext)
                        HapticsService.shared.checkmate()
                    }
                    
                    KPButton("Later", style: .secondary) {
                        service.dismissPerfectDay()
                    }
                }
                .padding(KPSpacing.lg)
            }
            .padding(KPSpacing.xl)
        }
    }
}

private struct PuzzlePlayerScreen: View {
    let puzzle: PuzzleDefinition
    @Bindable var service: DailyPuzzleService
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        PuzzlePlayerContainer(puzzle: puzzle) { firstTry in
            service.markSolved(puzzleID: puzzle.id, firstTry: firstTry)
            if let profile = profiles.first {
                let rewards = RewardCalculator.calculateRewards(
                    gameType: .puzzle,
                    result: .draw,
                    accuracy: 1.0,
                    hintsUsed: 0,
                    playerColor: .white
                )
                profile.addXP(rewards.xp)
                profile.addCoins(rewards.coins)
                try? modelContext.save()
            }
            dismiss()
        } onWrongAttempt: {
            service.markWrongAttempt(puzzleID: puzzle.id)
        } onExit: {
            dismiss()
        }
    }
}

/// Puzzle player that observes board moves via move-history changes.
private struct PuzzlePlayerContainer: View {
    let puzzle: PuzzleDefinition
    let onSolved: (_ firstTry: Bool) -> Void
    let onWrongAttempt: () -> Void
    let onExit: () -> Void
    
    @State private var viewModel: PuzzlePlayerViewModel
    @State private var shakeOffset: CGFloat = 0
    
    init(
        puzzle: PuzzleDefinition,
        onSolved: @escaping (_ firstTry: Bool) -> Void,
        onWrongAttempt: @escaping () -> Void,
        onExit: @escaping () -> Void
    ) {
        self.puzzle = puzzle
        self.onSolved = onSolved
        self.onWrongAttempt = onWrongAttempt
        self.onExit = onExit
        _viewModel = State(initialValue: PuzzlePlayerViewModel(puzzle: puzzle))
    }
    
    var body: some View {
        ZStack {
            KPColor.Background.soft.ignoresSafeArea()
            
            VStack(spacing: KPSpacing.lg) {
                HStack {
                    VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                        Text(puzzle.themes.first?.capitalized ?? "Puzzle")
                            .font(KPFont.displaySmall())
                            .foregroundColor(KPColor.Text.primary)
                        Text("Rating \(puzzle.rating)")
                            .font(KPFont.captionLarge())
                            .foregroundColor(KPColor.Text.secondary)
                    }
                    Spacer()
                    Text(viewModel.sideToMoveLabel)
                        .font(KPFont.bodySmall())
                        .fontWeight(.semibold)
                        .foregroundColor(KPColor.Brand.primary)
                }
                .padding(.horizontal, KPSpacing.lg)
                
                BoardView(viewModel: viewModel.gameViewModel)
                    .padding(.horizontal, KPSpacing.md)
                    .offset(x: shakeOffset)
                    .onChange(of: viewModel.gameViewModel.gameState.moveHistory.count) { oldCount, newCount in
                        if newCount > oldCount {
                            let beforeFirstTry = viewModel.solvedOnFirstTry
                            viewModel.handleBoardInteraction()
                            if !viewModel.solvedOnFirstTry && beforeFirstTry {
                                onWrongAttempt()
                            }
                        }
                    }
                
                KPCard(background: .white) {
                    HStack {
                        Image(systemName: viewModel.statusIcon)
                            .foregroundColor(viewModel.statusColor)
                        Text(viewModel.statusMessage)
                            .font(KPFont.body())
                            .foregroundColor(KPColor.Text.primary)
                        Spacer()
                    }
                }
                .padding(.horizontal, KPSpacing.lg)
                
                if viewModel.isSolved {
                    KPButton("Continue", style: .primary) {
                        onSolved(viewModel.solvedOnFirstTry)
                    }
                    .padding(.horizontal, KPSpacing.lg)
                }
            }
            .padding(.vertical, KPSpacing.lg)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onExit) {
                    HStack(spacing: KPSpacing.xs) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .foregroundColor(KPColor.Brand.primary)
                }
            }
        }
        .onChange(of: viewModel.shouldShake) { _, shouldShake in
            guard shouldShake else { return }
            HapticsService.shared.rigid()
            withAnimation(.default) { shakeOffset = 10 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(.default) { shakeOffset = -10 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.default) { shakeOffset = 0 }
            }
            viewModel.clearShake()
        }
    }
}

struct CircularProgressView: View {
    let progress: Double
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(KPColor.Card.border, lineWidth: 6)
                .frame(width: 60, height: 60)
            
            Circle()
                .trim(from: 0, to: progress)
                .stroke(KPColor.success, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .frame(width: 60, height: 60)
                .rotationEffect(.degrees(-90))
            
            Text("\(Int(progress * 5))/5")
                .font(KPFont.bodySmall())
                .fontWeight(.bold)
                .foregroundColor(KPColor.Text.primary)
        }
        .accessibilityLabel("\(Int(progress * 5)) of 5 puzzles complete")
    }
}

#Preview {
    DailyPuzzlesView()
        .modelContainer(for: PlayerProfile.self, inMemory: true)
}
