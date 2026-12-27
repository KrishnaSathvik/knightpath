import SwiftUI

/// A drill from the path: a short brief, then the board against the clock or a move limit.
struct DrillGameView: View {
    let node: PathNode
    @State private var session: DrillSession
    @State private var hasStarted = false
    @State private var payout: PlayerProgress.Payout?
    /// What the guided run paid, already saved.
    @State private var firstPay: PlayerProgress.Payout?
    @Environment(PlayerStore.self) private var player
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router

    init(node: PathNode, drill: DrillDefinition) {
        self.node = node
        _session = State(initialValue: DrillSession(drill: drill))
    }

    private var isNew: Bool { player.progress.nodeStars[node.id] == nil }

    var body: some View {
        ZStack {
            KPBackdrop()
            if let payout {
                let end = StopEnding(node: node, payout: payout, player: player.progress)
                SetDoneView(title: end.title, text: session.drill.title + end.news, stars: payout.rewards.stars, payout: payout,
                            buttonTitle: end.button) {
                    router.continuePath(for: player)
                }
            } else {
                table
                if !hasStarted {
                    brief
                } else if case .failed(let why) = session.outcome {
                    failed(why)
                } else if session.isGuided, firstPay != nil {
                    nowForStars
                }
            }
        }
        .onAppear {
            open(DrillSession(drill: session.drill, resuming: player.progress.drillPlaces[node.id]))
        }
        .onDisappear { if hasStarted { session.leave() } }
        .onChange(of: scenePhase) { _, phase in
            // The clock never runs while the player can't see the board.
            guard hasStarted, session.outcome == nil else { return }
            if phase == .active { session.start() } else { session.leave() }
        }
        .onChange(of: session.outcome) { _, outcome in
            guard case .passed(let stars) = outcome else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(800))
                // Following the arrows again on a passed drill is for learning, not for pay.
                if session.isGuided, player.progress.nodeStars[node.id] != nil { return withAnimation(.spring) { firstPay = .init() } }
                var pay = player.finish { $0.finishNode(node, stars: stars) }
                if session.isGuided { return withAnimation(.spring) { firstPay = pay } }
                if let firstPay {
                    pay.rewards.xp += firstPay.rewards.xp
                    pay.rewards.coins += firstPay.rewards.coins
                    pay.newBadges = firstPay.newBadges + pay.newBadges
                    pay.newLevel = pay.newLevel ?? firstPay.newLevel
                    pay.streak = firstPay.streak ?? pay.streak
                    pay.streakBonus = firstPay.streakBonus ?? pay.streakBonus
                    pay.openedBoss = firstPay.openedBoss
                }
                withAnimation(.spring) { payout = pay }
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
                if !session.isGuided {
                    GameToolButton(icon: session.hint == nil ? "lightbulb.max.fill" : "arrow.up.forward",
                                   label: session.hint == nil ? "Hint" : "Show move", isBusy: session.isFindingHint) {
                        Task { await session.showHint() }
                    }
                    .frame(width: 76)
                    .disabled(!session.canHint)
                }
            }
            .padding(.horizontal, KPSpacing.md)
        }
        .padding(.vertical, KPSpacing.xs)
    }

    private var tip: String {
        if session.isGuided { return session.hint == nil ? session.drill.tip : "Follow the arrow. " + session.drill.tip }
        guard let hint = session.hint else { return session.drill.tip }
        return hint.showsMove ? "Follow the arrow." : "Look at the glowing piece. Where should it go?"
    }

    @ViewBuilder
    private var counter: some View {
        if session.isGuided {
            Label("Practice run, no \(session.drill.timeLimitSeconds == nil ? "move limit" : "clock")", systemImage: "infinity")
                .kpText(.label, KPColor.Brand.dark)
                .padding(.horizontal, 14)
                .frame(minHeight: 46)
                .kpCard(KPColor.Background.lavender, radius: KPRadius.button)
        } else {
            allowance
        }
    }

    /// Time or moves left, as a hexagon that empties.
    private var allowance: some View {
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

    @ViewBuilder
    private var brief: some View {
        if session.place.isUnderway { pickUp } else { opening }
    }

    private var pickUp: some View {
        popup {
            AssetPlaceholder("pathy-wave", systemIcon: "figure.wave", height: 120)
            Text("Pick up where you left off?").kpText(.title).multilineTextAlignment(.center)
            Text(whereYouWere).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button("Continue") {
                withAnimation(.spring) { hasStarted = true }
                session.start()
            }
            .buttonStyle(.kpPrimary)
            Button("Start over") {
                withAnimation(.spring) { hasStarted = true }
                session.retry()
            }
            .buttonStyle(.kpSecondary)
        }
    }

    private var whereYouWere: String {
        let place = "\(session.drill.title), move \(session.movesUsed + 1)"
        if session.isGuided { return "\(place) of your practice run." }
        if session.drill.timeLimitSeconds != nil { return "\(place), with \(session.secondsLeft) seconds left." }
        return "\(place), with \(session.movesLeft ?? 0) left."
    }

    private var opening: some View {
        popup {
            Image(systemName: "stopwatch").font(.system(size: 40, weight: .bold)).foregroundStyle(.white)
                .frame(width: 84, height: 92).background(HexagonShape().fill(KPColor.primaryFill))
            Text(session.drill.title).kpText(.title)
            Text(isNew ? "First a practice run. Take all the time you want and follow the arrows. Then you play it for stars."
                 : session.drill.objective).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button(isNew ? "Show me how" : "Start") { begin(isGuided: isNew) }.buttonStyle(.kpPrimary)
            if isNew {
                Button("Skip to the real thing") { begin(isGuided: false) }.buttonStyle(.kpSecondary)
            } else {
                Button("Show me how") { begin(isGuided: true) }.buttonStyle(.kpSecondary)
                KPQuietButton(title: "Not yet") { router.route = nil }
            }
        }
    }

    /// Every session keeps its place on the player's record.
    private func open(_ new: DrillSession) {
        new.onPlace = { [player, node] place in player.update { $0.drillPlaces[node.id] = place } }
        session = new
    }

    private func begin(isGuided: Bool) {
        if isGuided { open(DrillSession(drill: session.drill, isGuided: true, resuming: DrillPlace(failedTries: session.failedTries))) }
        withAnimation(.spring) { hasStarted = true }
        session.start()
    }

    private var nowForStars: some View {
        popup {
            AssetPlaceholder("pathy-cheer", systemIcon: "figure.wave", height: 130)
            Text("That's how it's done").kpText(.title)
            StarRow(stars: 1, size: 34, spacing: 8)
            Text("\(session.drill.objective) to earn all three.").kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button("Play for stars") { withAnimation(.spring) { session.startForStars() } }.buttonStyle(.kpPrimary)
            Button("Later") {
                if firstPay?.rewards.xp == 0 { router.route = nil } else { withAnimation(.spring) { payout = firstPay } }
            }
            .buttonStyle(.kpSecondary)
        }
    }

    private func failed(_ why: String) -> some View {
        popup {
            AssetPlaceholder("pathy-wince", systemIcon: "figure.wave", height: 130)
            Text("Not this time").kpText(.title)
            Text(why).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Button("Try again") { withAnimation(.spring) { session.retry() } }.buttonStyle(.kpPrimary)
            // Two misses in, the arrows are on offer again.
            if session.failedTries >= 2 { Button("Show me how") { begin(isGuided: true) }.buttonStyle(.kpSecondary) }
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
        .kpModal { router.route = nil }
    }
}
