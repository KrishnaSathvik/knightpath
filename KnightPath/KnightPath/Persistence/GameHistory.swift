import Foundation
import Observation
import SwiftData

/// One finished game on disk. The list reads the small part; the moves wait until the game is opened.
@Model
final class PlayedGame {
    var id: UUID
    var playedAt: Date
    var summary: Data
    var details: Data

    init(id: UUID, playedAt: Date, summary: Data, details: Data) {
        self.id = id
        self.playedAt = playedAt
        self.summary = summary
        self.details = details
    }
}

/// Every finished game, newest first. It has its own file beside the player's progress,
/// so no trouble here can reach their stars and coins.
@MainActor
@Observable
final class GameHistory {
    /// The oldest games make room once there are this many. A long game takes about 25 KB.
    nonisolated static let limit = 300

    private(set) var games: [GameSummary] = []
    @ObservationIgnored private let context: ModelContext?
    @ObservationIgnored private let limit: Int

    init(container: ModelContainer?, limit: Int = GameHistory.limit) {
        context = container.map { ModelContext($0) }
        self.limit = limit
        var all = FetchDescriptor<PlayedGame>(sortBy: [SortDescriptor(\.playedAt, order: .reverse)])
        all.propertiesToFetch = [\.id, \.playedAt, \.summary]
        // A game this version can't read is left alone and not shown.
        games = ((try? context?.fetch(all)) ?? []).compactMap { try? JSONDecoder().decode(GameSummary.self, from: $0.summary) }
    }

    /// The history on disk, or one that lasts until the app closes if the phone won't give us a file.
    static func onDisk() -> GameHistory {
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        return GameHistory(container: (try? ModelContainer(for: PlayedGame.self, configurations: ModelConfiguration("KnightPathHistory")))
            ?? memory())
    }

    static func inMemory(limit: Int = GameHistory.limit) -> GameHistory { GameHistory(container: memory(), limit: limit) }

    private static func memory() -> ModelContainer? {
        try? ModelContainer(for: PlayedGame.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    /// Keeps a finished game. The same game kept twice is still one game.
    func add(_ record: GameRecord) {
        guard let context, let summary = try? JSONEncoder().encode(record.summary),
              let details = try? JSONEncoder().encode(record.details) else { return }
        if let row = row(record.summary.id) {
            row.playedAt = record.summary.playedAt
            row.summary = summary
            row.details = details
        } else {
            context.insert(PlayedGame(id: record.summary.id, playedAt: record.summary.playedAt, summary: summary, details: details))
        }
        games.removeAll { $0.id == record.summary.id }
        games.insert(record.summary, at: games.firstIndex { $0.playedAt <= record.summary.playedAt } ?? games.endIndex)
        for old in games.dropFirst(limit) { row(old.id).map(context.delete) }
        games = Array(games.prefix(limit))
        try? context.save()
    }

    /// The whole game, or nil if it can't be read.
    func record(_ id: UUID) -> GameRecord? {
        guard let summary = games.first(where: { $0.id == id }), let data = row(id)?.details,
              let details = try? JSONDecoder().decode(GameRecord.Details.self, from: data) else { return nil }
        return GameRecord(summary: summary, details: details)
    }

    func delete(_ id: UUID) {
        row(id).map { context?.delete($0) }
        games.removeAll { $0.id == id }
        try? context?.save()
    }

    func deleteAll() {
        try? context?.delete(model: PlayedGame.self)
        games = []
        try? context?.save()
    }

    private func row(_ id: UUID) -> PlayedGame? {
        try? context?.fetch(FetchDescriptor<PlayedGame>(predicate: #Predicate { $0.id == id })).first
    }
}
