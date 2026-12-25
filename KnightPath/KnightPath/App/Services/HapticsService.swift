import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Every tap and buzz in the app. Off when the player turns haptics off.
@MainActor
final class HapticsService {
    static let shared = HapticsService()
    var isEnabled = true

    func move() { impact(.light) }
    func capture() { impact(.medium) }
    func check() { impact(.heavy) }
    func rigid() { impact(.rigid) }
    func tick() { impact(.light, strength: 0.5) }

    func checkmate() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
        Task {
            try? await Task.sleep(for: .milliseconds(100))
            impact(.heavy)
        }
    }

    private enum Weight { case light, medium, heavy, rigid }

    private func impact(_ weight: Weight, strength: Double = 1) {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let style: UIImpactFeedbackGenerator.FeedbackStyle
        switch weight {
        case .light: style = .light
        case .medium: style = .medium
        case .heavy: style = .heavy
        case .rigid: style = .rigid
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: strength)
        #endif
    }
}
