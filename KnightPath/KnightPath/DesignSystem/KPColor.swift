import SwiftUI

enum KPColor {
    enum Background {
        static let base = Color(hex: 0xFFFFFF)
        static let soft = Color(hex: 0xF7F4FF)
        static let lavender = Color(hex: 0xEFE9FE)
        static let gold = Color(hex: 0xFFF6E0)
    }

    enum Card {
        static let border = Color(hex: 0xE5E0F0)
        static let goldBorder = Color(hex: 0xF6D98B)
    }

    enum Brand {
        static let light = Color(hex: 0x8F52F5)
        static let primary = Color(hex: 0x7C3AED)
        static let dark = Color(hex: 0x5B21B6)
        static let deep = Color(hex: 0x3C1487)
        static let mist = Color(hex: 0xC9B8F5)
    }

    enum Accent {
        static let gold = Color(hex: 0xF5A623)
        static let goldLight = Color(hex: 0xFFD84D)
        static let goldDark = Color(hex: 0xC97A0A)
        /// Gold text on white, dark enough to read.
        static let goldText = Color(hex: 0xA65F00)
    }

    static let success = Color(hex: 0x58CC02)
    static let successText = Color(hex: 0x2B7A00)
    static let danger = Color(hex: 0xFF4B4B)
    static let dangerText = Color(hex: 0xC02626)
    static let streak = Color(hex: 0xFF9600)
    static let streakText = Color(hex: 0xB85A00)

    enum Text {
        static let primary = Color(hex: 0x23174D)
        static let secondary = Color(hex: 0x6B6485)
        static let faded = Color(hex: 0x8B84A3)
    }

    enum Board {
        static let lastMove = Color(hex: 0xF4F05A)
    }

    static let primaryFill = LinearGradient(colors: [Brand.light, Color(hex: 0x6A25E0)], startPoint: .top, endPoint: .bottom)
    static let goldFill = LinearGradient(colors: [Color(hex: 0xFFE372), Accent.gold], startPoint: .top, endPoint: .bottom)
    static let softFill = LinearGradient(colors: [.white, Background.soft], startPoint: .top, endPoint: .bottom)
}

extension BoardTheme {
    var dark: Color {
        switch self {
        case .meadow: return Color(hex: 0x779952)
        case .royal: return Color(hex: 0x8A6FD1)
        case .walnut: return Color(hex: 0xB58863)
        case .ocean: return Color(hex: 0x6F9AC2)
        }
    }

    var light: Color {
        switch self {
        case .meadow: return Color(hex: 0xEDEED1)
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
