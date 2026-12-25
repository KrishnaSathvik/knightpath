import SwiftUI

/// The type scale. Everything is SF Rounded and grows with the reader's text size.
enum KPTextRole {
    case display, hero, wordmark, title, heading, button, body, label, caption, tiny

    var size: CGFloat {
        switch self {
        case .display: return 43
        case .hero: return 34
        case .wordmark: return 29
        case .title: return 26
        case .heading: return 19
        case .button: return 21
        case .body: return 16
        case .label: return 14
        case .caption: return 13
        case .tiny: return 11
        }
    }

    var weight: Font.Weight {
        switch self {
        case .display, .hero, .wordmark, .title: return .black
        case .heading, .button: return .heavy
        case .label, .tiny: return .bold
        case .body, .caption: return .semibold
        }
    }

    var textStyle: Font.TextStyle {
        switch self {
        case .display, .hero, .wordmark, .title: return .title
        case .heading, .button: return .headline
        case .body, .label: return .body
        case .caption, .tiny: return .caption
        }
    }
}

private struct KPTextModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let color: Color

    init(role: KPTextRole, color: Color) {
        _size = ScaledMetric(wrappedValue: role.size, relativeTo: role.textStyle)
        weight = role.weight
        self.color = color
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: weight, design: .rounded))
            .foregroundStyle(color)
    }
}

extension View {
    func kpText(_ role: KPTextRole, _ color: Color = KPColor.Text.primary) -> some View {
        modifier(KPTextModifier(role: role, color: color))
    }
}
