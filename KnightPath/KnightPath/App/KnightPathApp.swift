import SwiftUI

@main
struct KnightPathApp: App {
    @State private var player: PlayerStore
    @State private var router: AppRouter
    @State private var history: GameHistory
    @State private var showsSplash: Bool

    init() {
        #if DEBUG
        if let demo = DemoScreen.requested {
            _player = State(initialValue: demo.player)
            _router = State(initialValue: demo.router)
            _history = State(initialValue: demo.history)
            _showsSplash = State(initialValue: demo == .splash)
            return
        }
        // A new player who isn't saved, for trying the first screens again.
        if ProcessInfo.processInfo.arguments.contains("-fresh") {
            _player = State(initialValue: PlayerStore())
            _router = State(initialValue: AppRouter())
            _history = State(initialValue: GameHistory.inMemory())
            _showsSplash = State(initialValue: true)
            return
        }
        #endif
        _player = State(initialValue: PlayerStore.onDisk())
        _history = State(initialValue: GameHistory.onDisk())
        _router = State(initialValue: AppRouter())
        _showsSplash = State(initialValue: true)
    }

    var body: some Scene {
        WindowGroup {
            RootView(showsSplash: $showsSplash)
                .environment(player)
                .environment(router)
                .environment(history)
                .preferredColorScheme(.light)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .tint(KPColor.Brand.primary)
        }
    }
}

struct RootView: View {
    @Binding var showsSplash: Bool
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    private var firstPage: Int {
        #if DEBUG
        if DemoScreen.requested == .levels { return 1 }
        #endif
        return 0
    }

    var body: some View {
        ZStack {
            #if DEBUG
            if DemoScreen.requested == .cast { CastPage().zIndex(1) }
            #endif
            if showsSplash {
                SplashView {
                    #if DEBUG
                    if DemoScreen.requested == .splash { return }
                    #endif
                    withAnimation(.easeInOut(duration: 0.4)) { showsSplash = false }
                }
                    .transition(.opacity)
            } else if !player.progress.hasOnboarded {
                OnboardingView(page: firstPage) { level in
                    withAnimation {
                        player.update {
                            $0.begin(as: level, pool: PuzzleCatalog.all)
                            $0.welcome(as: level)
                        }
                    }
                    router.welcome(player)
                }
                    .transition(.opacity)
            } else {
                MainTabView().transition(.opacity)
            }
        }
        .task { await SoundService.shared.prepare() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { player.refreshDay() }
        }
    }
}
