import ChessKit
import SwiftUI

extension BotDefinition {
    /// The picture for a mood, or the calm one while that mood hasn't been drawn, so nobody ever borrows another face.
    func picture(_ mood: BotMood) -> String {
        let name = "bot-\(artID)-\(mood.rawValue)"
        return UIImage(named: name) == nil ? "bot-\(artID)-\(BotMood.neutral.rawValue)" : name
    }
}

/// Portrait of a bot in a rounded tile or circle, wearing the right face for the moment.
struct BotPortrait: View {
    let bot: BotDefinition
    var mood = BotMood.neutral
    var size: CGFloat = 64
    var isRound = false

    var body: some View {
        let frame = PortraitFrame.of(bot.artID, mood: isRound ? .neutral : mood)
        let width = size / frame.share
        let shape = RoundedRectangle(cornerRadius: isRound ? size / 2 : size * 0.26, style: isRound ? .circular : .continuous)
        shape.fill(LinearGradient(colors: [.white, Color(hex: 0xE4DEF5)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .top) {
                AssetPlaceholder(bot.picture(mood), systemIcon: "person.fill", width: width)
                    .fixedSize()
                    .offset(x: (0.5 - frame.center) * width, y: size * (isRound ? 0.07 : 0.05))
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(.white, lineWidth: size * 0.035) }
            .overlay { shape.strokeBorder(KPColor.Card.border, lineWidth: 1) }
            .frame(width: size, height: size)
            .shadow(color: KPColor.Brand.deep.opacity(0.15), radius: 4, y: 2)
            .accessibilityHidden(true)
    }
}

/// The part of a bot's picture that fills a portrait, so the crown and whatever they hold stay in view.
struct PortraitFrame {
    /// Middle of the face, as a share of the picture's width.
    let center: CGFloat
    /// How much of the picture's width the portrait shows.
    let share: CGFloat

    static func of(_ botID: String, mood: BotMood) -> PortraitFrame {
        if mood != .neutral, let wide = holding[botID] { return wide }
        return faces[botID] ?? PortraitFrame(center: 0.5, share: 1)
    }

    private static let faces: [String: PortraitFrame] = [
        "ryan": PortraitFrame(center: 0.46, share: 1.02),
        "fiona": PortraitFrame(center: 0.5, share: 1.08),
        "greg": PortraitFrame(center: 0.5, share: 0.97),
        "castle-king": PortraitFrame(center: 0.5, share: 0.8),
        "gwen": PortraitFrame(center: 0.59, share: 0.98),
        "tara": PortraitFrame(center: 0.55, share: 0.92),
        "sofia": PortraitFrame(center: 0.5, share: 0.86),
        "eli": PortraitFrame(center: 0.5, share: 0.88),
        "grandmaster": PortraitFrame(center: 0.5, share: 0.8),
        "the-clock": PortraitFrame(center: 0.51, share: 0.98),
        "the-hoarder": PortraitFrame(center: 0.5, share: 0.78)
    ]

    /// Wider views for the bots who hold a piece out to the side.
    private static let holding: [String: PortraitFrame] = [
        "tara": PortraitFrame(center: 0.5, share: 1.03),
        "eli": PortraitFrame(center: 0.47, share: 0.98),
        "grandmaster": PortraitFrame(center: 0.5, share: 1)
    ]
}

/// Pieces a side has taken, with the lead in pawns.
struct CapturedRow: View {
    let kinds: [Piece.Kind]
    /// Color of the taken pieces.
    let side: PieceColor
    let lead: Int

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: -8) {
                ForEach(kinds.indices, id: \.self) { index in
                    PieceImage(side: side, kind: kinds[index]).frame(width: 27, height: 27)
                }
            }
            if lead > 0 { Text("+\(lead)").kpText(.label) }
        }
        .frame(minHeight: 27)
        .animation(.spring(response: 0.3), value: kinds.count)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kinds.isEmpty ? "No pieces taken" : "\(kinds.count) pieces taken" + (lead > 0 ? ", ahead by \(lead)" : ""))
    }
}

struct ClockPill: View {
    let clock: GameClock
    let side: PieceColor

    var body: some View {
        let isLow = clock.isLow(side), isRunning = clock.running == side
        HStack(spacing: 6) {
            Image(systemName: "clock").font(.system(size: 17, weight: .bold))
            Text(clock.text(side)).kpText(.button, isLow ? KPColor.dangerText : KPColor.Text.primary).monospacedDigit().lineLimit(1).fixedSize()
        }
        .foregroundStyle(isLow ? KPColor.dangerText : KPColor.Text.primary)
        .padding(.horizontal, 13)
        .frame(minHeight: 48)
        .kpCard(KPColor.softFill, border: isRunning ? KPColor.Brand.primary : KPColor.Card.border, radius: 16, lineWidth: isRunning ? 2 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Clock \(clock.text(side))")
    }
}

/// What's left of a boss battle's move limit.
struct MovesLeftPill: View {
    let left: Int

    var body: some View {
        let isLow = left <= 5
        VStack(spacing: -2) {
            Text("\(left)").kpText(.button, isLow ? KPColor.dangerText : KPColor.Text.primary).monospacedDigit()
                .contentTransition(.numericText(value: Double(left)))
            Text(left == 1 ? "move left" : "moves left").kpText(.tiny, isLow ? KPColor.dangerText : KPColor.Text.secondary)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 52)
        .kpCard(KPColor.softFill, border: isLow ? KPColor.danger : KPColor.Brand.primary, lineWidth: 2)
        .animation(.spring, value: left)
        .accessibilityElement(children: .combine)
    }
}

/// The round tools under the board.
struct GameToolButton: View {
    let icon: String
    let label: String
    var badge: String?
    var isBusy = false
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                KPCircleIcon(systemName: icon, size: 60)
                    .opacity(isBusy || !isEnabled ? 0.4 : 1)
                    .overlay { if isBusy { ProgressView() } }
                    .overlay(alignment: .topTrailing) {
                        if let badge {
                            Text(badge)
                                .kpText(.caption, .white)
                                .fontWeight(.bold)
                                .dynamicTypeSize(...DynamicTypeSize.large)
                                .frame(minWidth: 22, minHeight: 22)
                                .background(Circle().fill(KPColor.primaryFill))
                                .offset(x: 4, y: -2)
                        }
                    }
                Text(label).kpText(.caption, KPColor.Text.secondary).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 3)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(KPPressStyle())
        .accessibilityLabel(badge.map { "\(label), \($0) left" } ?? label)
    }
}

/// White's share of the bar grows as White gets the better position.
struct EvalBar: View {
    let whiteChance: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: 0x3B3650))
                Capsule().fill(.white).frame(width: max(8, proxy.size.width * whiteChance / 100))
            }
        }
        .frame(height: 8)
        .overlay { Capsule().strokeBorder(KPColor.Brand.mist, lineWidth: 1) }
        .animation(.easeInOut(duration: 0.5), value: whiteChance)
        .accessibilityElement()
        .accessibilityLabel("White's winning chance, \(Int(whiteChance)) percent")
    }
}

/// The four pieces a pawn can become, over a dimmed board.
struct PromotionPicker: View {
    let game: GameViewModel

    var body: some View {
        if game.phase.isPromotion {
            ZStack {
                Color.black.opacity(0.35)
                    .onTapGesture { game.cancelPromotion() }
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .accessibilityHidden(true)
                VStack(spacing: 10) {
                    Text("Crown your pawn").kpText(.heading)
                    HStack(spacing: 6) {
                        ForEach([Piece.Kind.queen, .rook, .bishop, .knight], id: \.self) { kind in
                            Button { game.choosePromotion(kind) } label: {
                                PieceImage(side: game.currentPlayer, kind: kind)
                                    .frame(width: 52, height: 56)
                                    .kpCard(KPColor.Background.soft, radius: 12)
                            }
                            .buttonStyle(KPPressStyle())
                            .accessibilityLabel(kind.spokenName)
                        }
                    }
                }
                .padding(KPSpacing.md)
                .kpCard(radius: KPRadius.sheet)
            }
            .transition(.opacity)
            .kpModal(onEscape: game.cancelPromotion)
        }
    }
}

/// Every move so far, two to a row.
struct MoveListSheet: View {
    let history: [PlayedMove]
    var reviews: [MoveReview] = []

    var body: some View {
        VStack(spacing: KPSpacing.sm) {
            Text("Moves").kpText(.heading).padding(.top, KPSpacing.lg)
            if history.isEmpty {
                Text("Your moves will show up here.").kpText(.body, KPColor.Text.secondary)
                Spacer()
            } else {
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(Array(stride(from: 0, to: history.count, by: 2)), id: \.self) { index in
                                HStack {
                                    Text("\(index / 2 + 1).").kpText(.label, KPColor.Text.secondary).frame(width: 36, alignment: .leading)
                                    cell(history[index])
                                    if index + 1 < history.count { cell(history[index + 1]) } else { Spacer().frame(maxWidth: .infinity) }
                                }
                                .padding(.horizontal, 12)
                                .frame(minHeight: 36)
                                .background(RoundedRectangle(cornerRadius: 10).fill((index / 2).isMultiple(of: 2) ? KPColor.Background.soft : .white))
                                .id(index)
                            }
                        }
                    }
                    .onAppear { scroll.scrollTo((history.count - 1) / 2 * 2, anchor: .bottom) }
                }
            }
        }
        .padding(.horizontal, KPSpacing.md)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private func cell(_ move: PlayedMove) -> some View {
        HStack(spacing: 6) {
            Text(move.notation).kpText(.body).fontWeight(.semibold)
            if let verdict = reviews.first(where: { $0.ply == move.ply })?.verdict, verdict != .good {
                Circle().fill(verdict.color).frame(width: 8, height: 8).accessibilityLabel(verdict.label)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension MoveVerdict {
    var color: Color {
        switch self {
        case .best: return KPColor.success
        case .good: return KPColor.Brand.mist
        case .inaccuracy: return KPColor.Accent.gold
        case .mistake: return KPColor.streak
        case .blunder: return KPColor.danger
        }
    }

    var textColor: Color {
        switch self {
        case .best: return KPColor.successText
        case .good: return KPColor.Text.secondary
        case .inaccuracy: return KPColor.Accent.goldText
        case .mistake: return KPColor.streakText
        case .blunder: return KPColor.dangerText
        }
    }
}
