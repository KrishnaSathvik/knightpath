# KnightPath, the iOS app

Open `KnightPath.xcodeproj` in Xcode 16 or later and run the `KnightPath` scheme on an iPhone (iOS 17+).
Xcode downloads one package, ChessKit. The engine is a local package in `Packages/KnightEngine`.

| Folder | What lives there |
|---|---|
| `KnightPath/App` | Launch, navigation (`AppRouter`), sound, haptics, sample screens for screenshots (`DemoScreen`, debug builds only) |
| `KnightPath/ChessCore` | The board. ChessKit decides every rule; `GameViewModel.apply` is the only way to change a game |
| `Packages/KnightEngine` | Our own engine: fast move generator, search, evaluation. Checked against ChessKit in the tests |
| `KnightPath/Engine`, `Bots` | Move reviews, hints, and the nine characters that choose among the engine's moves |
| `KnightPath/Economy`, `Persistence` | XP, coins, levels, badges, streaks. `PlayerProgress` holds the rules, `PlayerStore` saves them |
| `KnightPath/Features` | One folder per screen |
| `KnightPath/DesignSystem` | Colors, type, buttons, pop-up cards, drawn icons and effects |
| `KnightPathTests` | Tests for everything above except the screens |

Run the tests in Xcode, or without a simulator: `swift test` in this folder (or `swift test --parallel`).
Tests that save a game use their own `GameShelf.forTest()`, never `UserDefaults.standard`, so they can run side by side.

Swap a picture by replacing the file behind its name in `Assets.xcassets`. No code changes.

Screenshots of any screen, with sample progress:
`xcrun simctl launch booted com.knightpath.app -demo home`
