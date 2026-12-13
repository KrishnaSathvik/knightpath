# KnightPath v1 Implementation Status

**Updated**: 2026-12-13 (America/Chicago)
**Branch**: `cursor/phase-0a-design-system-6cae`

---

## Snapshot

| Area | State |
|------|--------|
| v1 feature code | DONE |
| Bucket A image inventory (85) | DONE (AI-generated, style-anchored) |
| Bucket C Lottie (5) | DONE (placeholders) |
| Sounds (5) | DONE (tone placeholders) |
| Device / TestFlight QA | NEEDS-DEVICE-TEST |

---

## Asset inventory (guide §2) — 85/85

Generated phase-by-phase with prior outputs as style references.

| Family | Count | Location |
|--------|------:|----------|
| Brand | 4 | Icons + AppIcon (`logo-shield`, `logo-knight-mark`, `bg-chess-pattern`, app icon) |
| Pathy poses | 10 | `Assets.xcassets/Pathy/` |
| Bot portraits (9×3) | 27 | `Assets.xcassets/Bots/` |
| Chess pieces | 12 | `Assets.xcassets/Pieces/` |
| Mode / node / reward icons | 14 | `Assets.xcassets/Icons/` |
| Badges | 8 | `Assets.xcassets/Badges/` |
| Path deco | 8 | `Assets.xcassets/Deco/` |
| Onboarding heroes | 2 | `Assets.xcassets/Icons/` |

**Lottie**: `confetti-burst`, `star-pop`, `level-up-ring`, `coin-rain`, `flame`  
**Sounds**: `move`, `capture`, `check`, `victory`, `puzzle`

### Quality note
These are AI generations with bg keyed to transparency (except app icon / bg pattern). They replace empty slots and earlier procedural shapes. Final art QA (44pt piece readability, lighting consistency) should still be reviewed on device; regenerate outliers as needed.

### Style anchors used
1. `logo-shield` + `pathy-idle`  
2. White knight as piece-set anchor  
3. Bot neutrals as expression refs  

---

## Still NEEDS-DEVICE-TEST
- Stockfish / ChessKitEngine binary
- SwiftData persistence
- VoiceOver + performance
- TestFlight archive
