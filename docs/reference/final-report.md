# KnightPath final report

**Date:** 27 December 2026  
**Scope:** review only. No app code was changed for this report.  
**Source of truth:** the current app on `main`, commit `35aa1af`. Local `main` and GitHub `origin/main` match.  
**What was checked:** SwiftUI screens, docs, simulator captures on KP-SE and KP-Max, and the 232 logic tests.

## Verdict

KnightPath 1.0 is a complete free chess app. It is not ready to ship.

Lessons, a 20-stop Path, nine rivals, two bosses, 735 puzzles, reviews, history, and a local name are all in the phone. The pages share one Daylight Kingdom look. The first-run flow is still crowded, Settings sits in two places, and a few real bugs can lose a save or leave Basics unfinished. App Store upload has not started.

| Question | Answer |
|---|---|
| Is the game built? | Yes. 1.0 play, learn, puzzles, and progress are in the app. |
| Do the pages share one look? | Yes. White, lavender, purple, gold, rounded type. |
| Does first-run flow make sense? | The lesson card is clear. Home still piles puzzles and sparring under it. |
| Does the Pathy bar make sense? | Most lines do. Pawn, Taking and Guarding, and Checkmate trip a beginner. |
| Is Settings in the right place? | Profile is the right door. Home also shows the same gear. |
| Can 1.0 ship today? | Not yet. Fix the flow bugs, then do the release chores. |

## Git

| Item | Value |
|---|---|
| Branch | `main` |
| HEAD and `origin/main` | `35aa1af` |
| Bundle | `com.knightpath.app`, version 1.0, build 1 |
| Remote left alone | `origin/claude/project-thread-mp8yo1` |
| Uncommitted | Docs rewrite, `DEVELOPMENT_TEAM`, confetti stop, demo names, history timing test, `Package.resolved` |

## What KnightPath is today

An offline iPhone chess game, iOS 17+, SwiftUI, four tabs: Home, Path, Puzzles, Profile. ChessKit checks every played move. The engine is KnightEngine, written for this app. Progress, history, and unfinished games stay on the phone. No account, no ads, no purchases.

## What is implemented

| Area | What the app does |
|---|---|
| Chess Basics | 12 lessons, free, skippable, no coins. Opens after I'm new. |
| Path | 3 chapters, 20 stops: matches, puzzles, drills, trophies. |
| Rivals | Ryan through Grandmaster. Each picks among engine moves in its own way. |
| Bosses | The Clock: mate within 40 player moves. The Hoarder: extra knight. |
| First match | Pathy coaches against Ryan. He never names the best move. |
| Review | Best move, biggest mistake, Try again. Works from history. |
| Daily puzzles | Five a day, streak, freeze, Perfect Day. 735 Lichess puzzles, CC0. |
| Sparring | Unlocked rivals, free hints, take-backs. Does not pay. |
| Pass and Play | Two people, one phone, optional clock, board that can turn. |
| Saves | Unfinished path, sparring, boss, and Pass and Play games save after every move. |
| History | Last 300 finished games. Replay, review, delete. |
| Identity | Optional name, 8 pictures, 4 free board themes. |
| Economy | XP, levels 1 to 50, coins, stars, 8 badges. Coins buy hints (20) and freezes (50). |
| Settings | Level, Basics, rules, intro replay, sound, haptics, theme, eval bar, taunts, about, privacy. |

### Architecture

| Layer | Current code |
|---|---|
| UI | SwiftUI, MVVM, `@Observable`. No `ObservableObject`. |
| Rules | ChessKit 0.17.0 for every played move. |
| Engine | `Packages/KnightEngine`. Own generator while thinking. Tests compare the two. |
| Board mutation | `GameViewModel.apply(_:)` is the only entry. |
| Progress | SwiftData `PlayerProfile`. One JSON document. |
| History | Separate `KnightPathHistory.store`, last 300 games. |
| Unfinished games | `UserDefaults` via `GameShelf`. One save per mode. |
| Effects | SwiftUI confetti and stars. No Lottie. |
| Network | None. Offline only. |

### Not in the current build

| Gap | Note |
|---|---|
| Boss taunt and defeated art | Falls back to each boss's own neutral picture |
| Shop, frames, piece sets | Coins buy only hints and freezes |
| Free-piece lesson | Most common chance in measured games |
| Phoenix and Fog bosses | Names only |
| StoreKit, reminders, iCloud, online play | Not started |
| iPad layout | Phone layout is used |

## Screens and flow

First open is splash, two onboarding pages, then a chess-level question. I'm new opens Chess Basics. Everyone else lands on Home and meets the rival their path starts with. After that the four tabs split the jobs: what to play now, the campaign, daily puzzles, and progress.

| Page | User sense | Look | Main note |
|---|---|---|---|
| Splash | Clear | Same brand | Title uses a raw 62 pt font, not `kpText` |
| Onboarding | Clear | Same brand | Replay from Settings never turns Basics back on |
| Chess Basics | Clear lessons | Same board and Pathy | Skip on the last step leaves the lesson unfinished |
| Home | Clear next step | Same cards and type | New player still sees puzzles and sparring. SE hides Boss Battles. |
| Path | Clear trail | Same brand, map is its own layout | Locked stops explain themselves |
| Opponent card | Clear | Same brand | Challenge, resume, and Not yet are obvious |
| Puzzles | Mostly clear | Same brand | Week checks mean streak kept, not all five dailies |
| Profile | Clear | Same brand | Empty name shows Knight Errant. Same gear as Home. |
| Settings | Clear | Same sheets and rows | Level and intro replay can leave Basics off |
| Spar / Pass and Play / Bosses | Clear | Same brand | Boss taunt and defeat art still missing |
| Game / puzzle / drill | Clear | Same board and tools | SE squares land just under 44 pt |
| Victory / history | Clear | Same brand | 700 ms wait after the last move |

### Visual style

What already matches:

- Same purple primary buttons, white cards, lavender fills, and gold reward cards on every tab.
- Same rounded type, chunky press, and tab bar.
- Characters, Pathy, and pieces look like one art set.
- Game, puzzle, drill, and Basics all use the same board, coordinates, and Pathy bubble.

Where the look drifts:

- Home, Path, and Puzzles use different top chrome on purpose. Home and Path share the avatar header. Puzzles and Profile have their own titles.
- Feature views still hardcode hex: Home hero card, daily dots, Path stop tiles, Profile badges, Perfect Day gold, Pass and Play cards.
- Splash title bypasses the type tokens.
- The Clock and The Hoarder only have a neutral picture, so boss moods fall back to that same face.

### Page notes

**First open.** Splash is a clean brand beat. Onboarding is two pages and one question, which is the right length. Level rows say where the Path starts. Someone who picks I'm new is sent into Basics. That is the right first job. Closing the lesson lands on Home with Start Learning and Skip to Ryan. Replay the introduction from Settings is useful. Choosing I'm new later does not turn Basics back on.

**Home, Path, opponent card.** Home answers what to play next. The big card is the right first job. Under it, Daily Puzzles and three play rows appear even before the first lesson is done. On iPhone SE, Boss Battles sits under the tab bar. Pro Max shows all three ways to play. A taller rival card on SE also clips Pass and Play. Path is the strongest screen. The current stop, stars, and locked notice all read clearly. Pressing a rival opens a card with weakness, stars, and pay before the game starts.

**Puzzles, Profile, Settings.** Puzzles puts streak, today's five, Perfect Day, missed puzzles, and themes in a sensible order. The week strip is easy to misread as daily-puzzle completion. Profile shows journey, stats, history, and badges without clutter. With no name, Profile shows Knight Errant. The board correctly says You. Settings is grouped well: chess, sound, board, about. Chess level copy is honest that stars and coins stay. The gear is also on Home.

**Play screens.** Rival games, puzzles, drills, and Pass and Play all feel like the same table: board, tools, Pathy or a clock. Hint, flip, move list, and menu are easy to find. Victory is celebratory and useful: stars, pay, best move, biggest mistake. The board sits still for 700 ms, then the report opens. History is readable. Draws, timeouts, and Pass and Play results are named in plain words.

## After onboarding: the teaching screens

I'm new opens Chess Basics at The Board. Each lesson was opened on KP-SE, and the Pathy bar under the board was read on the live screen. The layout works: Pathy on the left, one speech bubble, then Show Me, Start Over, and Skip. On a piece lesson, Watch Again appears after the demo. During the demo the bar says "Watch me first, then it's your turn."

| Lesson | First Pathy line on screen | Does it make sense? |
|---|---|---|
| 1 The Board | Hi, I'm Pathy! This is a chessboard, and you play White, at the bottom. Press any of your pieces. | Clear first job |
| 2 The Pawn | Pawns walk straight ahead, one square at a time. On its first move a pawn may take two. Walk to the star. | Take two sounds like a capture |
| 3 The Rook | Rooks slide in straight lines, up, down or sideways, as far as they like. Collect both stars. | Clear |
| 4 The Bishop | Bishops slide too, but only diagonally. Collect both stars. | Clear |
| 5 The Knight | Knights move in an L: two squares one way, then one to the side. Collect both stars. | Clear |
| 6 The Queen | The queen moves like a rook and a bishop in one: any straight line, any diagonal. Collect the stars. | Clear |
| 7 The King | The king steps one square at a time, in any direction. Walk him to the star. | Clear |
| 8 Taking and Guarding | A pawn is worth 1, a knight or bishop 3, a rook 5 and a queen 9. Your rook can take two pieces. Pick the bigger one. | Too much in one breath |
| 9 Check! | Attacking the king is called check. Give check with your rook. | Clear |
| 10 Checkmate | Check with no way out is checkmate, and it wins. Bring your queen right up to the king. Yours will guard her. | Last sentence is vague |
| 11 A Little Match | A small game to try it all. You have far more pieces. Take what's free, then trap the king. Ask me any time. | Clear |
| 12 Meet Ryan | Every real game starts like this. Open with a middle pawn, two squares. It makes room for your other pieces. | Clear |

Lines that work:

- The Board tells a beginner where they sit and what to press.
- Rook, bishop, knight, queen, and king each name the move and the star job.
- Check and Meet Ryan say the idea, then the action.

Lines that trip a beginner:

- Pawn: may take two. In chess, take means capture. A new player can think the pawn captures two squares ahead.
- Taking and Guarding opens with five piece values before the actual job.
- Checkmate: Yours will guard her. A beginner may not know why that matters.
- Collect both stars never says the piece has to land on the star.

## Settings in two places

Home shows a gear in the top-right header. Profile shows the same gear in the top-right of the KnightPath title. Both open the same Settings sheet. Path and Puzzles have no gear. One Settings door is enough, and Profile is the natural place for it.

## What makes the first-run flow crowded

| Screen | What a new player sees | Why it is hard |
|---|---|---|
| Home after closing Basics | Start Learning, then puzzles, spar, Pass and Play, bosses | Too many jobs before the first lesson is done |
| Home on iPhone SE | Boss Battles sits under the tab bar | The third play row is hidden |
| Home and Profile | Two identical gears | Settings looks like two different features |
| Basics | Skip is always on the tool row | The teaching is easy to leave before it explains |
| Daily Puzzles on day one | 5 left, before any lesson | A puzzle assumes piece moves the player may not know |

## Flow bugs in the code

| Severity | Issue | What a player hits |
|---|---|---|
| High | Abandon and start new | The replacement dialog calls `router.begin` without clearing the old save. A new bot game only writes a save after two half-moves, so the old unfinished game can come back. |
| High | Skip last Basics step | Skip on the last step of a lesson opens the next lesson and never calls `finishBasics`. The lesson stays unfinished. |
| High | I'm new after replay | Replaying the introduction or changing level to I'm new does not set `basics.isActive`. Home will not offer the lessons again. |
| Medium | Silent save fallback | If the on-disk store fails, progress and history fall back to memory with no warning. A later launch looks like a wipe. |

## UX issues

| Where | What happens |
|---|---|
| SE Home | Boss Battles needs a scroll. A taller rival card also clips Pass and Play. Pro Max shows all three ways to play. |
| SE board | Game padding 5+9 and puzzle padding 6+10 leave squares about 43 pt. The rule is 44 pt. |
| Streak week | A check means the day counted for the streak. Solving one daily puzzle does not check the day. |
| 1-day streak | If a 1-day streak ends, Home shows no news card. Longer streaks do. |
| Basics after Ryan | Home hides remaining Basics once Ryan is beaten, even if lessons are still open. |
| Clock rule | The card says 40 moves. The counter uses the player's moves only. |
| Profile name | With no name, Profile shows Knight Errant. The board correctly says You. |
| Game end | The board sits still for 700 ms, then the report opens. Resign, draw, and timeout use the checkmate haptic. |
| Hardcoded hex | Home, Path, Puzzles, Profile, and Pass and Play still paint feature colors outside DesignSystem tokens. |

### Access and motion

Board squares speak coordinates and pieces. Reduce Motion is handled on shake, confetti, and path glow. Capture fade, onboarding page slide, speech-bubble pop, and the avatar ring fill still animate. Coordinates stay 11 pt and do not grow with Dynamic Type. The app caps type at accessibility1.

## Engine, history, and coins

Live games search at depth 14 for 600 ms. Each player move stores a review: FEN, best move, winning chance, reply line, best line. Explanations are recomputed and must be true of the board.

| Capability | Status |
|---|---|
| Eval, best move, win chance, accuracy | Built |
| Mistakes, blunders, missed mates | Built |
| Hanging pieces, forks in games | Partial, verified cases |
| Pins, skewers, discoveries in games | Not a game label |
| Puzzle themes including pin and skewer | Built |
| Dated puzzle attempts | Missing |

Puzzle-mistake sample: 470 explained mistakes in tests. 31 of 470 (6.6%) fell back to win-chance only. The test requires fallback under 15%.

Safe coaching lines today:

- You left a piece where it could be taken.
- You allowed a double attack.
- You missed mate, or allowed mate.

Pin and skewer names wait for a tested classifier.

### What is saved after a game

| Fact | Where it lives |
|---|---|
| Moves, rival, color, result, date | Finished history |
| Reviews, best move, FEN, lines | Bot games in history |
| Pass and Play | Moves only, no review |
| Unfinished games | One save per mode, after every move |
| Profile accuracy | Last 12 games |
| History cap | 300 games, about 3 to 5 MB |

A full 300-game history opened in 8 ms on this Mac when the tests were last run.

### Coins

| Item | Value |
|---|---|
| Starting coins | 100 |
| Path first clear, no bonuses | 1,950 |
| Path plus both bosses, no bonuses | 2,450 |
| Extra hint | 20 coins |
| Streak freeze | 50 coins |
| Cosmetics | None yet |

From `RewardCalculator`, `PathData`, and `BossRoster`. Accuracy and no-hint bonuses add 315 more on nine first wins. Daily play is extra.

Losses pay 10 coins with no cap. A shop priced against honest daily income can be farmed by losing on purpose. Practice and Pass and Play do not pay. Resigning never pays. Match stars are Win, No hints, No blunders.

### Rival win rates after the 26 December retune

Beginner plus casual win rate, percent. Source: [gameplay-audit.md](gameplay-audit.md). 28 games per rival against Maia beginner and casual. A single pairing can be off by about 25 points. No real person has played these games.

| Rival | Win rate |
|---|---|
| Ryan | 89% |
| Fiona | 89% |
| Greg | 71% |
| Castle King | 64% |
| Gwen | 46% |
| Tara | 46% |
| Sofia | 36% |
| Eli | 29% |
| Grandmaster | 14% |

## Pending for the App Store

Nothing has been uploaded. Listing draft: KnightPath: Learn Chess, free, no purchases, Data Not Collected, age 4+. Store steps are in [App Store](../release/app-store.md). Open chores are in [Pending for release](../pending-release.md).

| Must do | Why |
|---|---|
| Device checklist on a real iPhone | Sound, heat, thumb, interruptions |
| Watch two or three beginners | Only a person can show whether it teaches |
| Listen to the sound mix | Simulator is not enough |
| Confirm artwork rights | Repo does not record the AI tool or plan |
| Privacy and support URLs | Drafts still have name, date, and email gaps |
| Eight screenshots, 1320 x 2868 | Not in the repo |
| Apple membership, archive, TestFlight | No upload yet |
| Trademark search for KnightPath | None recorded |

### Art still missing for 1.0 polish

| File | Pose |
|---|---|
| `bot-the-clock-taunt` | Finger tapping the clock glass |
| `bot-the-clock-defeated` | Monocle popping off |
| `bot-the-hoarder-taunt` | Holds one ivory knight |
| `bot-the-hoarder-defeated` | Pockets empty |

Nine rivals already have three moods. Pieces are 400 px PNGs. Boards are SwiftUI colors. Unused catalog pictures: `icon-chest`, `hero-sword`, `hero-staff`, `ghost-king`, `ghost-darkqueen`.

Shop, Plus, more bosses, reminders, and iCloud are later work. Stop a 1.0 release only for a crash, lost progress, a stuck match, or a wrong chess rule.

### Privacy today

No network code. No StoreKit. Privacy manifest declares no tracking and UserDefaults reason CA92.1. Encryption flag is NO. ChessKit is MIT. Puzzles are CC0. Artwork rights still need the owner's word.

### Later, only if chosen

Next-phase notes still list a coin shop, a weekly challenge, optional reminders, and KnightPath Plus. None of that is built. Current docs say 1.0 stays free, with no purchases.

## What to fix first

These are the items that make the current app confusing or unsafe for a first player. None of this is implemented yet.

| Order | Fix | Why |
|---|---|---|
| 1 | Clear the old save when the player chooses Abandon it and start new | The old unfinished game can come back |
| 2 | Finish the Basics lesson when the last step is skipped | Home can keep offering a lesson that was skipped |
| 3 | Turn Basics back on if someone later chooses I'm new | Replay and level change currently leave lessons off |
| 4 | Keep Settings on Profile only | Home and Profile currently show the same gear |
| 5 | After I'm new, keep Home on the lesson until Basics is done or skipped | Puzzles and sparring currently sit under a player who may not know the pieces |
| 6 | Rewrite the pawn, Taking and Guarding, and Checkmate Pathy lines | A beginner can misread take two, the piece values, and Yours will guard her |
| 7 | Give SE boards 44 pt squares, and keep Boss Battles on the first Home screen | The design rule and the short-phone layout both miss |
| 8 | Warn if progress or history falls back to memory | A later launch can look like a wipe |
| 9 | Move leftover feature-view hex into DesignSystem tokens | Home, Path, Puzzles, and Profile still paint raw colors |

### Then the release chores

1. Play the device checklist on a real iPhone, fresh install, Release build.
2. Watch two or three beginners with [the beginner sheet](../testing/beginners.md).
3. Confirm artwork rights, privacy URL, support URL, and screenshots.
4. Archive, TestFlight, then submit. Build number is still 1.

## Recommended next step

Fix the four flow bugs and the first-run crowding before any store work. The teaching screens can stay. Home should stay on the lesson until Basics is done or skipped, and Settings should live on Profile.

## What this report did not do

- It did not change app code.
- It did not run the app on a physical iPhone.
- It did not watch a real beginner play.
- It did not upload a build, take App Store screenshots, or re-check competitor listings.
