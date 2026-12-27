import SwiftUI

extension View {
    /// The bordered card every screen is built from.
    func kpCard(_ fill: some ShapeStyle = Color.white, border: Color = KPColor.Card.border, radius: CGFloat = KPRadius.card,
                lineWidth: CGFloat = 1) -> some View {
        background {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            shape.fill(fill)
                .overlay { shape.strokeBorder(border, lineWidth: lineWidth) }
                .shadow(color: KPColor.Brand.deep.opacity(0.06), radius: 6, y: 3)
        }
    }
}

/// White page with the faint lavender wash used behind every screen.
struct KPBackdrop: View {
    var body: some View {
        LinearGradient(colors: [.white, Color(hex: 0xFCFAFF)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

struct KPProgressBar: View {
    let progress: Double
    var height: CGFloat = 10
    var fill: AnyShapeStyle = AnyShapeStyle(KPColor.primaryFill)

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * min(1, max(0, progress))
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: 0xDDD4F7))
                Capsule().fill(fill)
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.3)).frame(height: height * 0.25)
                            .padding(.horizontal, height * 0.5).padding(.top, height * 0.18)
                    }
                    .frame(width: progress > 0 ? max(height, width) : 0)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.7, dampingFraction: 0.8), value: progress)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

/// Coin or flame count in a white capsule. The number rolls when it changes.
struct KPPill<Icon: View>: View {
    let value: Int
    let label: String
    @ViewBuilder let icon: Icon

    var body: some View {
        HStack(spacing: 6) {
            icon.frame(width: 24, height: 24)
            Text(value, format: .number)
                .kpText(.body)
                .fontWeight(.bold)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .frame(minHeight: 34)
        .background {
            Capsule().fill(.white)
                .overlay { Capsule().strokeBorder(KPColor.Card.border, lineWidth: 1) }
                .shadow(color: KPColor.Brand.deep.opacity(0.1), radius: 4, y: 2)
        }
        .animation(.spring, value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }
}

/// A player's chosen picture in a circle.
struct AvatarPicture: View {
    let avatar: PlayerAvatar
    let size: CGFloat

    var body: some View {
        Circle().fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
            .overlay { picture }
            .clipShape(Circle())
            .overlay { Circle().strokeBorder(KPColor.Card.border, lineWidth: 1) }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var picture: some View {
        switch avatar {
        case .hero: AssetPlaceholder("hero-face", systemIcon: "person.fill").scaleEffect(1.07)
        case .pathy: AssetPlaceholder("pathy-cheer", systemIcon: "person.fill", height: size * 0.86).offset(y: size * 0.04)
        default: AssetPlaceholder("piece-w-\(avatar.rawValue)", systemIcon: "person.fill", height: size * 0.76)
        }
    }

    private var colors: [Color] {
        switch avatar {
        case .hero, .pathy: return [.white, Color(hex: 0xDCCFFA)]
        case .pawn: return [Color(hex: 0x8FD3A6), Color(hex: 0x3E9B62)]
        case .knight: return [Color(hex: 0xA57BFA), Color(hex: 0x5B1FD0)]
        case .bishop: return [Color(hex: 0x8CC4F5), Color(hex: 0x2F78C8)]
        case .rook: return [Color(hex: 0xFFB98A), Color(hex: 0xD9622B)]
        case .queen: return [Color(hex: 0xF79AC0), Color(hex: 0xC23A78)]
        case .king: return [Color(hex: 0xFFD972), Color(hex: 0xDE9A12)]
        }
    }
}

/// The player's picture inside the ring that fills toward the next level.
struct KPAvatarRing: View {
    let avatar: PlayerAvatar
    let level: Int
    let progress: Double
    var size: CGFloat = 70
    var showsLevel = true
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().strokeBorder(KPColor.Card.border, lineWidth: 1)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(KPColor.primaryFill, style: StrokeStyle(lineWidth: size * 0.06, lineCap: .round))
                .padding(size * 0.03)
                .rotationEffect(.degrees(-90))
            AvatarPicture(avatar: avatar, size: size * 0.83)
        }
        .frame(width: size, height: size)
        .overlay(alignment: .bottom) {
            if showsLevel {
                Text("LVL \(level)")
                    .kpText(.tiny, .white)
                    .fixedSize()
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KPColor.primaryFill))
                    .offset(y: 11)
            }
        }
        .padding(.bottom, showsLevel ? 11 : 0)
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { shown = progress } }
        .onChange(of: progress) { _, new in withAnimation(.easeOut(duration: 0.9)) { shown = new } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level), \(Int(progress * 100)) percent of the way to the next level")
    }
}

/// Speech bubble with its tail on the left, bottom left or not at all.
struct BubbleShape: Shape {
    enum Tail { case leading, bottomLeading }
    var tail: Tail = .leading
    var radius: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: min(radius, rect.height / 2), style: .continuous)
        switch tail {
        case .leading:
            path.move(to: CGPoint(x: rect.minX + 1, y: rect.midY - 6))
            path.addLine(to: CGPoint(x: rect.minX - 8, y: rect.midY + 1))
            path.addLine(to: CGPoint(x: rect.minX + 1, y: rect.midY + 7))
        case .bottomLeading:
            path.move(to: CGPoint(x: rect.minX + 26, y: rect.maxY - 1))
            path.addLine(to: CGPoint(x: rect.minX + 14, y: rect.maxY + 11))
            path.addLine(to: CGPoint(x: rect.minX + 42, y: rect.maxY - 1))
        }
        path.closeSubpath()
        return path
    }
}

struct KPBubble: View {
    let text: String
    var tail = BubbleShape.Tail.leading
    var role = KPTextRole.caption

    var body: some View {
        Text(text)
            .kpText(role)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                BubbleShape(tail: tail)
                    .fill(KPColor.softFill)
                    .shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 3, y: 1)
            }
    }
}

/// Who's playing and what they've earned, in one row across the top of Home, Path and the game report.
struct KPHeader: View {
    var showsSettings = false
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router

    var body: some View {
        HStack(spacing: KPSpacing.xs) {
            // Ways to the profile and to the week. A game report stays where it is.
            if router.route == nil {
                Button { router.open(.profile) } label: { avatar }
                    .buttonStyle(KPPressStyle())
                    .accessibilityHint("Opens your profile")
                Spacer(minLength: 0)
                Button { router.open(.puzzles) } label: { streak.frame(minHeight: 44).contentShape(Rectangle()) }
                    .buttonStyle(KPPressStyle())
                    .accessibilityHint("Opens Puzzles, where your week is")
            } else {
                avatar
                Spacer(minLength: 0)
                streak
            }
            KPPill(value: player.coins, label: "coins") { CoinView(size: 24) }
            if showsSettings { SettingsButton() }
        }
        .padding(.horizontal, KPSpacing.md)
    }

    private var avatar: some View { KPAvatarRing(avatar: player.progress.avatar, level: player.level, progress: player.levelProgress, size: 56) }

    private var streak: some View {
        KPPill(value: player.streak, label: "day streak") { FlameView(size: 24, isLit: player.streak > 0) }
    }
}

/// The gear. Opens Settings.
struct SettingsButton: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        Button { router.showsSettings = true } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(KPColor.Brand.primary)
                .frame(width: 38, height: 38)
                .kpCard(KPColor.softFill, radius: 11)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KPPressStyle())
        .accessibilityLabel("Settings")
    }
}
