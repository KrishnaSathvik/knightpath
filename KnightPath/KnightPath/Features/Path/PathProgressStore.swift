import Foundation
import SwiftData

/// Persists path node completion and recomputes unlock states.
@Observable
final class PathProgressStore {
    private(set) var chapters: [[PathNode]]
    
    private let defaults = UserDefaults.standard
    private let starsKey = "path.nodeStars"
    
    init() {
        chapters = PathData.chapters
        applyProgress()
    }
    
    var nextAvailableBot: BotDefinition? {
        for chapter in chapters {
            for node in chapter {
                if case .available = node.state, case .bot(let botId) = node.type {
                    return BotRoster.bot(withId: botId)
                }
            }
        }
        return BotRoster.bot(withId: "ryan")
    }
    
    func stars(for nodeId: String) -> Int {
        starMap()[nodeId] ?? 0
    }
    
    func completeNode(id: String, stars: Int, profile: PlayerProfile?, context: ModelContext?) {
        var map = starMap()
        map[id] = max(map[id] ?? 0, stars)
        if let data = try? JSONEncoder().encode(map) {
            defaults.set(data, forKey: starsKey)
        }
        
        // Unlock bots corresponding to completed bot nodes
        if let profile, let context {
            if let botId = botId(for: id) {
                if let progress = profile.botProgresses.first(where: { $0.botId == botId }) {
                    progress.stars = max(progress.stars, stars)
                    progress.isUnlocked = true
                } else {
                    let progress = BotProgress(botId: botId)
                    progress.isUnlocked = true
                    progress.stars = stars
                    progress.wins += stars > 0 ? 1 : 0
                    profile.botProgresses.append(progress)
                }
                
                // Unlock next bot in roster for practice
                unlockNextBot(after: botId, profile: profile)
            }
            try? context.save()
        }
        
        applyProgress()
    }
    
    func applyProgress() {
        let map = starMap()
        var rebuilt: [[PathNode]] = []
        
        for chapter in PathData.chapters {
            var newChapter: [PathNode] = []
            var previousComplete = true
            
            for node in chapter {
                var updated = node
                if let earned = map[node.id], earned > 0 {
                    updated.state = .completed(stars: earned)
                    previousComplete = true
                } else if previousComplete {
                    updated.state = .available
                    previousComplete = false
                } else {
                    updated.state = .locked
                    previousComplete = false
                }
                newChapter.append(updated)
            }
            rebuilt.append(newChapter)
        }
        
        chapters = rebuilt
    }
    
    private func starMap() -> [String: Int] {
        guard let data = defaults.data(forKey: starsKey),
              let map = try? JSONDecoder().decode([String: Int].self, from: data) else {
            return [:]
        }
        return map
    }
    
    private func botId(for nodeId: String) -> String? {
        for chapter in PathData.chapters {
            for node in chapter where node.id == nodeId {
                if case .bot(let botId) = node.type {
                    return botId
                }
            }
        }
        return nil
    }
    
    private func unlockNextBot(after botId: String, profile: PlayerProfile) {
        let order = BotRoster.all.map(\.id)
        guard let idx = order.firstIndex(of: botId), idx + 1 < order.count else { return }
        let nextId = order[idx + 1]
        if let existing = profile.botProgresses.first(where: { $0.botId == nextId }) {
            existing.isUnlocked = true
            existing.unlockedAt = existing.unlockedAt ?? Date()
        } else {
            let progress = BotProgress(botId: nextId)
            progress.isUnlocked = true
            profile.botProgresses.append(progress)
        }
    }
}
