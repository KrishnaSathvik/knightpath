import SwiftUI

/// Two people, one phone.
struct PassAndPlayGameView: View {
    let setup: PassAndPlaySetup
    @State private var game = GameViewModel()
    @State private var clock: GameClock
    @State private var isFlipped = false
    @State private var showsMoves = false
    @State private var showsMenu = false
    @State private var result: GameResult?
    @State private var payout: PlayerProgress.Payout?
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(setup: PassAndPlaySetup) {
        self.setup = setup
        _clock = State(initialValue: GameClock(limit: setup.minutes.map { TimeInterval($0 * 60) }))
    }

    var body: some View {
        let top: PieceColor = isFlipped ? .white : .black
        ZStack {
            KPBackdrop()
            VStack(spacing: KPSpacing.xs) {
                Spacer(minLength: 0)
                playerRow(top)
                Spacer(minLength: 0)
                BoardView(game: game, isFlipped: isFlipped, theme: player.progress.boardTheme)
                    .overlay { PromotionPicker(game: game) }
                    .padding(.leading, 6)
                    .padding(.trailing, 10)
                    .frame(maxWidth: 620)
                Spacer(minLength: 0)
                playerRow(top.opposite)
                Spacer(minLength: 0)
                HStack(alignment: .top, spacing: 0) {
                    GameToolButton(icon: "arrow.uturn.backward", label: "Undo") { undo() }
                    GameToolButton(icon: "arrow.triangle.2.circlepath", label: "Flip Board") { turnBoard(to: !isFlipped) }
                    GameToolButton(icon: "list.bullet", label: "Move List") { showsMoves = true }
                    GameToolButton(icon: "line.3.horizontal", label: "Menu") { showsMenu = true }
                }
                .padding(.horizontal, KPSpacing.xs)
            }
            .padding(.vertical, KPSpacing.xs)
            if let result { resultCard(result) }
        }
        .onAppear(perform: connect)
        .onDisappear { clock.pause() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, result == nil { clock.start(game.currentPlayer) } else if phase != .active { clock.pause() }
        }
        .sheet(isPresented: $showsMoves) { MoveListSheet(history: game.gameState.history) }
        .confirmationDialog("\(name(game.currentPlayer)) to move", isPresented: $showsMenu, titleVisibility: .visible) {
            Button("Agree to a draw") { game.apply(.agreeDraw) }
            Button("\(name(game.currentPlayer)) resigns", role: .destructive) { game.apply(.resign(game.currentPlayer)) }
            Button("Leave match", role: .destructive) { router.route = nil }
            Button("Keep playing", role: .cancel) {}
        }
    }

    private func name(_ side: PieceColor) -> String { side == .white ? setup.white : setup.black }

    private func playerRow(_ side: PieceColor) -> some View {
        let isTurn = game.currentPlayer == side && result == nil
        return HStack(spacing: KPSpacing.sm) {
            Circle()
                .fill(side == .white ? AnyShapeStyle(KPColor.primaryFill) : AnyShapeStyle(KPColor.goldFill))
                .frame(width: 58, height: 58)
                .overlay { PieceImage(side: side, kind: .king).padding(4) }
                .overlay { Circle().strokeBorder(isTurn ? KPColor.Brand.primary : .white, lineWidth: 3).padding(-4) }
            VStack(alignment: .leading, spacing: 2) {
                Text(name(side)).kpText(.body).fontWeight(.bold).lineLimit(1)
                CapturedRow(kinds: game.captures(by: side), side: side.opposite, lead: game.materialLead * (side == .white ? 1 : -1))
            }
            Spacer(minLength: 0)
            if setup.minutes != nil { ClockPill(clock: clock, side: side) }
        }
        .padding(.horizontal, KPSpacing.md)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Play

    private func connect() {
        game.onMove = { move in
            clock.start(move.color.opposite)
            guard setup.flipsEachTurn else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(420))
                if result == nil { turnBoard(to: game.currentPlayer == .black) }
            }
        }
        game.onEnd = { ending in
            clock.pause()
            payout = player.update { $0.finishPassAndPlay() }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                if ending.winner != nil { SoundService.shared.play(.win) }
                withAnimation(.spring) { result = ending }
            }
        }
        clock.onFlag = { game.apply(.flagFell($0)) }
        clock.onLowSecond = { SoundService.shared.play(.clock) }
        clock.start(game.currentPlayer)
    }

    private func turnBoard(to flipped: Bool) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { isFlipped = flipped }
    }

    private func undo() {
        guard game.canUndo, result == nil else { return }
        game.apply(.undo)
        clock.start(game.currentPlayer)
        if setup.flipsEachTurn { turnBoard(to: game.currentPlayer == .black) }
    }

    private func again() {
        withAnimation { result = nil }
        payout = nil
        game.apply(.reset())
        clock.reset()
        clock.start(.white)
        turnBoard(to: false)
    }

    // MARK: - Result

    private func resultCard(_ result: GameResult) -> some View {
        ZStack {
            Color(hex: 0x1B1440).opacity(0.55).ignoresSafeArea()
            VStack(spacing: KPSpacing.sm) {
                AssetPlaceholder("icon-trophy", systemIcon: "trophy.fill", height: 96)
                Text(result.winner.map { "\(name($0)) wins!" } ?? "It's a draw").kpText(.title).multilineTextAlignment(.center)
                Text(reason(result)).kpText(.label, KPColor.Text.secondary).multilineTextAlignment(.center)
                if let payout {
                    HStack(spacing: KPSpacing.lg) {
                        HStack(spacing: 6) { XPBadge(size: 30); Text("+\(payout.rewards.xp)").kpText(.heading, KPColor.Brand.dark) }
                        HStack(spacing: 6) { CoinView(size: 28); Text("+\(payout.rewards.coins)").kpText(.heading, KPColor.Accent.goldText) }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(payout.rewards.xp) XP and \(payout.rewards.coins) coins earned")
                    PayoutExtras(payout: payout)
                }
                Button("Play again", action: again).buttonStyle(.kpPrimary)
                Button("Done") { router.route = nil }.buttonStyle(.kpSecondary)
            }
            .padding(KPSpacing.lg)
            .kpCard(KPColor.softFill, radius: KPRadius.sheet)
            .padding(KPSpacing.lg)
            .frame(maxWidth: 380)
            if result.winner != nil { ConfettiView().ignoresSafeArea() }
        }
        .transition(.opacity)
        .coinSound(payout?.rewards.coins ?? 0, after: .seconds(result.winner == nil ? 0.5 : 1.9))
        .accessibilityAddTraits(.isModal)
    }

    private func reason(_ result: GameResult) -> String {
        switch result {
        case .checkmate: return "Checkmate in \((game.gameState.history.count + 1) / 2) moves"
        case .resignation(let winner): return "\(name(winner.opposite)) resigned"
        case .timeout(let winner), .outOfMoves(let winner): return "\(name(winner.opposite)) ran out of time"
        case .draw(let reason): return reason.explanation
        }
    }
}
