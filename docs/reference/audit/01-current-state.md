# 1. Current state

Labels: **Inspected**, **Existing**, **Proposed**, **Unverified**.

## 1.1 Git (**Inspected**)

Checked again 27 December 2026, after `release/1.0` was merged into `main` and pushed.

| Item | Value |
|---|---|
| Current branch | `main` |
| HEAD | `35aa1af` — *Every finished game is kept, and the player has a name and a face* |
| `origin/main` (GitHub) | same commit, `35aa1af` |
| Local vs GitHub | in sync |
| Other local branches | none |
| Remote branch left alone | `origin/claude/project-thread-mp8yo1` |
| Remote | `https://github.com/KrishnaSathvik/knightpath.git` |

History and identity are on GitHub. A GitHub review of `main` now sees Chess Basics, spoken mistake reasons, boss art, game history, and player identity.

### Uncommitted work at the end of this restored audit

Modified:

- `KnightPath/KnightPath.xcodeproj/project.pbxproj` — `DEVELOPMENT_TEAM` filled in
- `KnightPath/KnightPath/App/DemoScreen.swift` — Pass & Play demo names
- `KnightPath/KnightPath/DesignSystem/KPEffects.swift` — confetti stops after 21 seconds
- `KnightPath/KnightPathTests/GameHistoryTests.swift` — extra test that a full 300-game history opens in under 0.5 s

Untracked: `Package.resolved` files, and the reorganized docs.

Also uncommitted: the docs rewrite (`.cursorrules`, `README.md`, `STATUS.md`, new `docs/` pages). Those are documentation, not app features.

**Implication:** any Plus plan has to start from this `main` tree, including the uncommitted polish files if they are kept.

## 1.2 Architecture and dependencies (**Inspected**)

| Layer | What the code does |
|---|---|
| UI | SwiftUI, four tabs: Home, Path, Puzzles, Profile (`MainTabView`) |
| State | MVVM with `@Observable`. `PlayerStore`, `GameHistory`, `AppRouter`, match view models |
| Rules for played moves | ChessKit 0.17.0 |
| Engine | Own package `Packages/KnightEngine`. Search uses its own generator; ChessKit still checks played moves |
| Persistence | SwiftData. One `PlayerProfile` document for progress. Separate `PlayedGame` store for history. Unfinished games in `UserDefaults` via `GameShelf` |
| Puzzles | 735 bundled Lichess puzzles, CC0, `Resources/puzzles.json` |
| Effects | SwiftUI (`ConfettiView`, `StarReveal`). No Lottie, despite the older asset guide |
| Backend | None. Offline-first |
| Purchases | None. No StoreKit import, no `.storekit` file, no entitlement flag |

Workspace rules: `GameViewModel.apply(_:)` is the only board mutation entry point. Design tokens live in `KPColor`, `KPText`, `KPSpacing`. No extra packages beyond ChessKit.

`SoundService` and `HapticsService` are process-wide shared instances used as services. `PlayerStore` applies sound and haptic settings to them. That is existing architecture, not a Plus concern.

Bundle id: `com.knightpath.app`. Marketing version `1.0`. Build `1`.

## 1.3 Minimum iOS version (**Inspected**)

- Xcode: `IPHONEOS_DEPLOYMENT_TARGET = 17.0`
- Swift package: `.iOS(.v17)`, `.macOS(.v14)` for logic tests
- README and PRD: iOS 17+

## 1.4 Features and implementation status (**Inspected** + `KnightPath/STATUS.md`)

`STATUS.md` now points at `docs/done.md` and `docs/screens.md`. Game History and player identity are in the app.

| Area | Status | Notes |
|---|---|---|
| Chess rules, clocks, undo, draws | Existing | ChessKit for played games |
| Own engine | Existing | Depth/time limited search, MultiPV lines |
| Nine personality bots | Existing | Tiers 1–6 |
| Path, 3 chapters, 20 stops | Existing | Matches, puzzle sets, drills, trophies |
| Chess Basics, 12 lessons | Existing | Free, skippable, no coins |
| First-match coach vs Ryan | Existing | Never names the best move |
| Daily puzzles, streaks, freezes | Existing | 5 per day |
| Practice by theme, missed pile | Existing | Adaptive rating in endless runs |
| Sparring with coach notes | Existing | Does not pay |
| Game review + Try again | Existing | Works from a live match **and** from saved history |
| Pass & Play | Existing | Optional clock. Does not pay. Saved with no reviews |
| Unfinished games | Existing | One save per mode |
| Bosses: The Clock, The Hoarder | Existing | Neutral art committed. Taunt and defeated pictures still missing |
| XP, coins, levels, badges | Existing | Local only |
| Game history, last 300 games | Existing, on `main` | Separate SwiftData file |
| Player name and 8 avatars | Existing, on `main` | Local only |
| Shop, frames, piece sets | Missing | Four free board themes only |
| Game-history insights, Mistake Trainer, weekly report | Missing | History is the raw material |
| StoreKit / Plus | Missing | |

## 1.5 Tests (**Inspected**)

`swift test` in `KnightPath/` on 27 December 2026, after history and identity were in the tree:

- **232 tests, 0 failures**
- Includes `GameHistoryTests` and `PlayerIdentityTests`
- `testAFullHistoryOpensQuickly` printed **8 ms** to open 300 games on this Mac when re-run on 27 December 2026. That is a Mac logic-test timing, not an iPhone measurement
- Includes `MistakeExplainerTests.testEveryPuzzleMistakeIsExplained`, which walked **470** puzzle mistakes. Fallback (no proven reason, only winning-chance change) was **31 / 470 ≈ 6.6%**. The test requires that share to stay under 15%.

Engine package tests (`SearchTests`, `RulesTests` under `Packages/KnightEngine`) were compiled as a dependency and were **not** re-run as their own suite in this audit.

There is no StoreKit test, no UI test target in the files inspected, and no monetization test.

## 1.6 Source map for Plus work (**Inspected**)

### Persistence
- `KnightPath/KnightPath/Persistence/PlayerProgress.swift`
- `KnightPath/KnightPath/Persistence/PlayerStore.swift`
- `KnightPath/KnightPath/Persistence/PlayerProfile.swift`
- `KnightPath/KnightPath/Persistence/PlayerIdentity.swift`
- `KnightPath/KnightPath/Persistence/GameRecord.swift`
- `KnightPath/KnightPath/Persistence/GameHistory.swift`
- `KnightPath/KnightPath/Persistence/BoardTheme.swift`
- `KnightPath/KnightPath/App/Services/SavedGame.swift`

### Engine and analysis
- `KnightPath/Packages/KnightEngine/Sources/KnightEngine/MoveEngine.swift`
- `KnightPath/Packages/KnightEngine/Sources/KnightEngine/Search.swift`
- `KnightPath/Packages/KnightEngine/Sources/KnightEngine/Evaluation.swift`
- `KnightPath/Packages/KnightEngine/Sources/KnightEngine/ChessPosition.swift`
- `KnightPath/KnightPath/Engine/MoveReview.swift`
- `KnightPath/KnightPath/Engine/MistakeExplainer.swift`
- `KnightPath/KnightPath/Engine/BoardFacts.swift`
- `KnightPath/KnightPath/Engine/ExchangeMath.swift`
- `KnightPath/KnightPath/Engine/MatchCoach.swift`
- `KnightPath/KnightPath/Engine/HintSystem.swift`
- `KnightPath/KnightPath/Features/Game/BotGameViewModel.swift`
- `KnightPath/KnightPath/Features/PostGame/GameReviewView.swift`
- `KnightPath/KnightPath/Features/PostGame/RetrySession.swift`

### Economy
- `KnightPath/KnightPath/Economy/RewardCalculator.swift`
- `KnightPath/KnightPath/Economy/BadgeRules.swift`
- `KnightPath/KnightPath/Economy/MatchStars.swift`
- `KnightPath/KnightPath/Economy/ProfileTotals.swift`

### Screens
- `Features/Home/MainTabView.swift`, `HomeView.swift`
- `Features/Path/PathMapView.swift`
- `Features/Puzzles/PuzzlesView.swift`, `PuzzleModels.swift`, `DailyPuzzles.swift`
- `Features/Profile/ProfileView.swift`, `SettingsView.swift`, `EditProfileView.swift`
- `Features/History/GameHistoryView.swift`, `SavedGameView.swift`
- `Features/Game/BotGameView.swift`, `BoardView.swift`
- `Features/PostGame/PostGameView.swift`

## 1.7 Product documents that conflict with Plus (**Inspected**)

- Current docs (`docs/next.md`, `docs/release/app-store.md`) say 1.0 is free, with no purchases.
- The 26 December proposal said: no real money, no accounts, nothing leaves the phone. That proposal was folded into `docs/next.md`.
- The Plus brief reverses that. Shipping Plus needs an explicit product decision. This audit does not make that decision.

## 1.8 Brief claims that local code already contradicts

| Brief claim | Local fact |
|---|---|
| GitHub files were behind the local app | At audit time that was true. Now `main` and `origin/main` are both `35aa1af` |
| Review depends on an active match | `GameReviewView` takes `reviews`, `playerColor`, and `rival`. Saved games reopen it |
| Permanent history is still unbuilt | `GameHistory` keeps the last 300 finished games with moves and reviews |
| Profile has no identity | Optional name + 8 avatars |
| Rolling accuracy of 12 is the only accuracy store | Still true for `PlayerProgress.recentAccuracy`. Per-game accuracy now also lives on `GameSummary` |
