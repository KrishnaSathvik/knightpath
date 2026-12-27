# KnightPath docs

These pages describe the app as the code is on 27 December 2026. If a page and the code disagree, the code is right, and the page should be corrected.

Start with [What's done](done.md).

| Doc | What it is |
|---|---|
| [Screens](screens.md) | Every screen, how you reach it, and what it does |
| [Design](design.md) | Colors, type, spacing, buttons, and what is drawn in code |
| [Generation](generation.md) | Pictures: names, sizes, and how to make or replace them |
| [What's done](done.md) | Features that exist in the app today |
| [What's not done](not-done.md) | Gaps in the current 1.0 build |
| [Next phases](next.md) | Proposed work after 1.0. None of it is built |
| [Pending for release](pending-release.md) | What still has to happen before 1.0 can ship |
| [App Store](release/app-store.md) | Listing, TestFlight, privacy, support, and submission |

## Testing

| Doc | What it is |
|---|---|
| [Device checklist](testing/device.md) | One hour on a real iPhone |
| [Watching a beginner](testing/beginners.md) | Two or three people who have never played |

## Kept for reference

| Path | Why it stays |
|---|---|
| [design-refs/](design-refs/) | Early mockups. Layout and feel only; the words and pixels are approximate |
| [reference/gameplay-audit.md](reference/gameplay-audit.md) | How hard the rivals were measured to be, 26 December 2026 |
| [reference/audit/](reference/audit/) | Full 27 December audit: current state, engine, history, economy, Plus readiness |
| [reference/final-report.md](reference/final-report.md) | Final 27 December report: screens, teaching, Settings, bugs, and what to fix first |
| [`KnightPath/SOUNDS.md`](../KnightPath/SOUNDS.md) | Sound files and licenses |

## Rules for changing the app

- ChessKit checks every move that is played. The engine in `Packages/KnightEngine` may use its own generator while it thinks.
- `GameViewModel.apply(_:)` is the only way a game changes.
- Colors, type, spacing and radii come from `DesignSystem`. Do not hardcode them in a feature view.
- Pictures are PNGs in `Assets.xcassets`. Boards, buttons, text and celebrations are SwiftUI.
- No Lottie, no Stockfish, no extra packages beyond ChessKit.
