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

    func test1OnboardingAndBotGame() {
        app.launch()
        guard press("Next", wait: 12) else { snap("00-stuck"); return }
        snap("00-onboarding-2"); sleep(1); press("Next"); sleep(1)
        let begin = app.buttons["Begin your Path"].firstMatch
        note("onboarding: Begin is off before the knight moves = \(begin.exists && !begin.isEnabled)")
        let knight = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'White knight'")).firstMatch
        if knight.waitForExistence(timeout: 4) {
            let f = knight.frame   // the knight reports the whole four-by-four board as its place
            if f.width > 150 {
                point(CGRect(x: f.minX + f.width * 0.5, y: f.minY + f.height * 0.5, width: f.width / 4, height: f.height / 4)).tap()
            } else { point(f.offsetBy(dx: f.width / 0.92 * 2, dy: f.width / 0.92)).tap() }
            sleep(1); snap("01-onboarding-knight-moved")
        } else { note("MISSING: the onboarding knight") }
        note("onboarding: Begin is on after the knight moves = \(begin.isEnabled)")
        press("Begin your Path"); sleep(2); snap("02-home-new-player")
        press("Challenge", contains: true); sleep(2)
        guard waitForBoard() else { snap("03-no-board"); return }
        snap("03-bot-game-start")
        note("bot answers e4 with: " + botAnswer { move("e2", "e4") }); snap("04-bot-answered")
        note("bot answers d3 with: " + botAnswer { move("d2", "d3") })
        let b = board()
        if let x = b["g1"], let y = b["f3"] {
            note("bot answers a dragged Nf3 with: " + botAnswer { point(x.frame).press(forDuration: 0.1, thenDragTo: point(y.frame)) })
            note("the dragged knight is on: \(board()["f3"]?.label ?? "?")")
        }
        snap("05-bot-midgame")
        press("Hint", contains: true); sleep(4); snap("06-hint")
        press("Move List"); sleep(1); snap("07-move-list"); app.swipeDown(velocity: .fast); sleep(1)
        if app.buttons["Menu"].firstMatch.isHittable == false { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap(); sleep(1) }
        let position = pieces("White").union(pieces("Black"))
        press("Menu"); sleep(1); snap("08-game-menu")
        press("Save and leave"); sleep(2); snap("09-home-resume-banner")
        note("app still running after leaving a game = \(app.state == .runningForeground)")
        app.terminate(); app.launch(); sleep(5)
        note("onboarding again on the second launch = \(app.buttons["Next"].exists)")
        press("Resume"); sleep(2); _ = waitForBoard()
        note("resumed after a full restart with the same position = \(pieces("White").union(pieces("Black")) == position)")
        press("Menu"); press("Resign"); sleep(1)
        let sure = app.buttons.matching(NSPredicate(format: "label == 'Resign'")).allElementsBoundByIndex
        if let last = sure.last(where: \.isHittable) { point(last.frame).tap() }
        sleep(5); snap("10-report-after-resigning")
    }

    /// Two players: the board turns round after each move.
    private func turn(_ a: String, _ b: String) { move(a, b, pause: 1_500_000); flipped.toggle() }

    private func openTwoPlayer() {
        app.launch(); sleep(5)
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

    /// A wrong move, then a hint, to see Pathy's faces.
    func test5PathyInAPuzzle() {
        app.launchArguments = ["-demo", "puzzle"]; app.launch(); sleep(4)
        guard waitForBoard() else { snap("16-no-board"); return }
        // The puzzle changes every day, so push any pawn that can move: almost never the answer.
        let black = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Black to move'")).firstMatch.exists, now = board()
        flipped = black
        let pawn = now.keys.sorted().first { square in
            guard now[square]!.label.contains(black ? "Black pawn" : "White pawn"), let rank = Int(String(square.last!)) else { return false }
            return now["\(square.first!)\(rank + (black ? -1 : 1))"]?.label.contains(",") == false
        }
        guard let pawn, let rank = Int(String(pawn.last!)) else { note("no pawn to push in today's puzzle"); return }
        let to = "\(pawn.first!)\(rank + (black ? -1 : 1))"; note("puzzle: trying the wrong move \(pawn) to \(to)")
        move(pawn, to, pause: 600_000); snap("16-puzzle-wrong-move"); sleep(3); snap("17-puzzle-after-wrong-move")
        press("Hint", contains: true); snap("18-puzzle-hint")
    }

    func test6OnboardingRivals() {
        app.launch()
        for page in 0...1 { sleep(3); snap("00-onboarding-page-\(page + 1)"); press("Next", wait: 12) }
    }
}
