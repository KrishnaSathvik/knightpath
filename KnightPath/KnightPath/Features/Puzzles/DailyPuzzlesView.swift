import SwiftUI

struct DailyPuzzlesView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var asksForFreeze = false

    var body: some View {
        let puzzles = player.dailyPuzzles
        let next = puzzles.firstIndex { !player.daily.solved.contains($0.id) }
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: KPSpacing.sm) {
                    heading
                    VStack(spacing: 10) {
                        week
                        ForEach(Array(puzzles.enumerated()), id: \.element.id) { index, puzzle in
                            row(index, puzzle, next: next)
                        }
                        if puzzles.isEmpty {
                            Text("Today's puzzles couldn't be loaded.").kpText(.body, KPColor.Text.secondary).padding(KPSpacing.lg)
                        }
                        perfectDay
                        if player.daily.isFinished {
                            Button("Keep solving") { router.route = .puzzleRun(.endless) }.buttonStyle(.kpPrimary)
                        }
                    }
                }
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.xs)
                // Rows grow a little to fill tall phones.
                .frame(minHeight: proxy.size.height, alignment: .top)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .onAppear { player.refreshDay() }
        .alert("Streak Freeze", isPresented: $asksForFreeze) {
            if player.coins >= RewardCalculator.streakFreezePrice {
                Button("Buy for \(RewardCalculator.streakFreezePrice) coins") { player.update { _ = $0.buyFreeze() } }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Saves your streak on a day you miss. It costs \(RewardCalculator.streakFreezePrice) coins, and you have \(player.coins).")
        }
    }

    private var heading: some View {
        HStack(alignment: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily Puzzles").kpText(.display).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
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

    // MARK: - Week

    private var week: some View {
        let today = player.daily.day
        // The fixed date the count starts from, Jan 1, 1970, was a Thursday.
        let monday = today - (today + 3) % 7
        let names = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
        return HStack(spacing: 0) {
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
        .padding(.vertical, 9)
        .kpCard(KPColor.Background.soft)
    }

    // MARK: - Rows

    @ViewBuilder
    private func row(_ index: Int, _ puzzle: PuzzleDefinition, next: Int?) -> some View {
        if player.daily.solved.contains(puzzle.id) {
            base(index, puzzle) { numberedStar(index + 1) } trailing: {
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        CoinView(size: 23)
                        Text("+\(RewardCalculator.puzzle.coins)").kpText(.body, KPColor.Accent.goldText).fixedSize()
                    }
                    HStack(spacing: 5) {
                        CheckBadge(size: 17)
                        Text(player.daily.missed.contains(puzzle.id) ? "Solved" : "First try").kpText(.caption, KPColor.successText).fontWeight(.bold)
                            .lineLimit(1).fixedSize()
                    }
                    .padding(.horizontal, 9)
                    .frame(minHeight: 34)
                    .background(Capsule().fill(Color(hex: 0xEFF9E6)))
                }
            }
            .kpCard()
        } else if index == next {
            active(index, puzzle)
        } else {
            base(index, puzzle) { numberedPiece(index + 1, isOpen: false) } trailing: {
                HStack(spacing: 7) {
                    LockBadge(size: 28)
                    Text("Solve puzzle \(index)\nto unlock").kpText(.tiny, KPColor.Text.secondary)
                }
            }
            .opacity(0.75)
            .kpCard(KPColor.Background.soft)
        }
    }

    private func base(_ index: Int, _ puzzle: PuzzleDefinition, @ViewBuilder icon: () -> some View,
                      @ViewBuilder trailing: () -> some View) -> some View {
        HStack(spacing: KPSpacing.sm) {
            icon()
            VStack(alignment: .leading, spacing: 0) {
                Text("Puzzle \(index + 1)").kpText(.body).fontWeight(.heavy)
                Text(puzzle.theme.task).kpText(.caption, KPColor.Text.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            trailing()
        }
        .padding(.horizontal, KPSpacing.sm)
        .frame(minHeight: 57, idealHeight: 57, maxHeight: 74)
        .accessibilityElement(children: .combine)
    }

    private func active(_ index: Int, _ puzzle: PuzzleDefinition) -> some View {
        ViewThatFits(in: .horizontal) {
            next(index, puzzle, board: 98)
            next(index, puzzle, board: 74)
            next(index, puzzle, board: 56)
        }
        .padding(KPSpacing.sm)
        .frame(minHeight: 94)
        .kpCard(border: KPColor.Brand.light, lineWidth: 2)
        .shadow(color: KPColor.Brand.primary.opacity(0.35), radius: 8)
    }

    private func next(_ index: Int, _ puzzle: PuzzleDefinition, board: CGFloat) -> some View {
        HStack(spacing: KPSpacing.sm) {
            HStack(alignment: .top, spacing: 10) {
                numberedPiece(index + 1, isOpen: true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Puzzle \(index + 1)").kpText(.body).fontWeight(.heavy).lineLimit(1).fixedSize()
                    Text(puzzle.theme.task).kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .frame(idealWidth: 74, maxWidth: .infinity, alignment: .leading)
            }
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
            AssetPlaceholder("icon-trophy", systemIcon: "trophy.fill", height: 66)
                .overlay { SparkleField(spots: [(-0.08, 0.5, 9), (1.08, 0.2, 8), (1.1, 0.7, 9)]) }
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
                            Text("\(player.daily.freezes)").kpText(.tiny, .white).frame(width: 18, height: 18)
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
