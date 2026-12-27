import SwiftUI

/// Chess Basics: one board, one small job at a time, and Pathy beside it.
struct BasicsView: View {
    let onClose: () -> Void
    /// On to the first rival, and whether the last lesson has introduced him.
    let onPlay: (_ hasMet: Bool) -> Void
    @State private var session: BasicsSession
    @State private var showsList = false
    @Environment(PlayerStore.self) private var player

    /// Opens a lesson, or wherever the player left off.
    init(progress: BasicsProgress, lessonID: String? = nil, onClose: @escaping () -> Void, onPlay: @escaping (_ hasMet: Bool) -> Void) {
        let lesson = lessonID.flatMap(BasicsCourse.lesson) ?? progress.next ?? BasicsCourse.lessons[0]
        _session = State(initialValue: Self.session(lesson, progress))
        self.onClose = onClose
        self.onPlay = onPlay
    }

    private static func session(_ lesson: BasicsLesson, _ progress: BasicsProgress) -> BasicsSession {
        BasicsSession(lesson: lesson, step: progress.step(in: lesson.id), matchMoves: lesson.id == "match" ? progress.matchMoves : [])
    }

    private var number: Int { BasicsCourse.number(of: session.lesson) }

    var body: some View {
        ZStack {
            KPBackdrop()
            GeometryReader { proxy in
                page(isShort: proxy.size.height < 680).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if session.status == .done, session.isLastStep, session.step.goal != .meet {
                ConfettiView().ignoresSafeArea().allowsHitTesting(false).id(session.lesson.id)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: session.status)
        .onAppear(perform: connect)
        .onDisappear { session.stop() }
        .onChange(of: session.status) { _, status in
            // Counted as soon as it's done, so leaving here loses nothing.
            if status == .done, session.isLastStep, session.step.goal != .meet { finishLesson() }
        }
        .sheet(isPresented: $showsList) {
            BasicsList(current: session.lesson) { lesson in
                showsList = false
                open(lesson)
            } onSkip: {
                showsList = false
                skipToRyan()
            }
        }
    }

    // MARK: - Page

    private func page(isShort: Bool) -> some View {
        VStack(spacing: isShort ? KPSpacing.xs : KPSpacing.md) {
            HStack(spacing: KPSpacing.sm) {
                KPIconButton(systemName: "xmark", label: "Close", action: onClose)
                KPProgressBar(progress: (Double(session.index) + (session.status == .done ? 1 : 0)) / Double(session.lesson.steps.count),
                              height: 13, fill: AnyShapeStyle(KPColor.success))
                    .accessibilityValue("Step \(session.index + 1) of \(session.lesson.steps.count)")
                KPIconButton(systemName: "list.bullet", label: "All lessons") { showsList = true }
            }
            .padding(.horizontal, KPSpacing.md)
            VStack(spacing: 2) {
                Text(session.lesson.title).kpText(.title)
                Text("Chess Basics · Lesson \(number) of \(BasicsCourse.lessons.count)").kpText(.label, KPColor.Text.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if session.step.goal == .meet { RyanCard(isShort: isShort) } else { ExerciseBoard(session: session) }
            Spacer(minLength: 0)
            PathySays(session: session, isShort: isShort)
            controls.frame(minHeight: 84)
        }
        .padding(.vertical, KPSpacing.xs)
    }

    @ViewBuilder
    private var controls: some View {
        if session.step.goal == .meet {
            VStack(spacing: KPSpacing.xs) {
                Button("Play Ryan") {
                    finishLesson()
                    onPlay(true)
                }
                .buttonStyle(.kpPrimary)
                Button("Maybe later") {
                    finishLesson()
                    onClose()
                }
                .buttonStyle(.kpSecondary)
            }
            .padding(.horizontal, KPSpacing.md)
        } else if session.status == .done {
            Button(nextTitle, action: goOn).buttonStyle(.kpPrimary).padding(.horizontal, KPSpacing.md)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            HStack(alignment: .top, spacing: 0) {
                GameToolButton(icon: "wand.and.stars", label: "Show Me") { Task { await session.showMe() } }
                    .disabled(!session.canShowMe)
                if session.isMatch {
                    GameToolButton(icon: "arrow.uturn.backward", label: "Take Back") { session.takeBack() }
                        .disabled(!session.canTakeBack)
                } else if session.hasDemo {
                    GameToolButton(icon: "play.fill", label: "Watch Again") { session.playDemo() }
                        .disabled(session.status != .yourTurn)
                }
                GameToolButton(icon: "arrow.counterclockwise", label: "Start Over") { session.restartStep() }
                    .disabled(session.status == .demo || session.status == .reply)
                GameToolButton(icon: "forward.fill", label: "Skip") { skip() }
            }
            .padding(.horizontal, KPSpacing.xs)
        }
    }

    private var nextTitle: String {
        guard session.isLastStep else { return "Next" }
        return following.map { "Next: \($0.title)" } ?? "Done"
    }

    private var following: BasicsLesson? { BasicsCourse.lessons.dropFirst(number).first }

    // MARK: - Moving on

    private func connect() {
        session.onPlace = { [player, id = session.lesson.id] place in player.update { $0.basics.keep(lesson: id, step: place) } }
        session.onMatchMoves = { [player] moves in player.update { $0.basics.matchMoves = moves } }
        session.begin()
    }

    private func finishLesson() {
        let id = session.lesson.id
        let pay = player.finish { $0.finishBasics(id) }
        if let days = pay.streak, let bonus = pay.streakBonus { session.add(news: "And that's \(days) days in a row! +\(bonus) coins.") }
    }

    private func goOn() {
        if session.isLastStep { openFollowing() } else { session.next() }
    }

    /// Past this step. Skipping the last one skips on to the next lesson, which leaves this one unfinished.
    private func skip() {
        if session.isLastStep { openFollowing() } else { session.skipStep() }
    }

    private func openFollowing() {
        if let following { open(following) } else { onClose() }
    }

    private func open(_ lesson: BasicsLesson) {
        session.stop()
        withAnimation(.easeInOut(duration: 0.25)) { session = Self.session(lesson, player.progress.basics) }
        connect()
    }

    private func skipToRyan() {
        player.update { $0.basics.isActive = false }
        onPlay(false)
    }
}

/// An exercise's board, with its stars, marks and crowning choice.
struct ExerciseBoard: View {
    let session: BasicsSession
    @Environment(PlayerStore.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        BoardView(game: session.game, theme: player.progress.boardTheme, hint: session.hint, mark: session.mark, targets: session.stars)
            .overlay { PromotionPicker(game: session.game) }
            .modifier(ShakeEffect(count: reduceMotion ? 0 : CGFloat(session.missCount)))
            .animation(.linear(duration: 0.4), value: session.missCount)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: session.stars)
            .padding(.leading, 6)
            .padding(.trailing, 10)
            .frame(maxWidth: 620)
    }
}

/// Pathy, wearing the right face, with what there is to say.
struct PathySays: View {
    let session: BasicsSession
    var isShort = false

    private var picture: String {
        switch session.status {
        case .demo, .reply: return "pathy-think"
        case .yourTurn: return session.message == session.step.say ? "pathy-teach" : "pathy-think"
        case .wrong, .tryAgain: return "pathy-wince"
        case .done: return session.step.goal == .meet ? "pathy-wave" : "pathy-cheer"
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            AssetPlaceholder(picture, systemIcon: "figure.wave", height: isShort ? 84 : 104)
            KPBubble(text: session.message, role: .body)
            Spacer(minLength: 0)
        }
        // Room for the longest line, so the board doesn't move as Pathy talks.
        .frame(minHeight: isShort ? 100 : 118)
        .padding(.horizontal, KPSpacing.md)
        .accessibilityElement(children: .combine)
        .onChange(of: session.message) { _, words in AccessibilityNotification.Announcement(words).post() }
    }
}

/// The last page of the Basics: who comes next.
private struct RyanCard: View {
    let isShort: Bool
    private let ryan = BotRoster.rookieRyan

    var body: some View {
        VStack(spacing: KPSpacing.sm) {
            AssetPlaceholder("bot-ryan-neutral", systemIcon: "person.fill", height: isShort ? 170 : 230)
                .background { StarBurst(size: isShort ? 150 : 200).opacity(0.6) }
            Text(ryan.name).kpText(.hero)
            DifficultyPawns(tier: ryan.tier)
            Text(ryan.flavor).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, KPSpacing.xl)
        .accessibilityElement(children: .combine)
    }
}

/// All twelve lessons. Any of them opens, in any order.
private struct BasicsList: View {
    let current: BasicsLesson
    let onOpen: (BasicsLesson) -> Void
    let onSkip: () -> Void
    @Environment(PlayerStore.self) private var player

    var body: some View {
        let basics = player.progress.basics
        ScrollView {
            VStack(spacing: KPSpacing.xs) {
                Text("Chess Basics").kpText(.heading).accessibilityAddTraits(.isHeader)
                Text("\(basics.finishedCount) of \(BasicsCourse.lessons.count) lessons done. Open any of them, as often as you like.")
                    .kpText(.caption, KPColor.Text.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, KPSpacing.xxs)
                ForEach(BasicsCourse.lessons) { lesson in
                    row(lesson, isDone: basics.finished.contains(lesson.id))
                }
            }
            .padding(KPSpacing.md)
            .padding(.top, KPSpacing.sm)
        }
        // The lessons come first. The way past them waits quietly below.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if basics.isActive, !basics.isDone {
                KPQuietButton(title: "Skip the lessons and play Ryan", action: onSkip).background(.white)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private func row(_ lesson: BasicsLesson, isDone: Bool) -> some View {
        let isOn = lesson == current
        return Button { onOpen(lesson) } label: {
            HStack(spacing: KPSpacing.sm) {
                LessonIcon(name: lesson.icon)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(BasicsCourse.number(of: lesson)). \(lesson.title)").kpText(.body).fontWeight(.bold)
                    Text(lesson.summary).kpText(.caption, KPColor.Text.secondary)
                }
                Spacer(minLength: 0)
                if isDone { CheckBadge(size: 22) }
            }
            .padding(.horizontal, KPSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: 56)
            .kpCard(isOn ? KPColor.Background.lavender : .white, border: isOn ? KPColor.Brand.primary : KPColor.Card.border, lineWidth: isOn ? 2 : 1)
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isDone ? "Done" : "")
    }
}

/// A chess piece, or a symbol in the brand color.
struct LessonIcon: View {
    let name: String
    private static let pieces: Set<String> = ["pawn", "rook", "bishop", "knight", "queen", "king"]

    var body: some View {
        Group {
            if Self.pieces.contains(name) {
                AssetPlaceholder("piece-w-\(name)", systemIcon: "crown.fill", size: 34)
            } else {
                Image(systemName: name).font(.system(size: 18, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
            }
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }
}
