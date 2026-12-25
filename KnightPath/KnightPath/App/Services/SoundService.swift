import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Every sound in the app. Follows the silent switch and the player's setting.
@MainActor
final class SoundService {
    static let shared = SoundService()

    var isEnabled = true {
        didSet { if !isEnabled { stop() } }
    }

    #if canImport(AVFoundation)
    private var players: [String: AVAudioPlayer] = [:]
    #endif

    private init() {}

    /// Joins the phone's audio once the first screen is up. The system can take a while to answer,
    /// so this stays off the main thread and out of the launch.
    func prepare() {
        #if canImport(UIKit)
        Task.detached(priority: .utility) {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        }
        #endif
    }

    func move() { play("move") }
    func capture() { play("capture") }
    func check() { play("check") }
    func victory() { play("victory") }
    func puzzleSolve() { play("puzzle") }

    private func play(_ name: String) {
        guard isEnabled else { return }
        #if canImport(AVFoundation)
        if players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "wav") {
            players[name] = try? AVAudioPlayer(contentsOf: url)
            players[name]?.volume = 0.6
        }
        players[name]?.currentTime = 0
        players[name]?.play()
        #endif
    }

    private func stop() {
        #if canImport(AVFoundation)
        players.values.forEach { $0.stop() }
        #endif
    }
}
