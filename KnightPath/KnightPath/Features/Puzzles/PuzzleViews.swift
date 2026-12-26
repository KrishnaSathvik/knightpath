import SwiftUI

/// One puzzle on screen: the task, the board, feedback and a hint.
struct PuzzleBoard: View {
    let title: String
    let session: PuzzleSession
    /// How far through the set, 0 to 1.
    let progress: Double
    let nextTitle: String
    let onClose: () -> Void
    let onNext: () -> Void
    @Environment(PlayerStore.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: KPSpacing.md) {
            HStack(spacing: KPSpacing.sm) {
                KPIconButton(systemName: "xmark", label: "Close", action: onClose)
                KPProgressBar(progress: progress, height: 13, fill: AnyShapeStyle(KPColor.success))
                KPPill(value: player.coins, label: "coins") { CoinView(size: 22) }
            }
            .padding(.horizontal, KPSpacing.md)
            VStack(spacing: 2) {
                Text(session.puzzle.theme.task).kpText(.title)
                Text("\(title) · \(session.puzzle.playerIsWhite ? "White" : "Black") to move").kpText(.label, KPColor.Text.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            BoardView(game: session.game, isFlipped: !session.puzzle.playerIsWhite, theme: player.progress.boardTheme,
                      hint: session.mark == nil ? session.hint : nil, mark: session.mark)
                .overlay { PromotionPicker(game: session.game) }
                .modifier(ShakeEffect(count: reduceMotion ? 0 : CGFloat(session.missCount)))
                .animation(.linear(duration: 0.4), value: session.missCount)
                .padding(.leading, 6)
                .padding(.trailing, 10)
                .frame(maxWidth: 620)
            Spacer(minLength: 0)
            coach
            if session.isSolved {
                Button(nextTitle, action: onNext).buttonStyle(.kpPrimary).padding(.horizontal, KPSpacing.md)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Button { session.showHint() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: session.hint == nil ? "lightbulb.max.fill" : "arrow.up.forward")
                        Text(session.hint == nil ? "Hint" : "Show move")
                    }
                }
                .buttonStyle(KPButtonStyle(look: .secondary, height: 54))
                .disabled(!session.canHint)
                .padding(.horizontal, KPSpacing.md)
            }
        }
        .padding(.vertical, KPSpacing.xs)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: session.status)
    }

    private var coach: some View {
        HStack(alignment: .center, spacing: 6) {
            AssetPlaceholder(pathy, systemIcon: "figure.wave", height: 96)
            KPBubble(text: line, role: .body)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.md)
        .accessibilityElement(children: .combine)
    }

    private var pathy: String {
        switch session.status {
        case .yourMove: return session.hint != nil ? "pathy-think" : "pathy-teach"
        case .correct, .solved: return "pathy-cheer"
        case .wrong: return "pathy-wince"
        }
    }

    private var line: String {
        switch session.status {
        case .yourMove:
            guard let hint = session.hint else { return "Your move. Take your time." }
            return hint.showsMove ? "Follow the arrow." : "Look at the glowing piece. Where should it go?"
        case .correct: return "Yes! Now watch the reply."
        case .wrong: return "Not that one. Try again."
        case .solved: return session.hadMiss ? "Got there in the end!" : "Solved on the first try!"
        }
    }
}

/// Plays today's puzzles from the chosen one to the end.
struct DailyPuzzlePlayer: View {
    let firstID: String
    @State private var session: PuzzleSession?
    @State private var payout: PlayerProgress.Payout?
    @State private var showsDone = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            KPBackdrop()
            if showsDone, let payout {
                SetDoneView(title: payout.isPerfectDay ? "Perfect Day!" : "All five done!",
                            text: "\(player.streak) day streak. Come back tomorrow for five more.", stars: nil, payout: payout) { router.route = nil }
            } else if let session {
                PuzzleBoard(title: "Puzzle \(number(session.puzzle.id))", session: session,
                            progress: Double(player.daily.solved.count) / Double(DailyPuzzles.count),
                            nextTitle: player.daily.isFinished ? "Finish" : "Next Puzzle", onClose: { router.route = nil }, onNext: next)
                    .id(session.puzzle.id)
            }
        }
        .onAppear { if session == nil { open(firstID) } }
        .onChange(of: session?.status) { _, status in
            if status == .solved, let id = session?.puzzle.id { payout = player.update { $0.solveDaily(id) } }
        }
    }

    private func number(_ id: String) -> Int { (player.daily.puzzleIDs.firstIndex(of: id) ?? 0) + 1 }

    private func open(_ id: String) {
        guard let puzzle = player.dailyPuzzles.first(where: { $0.id == id }) else { return router.route = nil }
        let new = PuzzleSession(puzzle: puzzle)
        new.onMiss = { player.update { $0.daily.miss(id) } }
        session = new
    }

    private func next() {
        if let id = player.daily.puzzleIDs.first(where: { !player.daily.solved.contains($0) }) {
            open(id)
        } else {
            withAnimation(.spring) { showsDone = true }
        }
    }
}

/// A puzzle stop or trophy challenge on the path.
struct PuzzleSetView: View {
    let node: PathNode
    @State private var puzzles: [PuzzleDefinition] = []
    @State private var index = 0
    @State private var clean = 0
    @State private var session: PuzzleSession?
    @State private var payout: PlayerProgress.Payout?
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            KPBackdrop()
            if let payout {
                SetDoneView(title: isTrophy ? "Chapter complete!" : "\(node.title) done!",
                            text: "\(clean) of \(puzzles.count) solved on the first try.", stars: payout.rewards.stars, payout: payout,
                            firstStar: .seconds(1), art: isTrophy ? "icon-trophy-shield" : "hero-celebrate") { router.continuePath(to: player.currentNode) }
            } else if let session {
                PuzzleBoard(title: "\(node.title), \(index + 1) of \(puzzles.count)", session: session,
                            progress: Double(index + (session.isSolved ? 1 : 0)) / Double(max(1, puzzles.count)),
                            nextTitle: index + 1 < puzzles.count ? "Next Puzzle" : "Finish", onClose: { router.route = nil }, onNext: next)
                    .id(session.puzzle.id)
            }
        }
        .onAppear(perform: start)
    }

    private var isTrophy: Bool { node.type == .trophy }

    private func start() {
        guard puzzles.isEmpty else { return }
        var random = SystemRandomNumberGenerator()
        switch node.type {
        case .puzzles(_, let themes, let count): puzzles = PuzzleCatalog.pick(count, themes: themes, using: &random)
        case .trophy:
            let chapter = PathData.chapter(ofNode: node.id)?.id ?? 1
            puzzles = PuzzleCatalog.pick(5, themes: PathData.trophyThemes(chapter: chapter), using: &random)
        default: break
        }
        guard let first = puzzles.first else { return router.route = nil }
        session = PuzzleSession(puzzle: first)
    }

    private func next() {
        if session?.hadMiss == false { clean += 1 }
        if index + 1 < puzzles.count {
            index += 1
            session = PuzzleSession(puzzle: puzzles[index])
        } else {
            let stars = RewardCalculator.puzzleSetStars(firstTry: clean, total: puzzles.count)
            withAnimation(.spring) { payout = player.update { $0.finishNode(node, stars: stars) } }
            SoundService.shared.play(.win)
        }
    }
}

/// The celebration after a set, a drill or a full day.
struct SetDoneView: View {
    let title: String
    let text: String
    let stars: Int?
    let payout: PlayerProgress.Payout
    /// Later when the fanfare starts with this page, so the stars land on its last chord.
    var firstStar: Duration = .milliseconds(350)
    var art = "hero-celebrate"
    var buttonTitle = "Continue"
    let onDone: () -> Void

    var body: some View {
        ZStack {
            VStack(spacing: KPSpacing.md) {
                Spacer(minLength: 0)
                AssetPlaceholder(art, systemIcon: "trophy.fill", height: 190)
                    .background { StarBurst(size: 170).opacity(0.6) }
                Text(title).kpText(.hero).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                Text(text).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
                if let stars {
                    StarReveal(stars: stars, size: 58, firstStar: firstStar, coins: payout.rewards.coins).padding(.vertical, KPSpacing.xs)
                }
                if payout.rewards.xp > 0 {
                    HStack(spacing: KPSpacing.xl) {
                        HStack(spacing: 8) { XPBadge(size: 40); CountUpText(value: payout.rewards.xp).kpText(.title, KPColor.Brand.dark) }
                        HStack(spacing: 8) { CoinView(size: 36); CountUpText(value: payout.rewards.coins).kpText(.title, KPColor.Accent.goldText) }
                    }
                }
                PayoutExtras(payout: payout)
                Spacer(minLength: 0)
                Button(buttonTitle, action: onDone).buttonStyle(.kpPrimary)
            }
            .padding(.horizontal, KPSpacing.lg)
            .padding(.vertical, KPSpacing.md)
            ConfettiView().ignoresSafeArea()
        }
        .coinSound(stars == nil ? payout.rewards.coins : 0, after: .milliseconds(500))
    }
}
