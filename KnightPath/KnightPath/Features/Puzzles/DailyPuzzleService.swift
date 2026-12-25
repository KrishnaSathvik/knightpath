import Foundation
import SwiftData

@Observable
final class DailyPuzzleService {
    private(set) var todaysPuzzles: [PuzzleDefinition] = []
    private(set) var completedIDs: Set<String> = []
    private(set) var firstTryIDs: Set<String> = []
    private(set) var failedAttemptIDs: Set<String> = []
    private(set) var currentStreak: Int = 0
    private(set) var streakFreezes: Int = 0
    private(set) var showPerfectDay = false
    private(set) var perfectDayBonusApplied = false
    
    private let defaults = UserDefaults.standard
    private let dayKey = "dailyPuzzle.day"
    private let completedKey = "dailyPuzzle.completed"
    private let firstTryKey = "dailyPuzzle.firstTry"
    private let failedKey = "dailyPuzzle.failed"
    private let streakKey = "dailyPuzzle.streak"
    private let freezeKey = "dailyPuzzle.freezes"
    private let lastCompletedDayKey = "dailyPuzzle.lastCompletedDay"
    private let perfectBonusKey = "dailyPuzzle.perfectBonus"
    
    var completedCount: Int { completedIDs.count }
    var isPerfectDay: Bool {
        completedIDs.count == 5 && firstTryIDs.count == 5
    }
    
    init() {
        load()
        refreshDailySetIfNeeded()
    }
    
    func refreshDailySetIfNeeded(playerRating: Int = 1200) {
        let today = Self.dayString(Date())
        let storedDay = defaults.string(forKey: dayKey)
        
        if storedDay != today {
            applyStreakRollover(from: storedDay, to: today)
            defaults.set(today, forKey: dayKey)
            completedIDs = []
            firstTryIDs = []
            failedAttemptIDs = []
            perfectDayBonusApplied = false
            persistSets()
            defaults.set(false, forKey: perfectBonusKey)
        }
        
        todaysPuzzles = PuzzleCatalog.dailyPuzzles(playerRating: playerRating)
    }
    
    func markSolved(puzzleID: String, firstTry: Bool) {
        completedIDs.insert(puzzleID)
        if firstTry {
            firstTryIDs.insert(puzzleID)
        }
        persistSets()
        
        if completedIDs.count == 5 {
            let today = Self.dayString(Date())
            defaults.set(today, forKey: lastCompletedDayKey)
            if currentStreak == 0 {
                currentStreak = 1
            }
            defaults.set(currentStreak, forKey: streakKey)
            
            if isPerfectDay && !perfectDayBonusApplied {
                showPerfectDay = true
            }
        }
    }
    
    func markWrongAttempt(puzzleID: String) {
        failedAttemptIDs.insert(puzzleID)
        persistSets()
    }
    
    func isFirstTryEligible(_ puzzleID: String) -> Bool {
        !failedAttemptIDs.contains(puzzleID)
    }
    
    func dismissPerfectDay() {
        showPerfectDay = false
    }
    
    func consumePerfectDayBonus(into profile: PlayerProfile, context: ModelContext) {
        guard isPerfectDay, !perfectDayBonusApplied else { return }
        profile.addXP(50)
        profile.addCoins(50)
        perfectDayBonusApplied = true
        defaults.set(true, forKey: perfectBonusKey)
        showPerfectDay = false
        try? context.save()
    }
    
    func buyStreakFreeze(cost: Int = 50, profile: PlayerProfile, context: ModelContext) -> Bool {
        guard profile.spendCoins(cost) else { return false }
        streakFreezes += 1
        defaults.set(streakFreezes, forKey: freezeKey)
        try? context.save()
        return true
    }
    
    private func applyStreakRollover(from previousDay: String?, to today: String) {
        guard let previousDay else {
            currentStreak = defaults.integer(forKey: streakKey)
            return
        }
        
        let lastCompleted = defaults.string(forKey: lastCompletedDayKey)
        let yesterday = Self.dayString(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        
        if lastCompleted == previousDay || lastCompleted == yesterday {
            currentStreak = max(1, defaults.integer(forKey: streakKey) + (lastCompleted == yesterday ? 0 : 0))
            if lastCompleted == yesterday {
                // Continuing streak into new day — keep count until today's set finishes
                currentStreak = max(1, defaults.integer(forKey: streakKey))
            } else if previousDay == yesterday {
                currentStreak = max(1, defaults.integer(forKey: streakKey))
            }
        } else if lastCompleted != yesterday {
            if streakFreezes > 0 {
                streakFreezes -= 1
                defaults.set(streakFreezes, forKey: freezeKey)
            } else {
                currentStreak = 0
            }
        }
        
        defaults.set(currentStreak, forKey: streakKey)
        _ = today
    }
    
    private func load() {
        completedIDs = Set(defaults.stringArray(forKey: completedKey) ?? [])
        firstTryIDs = Set(defaults.stringArray(forKey: firstTryKey) ?? [])
        failedAttemptIDs = Set(defaults.stringArray(forKey: failedKey) ?? [])
        currentStreak = defaults.integer(forKey: streakKey)
        streakFreezes = defaults.integer(forKey: freezeKey)
        perfectDayBonusApplied = defaults.bool(forKey: perfectBonusKey)
    }
    
    private func persistSets() {
        defaults.set(Array(completedIDs), forKey: completedKey)
        defaults.set(Array(firstTryIDs), forKey: firstTryKey)
        defaults.set(Array(failedAttemptIDs), forKey: failedKey)
    }
    
    private static func dayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
