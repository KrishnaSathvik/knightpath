# KnightPath

A chess game for iPhone. Learn the pieces, play nine rivals along a path, solve daily puzzles, and look back at finished games.

**Status:** Version 1.0, release candidate. Start with [`docs/README.md`](docs/README.md).
**Platform:** iOS 17+, SwiftUI. Open `KnightPath/KnightPath.xcodeproj`.

## What is in 1.0

- Chess Basics: twelve lessons, free and skippable
- The Path: 20 stops, nine rivals, two bosses
- Daily puzzles, practice by theme, Pass & Play, sparring with Pathy
- Game History for the last 300 finished games
- A name and one of eight pictures
- Offline, no account, no ads, no purchases

The full list is in [`docs/done.md`](docs/done.md). What is still open for the store is in [`docs/pending-release.md`](docs/pending-release.md).

## Docs

| Doc | What it is |
|---|---|
| [`docs/screens.md`](docs/screens.md) | Every screen |
| [`docs/design.md`](docs/design.md) | Colors, type, spacing |
| [`docs/generation.md`](docs/generation.md) | Pictures |
| [`docs/done.md`](docs/done.md) | What the app does today |
| [`docs/not-done.md`](docs/not-done.md) | Gaps in 1.0 |
| [`docs/next.md`](docs/next.md) | Proposed later work |
| [`docs/pending-release.md`](docs/pending-release.md) | What still has to happen before shipping |
| [`docs/release/app-store.md`](docs/release/app-store.md) | App Store listing and submission |

## Tech

| Layer | Choice |
|---|---|
| UI | SwiftUI, MVVM, `@Observable` |
| Rules | ChessKit. Every played move is checked there |
| Engine | Own engine in `KnightPath/Packages/KnightEngine` |
| Persistence | SwiftData, on the phone |
| Puzzles | 735 from the Lichess puzzle database (CC0) |
| Effects | SwiftUI. No Lottie |

Tests: `swift test` in `KnightPath/`.

## Credits

- Puzzle data: [Lichess puzzle database](https://database.lichess.org/#puzzles) (CC0)
- Rules library: ChessKit (MIT)
- Sounds: [`KnightPath/SOUNDS.md`](KnightPath/SOUNDS.md)
