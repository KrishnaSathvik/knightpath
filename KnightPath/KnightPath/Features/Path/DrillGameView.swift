import SwiftUI

/// A drill from the path: a short brief, then the board against the clock or a move limit.
struct DrillGameView: View {
    let node: PathNode
    @State private var session: DrillSession
    @State private var hasStarted = false
    @State private var payout: PlayerProgress.Payout?
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    init(node: PathNode, drill: DrillDefinition) {
        self.node = node
        _session = State(initialValue: DrillSession(drill: drill))
    }

    var body: some View {
        ZStack {
            KPBackdrop()
            if let payout {
                SetDoneView(title: "Drill passed!", text: session.drill.title, stars: payout.rewards.stars, payout: payout) {
                    router.continuePath(to: player.currentNode)
                }
            } else {
                table
                if !hasStarted { brief } else if case .failed(let why) = session.outcome { failed(why) }
            }
        }
        .onDisappear { session.stop() }
        .onChange(of: session.outcome) { _, outcome in
            guard case .passed(let stars) = outcome else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(800))
                withAnimation(.spring) { payout = player.update { $0.finishNode(node, stars: stars) } }
            }
        }
    }

    private var table: some View {
        VStack(spacing: KPSpacing.md) {
            Text(session.drill.title)
                .kpText(.title)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(alignment: .leading) { KPIconButton(systemName: "xmark", label: "Close") { router.route = nil } }
                .padding(.horizontal, KPSpacing.md)
            Text(session.drill.objective).kpText(.label, KPColor.Text.secondary).multilineTextAlignment(.center).padding(.horizontal, KPSpacing.lg)
            counter
            Spacer(minLength: 0)
            BoardView(game: session.game, theme: player.progress.boardTheme, hint: session.hint)
                .overlay { PromotionPicker(game: session.game) }
                .padding(.leading, 6)
                .padding(.trailing, 10)
                .frame(maxWidth: 620)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    AssetPlaceholder(session.hint == nil ? "pathy-teach" : "pathy-think", systemIcon: "figure.wave", height: 92)
                    KPBubble(text: tip, role: .label)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                GameToolButton(icon: session.hint == nil ? "lightbulb.max.fill" : "arrow.up.forward",
                               label: session.hint == nil ? "Hint" : "Show move", isBusy: session.isFindingHint) {
                    Task { await session.showHint() }
                }
                .frame(width: 76)
                .disabled(!session.canHint)
            }
            .padding(.horizontal, KPSpacing.md)
        }
        .padding(.vertical, KPSpacing.xs)
    }

    private var tip: String {
        guard let hint = session.hint else { return session.drill.tip }
        return hint.showsMove ? "Follow the arrow." : "Look at the glowing piece. Where should it go?"
    }

    /// Time or moves left, as a hexagon that empties.
    private var counter: some View {
        let isTimed = session.drill.timeLimitSeconds != nil
        let left = isTimed ? session.secondsLeft : session.movesLeft ?? 0
        let total = session.drill.timeLimitSeconds ?? session.drill.moveLimit ?? 1
        let isLow = Double(left) <= Double(total) * 0.2
        return HStack(spacing: KPSpacing.sm) {
            Image(systemName: isTimed ? "stopwatch" : "figure.walk")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 46)
                .background(HexagonShape().fill(isLow ? AnyShapeStyle(KPColor.danger) : AnyShapeStyle(KPColor.primaryFill)))
            KPProgressBar(progress: Double(left) / Double(total), height: 13,
                          fill: isLow ? AnyShapeStyle(KPColor.danger) : AnyShapeStyle(KPColor.primaryFill))
            Text(isTimed ? "\(left)s" : "\(left)")
                .kpText(.heading, isLow ? KPColor.dangerText : KPColor.Text.primary)
                .monospacedDigit()
                .frame(minWidth: 40, alignment: .trailing)
        }
        .padding(.horizontal, KPSpacing.lg)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isTimed ? "\(left) seconds left" : "\(left) moves left")
    }

    private var brief: some View {
        popup {
            Image(systemName: "stopwatch").font(.system(size: 40, weight: .bold)).foregroundStyle(.white)
                .frame(width: 84, height: 92).background(HexagonShape().fill(KPColor.primaryFill))
            Text(session.drill.title).kpText(.title)
            Text(session.drill.objective).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button("Start") {
                withAnimation(.spring) { hasStarted = true }
                session.start()
            }
            .buttonStyle(.kpPrimary)
            Button("Not yet") { router.route = nil }.buttonStyle(.kpSecondary)
        }
    }

    private func failed(_ why: String) -> some View {
        popup {
            AssetPlaceholder("pathy-wince", systemIcon: "figure.wave", height: 130)
            Text("Not this time").kpText(.title)
            Text(why).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button("Try again") { withAnimation(.spring) { session.retry() } }.buttonStyle(.kpPrimary)
            Button("Leave") { router.route = nil }.buttonStyle(.kpSecondary)
        }
    }

    private func popup(@ViewBuilder content: () -> some View) -> some View {
        ZStack {
            Color(hex: 0x1B1440).opacity(0.55).ignoresSafeArea()
            VStack(spacing: KPSpacing.sm) { content() }
                .padding(KPSpacing.lg)
                .kpCard(KPColor.softFill, radius: KPRadius.sheet)
                .frame(maxWidth: 330)
                .padding(KPSpacing.lg)
        }
        .transition(.opacity)
        .accessibilityAddTraits(.isModal)
    }
}
