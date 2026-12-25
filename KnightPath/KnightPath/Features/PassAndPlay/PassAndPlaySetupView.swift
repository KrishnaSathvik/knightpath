import SwiftUI

struct PassAndPlaySetup: Equatable {
    var white = "Player One"
    var black = "Player Two"
    /// Minutes per side; nil means no clock.
    var minutes: Int? = 10
    var flipsEachTurn = true
}

struct PassAndPlaySetupView: View {
    @Environment(AppRouter.self) private var router
    @State private var setup = PassAndPlaySetup()
    @FocusState private var editing: PieceColor?

    var body: some View {
        GeometryReader { proxy in page(isShort: proxy.size.height < 640) }
    }

    /// On short phones the start button stays at the bottom instead of scrolling away.
    private func page(isShort: Bool) -> some View {
        ScrollView {
            VStack(spacing: 9) {
                PageTitle(title: "Pass & Play", subtitle: "Challenge a friend on the same device.") { router.homePage = .main }
                playerCard(.white, $setup.white)
                versus
                playerCard(.black, $setup.black)
                timer
                flip
                pay
                if !isShort { startButton }
                goodLuck
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.top, KPSpacing.xxs)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isShort {
                startButton
                    .padding(.horizontal, KPSpacing.md)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.94))
            }
        }
    }

    private var startButton: some View {
        Button { editing = nil; router.route = .passAndPlay(cleaned) } label: {
            HStack(spacing: 22) {
                rays
                Text("Start Match")
                rays.scaleEffect(x: -1)
            }
        }
        .buttonStyle(.kpPrimary)
    }

    private var cleaned: PassAndPlaySetup {
        var copy = setup
        copy.white = copy.white.trimmingCharacters(in: .whitespaces)
        copy.black = copy.black.trimmingCharacters(in: .whitespaces)
        if copy.white.isEmpty { copy.white = "Player One" }
        if copy.black.isEmpty { copy.black = "Player Two" }
        return copy
    }

    private func playerCard(_ side: PieceColor, _ name: Binding<String>) -> some View {
        let isWhite = side == .white
        let ink = isWhite ? KPColor.Brand.primary : KPColor.Accent.goldText
        return HStack(spacing: KPSpacing.md) {
            Circle()
                .fill(isWhite ? AnyShapeStyle(KPColor.primaryFill) : AnyShapeStyle(KPColor.goldFill))
                .frame(width: 82, height: 82)
                .padding(4)
                .overlay { Circle().strokeBorder((isWhite ? KPColor.Brand.mist : KPColor.Card.goldBorder), lineWidth: 2) }
                .overlay(alignment: .bottom) { AssetPlaceholder(isWhite ? "king-white" : "king-black", systemIcon: "crown.fill", height: 116).offset(y: 5) }
                .overlay(alignment: .topLeading) { SparkleView(size: 18, color: isWhite ? KPColor.Brand.mist : KPColor.Card.goldBorder).offset(x: -8, y: -2) }
                .padding(.top, 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(isWhite ? "PLAYER 1" : "PLAYER 2").kpText(.caption, ink).fontWeight(.heavy)
                TextField("Name", text: name)
                    .kpText(.title)
                    .focused($editing, equals: side)
                    .submitLabel(.done)
                    .autocorrectionDisabled()
                    .onChange(of: name.wrappedValue) { _, new in if new.count > 16 { name.wrappedValue = String(new.prefix(16)) } }
                    .accessibilityLabel(isWhite ? "Player 1 name" : "Player 2 name")
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill").font(.system(size: 12, weight: .bold))
                    Text(isWhite ? "Plays White" : "Plays Black").kpText(.caption, ink).fontWeight(.bold)
                }
                .foregroundStyle(ink)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background {
                    RoundedRectangle(cornerRadius: 9, style: .continuous).fill(isWhite ? KPColor.Background.lavender : Color(hex: 0xFFF1CF))
                        .overlay {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(isWhite ? KPColor.Brand.mist : KPColor.Card.goldBorder, lineWidth: 1)
                        }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KPSpacing.md)
        .padding(.vertical, 6)
        .kpCard(isWhite ? Color(hex: 0xF6F1FF) : Color(hex: 0xFFF9EA), border: isWhite ? KPColor.Brand.mist : KPColor.Card.goldBorder)
        .overlay(alignment: .topTrailing) {
            Button { editing = side } label: { KPCircleIcon(systemName: "circle", size: 34, tint: .clear).overlay { PencilIcon().foregroundStyle(ink) } }
                .buttonStyle(KPPressStyle())
                .frame(width: 44, height: 44)
                .padding(8)
                .accessibilityLabel("Edit name")
        }
    }

    private var versus: some View {
        HStack(spacing: 10) {
            wing
            Text("VS").kpText(.heading, KPColor.Brand.primary)
            wing.scaleEffect(x: -1)
        }
        .accessibilityHidden(true)
    }

    private var wing: some View {
        HStack(spacing: 4) {
            LinearGradient(colors: [.clear, KPColor.Brand.mist], startPoint: .leading, endPoint: .trailing).frame(width: 64, height: 2)
            Rectangle().fill(KPColor.Brand.mist).frame(width: 7, height: 7).rotationEffect(.degrees(45))
        }
    }

    private var timer: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 7) {
                Image(systemName: "stopwatch").font(.system(size: 18, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                Text("Timer").kpText(.body).fontWeight(.bold)
            }
            KPSegments(options: [(nil, "None"), (5, "5 min"), (10, "10 min")], selection: $setup.minutes)
        }
    }

    private var flip: some View {
        Toggle(isOn: $setup.flipsEachTurn) {
            HStack(spacing: KPSpacing.sm) {
                Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 21, weight: .semibold)).foregroundStyle(KPColor.Brand.primary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Flip board each turn").kpText(.label)
                    Text("Each player sees their own side").kpText(.caption, KPColor.Text.secondary)
                }
            }
        }
        .toggleStyle(KPToggleStyle())
        .padding(.horizontal, KPSpacing.sm)
        .padding(.vertical, 8)
        .kpCard()
    }

    private var pay: some View {
        HStack(spacing: 0) {
            share("+\(RewardCalculator.passAndPlay.xp) XP", "each", KPColor.Brand.dark) { XPBadge(size: 40) }
            Rectangle().fill(KPColor.Card.border).frame(width: 1, height: 34)
            share("+\(RewardCalculator.passAndPlay.coins)", "coins each", KPColor.Accent.goldText) { CoinView(size: 38) }
        }
        .padding(.vertical, 8)
        .kpCard(KPColor.softFill)
    }

    private func share(_ amount: String, _ unit: String, _ color: Color, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 10) {
            icon()
            VStack(alignment: .leading, spacing: -1) {
                Text(amount).kpText(.body, color).fontWeight(.heavy)
                Text(unit).kpText(.caption, KPColor.Text.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var rays: some View {
        VStack(spacing: 4) {
            Capsule().frame(width: 13, height: 3).rotationEffect(.degrees(28))
            Capsule().frame(width: 13, height: 3)
            Capsule().frame(width: 13, height: 3).rotationEffect(.degrees(-28))
        }
        .foregroundStyle(KPColor.Accent.goldLight)
        .accessibilityHidden(true)
    }

    private var goodLuck: some View {
        HStack(alignment: .bottom, spacing: 0) {
            AssetPlaceholder("pathy-wave", systemIcon: "figure.wave", height: 82)
            KPBubble(text: "Friendly match,\nbig fun!", role: .caption).multilineTextAlignment(.center).padding(.bottom, 24).padding(.leading, 6)
            Spacer(minLength: 4)
            AssetPlaceholder("scene-sofa", systemIcon: "sofa.fill", width: 122)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Back button, big title and one line under it.
struct PageTitle: View {
    let title: String
    var subtitle: String?
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                SparkleView(size: 20)
                Text(title).kpText(.hero).lineLimit(1).minimumScaleFactor(0.7)
                SparkleView(size: 20, delay: 0.5)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 48)
            .overlay(alignment: .leading) { KPIconButton(systemName: "chevron.left", label: "Back", action: onBack) }
            .accessibilityAddTraits(.isHeader)
            if let subtitle { Text(subtitle).kpText(.caption, KPColor.Text.secondary) }
        }
    }
}

/// Side-by-side choices; the chosen one turns purple.
struct KPSegments<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { index in
                let isOn = options[index].value == selection
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = options[index].value }
                    HapticsService.shared.tick()
                } label: {
                    Text(options[index].label)
                        .kpText(.label, isOn ? .white : KPColor.Text.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isOn ? AnyShapeStyle(KPColor.primaryFill) : AnyShapeStyle(Color.white))
                                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(isOn ? .clear : KPColor.Card.border, lineWidth: 1.5) }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
