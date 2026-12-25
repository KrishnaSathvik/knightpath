# ♞ KnightPath

**A gamified chess adventure for iOS.** Battle character opponents along a winding path, earn XP and coins, keep your puzzle streak alive, and climb from your first move to club-level play — chess that feels like a modern mobile game, not a desktop tool.

> *Every move writes your story.*

**Status:** 🚧 Built, being tested. See [`KnightPath/STATUS.md`](KnightPath/STATUS.md)
**Platform:** iOS 17+ · SwiftUI

---

## Why KnightPath

App Store chess splits into two camps: serious rating-driven tools (chess.com, Lichess) and dated, abandoned apps. Nobody owns "chess as a fun mobile game." Duolingo Chess proved the demand — it became their fastest-growing course — but its single coach bot is a known weak spot: it either blunders carelessly or crushes you.

KnightPath's answer: **opponents that feel human at every level.** Nine personality bots (one engine of our own, nine distinct move-selection personalities), a mixed-node progression path, and an economy where even losing pays XP.

## Core Features (v1)

- **The Path** — 3 chapters of mixed nodes: character bot matches ⚔, tactics puzzles 🧩, timed drills ⏱, and chapter trophies 🏆. Stars for accuracy, unlock as you go.
- **9 personality bots** — from Rookie Ryan (hangs pieces, loves chaos) to The Grandmaster (the engine at full strength). Each is a scoring/sampling filter over MultiPV candidates — they play *differently*, not just harder.
- **Pass & Play** — two players, one device, board flip with privacy interstitial.
- **Daily Puzzles** — 5/day from the Lichess puzzle DB (CC0), streaks, Perfect Day bonuses.
- **Practice + coach** — free play vs any unlocked bot with move feedback from Pathy, the knight mascot.
- **XP & coins** — XP is permanent progression (never purchasable), coins are spendables. Losses always earn something. No energy system, ever.
- **Post-game reports** — accuracy %, best move, biggest mistake, board review scrubber.

**Design language:** "Daylight Kingdom" — bright Duolingo-style game energy with a royal purple + gold chess identity, classic tournament-green board, chunky 3D buttons, celebratory reward moments.

## Documentation

| Doc | Purpose |
|---|---|
| [`knightpath-prd.md`](knightpath-prd.md) | Product requirements v1.2 — features, bot configs, economy, UI/UX spec, architecture, 10-week plan |
| [`knightpath-asset-implementation-guide.md`](knightpath-asset-implementation-guide.md) | The three-bucket model (pictures vs drawn in code), ~75-asset inventory, generation pipeline |
| [`knightpath-stitch-prompts.md`](knightpath-stitch-prompts.md) | Design-tool prompt pack used to produce the screen mockups |
| [`knightpath-cursor-prompts.md`](knightpath-cursor-prompts.md) | Phased implementation prompts + `.cursorrules` for the agent-assisted build |
| `design-refs/` | Approved screen mockups (Home, Path, Game, Victory, Puzzles, etc.) |

## Tech Stack

| Layer | Choice |
|---|---|
| UI | SwiftUI, iOS 17+, MVVM + `@Observable` |
| Chess rules | [ChessKit](https://github.com/chesskit-app/chesskit-swift) — never hand-rolled |
| Engine | Our own, in `KnightPath/Packages/KnightEngine`. It has its own fast move generator for thinking; ChessKit checks every move that's played |
| Persistence | SwiftData (offline-first, no backend in v1) |
| Puzzles | 248 bundled puzzles from the Lichess puzzle database (CC0) |
| Animation | Drawn in SwiftUI: confetti, stars, flame, trail, ribbons |

## Roadmap

- [x] PRD, design system, screen mockups, asset plan
- [x] **Phase 0** — Design system components + ChessKit board (two-human legal game)
- [x] **Phase 1** — Engine + 9 personality bots + hints/accuracy
- [x] **Phase 2** — Path map, drills, economy, post-game reports
- [x] **Phase 3** — Pass & Play, Daily Puzzles, onboarding, Home, Profile
- [ ] **Phase 4** — Polish, accessibility, performance, TestFlight
- [ ] v1.5 — Boss Battles (rule-twisted matches), cosmetics store
- [ ] v2 — Learning curriculum, CloudKit sync, online async multiplayer

## Credits

- Puzzle data: [Lichess puzzle database](https://database.lichess.org/#puzzles) (CC0)
- Rules library: ChessKit (Swift)

---

*KnightPath is an indie project currently in active development.*
