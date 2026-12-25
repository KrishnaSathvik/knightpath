import Foundation
import SwiftData

/// The one saved row: the player's progress, kept as a single document.
@Model
final class PlayerProfile {
    var createdAt: Date
    var document: Data

    init(progress: PlayerProgress) {
        createdAt = Date()
        document = (try? JSONEncoder().encode(progress)) ?? Data()
    }

    var progress: PlayerProgress {
        get { (try? JSONDecoder().decode(PlayerProgress.self, from: document)) ?? PlayerProgress() }
        set { if let data = try? JSONEncoder().encode(newValue) { document = data } }
    }
}
