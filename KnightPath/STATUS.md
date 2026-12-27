# Status, 27 December 2026

Version 1.0 is a release candidate. The app is described in [`docs/done.md`](../docs/done.md). Screens are in [`docs/screens.md`](../docs/screens.md).

Still open before the store: [`docs/pending-release.md`](../docs/pending-release.md).

## Game History

- One row per finished game in `KnightPathHistory.store`, apart from progress
- Kept: a game that reached a result after both sides had moved, resigned games included
- Not kept: abandoned games, and games from before history existed
- The latest 300 stay. Looking back never pays
- New fields in `GameSummary` and `GameRecord.Details` must be optional, or older games stop opening
