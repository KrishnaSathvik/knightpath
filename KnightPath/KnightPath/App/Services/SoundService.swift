import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Every sound in the app. Follows the silent switch and the player's setting.
@MainActor
final class SoundService {
    static let shared = SoundService()

    /// Lets the last wooden tap finish before a win, a loss or a solved puzzle.
    static let endingDelay: Duration = .milliseconds(150)

    var isEnabled = true {
        didSet { if !isEnabled { stop() } }
    }

    /// Hears every sound as it starts. For tests.
    var onPlay: ((SoundCue, String) -> Void)?

    private var turns: [String: Int] = [:]
    private var waiting: Task<Void, Never>?

    #if canImport(AVFoundation)
    private let volume: Float = 0.6
    private var players: [String: [AVAudioPlayer]] = [:]
    /// The files ready to play. For tests.
    var loadedFiles: Set<String> { Set(players.keys) }
    #endif

    private init() {}

    /// Joins the phone's audio and loads every sound once the first screen is up, so none starts late the first time.
    /// The system can take a while to answer, so this stays off the main thread and out of the launch.
    func prepare() async {
        #if canImport(UIKit)
        let loaded = await Task.detached(priority: .utility) {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            return LoadedSounds(files: SoundCue.allFiles)
        }.value
        // A sound played before this finished has already loaded its own.
        players.merge(loaded.players.mapValues { [$0] }) { played, _ in played }
        #endif
    }

    func play(_ cue: SoundCue) {
        guard isEnabled else { return }
        let file = nextFile(for: cue)
        onPlay?(cue, file)
        #if canImport(AVFoundation)
        if case .star = cue { soften(.win) }
        guard let player = player(for: file) else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
        #endif
    }

    /// Plays the sound that closes a game or a puzzle, just after its last move.
    func playEnding(_ cue: SoundCue) {
        waiting?.cancel()
        waiting = Task { [weak self] in
            try? await Task.sleep(for: Self.endingDelay)
            guard !Task.isCancelled else { return }
            self?.play(cue)
        }
    }

    /// The jingle for coins that were paid, if any. Quiet when the waiting task is cancelled.
    func playCoins(_ amount: Int, after delay: Duration) async {
        guard amount > 0 else { return }
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        play(.coins)
    }

    private func nextFile(for cue: SoundCue) -> String {
        let files = cue.files
        let turn = turns[files[0], default: 0]
        turns[files[0]] = turn + 1
        return files[turn % files.count]
    }

    private func stop() {
        waiting?.cancel()
        #if canImport(AVFoundation)
        players.values.joined().forEach { $0.stop() }
        #endif
    }

    #if canImport(AVFoundation)
    /// Two players per file, so a quick repeat rings over the first instead of cutting it off.
    private func player(for file: String) -> AVAudioPlayer? {
        let loaded = players[file] ?? []
        if let idle = loaded.first(where: { !$0.isPlaying }) { return idle }
        guard loaded.count < 2, let url = Bundle.main.url(forResource: file, withExtension: "wav"),
              let new = try? AVAudioPlayer(contentsOf: url) else { return loaded.first }
        players[file] = loaded + [new]
        return new
    }

    private func soften(_ cue: SoundCue) {
        cue.files.flatMap { players[$0] ?? [] }.filter(\.isPlaying).forEach { $0.setVolume(volume * 0.6, fadeDuration: 0.2) }
    }
    #endif
}

#if canImport(AVFoundation)
/// Players made off the main thread and handed over whole; nothing touches them until they arrive.
private struct LoadedSounds: @unchecked Sendable {
    let players: [String: AVAudioPlayer]

    init(files: [String]) {
        var players: [String: AVAudioPlayer] = [:]
        for file in files {
            guard let url = Bundle.main.url(forResource: file, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[file] = player
        }
        self.players = players
    }
}
#endif
