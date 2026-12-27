# ♞ KnightPath

**A gamified chess adventure for iOS.** Battle character opponents along a winding path, earn XP and coins, keep your puzzle streak alive, and climb from your first move to club-level play — chess that feels like a modern mobile game, not a desktop tool.

> *Every move writes your story.*

**Status:** Version 1.0, release candidate. See [`KnightPath/STATUS.md`](KnightPath/STATUS.md)
**Platform:** iOS 17+ · SwiftUI

---

## Why KnightPath

App Store chess splits into two camps: serious rating-driven tools (chess.com, Lichess) and dated, abandoned apps. Nobody owns "chess as a fun mobile game." Duolingo Chess proved the demand — it became their fastest-growing course — but its single coach bot is a known weak spot: it either blunders carelessly or crushes you.

KnightPath's answer: **opponents that feel human at every level.** Nine personality bots (one engine of our own, nine distinct move-selection personalities), a mixed-node progression path, and an economy where even losing pays XP.

## Core Features (v1)

- **Chess Basics** — twelve short lessons on one board, from how a pawn moves to a first checkmate. Unlimited tries, free, and skippable for anyone who already plays.
- **A first match with help** — Pathy stands beside a new player against Rookie Ryan and explains the rules and the dangers, never the best move.
- **The Path** — 3 chapters of mixed nodes: character bot matches ⚔, tactics puzzles 🧩, timed drills ⏱, and chapter trophies 🏆. Stars for accuracy, unlock as you go.
- **9 personality bots** — from Rookie Ryan (hangs pieces, loves chaos) to The Grandmaster (the engine at full strength). Each is a scoring/sampling filter over MultiPV candidates — they play *differently*, not just harder.
- **Pass & Play** — two players, one device, optional clock, and a board that turns for each player.
- **Boss Battles** — The Clock (win within 40 moves) and The Hoarder (an extra knight).
- **Game History** — the last 300 finished games, to replay, review and try again.
- **Your own look** — a name and one of eight pictures.
- **Daily Puzzles** — 5/day from the Lichess puzzle DB (CC0), streaks, Perfect Day bonuses.
- **Practice + coach** — free play vs any unlocked bot with move feedback from Pathy, the knight mascot.
- **XP & coins** — XP is permanent progression (never purchasable), coins are spendables. Losses always earn something. No energy system, ever.
- **Post-game reports** — accuracy %, best move, biggest mistake, and a review that says in plain words what went wrong and what the better move does.

**Design language:** "Daylight Kingdom" — bright Duolingo-style game energy with a royal purple + gold chess identity, classic tournament-green board, chunky 3D buttons, celebratory reward moments.

## Documentation

| Doc | Purpose |
|---|---|
| [`docs/knightpath-prd.md`](docs/knightpath-prd.md) | Product requirements v1.2 — features, bot configs, economy, UI/UX spec, architecture, 10-week plan |
| [`docs/knightpath-asset-implementation-guide.md`](docs/knightpath-asset-implementation-guide.md) | The three-bucket model (pictures vs drawn in code), ~75-asset inventory, generation pipeline |
| [`docs/knightpath-stitch-prompts.md`](docs/knightpath-stitch-prompts.md) | Design-tool prompt pack used to produce the screen mockups |
| [`docs/design-refs/`](docs/design-refs) | Approved screen mockups (Home, Path, Game, Victory, Puzzles, etc.) |
| [`docs/release/`](docs/release) | Version 1.0: readiness report, store text, privacy audit, checklist, screenshots |
| [`docs/history/`](docs/history) | Notes from earlier build phases, kept as history |

## Tech Stack

| Layer | Choice |
|---|---|
| UI | SwiftUI, iOS 17+, MVVM + `@Observable` |
| Chess rules | [ChessKit](https://github.com/chesskit-app/chesskit-swift) — never hand-rolled |
| Engine | Our own, in `KnightPath/Packages/KnightEngine`. It has its own fast move generator for thinking; ChessKit checks every move that's played |
| Persistence | SwiftData (offline-first, no backend in v1) |
| Puzzles | 735 bundled puzzles from the Lichess puzzle database (CC0) |
| Animation | Drawn in SwiftUI: confetti, stars, flame, trail, ribbons |

## Roadmap

- [x] PRD, design system, screen mockups, asset plan
- [x] **Phase 0** — Design system components + ChessKit board (two-human legal game)
- [x] **Phase 1** — Engine + 9 personality bots + hints/accuracy
- [x] **Phase 2** — Path map, drills, economy, post-game reports
- [x] **Phase 3** — Pass & Play, Daily Puzzles, onboarding, Home, Profile
- [x] Chess Basics, a coached first match, and mistakes explained in words
- [x] Boss Battles, Game History, player name and picture
- [ ] **Phase 4** — Test on real iPhones, TestFlight, App Store
- [ ] Later — more bosses, cosmetics store
- [ ] v2 — CloudKit sync, online async multiplayer

## Credits

- Puzzle data: [Lichess puzzle database](https://database.lichess.org/#puzzles) (CC0)
- Rules library: ChessKit (Swift)

---

*KnightPath is an indie project currently in active development.*
