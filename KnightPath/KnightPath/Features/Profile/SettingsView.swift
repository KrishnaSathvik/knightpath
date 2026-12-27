import SwiftUI

/// Every choice in one place, behind the gear on Home and Profile.
struct SettingsView: View {
    private enum Page: String, Identifiable {
        case level, theme, rules, about, privacy
        var id: String { rawValue }
    }

    @State private var page: Page?
    @State private var replaysIntro = false
    @State private var showsBasics = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text("Settings").kpText(.title).accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(alignment: .trailing) { KPIconButton(systemName: "xmark", label: "Close") { dismiss() } }
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.sm)
            ScrollView {
                VStack(alignment: .leading, spacing: KPSpacing.md) {
                    section("Your chess") {
                        row("Chess level", "brain.head.profile", value: player.progress.knownLevel.shortTitle) { page = .level }
                        Divider()
                        row("Chess Basics", "graduationcap.fill", value: basicsPlace) { showsBasics = true }
                        Divider()
                        row("Rules of chess", "book.fill") { page = .rules }
                        Divider()
                        row("Replay the introduction", "arrow.counterclockwise") { replaysIntro = true }
                    }
                    section("Sound and touch") {
                        toggle("Sound effects", "speaker.wave.2.fill", \.soundOn)
                        Divider()
                        toggle("Haptics", "iphone.radiowaves.left.and.right", \.hapticsOn)
                    }
                    section("Board and games") {
                        row("Board theme", "paintpalette.fill", value: player.progress.boardTheme.name) { page = .theme }
                        Divider()
                        toggle("Eval bar", "chart.bar.fill", \.evalBarOn, note: "Shows who's ahead. Always on when you spar.")
                        Divider()
                        toggle("Rival taunts", "robot", \.tauntsOn)
                    }
                    section("KnightPath") {
                        row("About KnightPath", "info.circle.fill") { page = .about }
                        Divider()
                        row("Privacy", "hand.raised.fill") { page = .privacy }
                        Divider()
                        HStack {
                            label("Version", "number")
                            Spacer()
                            Text(AboutSheet.version).kpText(.label, KPColor.Text.secondary)
                        }
                        .frame(minHeight: 48)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, KPSpacing.md)
                .padding(.bottom, KPSpacing.lg)
            }
            .scrollIndicators(.hidden)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(KPColor.Background.soft)
        .sheet(item: $page) { page in
            switch page {
            case .level: LevelPicker()
            case .theme: ThemePicker()
            case .rules: RulesView()
            case .about: AboutSheet()
            case .privacy: PrivacySheet()
            }
        }
        .fullScreenCover(isPresented: $showsBasics) {
            BasicsView(progress: player.progress.basics, onClose: { showsBasics = false }) { hasMet in
                showsBasics = false
                dismiss()
                router.playRyan(for: player, hasMet: hasMet)
            }
        }
        .fullScreenCover(isPresented: $replaysIntro) {
            OnboardingView(level: player.progress.knownLevel, onClose: { replaysIntro = false }) { level in
                player.update { $0.change(level: level, pool: PuzzleCatalog.all) }
                replaysIntro = false
            }
        }
    }

    private var basicsPlace: String? {
        let done = player.progress.basics.finishedCount
        return done == 0 ? nil : "\(done) of \(BasicsCourse.lessons.count)"
    }

    // MARK: - Rows

    private func section(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: KPSpacing.xs) {
            Text(title).kpText(.label, KPColor.Brand.dark).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { rows() }.padding(.horizontal, KPSpacing.sm).kpCard()
        }
    }

    private func row(_ title: String, _ icon: String, value: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: KPSpacing.xs) {
                label(title, icon)
                Spacer(minLength: KPSpacing.xs)
                if let value { Text(value).kpText(.label, KPColor.Text.secondary).multilineTextAlignment(.trailing) }
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func toggle(_ title: String, _ icon: String, _ key: WritableKeyPath<PlayerProgress, Bool>, note: String? = nil) -> some View {
        Toggle(isOn: Binding(get: { player.progress[keyPath: key] }, set: { new in player.update { $0[keyPath: key] = new } })) {
            label(title, icon, note: note)
        }
        .toggleStyle(KPToggleStyle())
        .frame(minHeight: 48)
        .padding(.vertical, note == nil ? 0 : 6)
    }

    private func label(_ title: String, _ icon: String, note: String? = nil) -> some View {
        HStack(spacing: KPSpacing.sm) {
            Group {
                if icon == "robot" { RobotIcon() } else { Image(systemName: icon).font(.system(size: 16, weight: .bold)) }
            }
            .foregroundStyle(KPColor.Brand.primary)
            .frame(width: 26)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).kpText(.label)
                if let note { Text(note).kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true) }
            }
        }
    }
}

/// The question from the introduction, open for a new answer at any time.
private struct LevelPicker: View {
    @Environment(PlayerStore.self) private var player

    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                Text("Chess level").kpText(.heading).accessibilityAddTraits(.isHeader)
                Text("Your stars, coins and open stops all stay. This only changes which stop comes next and how hard the daily puzzles are.")
                    .kpText(.caption, KPColor.Text.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ChessLevel.allCases, id: \.self) { level in
                    LevelRow(level: level, isOn: level == player.progress.knownLevel) {
                        player.update { $0.change(level: level, pool: PuzzleCatalog.all) }
                        HapticsService.shared.tick()
                    }
                }
            }
            .padding(KPSpacing.md)
            .padding(.top, KPSpacing.sm)
        }
        .presentationDetents([.height(470), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }
}

private struct PrivacySheet: View {
    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.md) {
                Text("Privacy").kpText(.heading).accessibilityAddTraits(.isHeader)
                fact("No account, no ads, no tracking", "KnightPath doesn't send anything about you anywhere. A name is up to you, and a nickname is fine.")
                fact("Works offline", "The rivals, the puzzles and the game reviews all run on your phone.")
                fact("Your progress stays with you", "Your name, your progress and your last \(GameHistory.limit) games are saved on this phone, and in your own backups if you keep them. Deleting the app deletes it.")
            }
            .padding(KPSpacing.md)
            .padding(.top, KPSpacing.sm)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private func fact(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).kpText(.label, KPColor.Brand.dark)
            Text(text).kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(KPSpacing.sm)
        .kpCard(KPColor.Background.soft)
        .accessibilityElement(children: .combine)
    }
}

private extension ChessLevel {
    /// Short enough for the end of a row.
    var shortTitle: String {
        switch self {
        case .new: return "New to chess"
        case .rules: return "Knows the rules"
        case .regular: return "Now and then"
        case .strong: return "Strong"
        }
    }
}
