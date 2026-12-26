import XCTest

/// Uses the real app the way a person would: no demo data, only taps and drags. Leaves pictures and notes.
final class PlayTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.knightpath.app")
    private typealias Board = [String: (label: String, frame: CGRect)]
    private var dir: URL {
        let d = URL(fileURLWithPath: "/tmp/kpshots/" + UIDevice.current.name.replacingOccurrences(of: " ", with: "-"))
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    override func setUp() { continueAfterFailure = true }

    private func snap(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: dir.appendingPathComponent("play-\(name).png")) }
    private func note(_ line: String) {
        let f = dir.appendingPathComponent("observations.txt")
        let old = (try? String(contentsOf: f, encoding: .utf8)) ?? ""
        try? (old + line + "\n").write(to: f, atomically: true, encoding: .utf8)
    }
    private func point(_ f: CGRect) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)) }
    private func board() -> Board {
        var out: Board = [:]
        let names = Set("abcdefgh".flatMap { f in (1...8).map { "\(f)\($0)" } })
        func walk(_ e: XCUIElementSnapshot) {
            let key = String(e.label.prefix(2))
            if names.contains(key), e.label.count == 2 || e.label.dropFirst(2).hasPrefix(",") { out[key] = (e.label, e.frame) }
            e.children.forEach(walk)
        }
        if let s = try? app.snapshot() { walk(s) }
        // Every square reports the whole board as its place (a VoiceOver bug), so work the squares out from that.
        if let whole = out["a1"]?.frame, whole.width > 200 {
            if !saidFrames { saidFrames = true; note("every square's VoiceOver frame is the whole board: \(whole)") }
            let cell = whole.width / 8
            for (name, value) in out {
                let column = CGFloat("abcdefgh".distance(from: "abcdefgh".startIndex, to: "abcdefgh".firstIndex(of: name.first!)!)), row = CGFloat(Int(String(name.last!))! - 1)
                out[name] = (value.label, CGRect(x: whole.minX + (flipped ? 7 - column : column) * cell, y: whole.minY + (flipped ? row : 7 - row) * cell, width: cell, height: cell))
            }
        }
        return out
    }
    private var saidFrames = false
    /// True while Black sits at the bottom.
    private var flipped = false
    private func waitForBoard() -> Bool {
        for _ in 0..<8 { if board().count == 64 { return true }; sleep(1) }
        note("MISSING: a board with 64 squares"); return false
    }
    private func pieces(_ side: String) -> Set<String> { Set(board().values.map { $0.label.replacingOccurrences(of: ", can move here", with: "") }.filter { $0.contains(", \(side) ") }) }
    @discardableResult private func press(_ label: String, contains: Bool = false, wait: TimeInterval = 5) -> Bool {
        let e = app.buttons.matching(NSPredicate(format: contains ? "label CONTAINS[c] %@" : "label ==[c] %@", label)).firstMatch
        guard e.waitForExistence(timeout: wait) else { note("MISSING: button \(label)"); return false }
        for _ in 0..<4 where !e.isHittable { app.swipeUp(velocity: .slow); usleep(500_000) }
        if !e.isHittable { note("CAN'T REACH: button \(label) at \(e.frame)") }
        point(e.frame).tap(); usleep(900_000); return true
    }
    private func move(_ a: String, _ b: String, pause: useconds_t = 500_000) {
        let now = board()
        guard let x = now[a], let y = now[b] else { note("MISSING: \(a) or \(b)"); return }
        point(x.frame).tap(); usleep(350_000); point(y.frame).tap(); usleep(pause)
    }
    private func botAnswer(after change: () -> Void) -> String {
        let before = pieces("Black"); let t = Date(); change()
        for _ in 0..<20 { usleep(700_000); let new = pieces("Black").subtracting(before); if !new.isEmpty { return "\(new.sorted().joined(separator: "; ")) after \(String(format: "%.1f", Date().timeIntervalSince(t)))s" } }
        return "NO ANSWER in 20 looks"
    }

    /// The square whose spoken words hold `words`, and where it is.
    private func square(saying words: String) -> (name: String, frame: CGRect)? {
        board().first { $0.value.label.contains(words) }.map { ($0.key, $0.value.frame) }
    }
    /// Plays the move the hint shows. The piece is already lifted.
    @discardableResult private func followHint() -> Bool {
        guard let to = square(saying: "hint: move here") else { return false }
        point(to.frame).tap(); usleep(500_000)
        if app.buttons["queen"].firstMatch.exists { press("queen", wait: 1) }
        return true
    }
    private func open(_ demo: String) { app.terminate(); app.launchArguments = ["-demo", demo]; app.launch(); sleep(4) }
    private func shows(_ words: String) -> Bool { app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch.exists || app.otherElements.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch.exists }

    private func onboard(_ level: String) -> Bool {
        app.terminate(); app.launchArguments = ["-fresh"]; app.launch()
        guard press("Next", wait: 12) else { snap("00-stuck"); return false }
        sleep(1); press("Next"); sleep(1); snap("01-how-much-chess")
        press(level, contains: true); snap("01b-level-picked"); press("Next"); sleep(1)
        let knight = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'White knight'")).firstMatch
        guard knight.waitForExistence(timeout: 4) else { note("MISSING: the onboarding knight"); return false }
        let f = knight.frame
        if f.width > 150 {
            point(CGRect(x: f.minX + f.width * 0.5, y: f.minY + f.height * 0.5, width: f.width / 4, height: f.height / 4)).tap()
        } else { point(f.offsetBy(dx: f.width / 0.92 * 2, dy: f.width / 0.92 * -0 + f.width)).tap() }
        sleep(1)
        let begin = app.buttons["Begin your Path"].firstMatch
        note("onboarding: Begin is on after the knight moves = \(begin.isEnabled)")
        press("Begin your Path"); sleep(2)
        return true
    }

    func test0NewPlayerPathGameAndPractice() {
        guard onboard("new to chess") else { return }
        snap("02-home-new-player")
        press("Challenge", contains: true); sleep(2)
        guard waitForBoard() else { snap("03-no-board"); return }
        snap("03-game-start")
        note("clocks shown in an untimed game = \(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Clock '")).firstMatch.exists)")
        note("bot answers e4 with: " + botAnswer { move("e2", "e4") })
        press("Hint", contains: true); sleep(3); snap("04-game-hint")
        note("game hint: \(square(saying: "hint: move this piece")?.name ?? "no piece") to \(square(saying: "hint: move here")?.name ?? "no square")")
        // Follow the arrow and see the bot answer.
        if let from = square(saying: "hint: move this piece")?.name, let to = square(saying: "hint: move here")?.name { note("bot answers the hinted move with: " + botAnswer { move(from, to) }) }
        snap("05-midgame")
        // Take something, if anything can be taken.
        capture("06-capture")
        let kept = pieces("White").union(pieces("Black"))
        press("Menu"); sleep(1); snap("07-game-menu"); press("Save and leave"); sleep(2); snap("08-home-resume")

        press("Practice", contains: true); sleep(1); snap("09-practice-setup"); app.swipeUp(); sleep(1); snap("09b-practice-rivals")
        press("Practice with", contains: true); sleep(2)
        guard waitForBoard() else { snap("10-no-board"); return }
        // Two weakening pawn moves, so Pathy has something to say.
        note("practice bot answers f3: " + botAnswer { move("f2", "f3") })
        for (a, b) in [("g2", "g4"), ("h2", "h4"), ("e1", "f2")] where !app.buttons["Show me"].firstMatch.exists { note("then \(a)\(b): " + botAnswer { move(a, b) }) }
        snap("10-practice-note")
        if app.buttons["Show me"].firstMatch.exists {
            press("Show me"); sleep(1); snap("11-show-me")
            note("Show me draws \(square(saying: "hint: move this piece")?.name ?? "nothing") to \(square(saying: "hint: move here")?.name ?? "nothing")")
        } else { note("Pathy had no better move to show") }
        press("Take Back"); sleep(1); note("after Take Back the board has \(pieces("White").count) white pieces")
        press("Menu"); press("Leave practice"); sleep(2)
        press("Home"); sleep(1); snap("12-home-after-practice")
        note("the path game is still offered after practice = \(app.buttons["Resume"].firstMatch.exists)")
        press("Challenge", contains: true); sleep(1); snap("13-unfinished-game-question")
        press("Resume with", contains: true); sleep(2); _ = waitForBoard()
        note("resumed with the same position = \(pieces("White").union(pieces("Black")) == kept)")
        snap("14-resumed")
        press("Menu"); press("Resign"); sleep(1)
        if let last = app.buttons.matching(NSPredicate(format: "label == 'Resign'")).allElementsBoundByIndex.last(where: \.isHittable) { point(last.frame).tap() }
        sleep(5); snap("15-report-after-resigning")
        press("Review"); sleep(2); snap("16-review")
        if app.buttons["Try again"].firstMatch.exists { tryAgain("17") } else { note("nothing to try again in this game") }
    }

    /// Looks for a piece that can take something and does it.
    private func capture(_ name: String) {
        for (from, value) in board() where value.label.contains("White") {
            point(value.frame).tap(); usleep(350_000)
            let now = board()
            if let to = now.first(where: { $0.value.label.contains("Black") && $0.value.label.contains("can move here") }) {
                snap(name + "-ring"); note("\(from) takes on \(to.key): bot answers " + botAnswer { point(to.value.frame).tap() }); snap(name + "-after"); return
            }
        }
        note("nothing to take yet")
    }

    private func tryAgain(_ n: String) {
        press("Try again"); sleep(1); snap(n + "-try-again")
        press("Hint"); snap(n + "b-hint"); press("Show move"); snap(n + "c-move")
        note("try again: followed the arrow = \(followHint())"); sleep(1); snap(n + "d-right")
        note("try again is done = \(app.buttons["Done"].firstMatch.exists)")
        press("Done")
    }

    func test1bSkipAhead() {
        guard onboard("now and then") else { return }
        snap("18-home-skipped-ahead"); press("Path"); sleep(2); snap("19-path-skipped-ahead"); app.swipeDown(); sleep(1); snap("20-path-chapter-1-open")
    }

    /// Two players: the board turns round after each move.
    private func turn(_ a: String, _ b: String) { move(a, b, pause: 1_500_000); flipped.toggle() }

    private func openTwoPlayer() {
        app.launchArguments = ["-demo", "home"]; app.launch(); sleep(5)
        press("Pass & Play", contains: true); sleep(1); snap("11-two-player-setup")
        press("Start Match", contains: true); sleep(1); _ = waitForBoard()
    }

    func test2TwoPlayerMate() {
        openTwoPlayer()
        turn("f2", "f3"); snap("12-two-player-turned-for-black")
        turn("e7", "e5"); turn("g2", "g4"); turn("d8", "h4"); sleep(2)
        note("two players, fool's mate: result shown = \(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'wins'")).firstMatch.exists)")
        snap("13-two-player-mate")
    }

    func test3TwoPlayerPromotion() {
        openTwoPlayer()
        for (a, b) in [("a2", "a4"), ("h7", "h6"), ("a4", "a5"), ("h6", "h5"), ("a5", "a6"), ("h5", "h4"), ("a6", "b7"), ("h4", "h3"), ("b7", "a8")] { turn(a, b) }
        snap("14-promotion")
        flipped = false; press("queen"); sleep(2)
        note("promotion: a8 is now \(board()["a8"]?.label ?? "?")")
    }

    func test4ProfileGear() {
        app.launchArguments = ["-demo", "profile"]; app.launch(); sleep(4)
        press("About KnightPath"); sleep(1); snap("15-about")
        note("gear on Profile: version shown = \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Version'")).firstMatch.exists)")
    }

    /// Presses hints until the puzzle on the board is solved. Returns whether it was.
    private func solve(_ name: String, firstWrong: Bool = false) -> Bool {
        flipped = shows("Black to move"); sleep(1)
        guard waitForBoard() else { snap(name + "-no-board"); return false }
        if firstWrong {
            let mine = flipped ? "Black pawn" : "White pawn", now = board()
            for s in now.keys.sorted() where now[s]!.label.contains(mine) {
                point(now[s]!.frame).tap(); usleep(350_000)
                if let to = board().first(where: { $0.value.label.contains("can move here") }) {
                    point(to.value.frame).tap(); usleep(150_000); snap(name + "-wrong"); sleep(2); break
                }
            }
        }
        for step in 0..<6 {
            if app.buttons["Hint"].firstMatch.waitForExistence(timeout: 3) {
                press("Hint"); if step == 0 { snap(name + "-hint-1"); note("\(name): first hint lights \(square(saying: "hint: move this piece")?.name ?? "NOTHING")") }
                press("Show move"); if step == 0 { snap(name + "-hint-2") }
            }
            guard followHint() else { note("\(name): no arrow at step \(step)"); snap(name + "-stuck"); return false }
            if step == 0 { snap(name + "-right") }
            sleep(2)
            if app.buttons["Next Puzzle"].firstMatch.exists || app.buttons["Finish"].firstMatch.exists || app.buttons["My turn"].firstMatch.exists { return true }
        }
        return false
    }

    /// Pins & Skewers: two guided puzzles, then three real ones, leaving halfway.
    func test5PuzzleStop() {
        open("lesson"); snap("21-guided-puzzle")
        note("the guided puzzle has a Hint button = \(app.buttons["Hint"].firstMatch.exists)")
        note("guided pin solved = \(solve("22-pin-lesson"))"); snap("22-pin-why")
        press("My turn"); sleep(2)
        note("guided skewer solved = \(solve("23-skewer-lesson"))"); snap("23-skewer-why")
        press("My turn"); snap("24-before-their-move"); sleep(2)
        note("puzzle 1 solved = \(solve("25-puzzle", firstWrong: true))"); snap("25-puzzle-solved")
        press("Close"); sleep(2); snap("25c-path"); press("Pins & Skewers"); sleep(3); snap("26-back-in-the-stop")
        note("the stop kept its place = \(shows("2 of 3"))")
        note("puzzle 2 solved = \(solve("27-puzzle"))"); press("Next Puzzle"); sleep(2)
        note("puzzle 3 solved = \(solve("28-puzzle"))"); press("Finish"); sleep(4); snap("29-stop-done")
    }

    func test6Drill() {
        open("drill"); snap("30-drill-brief"); press("Show me how"); sleep(2); snap("31-drill-arrow")
        var moves = 0
        for _ in 0..<60 where !app.buttons["Play for stars"].firstMatch.exists { if followHint() { moves += 1 }; usleep(400_000) }
        note("guided drill finished after \(moves) arrows = \(app.buttons["Play for stars"].firstMatch.exists)"); snap("32-now-for-stars")
        press("Play for stars"); sleep(1); press("Hint"); sleep(2); snap("33-drill-hint-1"); press("Show move"); sleep(1); snap("34-drill-hint-2")
        note("drill hint: \(square(saying: "hint: move this piece")?.name ?? "nothing") to \(square(saying: "hint: move here")?.name ?? "nothing")")
    }

    func test7Bosses() {
        open("clockwon"); snap("40-clock-last-move"); move("a1", "a8"); sleep(6); snap("41-clock-beaten")
        press("More Bosses"); sleep(2); snap("42-bosses-after-a-win")
        open("clocklost"); move("a1", "a2"); sleep(6); snap("43-clock-ran-out"); note("the clock says why = \(shows("moves are up"))")
        open("hoarderwon"); move("a1", "a8"); sleep(6); snap("44-hoarder-beaten"); press("Review"); sleep(1); snap("45-review-after-a-win")
        open("hoarder"); snap("46-hoarder"); note("the hoarder answers e4 with: " + botAnswer { move("e2", "e4") }); snap("47-hoarder-replied")
        press("Menu"); press("Resign"); sleep(1)
        if let last = app.buttons.matching(NSPredicate(format: "label == 'Resign'")).allElementsBoundByIndex.last(where: \.isHittable) { point(last.frame).tap() }
        sleep(5); snap("48-hoarder-won")
        open("clock"); note("the clock answers e4 with: " + botAnswer { move("e2", "e4") }); snap("49-clock-moves-left")
    }

    func test8KeepSolvingAndMissed() {
        open("alldone"); app.swipeUp(); sleep(1); snap("50-all-five-done"); press("Keep solving"); sleep(3); snap("51-keep-solving")
        note("extra puzzle solved = \(solve("52-extra"))"); snap("52-extra-solved"); press("Next Puzzle"); sleep(3); snap("53-next-extra")
        open("practice"); press("Try the ones you missed", contains: true); sleep(3); snap("54-missed")
    }

    func test9ReviewAndKing() {
        open("defeat"); press("Review"); sleep(2); snap("55-review-defeat")
        if app.buttons["Try again"].firstMatch.exists { flipped = true; tryAgain("56"); flipped = false } else { note("defeat demo has nothing to try again") }
        open("kingwalk"); if let king = square(saying: "White king") { point(king.frame).tap(); usleep(600_000); snap("57-king-lifted") }
        note("squares the king is warned about = \(board().filter { $0.value.label.contains("not safe") }.keys.sorted())")
    }
}
