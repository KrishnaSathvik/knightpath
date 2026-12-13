import SwiftUI
import ChessKit

struct PracticeGameView: View {
    let bot: BotDefinition
    let playerColor: PieceColor
    
    @State private var viewModel: PracticeViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(bot: BotDefinition, playerColor: PieceColor) {
        self.bot = bot
        self.playerColor = playerColor
        _viewModel = State(initialValue: PracticeViewModel(bot: bot, playerColor: playerColor))
    }
    
    var body: some View {
        ZStack {
            KPColor.Background.base.ignoresSafeArea()
            
            VStack(spacing: KPSpacing.md) {
                botHeader
                
                if let coach = viewModel.coachMessage {
                    coachBubble(coach)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                
                HStack(alignment: .top, spacing: KPSpacing.sm) {
                    if viewModel.showEvalBar {
                        evalBar
                    }
                    
                    BoardView(viewModel: viewModel.gameViewModel)
                        .onChange(of: viewModel.gameViewModel.gameState.moveHistory.count) { oldCount, newCount in
                            if newCount > oldCount {
                                Task { await viewModel.handleMoveCommitted() }
                            }
                        }
                }
                .padding(.horizontal, KPSpacing.md)
                
                controls
            }
            .padding(.vertical, KPSpacing.md)
            
            if case .over(let result) = viewModel.gameViewModel.phase {
                gameOverOverlay(result)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: {
                    HStack(spacing: KPSpacing.xs) {
                        Image(systemName: "chevron.left")
                        Text("Exit")
                    }
                    .foregroundColor(KPColor.Brand.primary)
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                Text("Practice")
                    .font(KPFont.captionLarge())
                    .foregroundColor(KPColor.Text.secondary)
            }
        }
        .animation(.spring(response: 0.35), value: viewModel.coachMessage?.text)
    }
    
    private var botHeader: some View {
        HStack(spacing: KPSpacing.md) {
            AssetPlaceholder("bot-\(bot.id)-neutral", systemIcon: "person.circle", size: 44)
            
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(bot.name)
                    .font(KPFont.bodyLarge())
                    .fontWeight(.semibold)
                    .foregroundColor(KPColor.Text.primary)
                
                Text(viewModel.isThinking ? "Thinking…" : "Ready")
                    .font(KPFont.captionLarge())
                    .foregroundColor(viewModel.isThinking ? KPColor.Brand.primary : KPColor.Text.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private func coachBubble(_ message: CoachMessage) -> some View {
        HStack(alignment: .top, spacing: KPSpacing.sm) {
            AssetPlaceholder("pathy-teach", systemIcon: "figure.wave", size: 40)
            
            Text(message.text)
                .font(KPFont.body())
                .foregroundColor(KPColor.Text.primary)
                .padding(KPSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KPRadius.lg)
                        .fill(KPColor.Background.soft)
                        .overlay(
                            RoundedRectangle(cornerRadius: KPRadius.lg)
                                .stroke(message.severity.color.opacity(0.4), lineWidth: 2)
                        )
                )
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.lg)
        .accessibilityLabel("Pathy says: \(message.text)")
    }
    
    private var evalBar: some View {
        GeometryReader { geo in
            let whiteShare = viewModel.evalBarWhiteShare
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: KPRadius.xs)
                    .fill(Color.black.opacity(0.85))
                
                RoundedRectangle(cornerRadius: KPRadius.xs)
                    .fill(Color.white)
                    .frame(height: geo.size.height * whiteShare)
            }
        }
        .frame(width: 14)
        .padding(.leading, KPSpacing.xs)
        .accessibilityLabel("Evaluation bar")
    }
    
    private var controls: some View {
        HStack(spacing: KPSpacing.md) {
            Button {
                viewModel.takeback()
            } label: {
                Label("Takeback", systemImage: "arrow.uturn.backward")
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.Text.primary)
                    .frame(minWidth: 44, minHeight: 44)
                    .padding(.horizontal, KPSpacing.sm)
                    .background(Capsule().fill(KPColor.Background.soft))
            }
            .disabled(!viewModel.gameViewModel.canUndo || viewModel.isThinking)
            
            Button {
                Task { await viewModel.requestHint() }
            } label: {
                Label("Hint", systemImage: "lightbulb.fill")
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.Accent.gold)
                    .frame(minWidth: 44, minHeight: 44)
                    .padding(.horizontal, KPSpacing.sm)
                    .background(Capsule().fill(KPColor.Accent.gold.opacity(0.15)))
            }
            .disabled(viewModel.isThinking)
            
            Spacer()
            
            Button {
                viewModel.gameViewModel.resign()
            } label: {
                Text("Resign")
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.danger)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(.horizontal, KPSpacing.lg)
    }
    
    private func gameOverOverlay(_ result: GameResult) -> some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            
            KPCard(background: .white) {
                VStack(spacing: KPSpacing.lg) {
                    Text(resultTitle(result))
                        .font(KPFont.displayLarge())
                        .foregroundColor(KPColor.Text.primary)
                    
                    Text("Practice games don’t award XP — keep learning.")
                        .font(KPFont.body())
                        .foregroundColor(KPColor.Text.secondary)
                        .multilineTextAlignment(.center)
                    
                    KPButton("Play Again", style: .primary) {
                        viewModel.reset()
                    }
                    
                    KPButton("Done", style: .secondary) {
                        dismiss()
                    }
                }
                .padding(KPSpacing.lg)
            }
            .padding(KPSpacing.xl)
        }
    }
    
    private func resultTitle(_ result: GameResult) -> String {
        switch result {
        case .checkmate(let winner):
            return winner == playerColor ? "You Win!" : "\(bot.name) Wins"
        case .stalemate, .draw:
            return "Draw"
        case .resignation(let winner):
            return winner == playerColor ? "You Win!" : "Resigned"
        }
    }
}

struct CoachMessage: Equatable {
    enum Severity {
        case tip
        case inaccuracy
        case mistake
        case blunder
        
        var color: Color {
            switch self {
            case .tip: return KPColor.Brand.primary
            case .inaccuracy: return KPColor.Accent.gold
            case .mistake: return KPColor.streak
            case .blunder: return KPColor.danger
            }
        }
    }
    
    let text: String
    let severity: Severity
}

@Observable
final class PracticeViewModel {
    let bot: BotDefinition
    let playerColor: PieceColor
    let gameViewModel: GameViewModel
    let hintSystem: HintSystem
    
    private(set) var isThinking = false
    private(set) var coachMessage: CoachMessage?
    private(set) var showEvalBar = true
    private(set) var evalCentipawns = 0
    
    private var engine: StockfishEngine?
    private var lastAnalyzedMoveCount = 0
    
    var evalBarWhiteShare: Double {
        // Map cp to 0...1 with tanh soft clamp
        let whiteCP = playerColor == .white ? evalCentipawns : -evalCentipawns
        // Actually bar shows white advantage from white's perspective always
        let cp = Double(evalCentipawns)
        let normalized = 0.5 + 0.5 * tanh(cp / 400.0)
        return min(0.95, max(0.05, normalized))
    }
    
    init(bot: BotDefinition, playerColor: PieceColor) {
        self.bot = bot
        self.playerColor = playerColor
        self.gameViewModel = GameViewModel()
        self.hintSystem = HintSystem(maxHints: 99)
        self.engine = StockfishEngine()
        
        Task {
            try? await engine?.start()
            try? await engine?.newGame()
            if playerColor == .black {
                await makeBotMove()
            }
        }
    }
    
    func takeback() {
        guard !isThinking else { return }
        // Undo player + bot reply when possible
        gameViewModel.applyUndo()
        if gameViewModel.gameState.currentPlayer != playerColor {
            gameViewModel.applyUndo()
        }
        coachMessage = CoachMessage(text: "Takeback granted — try a different idea.", severity: .tip)
        lastAnalyzedMoveCount = gameViewModel.gameState.moveHistory.count
    }
    
    func reset() {
        gameViewModel.reset()
        hintSystem.reset()
        coachMessage = nil
        lastAnalyzedMoveCount = 0
        Task {
            try? await engine?.newGame()
            if playerColor == .black {
                await makeBotMove()
            }
        }
    }
    
    func requestHint() async {
        guard let engine,
              gameViewModel.phase == .playing,
              gameViewModel.gameState.currentPlayer == playerColor else { return }
        
        do {
            let candidates = try await engine.analyze(
                position: gameViewModel.gameState.position,
                multiPV: 1,
                depth: 12,
                moveTime: 600
            )
            guard let best = candidates.first,
                  let from = Square.fromUCI(best.from),
                  let to = Square.fromUCI(best.to) else { return }
            hintSystem.showHint(from: from, to: to, evaluation: best.evaluation)
            coachMessage = CoachMessage(text: "Pathy hints: look at \(best.from)\(best.to).", severity: .tip)
        } catch {
            if let move = gameViewModel.gameState.allLegalMoves().first {
                hintSystem.showHint(from: move.from, to: move.to, evaluation: 0)
            }
        }
    }
    
    func handleMoveCommitted() async {
        let count = gameViewModel.gameState.moveHistory.count
        guard count > lastAnalyzedMoveCount else { return }
        
        let moverWasPlayer = (count % 2 == 1) == (playerColor == .white)
        // After a ply, side to move has flipped; previous mover:
        let previousMover: PieceColor = gameViewModel.gameState.currentPlayer.opposite
        let playerJustMoved = previousMover == playerColor
        
        lastAnalyzedMoveCount = count
        
        if playerJustMoved {
            await analyzePlayerMoveForCoach()
            await makeBotMove()
        }
        
        _ = moverWasPlayer
    }
    
    private func analyzePlayerMoveForCoach() async {
        guard let engine else { return }
        
        // Compare current eval vs best eval before move by analyzing current + estimating delta
        do {
            let after = try await engine.analyze(
                position: gameViewModel.gameState.position,
                multiPV: 1,
                depth: 10,
                moveTime: 400
            )
            if let best = after.first {
                // From player's perspective before flip: negative for player means position worsened for side that just moved
                let evalForSideToMove = best.centipawns
                // Side to move is now opponent, so eval is for opponent. Player's eval ≈ -evalForSideToMove
                let playerEvalCP = -evalForSideToMove
                evalCentipawns = playerColor == .white ? playerEvalCP : -playerEvalCP
                
                // Without before-move snapshot, approximate quality via absolute swing heuristics on MultiPV gap
                // Use centipawn of best reply as proxy: large opponent advantage ⇒ player blundered
                let lossPawns = Double(max(0, evalForSideToMove)) / 100.0
                
                if lossPawns >= 2.0 {
                    coachMessage = CoachMessage(
                        text: "Careful — that looks like a blunder. Pathy sees a big drop.",
                        severity: .blunder
                    )
                } else if lossPawns >= 1.0 {
                    coachMessage = CoachMessage(
                        text: "That may be a mistake — watch your hanging pieces.",
                        severity: .mistake
                    )
                } else if lossPawns >= 0.5 {
                    coachMessage = CoachMessage(
                        text: "Slight inaccuracy. There’s a cleaner move nearby.",
                        severity: .inaccuracy
                    )
                } else {
                    coachMessage = CoachMessage(
                        text: "Solid — keep pressing.",
                        severity: .tip
                    )
                }
            }
        } catch {
            // Engine unavailable: skip coach analysis quietly
        }
    }
    
    private func makeBotMove() async {
        guard case .playing = gameViewModel.phase,
              gameViewModel.gameState.currentPlayer != playerColor else { return }
        
        isThinking = true
        let delay = Double.random(in: bot.thinkingDelay)
        try? await Task.sleep(for: .seconds(delay))
        
        if let engine {
            do {
                let moveTime = Int.random(in: bot.moveTimeRange)
                let candidates = try await engine.analyze(
                    position: gameViewModel.gameState.position,
                    multiPV: bot.multiPV,
                    depth: max(5, bot.skillLevel),
                    moveTime: moveTime
                )
                if let selected = bot.selectMove(from: candidates, position: gameViewModel.gameState.position),
                   let from = Square.fromUCI(selected.from),
                   let to = Square.fromUCI(selected.to) {
                    await MainActor.run {
                        gameViewModel.apply(.play(from: from, to: to))
                    }
                    lastAnalyzedMoveCount = gameViewModel.gameState.moveHistory.count
                    if let best = candidates.first {
                        evalCentipawns = best.centipawns
                    }
                    isThinking = false
                    return
                }
            } catch {
                // fall through to legal-move fallback
            }
        }
        
        // Fallback when engine binary unavailable
        if let move = gameViewModel.gameState.allLegalMoves().randomElement() {
            await MainActor.run {
                gameViewModel.apply(.play(from: move.from, to: move.to))
            }
            lastAnalyzedMoveCount = gameViewModel.gameState.moveHistory.count
        }
        isThinking = false
    }
}

#Preview {
    NavigationStack {
        PracticeGameView(bot: BotRoster.rookieRyan, playerColor: .white)
    }
}
