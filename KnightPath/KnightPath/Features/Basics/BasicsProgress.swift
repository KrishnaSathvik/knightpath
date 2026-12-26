import Foundation

/// How far someone is through Chess Basics. Leaving at any moment keeps the place.
struct BasicsProgress: Codable, Equatable, Sendable {
    /// Whether Home offers the course. Set only for someone who said they were new, and cleared when they skip it.
    var isActive = false
    private(set) var finished: Set<String> = []
    /// The step each unfinished lesson was left at.
    private(set) var steps: [String: Int] = [:]
    /// The little match, left halfway.
    var matchMoves: [String] = []

    var finishedCount: Int { finished.count }
    var isDone: Bool { next == nil }
    /// The first lesson not finished yet.
    var next: BasicsLesson? { BasicsCourse.lessons.first { !finished.contains($0.id) } }

    func step(in lessonID: String) -> Int { steps[lessonID] ?? 0 }

    /// Remembers a place. Looking back at a finished lesson leaves it alone.
    mutating func keep(lesson lessonID: String, step: Int) {
        guard !finished.contains(lessonID) else { return }
        steps[lessonID] = step
    }

    mutating func finish(_ lessonID: String) {
        finished.insert(lessonID)
        steps[lessonID] = nil
    }
}
