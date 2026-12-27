import Foundation

/// How much of everything there is has been done, for the profile. Counts only what the save really holds.
struct ProfileTotals: Equatable {
    /// Stops finished. The ones skipped at the start don't count until they're played.
    let stops: Int, allStops: Int
    let pathStars: Int, allPathStars: Int
    let bossStars: Int, allBossStars: Int
    let badges: Int, allBadges: Int
    /// Different puzzles solved. Solving one again doesn't add to it.
    let puzzles: Int, allPuzzles: Int
    let streak: Int, bestStreak: Int

    init(_ player: PlayerProgress, pool: [PuzzleDefinition] = PuzzleCatalog.all) {
        let nodes = PathData.allNodes, stars = nodes.map { min(3, player.nodeStars[$0.id] ?? 0) }
        stops = stars.filter { $0 > 0 }.count
        allStops = nodes.count
        pathStars = stars.reduce(0, +)
        allPathStars = nodes.count * 3
        bossStars = BossRoster.all.reduce(0) { $0 + player.stars(against: $1) }
        allBossStars = BossRoster.all.count * 3
        badges = player.badges.count
        allBadges = BadgeKind.allCases.count
        puzzles = pool.filter { player.solvedPuzzles.contains($0.id) }.count
        allPuzzles = pool.count
        streak = player.daily.streak
        bestStreak = player.daily.longestStreak
    }
}
