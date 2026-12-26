import SwiftUI

/// Everything about puzzles: today's five, practice by theme, and the ones that went wrong.
struct PuzzlesView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var asksForFreeze = false

    var body: some View {
        let puzzles = player.dailyPuzzles
        let next = puzzles.firstIndex { !player.daily.solved.contains($0.id) }
        ScrollView {
            VStack(spacing: 10) {
                heading
                week
                sectionTitle("Daily Puzzles", detail: puzzles.isEmpty ? nil : player.daily.isFinished ? "All done" : "\(player.daily.left) left today")
                if puzzles.isEmpty {
                    Text("Today's puzzles couldn't be loaded.").kpText(.body, KPColor.Text.secondary).padding(KPSpacing.lg)
                } else {
                    today(puzzles, next: next)
                    perfectDay
                }
                missed
                themes
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.vertical, KPSpacing.xs)
        }
        .scrollIndicators(.hidden)
        .onAppear { player.refreshDay() }
        .kpDialog(isPresented: $asksForFreeze) {
            let price = RewardCalculator.streakFreezePrice
            let canBuy = player.coins >= price
            return KPDialog(art: .symbol("snowflake"), title: "Streak Freeze",
                            message: "Saves your streak on a day you don't play. It costs \(price) coins, and you have \(player.coins.formatted()).",
                            choices: canBuy ? [.init("Buy for \(price) coins", look: .primary) { player.update { _ = $0.buyFreeze() } }, .init("Not now")]
                                            : [.init("Not now", look: .primary)])
        }
    }

    private var heading: some View {
        HStack(alignment: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Puzzles").kpText(.display).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                HStack(spacing: 7) {
                    FlameView(size: 34, isLit: player.streak > 0)
                    Text("\(player.streak)").kpText(.title, KPColor.streakBright)
                    Text(player.streak == 0 ? "day streak. Start today!" : "day streak").kpText(.body, KPColor.streakText)
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.bottom, KPSpacing.sm)
            Spacer(minLength: 10)
            AssetPlaceholder("hero-scepter", systemIcon: "person.fill", height: 114)
        }
        .padding(.bottom, -KPSpacing.sm)
    }

    private func sectionTitle(_ title: String, detail: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).kpText(.heading).accessibilityAddTraits(.isHeader)
            Spacer(minLength: KPSpacing.xs)
            if let detail { Text(detail).kpText(.label, KPColor.Text.secondary) }
        }
        .padding(.top, KPSpacing.xs)
    }

    // MARK: - Missed

    /// Puzzles that took a hint or more than one try. A clean solve takes one off the pile.
    private var missed: some View {
        let count = player.missedPuzzles.count
        return VStack(spacing: 10) {
            sectionTitle("Missed Puzzles", detail: count > 0 ? "\(count) to retry" : nil)
            HStack(spacing: KPSpacing.sm) {
                AssetPlaceholder(count > 0 ? "pathy-think" : "pathy-cheer", systemIcon: "figure.wave", height: 74)
                VStack(alignment: .leading, spacing: 8) {
                    Text(count > 0 ? "Solve one on the first try and it leaves the pile." : "None waiting. Puzzles you miss come here for another go.")
                        .kpText(.label, KPColor.Text.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if count > 0 {
                        Button("Retry Incorrect Puzzles") { router.route = .puzzleRun(.missed) }
                            .buttonStyle(KPButtonStyle(look: .secondary, height: 44))
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(KPSpacing.sm)
            .kpCard()
        }
    }

    // MARK: - Themes

    private var themes: some View {
        VStack(spacing: 10) {
            sectionTitle("Practice by Theme")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                ForEach(PuzzleTheme.ideas, id: \.self) { theme in themeTile(theme) }
            }
            // After the daily five the same run is the big button above.
            if !player.daily.isFinished {
                Button("Mixed Puzzles") { router.route = .puzzleRun(.endless) }.buttonStyle(.kpSecondary)
            }
        }
    }

    private func themeTile(_ theme: PuzzleTheme) -> some View {
        let all = PuzzleCatalog.counts[theme] ?? 0
        let solved = PuzzleCatalog.solvedCount(theme, solved: player.progress.solvedPuzzles)
        return Button { router.route = .puzzleRun(.idea(theme)) } label: {
            HStack(spacing: 10) {
                Image(systemName: theme.icon)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(KPColor.primaryFill))
                VStack(alignment: .leading, spacing: 0) {
                    Text(theme.idea).kpText(.label).lineLimit(1).minimumScaleFactor(0.75)
                    Text("\(solved) of \(all) solved").kpText(.tiny, KPColor.Text.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .kpCard(KPColor.softFill)
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Week

    private var week: some View {
        let today = player.daily.day
        // The fixed date the count starts from, Jan 1, 1970, was a Thursday.
        let monday = today - (today + 3) % 7
        let names = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
        return VStack(spacing: 7) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    let day = monday + index, isDone = player.daily.finishedDays.contains(day)
                    VStack(spacing: 5) {
                        Text(names[index]).kpText(.tiny, day == today ? KPColor.Brand.primary : KPColor.Brand.deep)
                        if isDone {
                            CheckBadge(size: 21)
                        } else {
                            Circle().strokeBorder(day == today ? KPColor.Brand.primary : KPColor.Brand.mist, lineWidth: day == today ? 2.5 : 1.5)
                                .frame(width: 21, height: 21)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(names[index].capitalized), \(isDone ? "done" : day == today ? "today" : "not done")")
                }
            }
            Text(player.daily.hasKeptStreak ? "Today counts. Come back tomorrow for day \(player.streak + 1)." : StreakNews.rule)
                .kpText(.caption, KPColor.Text.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, KPSpacing.sm)
        }
        .padding(.vertical, 9)
        .kpCard(KPColor.Background.soft)
    }

    // MARK: - Today

    /// All five in a strip, with the one to solve now underneath.
    private func today(_ puzzles: [PuzzleDefinition], next: Int?) -> some View {
        VStack(spacing: KPSpacing.sm) {
            HStack(spacing: 0) {
                ForEach(Array(puzzles.enumerated()), id: \.element.id) { index, puzzle in
                    let isSolved = player.daily.solved.contains(puzzle.id)
                    Group {
                        if isSolved { numberedStar(index + 1) } else { numberedPiece(index + 1, isOpen: index == next) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Puzzle \(index + 1), \(isSolved ? player.daily.missed.contains(puzzle.id) ? "solved" : "solved first try" : index == next ? "next" : "opens after puzzle \(index)")")
                }
            }
            if let next {
                Divider()
                ViewThatFits(in: .horizontal) {
                    self.next(next, puzzles[next], board: 98)
                    self.next(next, puzzles[next], board: 74)
                    self.next(next, puzzles[next], board: 56)
                }
            } else {
                Text("Five new ones come tomorrow.").kpText(.label, KPColor.Text.secondary)
                Button("Keep Solving") { router.route = .puzzleRun(.endless) }.buttonStyle(.kpPrimary)
            }
        }
        .padding(KPSpacing.sm)
        .kpCard(border: KPColor.Brand.light, lineWidth: 2)
    }

    private func next(_ index: Int, _ puzzle: PuzzleDefinition, board: CGFloat) -> some View {
        HStack(spacing: KPSpacing.sm) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Puzzle \(index + 1)").kpText(.body).fontWeight(.heavy).lineLimit(1).fixedSize()
                Text(puzzle.theme.task).kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(idealWidth: 100, maxWidth: .infinity, alignment: .leading)
            MiniBoard(fen: puzzle.fen, theme: player.progress.boardTheme, isFlipped: !puzzle.playerIsWhite, window: (6, 5),
                      focus: puzzle.solution.prefix(1).flatMap { [String($0.prefix(2)), String($0.dropFirst(2).prefix(2))] })
                .frame(width: board)
            Button("Solve") { router.route = .dailyPuzzle(id: puzzle.id) }
                .buttonStyle(KPButtonStyle(height: 44, fillsWidth: false))
                .fixedSize()
                .accessibilityLabel("Solve puzzle \(index + 1)")
        }
    }

    private func numberedStar(_ number: Int) -> some View {
        StarView(filled: true, size: 42)
            .overlay { Text("\(number)").font(.system(size: 15, weight: .black, design: .rounded)).foregroundStyle(Color(hex: 0x5A3300)).offset(y: 1) }
    }

    private func numberedPiece(_ number: Int, isOpen: Bool) -> some View {
        PuzzleShape()
            .fill(isOpen ? AnyShapeStyle(KPColor.primaryFill) : AnyShapeStyle(KPColor.Brand.mist))
            .frame(width: 36, height: 36)
            .overlay { Text("\(number)").font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundStyle(.white).offset(x: 1, y: 4) }
    }

    // MARK: - Perfect Day

    private var perfectDay: some View {
        let isDone = player.daily.perfectDayClaimed
        return HStack(spacing: KPSpacing.sm) {
            if !typeSize.isAccessibilitySize {
                AssetPlaceholder("icon-trophy", systemIcon: "trophy.fill", height: 66)
                    .overlay { SparkleField(spots: [(-0.08, 0.5, 9), (1.08, 0.2, 8), (1.1, 0.7, 9)]) }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(isDone ? "Perfect Day!" : "Perfect Day").kpText(.heading)
                (Text(isDone ? "All five first try: " : "Solve all 5 first try: ")
                    + Text("+\(RewardCalculator.perfectDay.coins) coins").foregroundStyle(KPColor.streakText).fontWeight(.bold))
                    .kpText(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button { asksForFreeze = true } label: {
                VStack(spacing: 0) {
                    AssetPlaceholder("icon-freeze", systemIcon: "snowflake", size: 40)
                        .overlay(alignment: .bottomTrailing) {
                            Text("\(player.daily.freezes)").kpText(.tiny, .white).dynamicTypeSize(...DynamicTypeSize.large).frame(width: 18, height: 18)
                                .background(Circle().fill(KPColor.Brand.dark)).offset(x: 7, y: 2)
                        }
                    Text("Streak Freeze").kpText(.tiny).lineLimit(1).fixedSize()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .kpCard(radius: 13, lineWidth: 0)
            }
            .buttonStyle(KPPressStyle())
            .accessibilityLabel("Streak Freeze, \(player.daily.freezes) saved. Buy one")
        }
        .padding(KPSpacing.sm)
        .kpCard(LinearGradient(colors: [Color(hex: 0xFFEFBF), KPColor.Background.gold], startPoint: .leading, endPoint: .trailing),
                border: KPColor.Card.goldBorder)
    }
}

private extension PuzzleTheme {
    var icon: String {
        switch self {
        case .fork: return "arrow.triangle.branch"
        case .pin: return "pin.fill"
        case .skewer: return "arrow.right.to.line"
        case .mateIn1: return "1.circle.fill"
        case .mateIn2: return "2.circle.fill"
        case .discoveredAttack: return "sparkles"
        case .backRankMate: return "square.stack.3d.down.right.fill"
        case .endgame: return "flag.checkered"
        case .mate, .mixed: return "crown.fill"
        }
    }
}
