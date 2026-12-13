# KnightPath v1 Implementation Status

**Updated**: 2026-12-13 (America/Chicago)
**Platform**: iOS 17+ SwiftUI
**Branch**: `cursor/phase-0a-design-system-6cae`

---

## Snapshot

| Area | State |
|------|--------|
| Core architecture (MVVM + @Observable + SwiftData) | DONE |
| Chess rules (ChessKit) | DONE |
| Engine wiring (ChessKitEngine + fallback) | DONE (NEEDS-DEVICE-TEST for binary) |
| Modes (Path, Pass & Play, Puzzles, Practice, Profile, Shell) | DONE |
| Stubbed gameplay loops from prior STATUS | CLOSED |
| Procedural / placeholder assets | DONE (replace with final art later) |
| Device / Instruments verification | NEEDS-DEVICE-TEST |

---

## Feature Matrix

| Feature | Status | Notes |
|---------|--------|-------|
| Design tokens + KP components | DONE | |
| Board tap/drag, promotion, VO labels | DONE | |
| StockfishEngine + MultiPV + watchdog | DONE | Legal-move fallback if engine fails |
| 9 bot personalities | DONE | |
| Hints + accuracy tracking | DONE | |
| Economy / SwiftData models | DONE | |
| Path map + unlock progression | DONE | `PathProgressStore` |
| Post-game rewards + review scrubber | DONE | Best/worst + `GameReviewView` |
| Home hub + tab bar + navigation | DONE | |
| Pass & Play (timer, flip, rewards) | DONE | |
| Daily puzzles (300 FENs, daily-5, freeze, Perfect Day) | DONE | Bundle JSON + embedded fallback |
| Practice (bots, color, takebacks, coach) | DONE | |
| Splash + onboarding | DONE | Sets `hasCompletedOnboarding` |
| Profile settings | DONE | |
| Interrupted-game recovery banner | DONE | |
| Lottie wrappers + Reduce Motion | DONE | Placeholder JSON animations |
| App icon / launch / privacy | DONE | Procedural icon |
| Piece + sound assets | DONE | Procedural PNG + tone WAV |
| Final illustration art (Pathy, bots, badges) | STUBBED | Still AssetPlaceholder / simple icons |
| Runtime performance / TestFlight | NEEDS-DEVICE-TEST | Mac/Xcode required |

---

## TODO Comments Still In Tree

Run: `rg 'TODO' KnightPath/KnightPath -n`

Expected remaining themes:
- Final Lottie art polish (placeholders ship)
- Richer Pathy / bot portrait art
- Optional deeper coach “before-move” eval snapshot

---

## Assets Shipped This Pass

**Asset catalog**
- `AppIcon.appiconset/AppIcon.png` (1024)
- 12 chess piece imagesets (`piece-w/b-*`)
- Brand/mode icons (`logo-*`, `icon-*`)

**Resources**
- `Resources/puzzles.json` (300 curated FENs)
- `Resources/Sounds/*.wav` (move, capture, check, victory, puzzle)
- `Resources/Lottie/*.json` (confetti-burst, star-pop, level-up-ring, coin-rain, flame)

**Still for artists**
- Pathy poses, bot portraits (3×9), badges, path decorations, polished Lottie/sound design

---

## Device Checklist (cannot verify in this Linux agent)

1. Resolve SPM (`ChessKit`, `ChessKitEngine`, `Lottie`) in Xcode
2. Confirm Stockfish binary starts + returns MultiPV
3. Play bot / practice / puzzle / pass-and-play smoke paths
4. Confirm SwiftData persists across relaunch
5. VoiceOver pass on board + tabs
6. TestFlight archive

---

## Verdict

**Code for v1 feature set: complete.**  
**Placeholder assets: in place so the app is not blocked on art.**  
**Final art + on-device QA: remaining.**
