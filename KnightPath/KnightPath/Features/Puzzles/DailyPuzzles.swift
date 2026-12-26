import Foundation

/// Today's five puzzles and the streak. Plain data, saved with the profile.
struct DailyPuzzles: Codable, Equatable, Sendable {
    /// Whole days since a fixed date, in the player's own calendar.
    private(set) var day = 0
    private(set) var puzzleIDs: [String] = []
    private(set) var solved: Set<String> = []
    private(set) var missed: Set<String> = []
    private(set) var perfectDayClaimed = false

    private(set) var streak = 0
    private(set) var longestStreak = 0
    private(set) var freezes = 0
    /// Days that count toward the streak, newest last. Holds the last 14.
    private(set) var finishedDays: [Int] = []
    /// Rises after a clean day and drops after a rough one.
    private(set) var rating = 800

    static let count = 5

    var isFinished: Bool { !puzzleIDs.isEmpty && solved.count >= puzzleIDs.count }
    /// Puzzles still to solve today.
    var left: Int { max(0, puzzleIDs.count - solved.count) }
    var isPerfect: Bool { isFinished && missed.isEmpty }

    static func day(for date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: Date(timeIntervalSince1970: 0), to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// Starts a new day when the date has moved on. Safe to call often.
    mutating func refresh(today: Int, pool: [PuzzleDefinition]) {
        let known = Set(pool.map(\.id))
        // Flying west can put the date back a day. That isn't a new day, or its puzzles would count twice.
        let isNewDay = today != day && today != day - 1
        guard isNewDay || puzzleIDs.isEmpty || !puzzleIDs.allSatisfy(known.contains) else { return }
        if day != 0, today > day { settle(today: today) }
        day = today
        puzzleIDs = PuzzleCatalog.daily(day: today, rating: rating, from: pool).map(\.id)
        solved = []
        missed = []
        perfectDayClaimed = false
    }

    /// Sets the difficulty to match what the player said about their chess. Only a day not begun gets new puzzles.
    mutating func begin(rating: Int, pool: [PuzzleDefinition]) {
        self.rating = rating
        guard solved.isEmpty, missed.isEmpty, !pool.isEmpty else { return }
        puzzleIDs = PuzzleCatalog.daily(day: day, rating: rating, from: pool).map(\.id)
    }

    mutating func miss(_ id: String) {
        guard puzzleIDs.contains(id), !solved.contains(id) else { return }
        missed.insert(id)
    }

    /// Returns true when this solve finished the day's set.
    @discardableResult
    mutating func solve(_ id: String) -> Bool {
        guard puzzleIDs.contains(id), solved.insert(id).inserted, isFinished else { return false }
        keepStreak()
        return true
    }

    /// Whether today already counts toward the streak.
    var hasKeptStreak: Bool { finishedDays.contains(day) }

    /// Counts today toward the streak. Only the first time each day does anything.
    @discardableResult
    mutating func keepStreak() -> Bool {
        guard day != 0, !hasKeptStreak else { return false }
        streak += 1
        longestStreak = max(longestStreak, streak)
        finishedDays = (finishedDays + [day]).suffix(14)
        return true
    }

    /// Returns true once per perfect day.
    mutating func claimPerfectDay() -> Bool {
        guard isPerfect, !perfectDayClaimed else { return false }
        perfectDayClaimed = true
        return true
    }

    mutating func addFreeze() { freezes += 1 }

    /// Closes the old day: adjusts difficulty, then spends freezes or ends the streak for days missed.
    private mutating func settle(today: Int) {
        if isFinished { rating = min(1500, rating + (missed.count <= 1 ? 60 : 0)) }
        if missed.count >= 3 { rating = max(600, rating - 60) }

        // Freezes go only when there are enough to save the streak. Spending them on a lost one would help nobody.
        let skipped = today - day - (hasKeptStreak ? 1 : 0)
        guard skipped > 0, streak > 0 else { return }
        guard freezes >= skipped else { return streak = 0 }
        freezes -= skipped
        finishedDays = (finishedDays + (today - skipped..<today)).suffix(14)
    }
}
