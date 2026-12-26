import SwiftUI

/// A game against a bot, on the path or in practice.
struct BotGameView: View {
    @State private var match: BotGameViewModel
    @State private var isFlipped: Bool
    @State private var sheet: Sheet?
    @State private var payout: PlayerProgress.Payout?
    @State private var showsReport = false
    @State private var offersHint = false
    @State private var confirmsResign = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    private enum Sheet: String, Identifiable {
        case moves, menu
        var id: String { rawValue }
    }

    init(bot: BotDefinition, mode: BotGameMode, color: PieceColor = .white, resuming saved: SavedGame? = nil) {
        let match = BotGameViewModel(bot: bot, playerColor: color, mode: mode, resuming: saved)
        _match = State(initialValue: match)
        _isFlipped = State(initialValue: match.playerColor == .black)
    }

    init(boss: BossDefinition) {
        _match = State(initialValue: BotGameViewModel(boss: boss))
        _isFlipped = State(initialValue: false)
    }

    var body: some View {
        ZStack {
            KPBackdrop()
            table
            if showsReport, let result = match.finished {
                PostGameView(match: match, result: result, payout: payout, onRematch: rematch)
                    .transition(.opacity)
            }
        }
        .onAppear {
            match.speechEnabled = player.progress.tauntsOn
            match.start()
            #if DEBUG
            if DemoScreen.requested == .game, DemoScreen.bot == nil, let knight = DemoScreen.posedSquare {
                match.game.tap(knight)
            }
            if DemoScreen.requested == .game { match.pose() }
            #endif
        }
        .onDisappear { match.leave() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { match.leave() } else if phase == .active, !showsReport { match.start() }
        }
        .onChange(of: match.finished) { _, result in
            guard result != nil else { return }
            if let boss = match.boss, payout == nil {
                payout = player.update {
                    $0.finishBoss(boss, won: match.playerWon, accuracy: match.accuracy, hintsUsed: match.hints.used, today: PlayerStore.today)
                }
            } else if match.mode == .path, payout == nil {
                payout = player.update {
                    $0.finishBotGame(bot: match.bot, won: match.playerWon, accuracy: match.accuracy, hintsUsed: match.hints.used,
                                     today: PlayerStore.today)
                }
            }
            withAnimation(.easeInOut(duration: 0.35)) { showsReport = true }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .moves: MoveListSheet(history: match.game.gameState.history, reviews: match.mode == .practice ? match.reviews : [])
            case .menu: menu
            }
        }
        .alert("Out of hints", isPresented: $offersHint) {
            if player.coins >= RewardCalculator.extraHintPrice {
                Button("Buy one for \(RewardCalculator.extraHintPrice) coins") { buyHint() }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text(player.coins >= RewardCalculator.extraHintPrice
                 ? "You have \(player.coins) coins."
                 : "One more costs \(RewardCalculator.extraHintPrice) coins, and you have \(player.coins).")
        }
    }

    // MARK: - Table

    private var table: some View {
        let them = match.playerColor.opposite, us = match.playerColor
        let lead = match.game.materialLead * (us == .white ? 1 : -1)
        return VStack(spacing: KPSpacing.xs) {
            Spacer(minLength: 0)
            HStack(alignment: .center, spacing: KPSpacing.sm) {
                BotPortrait(bot: match.bot, mood: match.mood, size: 84)
                VStack(alignment: .leading, spacing: 2) {
                    Text(match.bot.name).kpText(.body).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.7)
                    speech
                    CapturedRow(kinds: match.game.captures(by: them), side: us, lead: -lead)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, KPSpacing.md)
            Spacer(minLength: 0)
            if player.progress.evalBarOn || match.mode == .practice {
                EvalBar(whiteChance: match.whiteChance).padding(.horizontal, KPSpacing.md)
            }
            BoardView(game: match.game, isFlipped: isFlipped, theme: player.progress.boardTheme, hint: match.hints.current)
                .overlay { PromotionPicker(game: match.game) }
                .padding(.leading, 5)
                .padding(.trailing, 9)
                .frame(maxWidth: 620)
            Spacer(minLength: 0)
            HStack(spacing: KPSpacing.sm) {
                KPAvatarRing(level: player.level, progress: player.levelProgress, size: 78, showsLevel: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text("You").kpText(.body).fontWeight(.bold)
                    CapturedRow(kinds: match.game.captures(by: us), side: them, lead: lead)
                }
                Spacer(minLength: 0)
                if let left = match.movesLeft { MovesLeftPill(left: left) }
            }
            .padding(.horizontal, KPSpacing.md)
            .overlay(alignment: .top) { coach }
            Spacer(minLength: 0)
            tools.padding(.top, KPSpacing.xxs)
        }
        .padding(.vertical, KPSpacing.xs)
    }

    @ViewBuilder
    private var speech: some View {
        Group {
            if let line = match.speech {
                KPBubble(text: line).transition(.scale(scale: 0.7, anchor: .leading).combined(with: .opacity))
            } else if match.isThinking {
                ThinkingDots().transition(.opacity)
            } else {
                Color.clear.frame(width: 1, height: 1)
            }
        }
        .frame(minHeight: 44, alignment: .leading)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: match.speech)
    }

    /// Pathy leans in with a note after a practice move.
    @ViewBuilder
    private var coach: some View {
        if let note = match.coach {
            HStack(spacing: 4) {
                AssetPlaceholder(note.verdict.pathy, systemIcon: "figure.wave", height: 78)
                KPBubble(text: note.text, role: .label)
                Spacer(minLength: 0)
                if note.betterMove != nil {
                    Button("Show me") { match.showBetterMove() }
                        .buttonStyle(KPButtonStyle(look: .secondary, height: 44, fillsWidth: false))
                        .fixedSize()
                        .accessibilityHint("Takes your move back and shows the stronger one")
                }
            }
            .padding(.leading, KPSpacing.sm)
            .padding(.trailing, KPSpacing.md)
            .background(KPColor.Background.base.opacity(0.96))
            .transition(.move(edge: .leading).combined(with: .opacity))
        }
    }

    private var tools: some View {
        HStack(alignment: .top, spacing: 0) {
            GameToolButton(icon: "lightbulb.max.fill", label: "Hint", badge: match.hints.left.map(String.init), isBusy: match.isFindingHint) {
                if match.hints.canUse { Task { await match.hint() } } else { offersHint = true }
            }
            .disabled(!match.canAskForHint)
            if match.mode == .practice {
                GameToolButton(icon: "arrow.uturn.backward", label: "Take Back") { match.takeBack() }
            } else {
                GameToolButton(icon: "arrow.triangle.2.circlepath", label: "Flip Board") { isFlipped.toggle() }
            }
            GameToolButton(icon: "list.bullet", label: "Move List") { sheet = .moves }
            GameToolButton(icon: "line.3.horizontal", label: "Menu") { sheet = .menu }
        }
        .padding(.horizontal, KPSpacing.xs)
    }

    private var menu: some View {
        VStack(spacing: KPSpacing.sm) {
            Text(match.bot.name).kpText(.heading).padding(.top, KPSpacing.lg)
            Button("Keep playing") { sheet = nil }.buttonStyle(.kpPrimary)
            if match.mode == .practice {
                Button("Flip board") { sheet = nil; isFlipped.toggle() }.buttonStyle(.kpSecondary)
                Button("Start over") { sheet = nil; rematch() }.buttonStyle(.kpSecondary)
            } else {
                Button("Offer a draw") { sheet = nil; match.offerDraw() }.buttonStyle(.kpSecondary)
                    .disabled(!match.isPlayersTurn)
            }
            Button(match.mode == .path ? "Save and leave" : match.mode == .boss ? "Leave the battle" : "Leave practice") {
                sheet = nil
                match.leave()
                router.route = nil
            }
            .buttonStyle(.kpSecondary)
            Button("Resign") { confirmsResign = true }.buttonStyle(.kpDanger)
                .confirmationDialog("Resign this game?", isPresented: $confirmsResign, titleVisibility: .visible) {
                    Button("Resign", role: .destructive) { sheet = nil; match.resign() }
                }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.lg)
        .presentationDetents([.height(400), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    // MARK: - Actions

    private func buyHint() {
        // Never charge for a hint that couldn't show.
        guard match.canAskForHint, player.update({ $0.buyHint() }) else { return }
        match.hints.addOne()
        Task { await match.hint() }
    }

    private func rematch() {
        payout = nil
        withAnimation { showsReport = false }
        match.restart()
    }
}

/// Three dots that hop while a bot thinks.
struct ThinkingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle().fill(KPColor.Brand.mist).frame(width: 7, height: 7)
                        .offset(y: reduceMotion ? 0 : -3 * max(0, sin(t * 6 - Double(index) * 0.8)))
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(BubbleShape().fill(KPColor.softFill).shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 3, y: 1))
        .accessibilityLabel("Thinking")
    }
}
