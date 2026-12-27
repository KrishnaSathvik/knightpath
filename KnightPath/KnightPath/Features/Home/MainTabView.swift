import SwiftUI

struct MainTabView: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        GeometryReader { proxy in
            screen(sink: min(20, proxy.safeAreaInsets.bottom * 0.6))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: router.opponent)
        .fullScreenCover(item: $router.route) { route in
            switch route {
            case .botGame(let bot, let mode, let color, let saved):
                BotGameView(bot: bot, mode: mode, color: color, resuming: saved)
            case .passAndPlay(let setup, let saved): PassAndPlayGameView(setup: setup, resuming: saved)
            case .puzzleSet(let node): PuzzleSetView(node: node)
            case .drill(let node, let drill): DrillGameView(node: node, drill: drill)
            case .dailyPuzzle(let id): DailyPuzzlePlayer(firstID: id)
            case .puzzleRun(let run): PuzzleRunView(run: run)
            case .boss(let boss, let saved): BotGameView(boss: boss, resuming: saved)
            case .basics: BasicsView(progress: player.progress.basics, onClose: { router.route = nil }, onPlay: { router.playRyan(for: player, hasMet: $0) })
            }
        }
        .sheet(isPresented: $router.showsSettings) { SettingsView() }
        .kpDialog(item: $router.replacement) { choice in
            KPDialog(art: choice.saved.bot.map { .rival($0) } ?? .picture("pathy-think"),
                     title: "You have an unfinished game",
                     message: "\(choice.saved.title), move \(choice.saved.moveNumber). A new game takes its place.", choices: [
                .init("Resume Game", look: .primary) { router.resume(choice.saved) },
                .init("Not now"),
                .init("Abandon it and start new", look: .danger) { router.begin(choice.route) }
            ])
        }
    }

    /// `sink` is how far the tab bar settles into the strip around the home indicator.
    private func screen(sink: CGFloat) -> some View {
        ZStack {
            KPBackdrop()
            Group {
                switch router.tab {
                case .home: HomeView()
                case .path: PathMapView()
                case .puzzles: PuzzlesView()
                case .profile: ProfileView()
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { KPTabBar(sink: sink) }
            // Keeps the clock readable when a page scrolls under it.
            Color.clear
                .overlay(alignment: .top) {
                    Color.clear.frame(height: 1).background { Color.white.opacity(0.94).ignoresSafeArea(edges: .top) }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            if let bot = router.opponent {
                OpponentCard(bot: bot).zIndex(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct KPTabBar: View {
    var sink: CGFloat = 0
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    /// Daily puzzles still to solve, shown on the Puzzles tab until they're done.
    private var puzzlesLeft: Int { player.daily.left }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppRouter.Tab.allCases, id: \.self) { tab in
                Button {
                    router.open(tab)
                    HapticsService.shared.tick()
                } label: { item(tab, isOn: router.tab == tab) }
                .buttonStyle(.plain)
                .accessibilityLabel(tab == .puzzles && puzzlesLeft > 0 ? "Puzzles, \(puzzlesLeft) left today" : tab.title)
                .accessibilityAddTraits(router.tab == tab ? .isSelected : [])
            }
        }
        .padding(6)
        .padding(.bottom, -sink)
        .background(alignment: .top) {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                .fill(.white)
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                        .strokeBorder(KPColor.Card.border, lineWidth: 1)
                }
                .shadow(color: KPColor.Brand.deep.opacity(0.07), radius: 8, y: -3)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func item(_ tab: AppRouter.Tab, isOn: Bool) -> some View {
        let ink = isOn ? KPColor.Brand.dark : KPColor.Text.secondary
        return VStack(spacing: 3) {
            icon(tab).frame(height: 27)
                .overlay(alignment: .topTrailing) {
                    if tab == .puzzles, puzzlesLeft > 0 {
                        Text("\(puzzlesLeft)").font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            .frame(width: 19, height: 19)
                            .background { Circle().fill(KPColor.dangerText).overlay { Circle().strokeBorder(.white, lineWidth: 1.5).padding(-1.5) } }
                            .offset(x: 13, y: -4)
                    }
                }
            Text(tab.title).kpText(.tiny, isOn ? KPColor.Brand.dark : KPColor.Text.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isOn ? KPColor.Background.lavender : .clear)
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(isOn ? KPColor.Card.border : .clear, lineWidth: 1) }
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func icon(_ tab: AppRouter.Tab) -> some View {
        switch tab {
        case .home: HouseIcon()
        case .path: PathTabIcon()
        case .puzzles: PuzzleShape().frame(width: 25, height: 25)
        case .profile:
            CrownedFaceIcon()
        }
    }
}

/// A flag planted beside a dashed trail.
private struct PathTabIcon: View {
    var body: some View {
        ZStack(alignment: .top) {
            Image(systemName: "flag.fill").font(.system(size: 17)).offset(x: 2)
            Path { path in
                path.move(to: CGPoint(x: 10, y: 17))
                path.addCurve(to: CGPoint(x: 12, y: 25), control1: CGPoint(x: -4, y: 18), control2: CGPoint(x: -2, y: 26))
                path.addCurve(to: CGPoint(x: 27, y: 17), control1: CGPoint(x: 28, y: 25), control2: CGPoint(x: 14, y: 17))
                path.addCurve(to: CGPoint(x: 33, y: 24), control1: CGPoint(x: 37, y: 17), control2: CGPoint(x: 38, y: 24))
            }
            .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 3.5]))
            .frame(width: 36, height: 27)
        }
        .frame(width: 36, height: 27)
    }
}
