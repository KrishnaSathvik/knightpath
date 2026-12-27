import SwiftUI

/// One puzzle on screen: the task, the board, feedback and a hint.
struct PuzzleBoard: View {
    let title: String
    let session: PuzzleSession
    /// How far through the set, 0 to 1.
    let progress: Double
    let nextTitle: String
    /// Set for the guided puzzle that opens a new idea.
    var lesson: PuzzleLesson?
    /// Level-ups and badges this puzzle brought.
    var news: PlayerProgress.Payout?
    let onClose: () -> Void
    let onNext: () -> Void
    /// Past a guided puzzle the player has done before.
    var onSkip: (() -> Void)?
    @Environment(PlayerStore.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            // On a short phone everything else moves closer, so the board keeps the full width.
            table(isShort: proxy.size.height < 680).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: session.status)
        .task { await session.begin() }
    }

    private func table(isShort: Bool) -> some View {
        VStack(spacing: isShort ? KPSpacing.xs : KPSpacing.md) {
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
            if let news, session.isSolved { PayoutExtras(payout: news).padding(.horizontal, KPSpacing.md) }
            coach(isShort: isShort)
            if session.isSolved {
                Button(nextTitle, action: onNext).buttonStyle(.kpPrimary).padding(.horizontal, KPSpacing.md)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if session.isGuided {
                // Keeps the board where it is once the button comes.
                Color.clear.frame(height: 57).overlay {
                    if let onSkip { KPQuietButton(title: "Skip the lesson", action: onSkip) }
                }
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
        .padding(.vertical, isShort ? 0 : KPSpacing.xs)
    }

    private func coach(isShort: Bool) -> some View {
        HStack(alignment: .center, spacing: 6) {
            AssetPlaceholder(pathy, systemIcon: "figure.wave", height: isShort ? 80 : 96)
            KPBubble(text: line, role: session.isSolved && lesson == nil ? .label : .body)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.md)
        .accessibilityElement(children: .combine)
    }

    private var pathy: String {
        switch session.status {
        case .opening: return "pathy-teach"
        case .yourMove: return session.hint != nil && !session.isGuided ? "pathy-think" : "pathy-teach"
        case .correct, .solved: return "pathy-cheer"
        case .wrong: return "pathy-wince"
        }
    }

    private var line: String {
        switch session.status {
        case .opening: return "Watch their last move."
        case .yourMove where lesson != nil:
            return session.isFirstMove ? lesson?.intro ?? "" : "Now finish the job."
        case .solved where lesson != nil: return lesson?.why ?? ""
        case .yourMove:
            guard let hint = session.hint else { return "Your move. Take your time." }
            return hint.showsMove ? "Follow the arrow." : "Look at the glowing piece. Where should it go?"
        case .correct: return "Yes! Now watch the reply."
        case .wrong: return "Not that one. Try again."
        case .solved where session.reason != nil:
            return (session.hadMiss ? "" : "First try! ") + (session.reason ?? "")
        case .solved: return session.hadMiss ? "Got there in the end!" : "First try!"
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
            if showsDone, let payout = payout.map(player.progress.dailySummary) {
                SetDoneView(title: payout.isPerfectDay ? "Perfect Day!" : "All five done!",
                            text: "That's everything today's five paid. Five new ones come tomorrow.", stars: nil, payout: payout,
                            extraTitle: "Keep solving", onExtra: { router.route = .puzzleRun(.endless) }) { router.route = nil }
            } else if let session {
                PuzzleBoard(title: "Puzzle \(number(session.puzzle.id))", session: session,
                            progress: Double(player.daily.solved.count) / Double(DailyPuzzles.count),
                            nextTitle: player.daily.isFinished ? "Finish" : "Next Puzzle", onClose: { router.route = nil }, onNext: next)
                    .id(session.puzzle.id)
            }
        }
        .onAppear { if session == nil { open(firstID) } }
        .onChange(of: session?.status) { _, status in
            guard status == .solved, let id = session?.puzzle.id else { return }
            let new = player.update { $0.solveDaily(id) }
            payout = payout?.adding(new) ?? new
        }
    }

    private func number(_ id: String) -> Int { (player.daily.puzzleIDs.firstIndex(of: id) ?? 0) + 1 }

    private func open(_ id: String) {
        guard let puzzle = player.dailyPuzzles.first(where: { $0.id == id }) else { return router.route = nil }
        let new = PuzzleSession(puzzle: puzzle, showsLastMove: true, hadMiss: player.daily.missed.contains(id))
        new.onMiss = { player.update { $0.missDaily(id) } }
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

/// A puzzle stop or trophy challenge on the path. Each new idea opens with a guided puzzle, and leaving keeps the place.
struct PuzzleSetView: View {
    let node: PathNode
    @State private var session: PuzzleSession?
    @State private var lesson: PuzzleLesson?
    /// Which puzzle is on the board, counted from 0. The saved place moves on as soon as it's solved.
    @State private var index = 0
    @State private var total = 0
    @State private var firstTries = 0
    @State private var payout: PlayerProgress.Payout?
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            KPBackdrop()
            if let payout {
                let end = StopEnding(node: node, payout: payout, player: player.progress)
                SetDoneView(title: end.title, text: "\(firstTries) of \(total) solved on the first try." + end.news,
                            stars: payout.rewards.stars, payout: payout, firstStar: .seconds(1),
                            art: isTrophy ? "icon-trophy-shield" : "hero-celebrate", buttonTitle: end.button) { router.continuePath(for: player) }
            } else if let session {
                PuzzleBoard(title: lesson == nil ? "\(node.title), \(index + 1) of \(total)" : isReplay ? "The idea again" : "New idea",
                            session: session,
                            progress: lesson == nil ? Double(index + (session.isSolved ? 1 : 0)) / Double(max(1, total)) : 0,
                            nextTitle: lesson != nil ? "My turn" : index + 1 < total ? "Next Puzzle" : "Finish",
                            lesson: lesson, onClose: { router.route = nil }, onNext: next, onSkip: lesson != nil && isReplay ? skipLesson : nil)
                    .id(session.puzzle.id)
            }
        }
        .onAppear { if session == nil { next() } }
        .onChange(of: session?.status) { _, status in
            if status == .solved { player.update { $0.solveInStop(node.id) } }
        }
    }

    private var isTrophy: Bool { node.type == .trophy }
    private var isReplay: Bool { player.progress.nodeStars[node.id] != nil }

    private func skipLesson() {
        player.update { $0.skipLesson(in: node.id) }
        next()
    }

    /// The guided puzzle or the next real one, or the celebration when none are left.
    private func next() {
        var random = SystemRandomNumberGenerator()
        let stop = player.update { $0.openStop(node, pool: PuzzleCatalog.all, using: &random) }
        index = stop.index
        total = stop.ids.count
        firstTries = stop.firstTries
        if stop.isFinished { return finish() }
        lesson = stop.lessons.first.flatMap { PuzzleLesson.lesson(for: $0) }
        guard let id = lesson?.puzzleID ?? stop.currentID, let puzzle = PuzzleCatalog.puzzle(id: id) else { return router.route = nil }
        // A new idea is always shown from White's side.
        let new = PuzzleSession(puzzle: lesson == nil ? puzzle : puzzle.fromWhite, showsLastMove: true, isGuided: lesson != nil, hadMiss: lesson == nil && stop.hasMissed)
        new.onMiss = { player.update { $0.missInStop(node.id) } }
        session = new
    }

    private func finish() {
        let stars = RewardCalculator.puzzleSetStars(firstTry: firstTries, total: total)
        withAnimation(.spring) { payout = player.finish { $0.finishNode(node, stars: stars) } }
        SoundService.shared.play(.win)
    }
}

/// One puzzle after another: a chosen idea, missed ones, or whatever suits the player's level.
struct PuzzleRunView: View {
    let run: PuzzleRun
    @State private var session: PuzzleSession?
    @State private var seen: Set<String> = []
    @State private var solved = 0
    @State private var rating = 0
    @State private var news: PlayerProgress.Payout?
    /// How many missed puzzles there were at the start.
    @State private var pile = 0
    @State private var isDone = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    /// The bar fills once every ten puzzles, or once through the missed pile.
    private var lap: Int { run == .missed ? max(1, pile) : 10 }

    var body: some View {
        ZStack {
            KPBackdrop()
            if isDone {
                SetDoneView(title: "All caught up!", text: run == .missed ? "You went back to every puzzle you missed." : "You've seen every puzzle here.",
                            stars: nil, payout: PlayerProgress.Payout()) { router.route = nil }
            } else if let session {
                PuzzleBoard(title: "\(run.title) · \(solved) solved", session: session,
                            progress: solved > 0 && solved.isMultiple(of: lap) ? 1 : Double(solved % lap) / Double(lap),
                            nextTitle: "Next Puzzle", news: news, onClose: { router.route = nil }, onNext: next)
                    .id(session.puzzle.id)
            }
        }
        .onAppear {
            guard session == nil else { return }
            rating = player.daily.rating
            pile = player.missedPuzzles.count
            if let place = player.progress.puzzleRuns[run.id], let puzzle = PuzzleCatalog.puzzle(id: place.puzzleID) {
                rating = place.rating
                show(puzzle, hadMiss: place.hasMissed)
            } else {
                next()
            }
        }
        .onChange(of: session?.status) { _, status in
            guard status == .solved, let session else { return }
            solved += 1
            rating = PuzzleRun.rating(after: rating, firstTry: !session.hadMiss)
            news = player.update { $0.solveInRun(run) }
        }
    }

    private func next() {
        var random = SystemRandomNumberGenerator()
        let puzzle = PuzzleCatalog.next(in: run, rating: rating, seen: seen, solved: player.progress.solvedPuzzles,
                                        missed: player.missedPuzzles, using: &random)
        guard let puzzle else {
            if seen.isEmpty { router.route = nil } else { withAnimation(.spring) { isDone = true } }
            return
        }
        player.update { $0.openRunPuzzle(puzzle.id, in: run, rating: rating) }
        show(puzzle, hadMiss: false)
    }

    private func show(_ puzzle: PuzzleDefinition, hadMiss: Bool) {
        seen.insert(puzzle.id)
        news = nil
        let new = PuzzleSession(puzzle: puzzle, showsLastMove: true, hadMiss: hadMiss)
        new.onMiss = { player.update { $0.missInRun(run) } }
        session = new
    }
}

/// The words that close a stop: what was finished, and who or what comes next.
struct StopEnding {
    let node: PathNode
    let payout: PlayerProgress.Payout
    let player: PlayerProgress

    private var chapter: Int { PathData.chapter(ofNode: node.id)?.id ?? 1 }
    private var nextRival: BotDefinition? { player.currentNode?.botID.flatMap(BotRoster.bot(withId:)) }

    var title: String {
        if payout.finishesPath { return "Path complete!" }
        if node.type == .trophy { return payout.isFirstPass ? "Chapter \(chapter) complete!" : "Chapter \(chapter) Trophy" }
        if case .drill = node.type { return "Drill passed!" }
        return "\(node.title) done!"
    }

    /// Follows the score, so it starts with a break.
    var news: String {
        if payout.finishesPath {
            let stars = PathData.allNodes.reduce(0) { $0 + (player.nodeStars[$1.id] ?? 0) }
            return "\n\nAll \(PathData.allNodes.count) stops, with \(stars) of \(PathData.allNodes.count * 3) stars."
        }
        guard node.type == .trophy, payout.isFirstPass, let next = PathData.chapters.first(where: { $0.id == chapter + 1 }) else { return "" }
        return "\n\nChapter \(next.id), \(next.name), is open."
    }

    var button: String {
        if player.currentNode == nil { return "What's Next" }
        return nextRival.map { "Meet \($0.shortName)" } ?? "Continue"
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
    /// A second way on, under the main button.
    var extraTitle: String?
    var onExtra: () -> Void = {}
    let onDone: () -> Void

    var body: some View {
        ZStack {
            // A day with a lot of news makes the picture smaller on a short phone, so both buttons stay in reach.
            ViewThatFits(in: .vertical) {
                page(artHeight: 190, spacing: KPSpacing.md)
                page(artHeight: 104, spacing: 10)
            }
            ConfettiView().ignoresSafeArea()
        }
    }

    private func page(artHeight: CGFloat, spacing: CGFloat) -> some View {
        VStack(spacing: spacing) {
            Spacer(minLength: 0)
            AssetPlaceholder(art, systemIcon: "trophy.fill", height: artHeight)
                .background { StarBurst(size: artHeight * 0.9).opacity(0.6) }
            Text(title).kpText(.hero).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(text).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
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
            if let extraTitle { Button(extraTitle, action: onExtra).buttonStyle(.kpSecondary) }
        }
        .padding(.horizontal, KPSpacing.lg)
        .padding(.vertical, KPSpacing.md)
        .coinSound(stars == nil ? payout.rewards.coins : 0, after: .milliseconds(500))
    }
}
