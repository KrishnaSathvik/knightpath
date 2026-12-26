import Foundation
import Observation
import SwiftData

/// The player, for every screen. Reads and changes go through here and are saved at once.
@MainActor
@Observable
final class PlayerStore {
    private(set) var progress: PlayerProgress {
        didSet {
            guard progress != oldValue else { return }
            save()
            applySettings()
        }
    }

    @ObservationIgnored private let context: ModelContext?
    @ObservationIgnored private var profile: PlayerProfile?

    /// Pass no container to keep everything in memory, as previews and screenshots do.
    init(container: ModelContainer? = nil, progress: PlayerProgress = PlayerProgress()) {
        context = container.map { ModelContext($0) }
        let saved = context.flatMap { try? $0.fetch(FetchDescriptor<PlayerProfile>()).first }
        profile = saved
        self.progress = saved?.progress ?? progress
        applySettings()
        refreshDay()
    }

    /// A store on disk, or in memory if the phone won't give us one.
    static func onDisk() -> PlayerStore {
        // A fresh install has no folder for the save file yet.
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        let container = try? ModelContainer(for: PlayerProfile.self, configurations: ModelConfiguration("KnightPath"))
        return PlayerStore(container: container)
    }

    // MARK: - Reading

    var level: Int { progress.level }
    var coins: Int { progress.coins }
    var streak: Int { progress.daily.streak }
    var daily: DailyPuzzles { progress.daily }
    var levelProgress: Double { Double(progress.xp) / Double(LevelCurve.cost(of: progress.level)) }
    var nodeStates: [String: NodeState] { PathRules.states(stars: progress.nodeStars, start: progress.startNode) }
    var nextBot: BotDefinition { PathRules.nextBot(stars: progress.nodeStars, start: progress.startNode) }
    var currentNode: PathNode? { PathRules.currentNode(stars: progress.nodeStars, start: progress.startNode) }
    var practiceBots: [BotDefinition] { PathRules.practiceBots(stars: progress.nodeStars, start: progress.startNode) }
    var stopsPassed: Int { PathRules.stopsPassed(stars: progress.nodeStars, start: progress.startNode) }
    /// Missed puzzles still in the app.
    var missedPuzzles: [String] { progress.missedPuzzles.filter { PuzzleCatalog.puzzle(id: $0) != nil } }

    var dailyPuzzles: [PuzzleDefinition] {
        progress.daily.puzzleIDs.compactMap { id in PuzzleCatalog.all.first { $0.id == id } }
    }

    func stars(for bot: BotDefinition) -> Int {
        PathData.nodeID(forBot: bot.id).flatMap { progress.nodeStars[$0] } ?? 0
    }

    // MARK: - Changing

    /// Runs one rule from `PlayerProgress` and saves.
    @discardableResult
    func update<Outcome>(_ change: (inout PlayerProgress) -> Outcome) -> Outcome {
        var copy = progress
        let outcome = change(&copy)
        progress = copy
        return outcome
    }

    /// Call at launch and whenever the app comes back: the date may have changed.
    func refreshDay() {
        update { $0.daily.refresh(today: Self.today, pool: PuzzleCatalog.all) }
    }

    static var today: Int { DailyPuzzles.day(for: Date()) }

    // MARK: - Private

    private func applySettings() {
        SoundService.shared.isEnabled = progress.soundOn
        HapticsService.shared.isEnabled = progress.hapticsOn
    }

    private func save() {
        guard let context else { return }
        if let profile {
            profile.progress = progress
        } else {
            let new = PlayerProfile(progress: progress)
            context.insert(new)
            profile = new
        }
        try? context.save()
    }
}
