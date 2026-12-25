# KnightPath v1 Implementation Status

**Updated**: 2026-12-13 (America/Chicago)  
**Branch**: `cursor/fix-audit-blockers-6cae`

---

## Snapshot

| Area | State |
|------|--------|
| ChessKit board core (`GameState` → `Board`) | DONE (rewritten) |
| `GameViewModel.apply(_:)` mutation entry | DONE |
| Xcode project membership (Swift + Resources + SPM) | DONE (regenerated) |
| Path puzzle / drill / trophy sessions | DONE (playable, not auto-complete) |
| Bucket A image inventory | DONE (84 imagesets + AppIcon + avatar) |
| Bucket C Lottie (5) | DONE (placeholders) |
| Sounds (5) | DONE (tone placeholders) |
| AppServices DI root | DONE (bridges legacy `.shared`) |
| Device / TestFlight QA | NEEDS-DEVICE-TEST |

---

## Still NEEDS-DEVICE-TEST
- Stockfish / ChessKitEngine binary on device
- Full Xcode archive / TestFlight
- VoiceOver + 44pt board feel
- Bot personality playtests
- Path drill timers / puzzle theme coverage with real bundle

---

## Known intentional gaps (v1.5+)
- Boss Battles locked on Home
- Opening books for Castle King / Gwen
- Full Pathy pose coverage on every empty state
- Cosmetics / IAP / online

---

## Manual test notes (when on Mac)
1. Open `KnightPath.xcodeproj`, resolve packages, run on iPhone 16 simulator.
2. Onboarding → make knight move → Home.
3. Path: play Ryan; complete a puzzle node (3 puzzles); run a drill to mate.
4. Daily puzzles: solve one; confirm sound/haptic.
5. Practice: coach bubble + eval bar; takeback.
6. Confirm Assets: pieces on board, bot portraits, mode icons.
