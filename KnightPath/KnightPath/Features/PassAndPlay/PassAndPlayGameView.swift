import SwiftUI

/// Two people, one phone.
struct PassAndPlayGameView: View {
    @State private var match: PassAndPlayMatch
    @State private var showsMoves = false
    @State private var question: Question?
    @State private var confirmsAbandon = false
    /// Set a moment after the game ends, so the last move can land first.
    @State private var result: GameResult?
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(GameHistory.self) private var history
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(setup: PassAndPlaySetup, resuming saved: SavedGame? = nil) {
        _match = State(initialValue: PassAndPlayMatch(setup: setup, resuming: saved))
    }

    private var game: GameViewModel { match.game }
    private var setup: PassAndPlaySetup { match.setup }

    var body: some View {
        let top: PieceColor = match.isFlipped ? .white : .black
        ZStack {
            KPBackdrop()
            VStack(spacing: KPSpacing.xs) {
                Spacer(minLength: 0)
                playerRow(top)
                Spacer(minLength: 0)
                BoardView(game: game, isFlipped: match.isFlipped, theme: player.progress.boardTheme)
                    .overlay { PromotionPicker(game: game) }
                    .padding(.leading, 6)
                    .padding(.trailing, 10)
                    .frame(maxWidth: 620)
                Spacer(minLength: 0)
                playerRow(top.opposite)
                Spacer(minLength: 0)
                HStack(alignment: .top, spacing: 0) {
                    GameToolButton(icon: "arrow.uturn.backward", label: "Undo") { undo() }
                        .disabled(!game.canUndo)
                    GameToolButton(icon: "arrow.triangle.2.circlepath", label: "Flip Board") { turnBoard(to: !match.isFlipped) }
                    GameToolButton(icon: "list.bullet", label: "Move List") { showsMoves = true }
                    GameToolButton(icon: "line.3.horizontal", label: "Menu") { question = .menu }
                }
                .padding(.horizontal, KPSpacing.xs)
            }
            .padding(.vertical, KPSpacing.xs)
            if let result { resultCard(result) }
        }
        .onAppear(perform: connect)
        .onDisappear { match.leave() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { match.start() } else { match.leave() }
        }
        .sheet(isPresented: $showsMoves) { MoveListSheet(history: game.gameState.history) }
        .kpDialog(item: $question, dialog)
        .confirmAbandon($confirmsAbandon) {
            match.abandon()
            router.route = nil
        }
    }

    private enum Question: Identifiable, Equatable {
        case menu, draw, resign(PieceColor)
        var id: String { "\(self)" }
    }

    private func dialog(_ question: Question) -> KPDialog {
        switch question {
        case .menu: menu
        case .draw:
            KPDialog(art: .picture("pathy-think"), title: "Call it a draw?", message: "Do you both agree? The game ends here.", choices: [
                .init("Keep playing", look: .primary),
                .init("Agree to a draw", look: .danger) { game.apply(.agreeDraw) }
            ])
        case .resign(let side):
            KPDialog(art: .picture("pathy-wince"), title: "\(name(side)) resigns?", message: "\(name(side.opposite)) wins the game.", choices: [
                .init("Keep playing", look: .primary),
                .init("Resign", look: .danger) { game.apply(.resign(side)) }
            ])
        }
    }

    private var menu: KPDialog {
        let side = game.currentPlayer
        var choices: [KPDialog.Choice] = [
            .init("Keep playing", look: .primary),
            .init("Agree to a draw") { question = .draw },
            // With no moves yet there's nothing to save.
            .init(game.canUndo ? "Save & Exit" : "Exit") {
                match.leave()
                router.route = nil
            },
            .init("\(name(side)) resigns", look: .danger) { question = .resign(side) }
        ]
        if game.canUndo { choices.append(.init("Abandon Game", look: .danger) { confirmsAbandon = true }) }
        return KPDialog(title: "\(name(side)) to move", choices: choices)
    }

    private func name(_ side: PieceColor) -> String { setup.name(side) }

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
            if setup.minutes != nil { ClockPill(clock: match.clock, side: side) }
        }
        .padding(.horizontal, KPSpacing.md)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Play

    private func connect() {
        match.keep = { [history] in history.add($0) }
        match.onTurn = {
            guard setup.flipsEachTurn else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(420))
                if !game.phase.isOver { turnBoard(to: game.currentPlayer == .black) }
            }
        }
        match.onEnd = { ending in
            // A flag can fall while something is open over the board.
            question = nil
            confirmsAbandon = false
            showsMoves = false
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                if ending.winner != nil { SoundService.shared.play(.win) }
                withAnimation(.spring) { result = ending }
            }
        }
        match.clock.onLowSecond = { SoundService.shared.play(.clock) }
        match.start()
    }

    private func turnBoard(to flipped: Bool) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { match.isFlipped = flipped }
    }

    private func undo() {
        match.undo()
        if setup.flipsEachTurn { turnBoard(to: game.currentPlayer == .black) }
    }

    private func again() {
        withAnimation {
            result = nil
            match.again()
        }
    }

    // MARK: - Result

    private func resultCard(_ result: GameResult) -> some View {
        ZStack {
            Color(hex: 0x1B1440).opacity(0.55).ignoresSafeArea()
            VStack(spacing: KPSpacing.sm) {
                AssetPlaceholder("icon-trophy", systemIcon: "trophy.fill", height: 96)
                Text(result.winner.map { "\(name($0)) wins!" } ?? "It's a draw").kpText(.title).multilineTextAlignment(.center)
                Text(reason(result)).kpText(.label, KPColor.Text.secondary).multilineTextAlignment(.center)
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
        .kpModal { router.route = nil }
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
