import SwiftUI

enum KPColor {
    enum Background {
        static let base = Color(hex: 0xFFFFFF)
        static let soft = Color(hex: 0xF7F4FF)
        static let lavender = Color(hex: 0xEFE9FE)
        static let gold = Color(hex: 0xFFF6E0)
    }

    enum Card {
        static let border = Color(hex: 0xDFD8F2)
        static let goldBorder = Color(hex: 0xF6D98B)
    }

    enum Brand {
        static let light = Color(hex: 0x8440F7)
        static let primary = Color(hex: 0x6D28E8)
        static let dark = Color(hex: 0x4C14B8)
        static let deep = Color(hex: 0x2F0C80)
        static let mist = Color(hex: 0xC3B0F6)
    }

    enum Accent {
        static let gold = Color(hex: 0xF5A623)
        static let goldLight = Color(hex: 0xFFD84D)
        static let goldDark = Color(hex: 0xC97A0A)
        /// Glints, strong enough to show on white.
        static let glint = Color(hex: 0xFFBE2E)
        /// Gold text on white, dark enough to read.
        static let goldText = Color(hex: 0xA65F00)
    }

    static let success = Color(hex: 0x58CC02)
    static let successText = Color(hex: 0x2B7A00)
    static let danger = Color(hex: 0xFF4B4B)
    static let dangerText = Color(hex: 0xC02626)
    static let streak = Color(hex: 0xFF9600)
    static let streakText = Color(hex: 0xB85A00)
    /// For large streak figures only; too light for small text.
    static let streakBright = Color(hex: 0xE06500)

    enum Text {
        static let primary = Color(hex: 0x1F1150)
        static let secondary = Color(hex: 0x6B6485)
        static let faded = Color(hex: 0x8B84A3)
    }

    enum Board {
        static let lastMove = Color(hex: 0xF4F05A)
        /// Under the piece you picked up, and the square you're about to drop it on.
        static let selected = Color(hex: 0xB9A0FF)
        /// Gold on the board always means a hint.
        static let hint = Color(hex: 0xFFB21A)
        static let hintEdge = Color(hex: 0x7A4300)
    }

    static let primaryFill = LinearGradient(colors: [Color(hex: 0x7F37F6), Color(hex: 0x5C1BDB)], startPoint: .top, endPoint: .bottom)
    static let goldFill = LinearGradient(colors: [Color(hex: 0xFFE372), Accent.gold], startPoint: .top, endPoint: .bottom)
    static let softFill = LinearGradient(colors: [.white, Background.soft], startPoint: .top, endPoint: .bottom)
}

extension BoardTheme {
    var dark: Color {
        switch self {
        case .meadow: return Color(hex: 0x7DA357)
        case .royal: return Color(hex: 0x8A6FD1)
        case .walnut: return Color(hex: 0xB58863)
        case .ocean: return Color(hex: 0x6F9AC2)
        }
    }

    var light: Color {
        switch self {
        case .meadow: return Color(hex: 0xF7F3DF)
        case .royal: return Color(hex: 0xF0EBFC)
        case .walnut: return Color(hex: 0xF0D9B5)
        case .ocean: return Color(hex: 0xE6EEF5)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}
