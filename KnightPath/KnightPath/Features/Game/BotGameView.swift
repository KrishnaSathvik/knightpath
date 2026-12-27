import SwiftUI

/// A game against a bot, on the path or in practice.
struct BotGameView: View {
    @State private var match: BotGameViewModel
    @State private var showsMoves = false
    @State private var showsRules = false
    @State private var question: Question?
    @State private var showsReport = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(GameHistory.self) private var history
    @Environment(\.scenePhase) private var scenePhase

    private enum Question: String, Identifiable {
        case menu, hint, restart, abandon, resign, draw
        var id: String { rawValue }
    }

    init(bot: BotDefinition, mode: BotGameMode, color: PieceColor = .white, resuming saved: SavedGame? = nil) {
        _match = State(initialValue: BotGameViewModel(bot: bot, playerColor: color, mode: mode, resuming: saved))
    }

    init(boss: BossDefinition, resuming saved: SavedGame? = nil) {
        _match = State(initialValue: BotGameViewModel(boss: boss, resuming: saved))
    }

    var body: some View {
        ZStack {
            KPBackdrop()
            table
            if showsReport, let result = match.finished {
                PostGameView(match: match, result: result, payout: match.payout, onRematch: rematch)
                    .transition(.opacity)
            }
        }
        .onAppear {
            match.speechEnabled = player.progress.tauntsOn
            match.settle = { [player] in BotGameView.settle($0, $1, for: player) }
            match.keep = { [history] in history.add($0) }
            match.isCoached = match.mode == .path && player.progress.coaches(match.bot)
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
            showsMoves = false
            question = nil
            withAnimation(.easeInOut(duration: 0.35)) { showsReport = true }
        }
        .sheet(isPresented: $showsMoves) {
            MoveListSheet(history: match.game.gameState.history, reviews: match.mode == .practice ? match.reviews : [])
        }
        .sheet(isPresented: $showsRules) { RulesView() }
        .kpDialog(item: $question, dialog)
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
            BoardView(game: match.game, isFlipped: match.isFlipped, theme: player.progress.boardTheme, hint: match.hints.current)
                .overlay { PromotionPicker(game: match.game) }
                .padding(.leading, 5)
                .padding(.trailing, 9)
                .frame(maxWidth: 620)
            Spacer(minLength: 0)
            HStack(spacing: KPSpacing.sm) {
                KPAvatarRing(avatar: player.progress.avatar, level: player.level, progress: player.levelProgress, size: 78, showsLevel: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text(player.progress.boardName).kpText(.body).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.7)
                    CapturedRow(kinds: match.game.captures(by: us), side: them, lead: lead)
                }
                Spacer(minLength: 0)
                if let left = match.movesLeft { MovesLeftPill(left: left) }
            }
            .padding(.horizontal, KPSpacing.md)
            .overlay(alignment: .top) { coach.animation(.spring(response: 0.35, dampingFraction: 0.8), value: match.tip) }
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

    /// Pathy leans in: a note after a practice move, or a tip in someone's first match.
    @ViewBuilder
    private var coach: some View {
        if let tip = match.tip {
            TipBubble(tip: tip, onClose: match.closeTip)
                .transition(.move(edge: .leading).combined(with: .opacity))
        } else if let note = match.coach {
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
                if match.hints.canUse { Task { await match.hint() } } else { question = .hint }
            }
            .disabled(!match.canAskForHint)
            if match.mode == .practice {
                GameToolButton(icon: "arrow.uturn.backward", label: "Take Back") { match.takeBack() }
            } else {
                GameToolButton(icon: "arrow.triangle.2.circlepath", label: "Flip Board") { match.isFlipped.toggle() }
            }
            GameToolButton(icon: "list.bullet", label: "Move List") { showsMoves = true }
            GameToolButton(icon: "line.3.horizontal", label: "Menu") { question = .menu }
        }
        .padding(.horizontal, KPSpacing.xs)
    }

    // MARK: - Dialogs

    private func dialog(_ question: Question) -> KPDialog {
        switch question {
        case .menu: menu
        case .hint: moreHints
        case .restart:
            KPDialog(art: .picture("pathy-think"), title: "Start this game over?", message: "The moves so far are lost.", choices: [
                .init("Keep playing", look: .primary),
                .init("Start over", look: .danger, action: rematch)
            ])
        case .abandon:
            KPDialog(art: .picture("pathy-think"), title: "Abandon this game?",
                     message: "It won't be saved, and you can't go back to it.", choices: [
                .init("Keep playing", look: .primary),
                .init("Abandon Game", look: .danger) {
                    match.abandon()
                    router.route = nil
                }
            ])
        case .draw:
            KPDialog(art: .rival(match.bot), title: "Offer a draw?",
                     message: "If \(match.bot.shortName) agrees, the game ends with no winner. You can keep playing if not.", choices: [
                .init("Keep playing", look: .primary),
                .init("Offer a draw") { match.offerDraw() }
            ])
        case .resign:
            KPDialog(art: .picture("pathy-wince"), title: "Resign this game?",
                     message: "It ends here as a loss, and resigned games don't pay XP or coins.", choices: [
                .init("Keep playing", look: .primary),
                .init("Resign", look: .danger) { match.resign() }
            ])
        }
    }

    private var menu: KPDialog {
        var choices: [KPDialog.Choice] = [.init("Keep playing", look: .primary)]
        if match.mode == .practice {
            choices.append(.init("Flip board") { match.isFlipped.toggle() })
            choices.append(.init("Start over", isEnabled: hasBegun) { question = .restart })
        } else {
            choices.append(.init("Offer a draw", isEnabled: match.isPlayersTurn) { question = .draw })
        }
        if match.mode == .path, player.progress.canBeCoached(against: match.bot) {
            choices.append(.init(match.isCoached ? "Turn Pathy's tips off" : "Turn Pathy's tips on") {
                match.isCoached.toggle()
                player.update { $0.coachOn = match.isCoached }
            })
        }
        choices.append(.init("Rules of chess") { showsRules = true })
        // With no moves yet there's nothing to save.
        choices.append(.init(hasBegun ? "Save & Exit" : "Exit") {
            match.leave()
            router.route = nil
        })
        if match.mode != .practice {
            choices.append(.init("Resign", look: .danger) { question = .resign })
        } else if hasBegun {
            choices.append(.init("Abandon Game", look: .danger) { question = .abandon })
        }
        return KPDialog(art: .rival(match.bot), title: match.bot.name, choices: choices)
    }

    private var moreHints: KPDialog {
        let price = RewardCalculator.extraHintPrice
        let canBuy = player.coins >= price
        return KPDialog(art: .symbol("lightbulb.max.fill"), title: "Out of hints",
                        message: canBuy ? "You have \(player.coins.formatted()) coins." : "One more costs \(price) coins, and you have \(player.coins.formatted()).",
                        choices: canBuy ? [.init("Buy one for \(price) coins", look: .primary, action: buyHint), .init("Not now")]
                                        : [.init("Not now", look: .primary)])
    }

    // MARK: - Actions

    private func buyHint() {
        // Never charge for a hint that couldn't show.
        guard match.canAskForHint, player.update({ $0.buyHint() }) else { return }
        match.addHint()
        Task { await match.hint() }
    }

    private func rematch() {
        withAnimation { showsReport = false }
        match.restart()
    }

    /// The same rule as saving: before both sides have moved, there is no game to lose.
    private var hasBegun: Bool { match.game.gameState.history.count >= 2 }

    /// Records a finished game and pays for it. Practice does neither.
    private static func settle(_ match: BotGameViewModel, _ result: GameResult, for player: PlayerStore) -> PlayerProgress.Payout? {
        let won = result.winner == match.playerColor
        var resigned = false
        if case .resignation = result { resigned = true }
        return player.finish { progress -> PlayerProgress.Payout? in
            if let boss = match.boss {
                return progress.finishBoss(boss, won: won, accuracy: match.accuracy, hintsUsed: match.hints.used,
                                           blunders: match.stars.blunders, today: PlayerStore.today,
                                           resigned: resigned, movesPlayed: match.movesPlayed)
            }
            guard match.mode == .path else { return nil }
            return progress.finishBotGame(bot: match.bot, won: won, accuracy: match.accuracy, hintsUsed: match.hints.used,
                                          blunders: match.stars.blunders, today: PlayerStore.today, resigned: resigned, movesPlayed: match.movesPlayed)
        }
    }
}

/// General advice from Pathy. Labeled as a tip, so nobody takes it for a hint, and easy to close.
struct TipBubble: View {
    let tip: CoachTip
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            AssetPlaceholder(tip.kind == .illegal ? "pathy-think" : "pathy-teach", systemIcon: "figure.wave", height: 82)
            VStack(alignment: .leading, spacing: 2) {
                Text(tip.kind == .illegal ? "Not that way" : "Pathy's tip").kpText(.tiny, KPColor.Brand.primary)
                Text(tip.text).kpText(.label).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { BubbleShape().fill(KPColor.softFill).shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 3, y: 1) }
            KPIconButton(systemName: "xmark", label: "Close tip", size: 34, action: onClose).frame(width: 44, height: 44)
        }
        .padding(.leading, KPSpacing.sm)
        .padding(.trailing, KPSpacing.xs)
        .background(KPColor.Background.base.opacity(0.97))
        .accessibilityElement(children: .contain)
        .onAppear { AccessibilityNotification.Announcement(tip.text).post() }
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
