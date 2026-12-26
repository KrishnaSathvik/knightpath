import SwiftUI

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        GeometryReader { proxy in
            screen(sink: min(20, proxy.safeAreaInsets.bottom * 0.6))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: router.opponent)
        .alert("You have an unfinished game", isPresented: asksToReplace, presenting: router.replacement) { choice in
            Button("Resume with \(choice.savedBot.shortName)") { router.resume(choice.saved, with: choice.savedBot) }
            Button("Start a new game", role: .destructive) { router.begin(choice.newBot) }
            Button("Not now", role: .cancel) {}
        } message: { choice in
            Text("You're on move \(choice.saved.moves.count / 2 + 1) against \(choice.savedBot.name). A new game takes its place.")
        }
        .fullScreenCover(item: $router.route) { route in
            switch route {
            case .botGame(let bot, let mode, let color, let saved):
                BotGameView(bot: bot, mode: mode, color: color, resuming: saved)
            case .passAndPlay(let setup): PassAndPlayGameView(setup: setup)
            case .puzzleSet(let node): PuzzleSetView(node: node)
            case .drill(let node, let drill): DrillGameView(node: node, drill: drill)
            case .dailyPuzzle(let id): DailyPuzzlePlayer(firstID: id)
            case .puzzleRun(let run): PuzzleRunView(run: run)
            case .boss(let boss): BotGameView(boss: boss)
            }
        }
    }

    private var asksToReplace: Binding<Bool> {
        Binding { router.replacement != nil } set: { if !$0 { router.replacement = nil } }
    }

    /// `sink` is how far the tab bar settles into the strip around the home indicator.
    private func screen(sink: CGFloat) -> some View {
        ZStack {
            KPBackdrop()
            Group {
                switch router.tab {
                case .home: HomeView()
                case .path: PathMapView()
                case .puzzles: DailyPuzzlesView()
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
    @Environment(AppRouter.self) private var router

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppRouter.Tab.allCases, id: \.self) { tab in
                Button {
                    router.open(tab)
                    HapticsService.shared.tick()
                } label: { item(tab, isOn: router.tab == tab) }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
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
        let ink = isOn ? KPColor.Brand.dark : KPColor.Text.faded
        return VStack(spacing: 3) {
            icon(tab).frame(height: 27)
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
