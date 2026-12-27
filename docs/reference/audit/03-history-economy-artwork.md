# 3. History, economy, and artwork

Labels: **Inspected**, **Existing**, **Proposed**, **Unverified**.

## 3.1 Saved models (**Inspected**)

### `PlayerProgress` (one JSON document in SwiftData `PlayerProfile`)

Kept: XP, level, coins, games played, wins, puzzles solved, last 12 bot-game accuracies, path stars, beaten bots, badges, daily puzzle state, chess level, solved puzzle IDs, missed puzzle IDs (max 60), in-progress puzzle stops and drills, boss stars, streak news, puzzle-run place, Pass & Play names, Basics progress, coach toggle, player name and avatar, settings, board theme.

Decoder fills defaults for missing keys, so old saves still open.

### `GameHistory` / `PlayedGame` (**Existing**, on `main`)

Separate SwiftData store `KnightPathHistory`, so a history fault cannot rewrite stars and coins.

Each row: id, date, encoded `GameSummary`, encoded `GameRecord.Details`.

`GameSummary`: date, mode, rival id/name/art, Pass & Play setup, player color, ending, half-move count, hints used, accuracy, stars.

`Details`: optional start FEN, boss rule, move limit, every UCI move, player `MoveReview`s.

Cap: **300** games. Oldest drop off. Same id is stored once. Abandoned and unstarted games are not kept. Games with fewer than 2 half-moves are not kept.

Pass & Play games are kept with names and moves, **no reviews**.

### `SavedGame` (unfinished only)

Moves, hints, extra bought hints, reviews, clock seconds, flip, Pass & Play setup. Cleared when the game ends.

## 3.2 What is retained vs discarded

| Fact | Unfinished save | Finished history | Profile | Before history existed | Now, with history |
|---|---|---|---|---|---|
| Complete move list | Yes | Yes | No | Discarded | Kept |
| Start FEN | Via boss id | Yes, if not the usual setup | No | Discarded | Kept for bosses |
| FEN of each reviewed move | In reviews | In reviews | No | Discarded | Kept |
| Move evaluations | Reviews | Reviews | Only last 12 game accuracies | Discarded | Kept |
| Best alternatives | `bestUCI` + `bestLine` | Same | No | Discarded | Kept |
| Mistake reasons | Recomputed | Recomputed from stored review | No | Lost with the match | Recomputable |
| Accuracy | Live | Per game | Last 12 | Profile keeps the rolling 12 | Both |
| Player color | Yes | Yes | No | Discarded | Kept |
| Opponent | Yes | Yes | Beaten set only | Discarded | Kept |
| Game mode | Yes | Yes | Counts only | Discarded | Kept |
| Result and date | Partial | Yes | gamesPlayed / wins | Counts only | Kept |
| Hint usage | Yes | `hintsUsed` | No | Discarded | Kept. Bought extra hints are **not** a separate history field |
| Time controls | Pass & Play seconds | **No** | Last Pass & Play setup | Discarded | Clock minutes live on setup; seconds used are not copied into history |
| Puzzle attempts | Current stop/run/day | No dated log | Solved set + missed pile | Day resets | Still no dated attempt log |
| Drill attempts | In-progress place | No | Stars on the stop | Place cleared on finish | Still no drill history |

The Plus brief said history is the first dependency. Locally, that dependency is **already built** on `main`. What is still missing for Plus is a mistake index, dated puzzle attempts, and a decision about the 300-game cap. Games finished before `35aa1af` cannot be reconstructed.

## 3.3 Backward-compatible storage proposal (**Proposed**)

Keep the current split:

1. `PlayerProgress` stays a single document. New fields optional, defaulted, same pattern as today.
2. `GameHistory` stays a separate store. Do not fold 300 games into the profile blob.
3. Add a third small store or a field on each history row for **training items**:
   - mistake id, game id, date, rival, FEN, played UCI, best UCI, explainer kind, due date, successes
   - copying the FEN means a trainer item can survive game deletion if that is desired
4. Add a dated activity log for weekly reports: puzzle id, theme, first-try flag, day. Without this, weekly puzzle sentences cannot be honest.
5. Raise or keep the 300 cap only after measuring. Insights that need a year of games cannot use a 300-game window without saying so.

Migration: existing installs get an empty history. Games finished before this build cannot be reconstructed. Say that in the empty state.

## 3.4 Storage estimates (**Inspected** measurement of JSON shaped like the saved records)

Python `json.dumps` of the same shape as `GameHistoryTests.testALongGameStaysSmall`:

| Shape | Details + summary |
|---|---|
| Typical ~30 player moves, short lines | ≈ 9.3 KB |
| Long fixture: 40 reviews, 8-ply lines, 80 half-moves | ≈ 15.6 KB (test asserts details &lt; 25 KB) |

| Games kept | Typical | Long |
|---|---|---|
| 100 | ≈ 0.9 MB | ≈ 1.6 MB |
| 300 (current cap) | ≈ 2.8 MB | ≈ 4.7 MB |
| 1,000 | ≈ 9.3 MB | ≈ 15.6 MB |
| 10,000 | ≈ 93 MB | ≈ 156 MB |

Swift `JSONEncoder` sizes will differ slightly. The order of magnitude is what matters.

Recommendation: keep full reviews for recent games; if the cap rises past a few hundred, store older games as summary + moves and drop long engine lines. 10,000 full reviews is a poor default for a phone.

Deleting the app deletes history. An iPhone backup includes it. There is no CloudKit in this tree.

## 3.5 Economy (**Inspected**)

### Sources

| Source | XP | Coins | Notes |
|---|---|---|---|
| Start | 0 | 100 | `PlayerProgress.coins = 100` |
| Path first win | 100 × tier | 50 × tier | Tiers: Ryan 1, Fiona 2, Greg 2, King 3, Gwen 3, Tara 4, Sofia 4, Eli 5, Grandmaster 6 |
| Path loss | 25 × tier | 10 | Unlimited. No energy |
| Accuracy ≥ 85% on first win | +50 | +25 | First win only |
| No hints on first win | +25 | +10 | First win only |
| Path replay win | 20 | 15 | After the rival is beaten |
| First win of the day | +50 | +25 | Path or boss |
| Boss first win | Clock 400 / Hoarder 600 | Clock 200 / Hoarder 300 | Prize once |
| Boss later win | 20 | 15 | |
| Boss loss | 25 × tier | 10 | Clock tier 3, Hoarder tier 4 |
| Puzzle first solve | 10 | 5 | Repeat solves pay 0 |
| Path puzzle stop, first clear | 10 × count | 5 × count | Six stops × 3 puzzles |
| Drill first clear | 30 | 20 | Three drills |
| Trophy first clear | 150 | 100 | Three trophies |
| Perfect day | +50 | +50 | 5/5 with no miss |
| Streak 7 / 30 / 100 | badge at 7 and 30 | 100 / 500 / 2000 | |
| Basics, sparring, Pass & Play, resign | 0 | 0 | Resign after 10 player moves still counts in games/accuracy |

### Uses today

| Use | Cost |
|---|---|
| Extra hint in a path or boss game | 20 coins. 3 free hints per game. Practice hints are free |
| Streak freeze | 50 coins |

No shop, no cosmetic spend, no paid coin packs.

Stars: path/boss stars are Win / No hints / No blunders. They are not currency.

XP: levels 1–50. Cannot be bought. Titles come from level only.

Badges (8): First Victory, 7-Day Streak, Chapter 1, Tactical Master (beat Tara), Puzzle Solver (50), Arena Warrior (25 wins), Streak Legend (30), Endgame Expert (beat Eli). Earned only.

### First-time completion, calculated from `RewardCalculator` + `PathData` + `BossRoster`

Path only, no accuracy or no-hint bonuses:

- Bot first wins: 50+100+100+150+150+200+200+250+300 = **1,500**
- Puzzle stops: 6 × 3 × 5 = **90**
- Drills: 3 × 20 = **60**
- Trophies: 3 × 100 = **300**
- Path total: **1,950** plus the starting 100

Both bosses: **+500**. Path + bosses first time, no bonuses: **2,450** earned, **2,550** with the start.

All nine path accuracy and no-hint bonuses: **+315**. Path + bosses with those bonuses: **2,765** earned.

First-win-of-day and streak milestones sit on top and depend on calendar days.

The 26 December feature proposal quoted 1,935 / 2,250 for the path. The figures above are recomputed from current code. Use the code figures.

### Realistic earnings (**Proposed** player sketches, using inspected payouts)

| Player | Sketch | Coins |
|---|---|---|
| New, first session | Start 100 + a few path stops | ~150–400 |
| Casual | Finish 5 daily puzzles most days (25), sometimes a win | ~25–50 / day, plus path progress |
| Frequent | Perfect day + first win (100) most days | ~100 / day, plus 100 at day 7 |
| Campaign complete | Path + bosses + bonuses | ~2,500–3,000 before daily play |
| After the catalog | 735 puzzles already solved pay 0. Daily 5 still pay. Replay wins pay 15. Losses pay 10 |

### Farming (**Inspected** rules, **Proposed** risk)

- Path or boss **losses pay 10 coins** with no daily cap. A player can lose on purpose.
- Replay wins pay 15, plus 25 on the first win of the day.
- Practice and Pass & Play cannot be farmed for coins.
- Extra puzzles pay only on first solve, so the 735 catalog is finite.

If a shop arrives, loss-farming matters. Options: daily loss-pay cap, or cosmetics priced against honest daily income rather than grind.

### Cosmetic prices (**Proposed**, not balanced against live players)

The Plus brief’s coin table (hint 20, freeze 50, avatar 200–300, board 500, frame 800, victory 1,200) is in the same range as the 26 December proposal (avatar 200–300, board 400–600, frame 800–1,000).

A full collection of four boards, six avatars, and two frames at those prices is several thousand coins: the campaign plus a few weeks of good days. That matches “first item after two or three rivals” only if the first item is ~200–400.

**Do not lock prices until real saves show coin balances.** The 26 December proposal already said that.

Keep three buckets, as the brief asks: earned, coin, Plus. No loot boxes. No paid coin packs in the first Plus version. Nothing sold should make chess easier. Hints already cost coins; that is existing, and it already caps stars.

## 3.6 Artwork and customization (**Inspected**)

### What exists

**Characters.** Nine rivals × neutral / taunt / defeated. Two bosses × **neutral only** (`bot-the-clock-neutral`, `bot-the-hoarder-neutral`). Taunt and defeated boss pictures are still missing; until they exist, those moods need a fallback.

**Pathy.** `pathy-cheer`, `pathy-teach`, `pathy-think`, `pathy-wave`, `pathy-wince`.

**Hero.** `hero-face`, `hero-point`, `hero-scepter`, `hero-celebrate`. Unused: `hero-sword`, `hero-staff`.

**Avatars.** Eight, all from existing pictures: young knight (`hero-face`), Pathy (`pathy-cheer`), and the six white pieces on colored circles. No premium avatars.

**Boards.** Four themes, all free: Meadow, Royal, Walnut, Ocean. Colors in `KPColor`. Drawn in SwiftUI `BoardSquares`. No board textures.

**Pieces.** Image-based PNGs, not vectors, not drawn in code. Twelve files `piece-w-*` / `piece-b-*`, plus `king-white` / `king-black`. White knight measured **400×400**. `BoardView` draws `PieceImage` from those assets. Recolor in SwiftUI is the wrong tool: pieces are painted art. A new set needs 12 new pictures, same camera, readable at 44 pt on every board color.

**Frames.** None. The level ring is a progress stroke, not a cosmetic frame.

**Badges.** Four painted (`first-victory`, `7streak`, `ch1`, `blank`). The other four stamp a symbol on the blank badge.

**Icons.** Coin, star, freeze, puzzles, practice, pass-play, boss, trophy, trophy-shield, chest (chest unused), logo.

**Animations / victory.** SwiftUI confetti and star reveal. No premium victory effect. No Lottie in the app, and project rules forbid adding Lottie.

**Plus badge, purchase art.** None.

### What can be done without new paintings

- Extra board themes: two colors each, plus a contrast check against pieces and hint colors.
- Profile frames: SwiftUI rings, if the look can stay in the Daylight Kingdom language. Painted frames would be Bucket A.
- Victory effects: more SwiftUI particles, still respecting Reduce Motion.
- Plus lock marks: SF Symbol lock, already used on badges.
- Recolor of current pieces: not recommended. They are shaded illustrations.

### Additional artwork for the Plus brief (**Proposed** inventory)

Follow the asset guide: PNG, transparent, no text in the image, generate large and scale down. Sizes below are @3x targets unless noted. Current pieces at 400 px are already smaller than the guide’s 600 px piece target.

| Item | Count | Filename pattern | Size | Format | Bucket |
|---|---|---|---|---|---|
| Premium boards | 6 | none if color-only: `midnight`, `candy`, `marble`, `forest`, plus two more names | n/a | SwiftUI colors | B, unless a textured board is chosen |
| Premium piece sets | 4 × 12 | `piece-{set}-w-king` … `piece-{set}-b-pawn` | 600×600 | PNG | A |
| Premium avatars | 8 | `avatar-{name}` | 750×750 | PNG | A |
| Premium frames | 5 | `frame-{name}` if painted; otherwise code | 450×450 if painted | PNG or SwiftUI | A or B |
| Victory effects | 3 | none if SwiftUI | n/a | SwiftUI | B. Project rules: no Lottie |
| Plus badge | 1 | `badge-plus` | 450×450 | PNG | A |
| Plus purchase illustration | 1 | `plus-hero` or Pathy pose | 1050×1050 | PNG | A |
| Boss taunt / defeated still missing | 4 | `bot-the-clock-taunt`, `bot-the-clock-defeated`, `bot-the-hoarder-taunt`, `bot-the-hoarder-defeated` | ~480–660 px tall, waist-up | PNG | A. Needed for 1.0 polish even without Plus |

Preview rule from the brief: every paid or Plus cosmetic must be previewable on a real board or profile before purchase. Boards and pieces need the live board, not a flat swatch alone.

`icon-chest`, `hero-sword`, and `hero-staff` are unused today and could be resized for a shop, as the artwork inventory already notes.

## 3.7 Privacy copy that Plus would change (**Inspected**)

Settings → Privacy currently says: no account, no ads, no tracking; nothing is sent anywhere; progress and the last 300 games stay on the phone.

The draft `docs/release/privacy-policy.md` goes further: the app “never connects to the internet.”

StoreKit talks to Apple. Privacy text, the App Store privacy label, the in-app Privacy sheet, and the “nothing leaves the phone” line in the 26 December proposal all need a rewrite before Plus ships. Game data can still stay on device.
