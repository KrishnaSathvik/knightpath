import Foundation
import SwiftUI

/// Sole shared composition root. Feature code should prefer `@Environment(AppServices.self)`
/// over reaching into service singletons directly.
@Observable
final class AppServices {
    let haptics: HapticsService
    let sound: SoundService
    
    init(haptics: HapticsService = HapticsService(), sound: SoundService = SoundService()) {
        self.haptics = haptics
        self.sound = sound
        // Bridge legacy `.shared` call sites until fully migrated.
        HapticsService.configureShared(haptics)
        SoundService.configureShared(sound)
    }
}

private enum AppServicesKey: EnvironmentKey {
    static let defaultValue = AppServices()
}

extension EnvironmentValues {
    var appServices: AppServices {
        get { self[AppServicesKey.self] }
        set { self[AppServicesKey.self] = newValue }
    }
}
