import SwiftUI

struct ProfileView: View {
    @Environment(PlayerStore.self) private var player
    @State private var picksTheme = false
    @State private var badge: BadgeKind?

    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                HStack(spacing: 7) {
                    AssetPlaceholder("logo-shield", systemIcon: "shield.fill", height: 34)
                    Text("KnightPath").kpText(.title)
                    SparkleView(size: 14)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                identity
                stats
                badges
                settings
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.top, KPSpacing.xs)
            .padding(.bottom, KPSpacing.md)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $picksTheme) { ThemePicker() }
        .sheet(item: $badge) { BadgeSheet(badge: $0, isEarned: player.progress.badges.contains($0)) }
    }

    private var identity: some View {
        HStack(spacing: KPSpacing.md) {
            KPAvatarRing(level: player.level, progress: player.levelProgress, size: 104, showsLevel: false)
            VStack(alignment: .leading, spacing: 7) {
                Text("Level \(player.level): \(LevelCurve.title(for: player.level))")
                    .kpText(.heading).lineLimit(1).minimumScaleFactor(0.65)
                KPProgressBar(progress: player.levelProgress, height: 14)
                (Text(player.progress.xp, format: .number).foregroundStyle(KPColor.Brand.dark)
                    + Text(" / \(LevelCurve.cost(of: player.level).formatted()) XP"))
                    .kpText(.label, KPColor.Text.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Stats

    private var stats: some View {
        let played = player.progress.gamesPlayed
        let rate = played == 0 ? 0 : Int((Double(player.progress.wins) / Double(played) * 100).rounded())
        return HStack(spacing: KPSpacing.xs) {
            stat("Games Played", "gamecontroller.fill") { Text(played, format: .number).kpText(.heading) }
            stat("Win Rate", "target") { Text("\(rate)%").kpText(.heading) }
            stat("Accuracy Trend", "chart.line.uptrend.xyaxis") {
                if player.progress.recentAccuracy.count > 1 {
                    Sparkline(values: player.progress.recentAccuracy.suffix(6)).frame(height: 24)
                } else {
                    Text("Play 2 games").kpText(.tiny, KPColor.Text.secondary)
                }
            }
        }
    }

    private func stat(_ title: String, _ icon: String, @ViewBuilder value: () -> some View) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(KPColor.Brand.primary)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(KPColor.Background.lavender))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).kpText(.tiny).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.7)
                value().frame(minHeight: 24)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 60)
        .kpCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Badges

    private var badges: some View {
        VStack(alignment: .leading, spacing: KPSpacing.sm) {
            HStack(spacing: 7) {
                Image(systemName: "crown.fill").foregroundStyle(KPColor.Brand.primary)
                Text("Badges").kpText(.body, KPColor.Brand.deep).fontWeight(.bold)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), alignment: .center, spacing: 12) {
                ForEach(BadgeKind.allCases, id: \.self) { kind in
                    Button { badge = kind } label: {
                        VStack(spacing: 4) {
                            BadgeView(kind: kind, isEarned: player.progress.badges.contains(kind))
                            Text(kind.title)
                                .kpText(.tiny, player.progress.badges.contains(kind) ? KPColor.Text.primary : KPColor.Text.secondary)
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .buttonStyle(KPPressStyle())
                    .accessibilityLabel("\(kind.title), \(player.progress.badges.contains(kind) ? "earned" : "locked")")
                }
            }
        }
        .padding(KPSpacing.sm)
        .kpCard(LinearGradient(colors: [Color(hex: 0xF2ECFF), Color(hex: 0xFBF9FF)], startPoint: .top, endPoint: .bottom))
    }

    // MARK: - Settings

    private var settings: some View {
        VStack(spacing: 0) {
            toggle("Sound", "speaker.wave.2.fill", \.soundOn)
            Divider()
            toggle("Haptics", "iphone.radiowaves.left.and.right", \.hapticsOn)
            Divider()
            toggle("Eval bar", "chart.bar.fill", \.evalBarOn)
            Divider()
            toggle("Bot taunts", "bubble.left.fill", \.tauntsOn)
            Divider()
            Button { picksTheme = true } label: {
                HStack(spacing: KPSpacing.sm) {
                    label("Board theme", "paintpalette.fill")
                    Spacer()
                    BoardSquares(columns: 5, rows: 3, theme: player.progress.boardTheme)
                        .frame(width: 45, height: 27)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                }
                .frame(minHeight: 46)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Board theme, \(player.progress.boardTheme.name)")
            .accessibilityAddTraits(.isButton)
        }
        .padding(.horizontal, KPSpacing.sm)
        .kpCard()
    }

    private func toggle(_ title: String, _ icon: String, _ key: WritableKeyPath<PlayerProgress, Bool>) -> some View {
        Toggle(isOn: Binding(get: { player.progress[keyPath: key] }, set: { new in player.update { $0[keyPath: key] = new } })) {
            label(title, icon)
        }
        .tint(KPColor.Brand.primary)
        .frame(minHeight: 46)
    }

    private func label(_ title: String, _ icon: String) -> some View {
        HStack(spacing: KPSpacing.sm) {
            Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundStyle(KPColor.Brand.primary).frame(width: 26)
            Text(title).kpText(.label)
        }
    }
}

extension BadgeKind: Identifiable {
    var id: String { rawValue }
}

/// The earned badge, or its pale socket with a lock.
struct BadgeView: View {
    let kind: BadgeKind
    let isEarned: Bool
    var size: CGFloat = 66

    var body: some View {
        ZStack {
            if isEarned {
                AssetPlaceholder("badge-\(kind.rawValue)", systemIcon: "rosette", size: size)
                    .overlay { SparkleField(spots: [(0, 0.12, 9), (1.02, 0.55, 9)]) }
            } else {
                HexagonShape().fill(.white).shadow(color: KPColor.Brand.deep.opacity(0.12), radius: 3, y: 2)
                HexagonShape().inset(by: size * 0.07)
                    .fill(LinearGradient(colors: [Color(hex: 0xE9E3F8), Color(hex: 0xD3CAEC)], startPoint: .top, endPoint: .bottom))
                Image(systemName: icon).font(.system(size: size * 0.34, weight: .bold)).foregroundStyle(Color(hex: 0x9F94C4))
            }
        }
        .frame(width: size * (isEarned ? 1 : 0.88), height: size)
        .overlay(alignment: .bottom) {
            if !isEarned { LockBadge(size: 19).overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }.offset(y: 4) }
        }
    }

    private var icon: String {
        switch kind {
        case .firstVictory: return "trophy.fill"
        case .weekStreak: return "flame.fill"
        case .chapterOne: return "book.fill"
        case .tacticalMaster: return "bolt.fill"
        case .puzzleSolver: return "puzzlepiece.fill"
        case .arenaWarrior: return "shield.fill"
        case .streakLegend: return "crown.fill"
        case .endgameExpert: return "flag.checkered"
        }
    }
}

private struct BadgeSheet: View {
    let badge: BadgeKind
    let isEarned: Bool

    var body: some View {
        VStack(spacing: KPSpacing.sm) {
            BadgeView(kind: badge, isEarned: isEarned, size: 130)
            Text(badge.title).kpText(.title)
            Text(isEarned ? "Earned: \(badge.howToEarn.lowercased())." : badge.howToEarn + ".")
                .kpText(.body, KPColor.Text.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(KPSpacing.lg)
        .presentationDetents([.height(300)])
        .presentationDragIndicator(.visible)
    }
}

private struct ThemePicker: View {
    @Environment(PlayerStore.self) private var player

    var body: some View {
        VStack(spacing: KPSpacing.md) {
            Text("Board theme").kpText(.heading).padding(.top, KPSpacing.lg)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(BoardTheme.allCases) { theme in
                    let isOn = theme == player.progress.boardTheme
                    Button {
                        player.update { $0.boardTheme = theme }
                        HapticsService.shared.tick()
                    } label: {
                        VStack(spacing: 8) {
                            BoardSquares(columns: 4, rows: 3, theme: theme)
                                .aspectRatio(4 / 3, contentMode: .fit)
                                .overlay { AssetPlaceholder("piece-w-knight", systemIcon: "crown.fill", height: 56) }
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            Text(theme.name).kpText(.label)
                        }
                        .padding(10)
                        .kpCard(border: isOn ? KPColor.Brand.primary : KPColor.Card.border, lineWidth: isOn ? 2.5 : 1.5)
                    }
                    .buttonStyle(KPPressStyle())
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.md)
        .presentationDetents([.height(440)])
        .presentationDragIndicator(.visible)
    }
}

/// A small green line of recent accuracy.
struct Sparkline: View {
    let values: [Double]

    var body: some View {
        GeometryReader { proxy in
            let points = spots(in: proxy.size)
            ZStack(alignment: .topLeading) {
                Path { $0.addLines(points) }.stroke(KPColor.success, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                ForEach(points.indices, id: \.self) { index in
                    Circle().fill(KPColor.success).frame(width: 5, height: 5).position(points[index])
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Last game \(Int((values.last ?? 0) * 100)) percent")
    }

    private func spots(in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let low = values.min(), let high = values.max() else { return [] }
        let span = max(high - low, 0.05)
        return values.enumerated().map { index, value in
            CGPoint(x: size.width * CGFloat(index) / CGFloat(values.count - 1), y: 3 + (size.height - 6) * (1 - (value - low) / span))
        }
    }
}
