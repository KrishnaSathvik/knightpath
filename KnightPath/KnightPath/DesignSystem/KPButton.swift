import SwiftUI

/// The chunky button from the mockups. The face sits on a darker edge and drops onto it when pressed.
struct KPButtonStyle: ButtonStyle {
    enum Look {
        case primary, secondary, danger
    }

    var look: Look = .primary
    var height: CGFloat = 54
    var fillsWidth = true
    var sidePadding = KPSpacing.md
    var lines = 1
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let depth: CGFloat = look == .primary ? 6 : 3
        let drop: CGFloat = configuration.isPressed ? depth - 1 : 0
        let shape = RoundedRectangle(cornerRadius: KPRadius.button, style: .continuous)
        configuration.label
            .kpText(.button, ink)
            .lineLimit(lines)
            .minimumScaleFactor(0.55)
            .multilineTextAlignment(.center)
            .padding(.horizontal, sidePadding)
            .padding(.vertical, lines > 1 ? KPSpacing.xs : 0)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: height)
            .background { face(shape) }
            .offset(y: drop)
            .padding(.bottom, depth)
            .background { shape.fill(edge) }
            .contentShape(Rectangle())
            .animation(.spring(response: 0.18, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticsService.shared.tick() }
            }
    }

    @ViewBuilder
    private func face(_ shape: RoundedRectangle) -> some View {
        switch look {
        case .primary where isEnabled:
            shape.fill(KPColor.primaryFill)
                .overlay(alignment: .top) {
                    shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center),
                                       lineWidth: 1.5)
                }
        case .primary:
            shape.fill(KPColor.Background.lavender).overlay { shape.strokeBorder(.white, lineWidth: 1.5) }
        case .secondary, .danger:
            shape.fill(.white).overlay { shape.strokeBorder(edge, lineWidth: 1) }
        }
    }

    private var ink: Color {
        switch look {
        case .primary: return isEnabled ? .white : KPColor.Brand.mist
        case .secondary: return isEnabled ? KPColor.Brand.dark : KPColor.Brand.mist
        case .danger: return KPColor.dangerText
        }
    }

    private var edge: Color {
        switch look {
        case .primary: return isEnabled ? Color(hex: 0x3C0AA0) : Color(hex: 0xDCD0F5)
        case .secondary: return Color(hex: 0xD6CBF3)
        case .danger: return Color(hex: 0xF3C6C6)
        }
    }
}

extension ButtonStyle where Self == KPButtonStyle {
    static var kpPrimary: KPButtonStyle { KPButtonStyle() }
    static var kpSecondary: KPButtonStyle { KPButtonStyle(look: .secondary, height: 46) }
    static var kpDanger: KPButtonStyle { KPButtonStyle(look: .danger, height: 46) }
}

/// Shrinks a touch while pressed. For cards and path stops.
struct KPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.65), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticsService.shared.tick() }
            }
    }
}

/// White round button: back, close, and the tools under the board.
struct KPCircleIcon: View {
    let systemName: String
    var size: CGFloat = 44
    var tint = KPColor.Brand.primary

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.4, weight: .bold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background {
                Circle().fill(KPColor.softFill)
                    .overlay { Circle().strokeBorder(KPColor.Card.border, lineWidth: 1) }
                    .shadow(color: KPColor.Brand.deep.opacity(0.12), radius: 5, y: 3)
            }
    }
}

struct KPIconButton: View {
    let systemName: String
    let label: String
    var size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        // A small circle still takes a full-size press.
        let reach = max(0, 44 - size) / 2
        Button(action: action) {
            KPCircleIcon(systemName: systemName, size: size).padding(reach).contentShape(Rectangle())
        }
        .buttonStyle(KPPressStyle())
        .accessibilityLabel(label)
        .padding(-reach)
    }
}

/// A way out, said softly: plain words, with a full-size place to press.
struct KPQuietButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(KPColor.Text.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
    }
}
