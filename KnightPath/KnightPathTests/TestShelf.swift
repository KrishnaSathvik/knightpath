import Foundation
#if canImport(KnightPathLogic)
@testable import KnightPathLogic
#else
@testable import KnightPath
#endif

extension GameShelf {
    /// An empty shelf of its own. `UserDefaults.standard` is shared by every test process, so tests that save there
    /// break each other when they run in parallel.
    static func forTest() -> GameShelf {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return GameShelf(defaults: defaults)
    }
}
