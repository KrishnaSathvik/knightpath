import SwiftUI
import SwiftData

/// Plays a short themed puzzle set for a Path puzzle or trophy node.
struct PathPuzzleSessionView: View {
    let nodeId: String
    let title: String
    let themes: [String]
    let count: Int
    let onFinished: (Int) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var puzzles: [PuzzleDefinition] = []
    @State private var index = 0
    @State private var firstTryCount = 0
    @State private var showComplete = false
    
    var body: some View {
        NavigationStack {
            Group {
                if puzzles.isEmpty {
                    VStack(spacing: KPSpacing.lg) {
                        AssetPlaceholder("pathy-shrug", systemIcon: "puzzlepiece", size: 72)
                        Text("No puzzles loaded")
                            .font(KPFont.body())
                            .foregroundColor(KPColor.Text.secondary)
                    }
                } else if showComplete {
                    completionView
                } else {
                    PuzzlePlayerContainerInline(
                        puzzle: puzzles[index],
                        progressLabel: "Puzzle \(index + 1) of \(puzzles.count)"
                    ) { firstTry in
                        if firstTry { firstTryCount += 1 }
                        advance()
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear {
                if puzzles.isEmpty {
                    puzzles = pickPuzzles()
                }
            }
        }
    }
    
    private var completionView: some View {
        VStack(spacing: KPSpacing.xl) {
            AssetPlaceholder("pathy-cheer", systemIcon: "star.fill", size: 96)
            Text("Node complete")
                .font(KPFont.displayMedium())
                .foregroundColor(KPColor.Text.primary)
            Text(starSummary)
                .font(KPFont.body())
                .foregroundColor(KPColor.Text.secondary)
            KPButton("Collect \(earnedStars)★", style: .primary) {
                onFinished(earnedStars)
                dismiss()
            }
            .padding(.horizontal, KPSpacing.xl)
        }
        .padding()
    }
    
    private var earnedStars: Int {
        guard !puzzles.isEmpty else { return 1 }
        let ratio = Double(firstTryCount) / Double(puzzles.count)
        if ratio >= 0.8 { return 3 }
        if ratio >= 0.4 { return 2 }
        return 1
    }
    
    private var starSummary: String {
        "\(firstTryCount)/\(puzzles.count) first-try · \(earnedStars) stars"
    }
    
    private func advance() {
        if index + 1 < puzzles.count {
            index += 1
        } else {
            showComplete = true
        }
    }
    
    private func pickPuzzles() -> [PuzzleDefinition] {
        var pool = PuzzleCatalog.puzzles(matchingThemes: themes)
        if pool.count < count {
            pool = PuzzleCatalog.allPuzzles()
        }
        return Array(pool.shuffled().prefix(count))
    }
}

/// Lightweight wrapper so Path sessions don’t depend on DailyPuzzles private types.
private struct PuzzlePlayerContainerInline: View {
    let puzzle: PuzzleDefinition
    let progressLabel: String
    let onSolved: (Bool) -> Void
    
    @State private var viewModel: PuzzlePlayerViewModel
    @State private var didReport = false
    
    init(puzzle: PuzzleDefinition, progressLabel: String, onSolved: @escaping (Bool) -> Void) {
        self.puzzle = puzzle
        self.progressLabel = progressLabel
        self.onSolved = onSolved
        _viewModel = State(initialValue: PuzzlePlayerViewModel(puzzle: puzzle))
    }
    
    var body: some View {
        VStack(spacing: KPSpacing.md) {
            Text(progressLabel)
                .font(KPFont.captionLarge())
                .foregroundColor(KPColor.Text.secondary)
            
            BoardView(viewModel: viewModel.gameViewModel)
                .padding(.horizontal, KPSpacing.md)
                .onChange(of: viewModel.gameViewModel.gameState.moveHistory.count) { _, _ in
                    viewModel.handleBoardInteraction()
                }
            
            Label(viewModel.statusMessage, systemImage: viewModel.statusIcon)
                .font(KPFont.body())
                .foregroundColor(viewModel.statusColor)
                .padding()
            
            if viewModel.isSolved {
                KPButton("Next", style: .primary) {
                    guard !didReport else { return }
                    didReport = true
                    onSolved(viewModel.solvedOnFirstTry)
                }
                .padding(.horizontal, KPSpacing.xl)
            }
        }
    }
}
