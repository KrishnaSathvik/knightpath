# 2. Engine capabilities and personalized learning

Labels: **Inspected**, **Existing**, **Proposed**, **Unverified**.

## 2.1 What the engine calculates (**Inspected**)

`MoveEngine.analyze` returns up to `count` `EngineLine` values:

- best move
- centipawn score for the side to move
- `mateIn` when the score is a forced mate
- continuation, up to 8 plies from the hash table
- search depth reached

Search is alpha-beta with a hash table, quiescence on captures, killers, history, and optional time/node limits. Live games study the player’s turn at **depth 14, 600 ms**. After a non-best move they search the reply at **max(4, best.depth − 1), 350 ms**.

Static evaluation (`Evaluator`) uses material, piece-square tables, pawn structure, mobility, king shelter, and a king-attack term. It blends opening and endgame scores by remaining material. That phase blend is **internal**. No screen or saved record exposes “this is an endgame.”

During a bot game, each player move becomes a `MoveReview`:

- ply, notation, UCI
- best move notation and UCI
- FEN before the move
- winning chance before and after (`AccuracyMath.winChance`)
- checkmate flag
- rival reply line and best line, each up to 8 UCI moves

Verdicts: best, good, inaccuracy, mistake, blunder, from winning-chance drop. Game accuracy is the mean of move accuracies.

## 2.2 Capability table

| Capability | Status | Where | Reuse for Plus |
|---|---|---|---|
| Position evaluation | **Existing** | `Evaluator.score`, search scores | Yes, already used for reviews |
| Best move and alternatives | **Existing** | MultiPV `analyze(..., count:)` | Yes. Live review currently asks for the top line, not a stored list of alternatives |
| Winning probability | **Existing** | `AccuracyMath.winChance` | Yes |
| Accuracy | **Existing** | Per move and per game | Yes. Profile still keeps only 12 recent games |
| Mistakes and blunders | **Existing** | `MoveVerdict` from chance drop | Yes |
| Material losses | **Partial** | `ExchangeMath`, `BoardFacts.gain` | Yes, when a line or capture is known |
| Hanging / loose pieces | **Partial** | `ExchangeMath.winning`, explainer kinds `intoDanger`, `guardLeft`, `threatIgnored`, `leftOpen` | Yes for “left a piece to be taken.” Not a full hanging-piece scan of every quiet position |
| Forks | **Partial** | `BoardFacts.doubleAttack`; explainer kind `fork`; puzzle theme `fork` | Game: only when the rival’s reply is a verified double attack. Puzzle: theme is catalog data |
| Pins | **Partial** | Puzzle theme `pin`. `BoardFacts.inLine` can see two enemy pieces on a line after a puzzle solution. `ExchangeMath` ignores a pinned recapture | **Not** a game-mistake label today |
| Skewers | **Partial** | Puzzle theme `skewer`. Same `inLine` helper | **Not** a game-mistake label today. Pin vs skewer is not distinguished |
| Discovered attacks | **Partial** | Puzzle theme `discoveredAttack`. `BoardFacts.uncovered` used in `PuzzleReason` | **Not** a game-mistake label today. Explainer kind `lineOpened` is “moving this opened a line to a piece,” which is not the same claim |
| Missed checkmates | **Existing** | Explainer `missedMate`, `allowedMate`, `mateComing` | Yes, when the stored best line or reply proves mate |
| Game phases | **Missing** as a saved or displayed fact | Evaluator phase is private | Can be derived later from move number + remaining material. Needs a written rule and tests |
| King safety | **Partial** | Evaluator king shelter and attack terms; `MatchCoach` check/mate tips | Not a player-facing “king safety score” |
| Tactical classifications of game mistakes | **Partial** | `MistakeExplanation.Kind`: missedMate, allowedMate, stalemate, guardLeft, intoDanger, threatIgnored, lineOpened, leftOpen, fork, mateComing, lineLoses, missedWin, fallback | Enough for “left pieces unprotected” and “allowed a fork.” Not enough for “weak at pins” |

**Rule for Plus copy:** say only what the board or a stored engine line proves. `MistakeExplainer` already follows that rule and falls back to winning-chance change. Do not assume the engine can name a pin, skewer, or discovered attack in a real game without a new verified classifier.

## 2.3 What can be reused with no AI API (**Inspected**)

All of the following already run on device:

- Engine search and MultiPV
- Win chance, accuracy, verdicts
- Best-move retry (`RetrySession`)
- Spoken mistake reasons (`MistakeExplainer`)
- Sparring coach notes (`BotGameViewModel.note`)
- First-match tips (`MatchCoach`)
- Puzzle themes, ratings, missed pile, adaptive run rating
- Saved FENs, moves, reviews, reply lines, best lines

A paid model is unnecessary for Mistake Trainer, daily plans built from recent mistakes, and weekly counts. A model would only help with freer prose. The current product rule is the opposite: explanations stay checkable.

## 2.4 Personalized learning feasibility

Complexity: S small, M medium, L large. Reliability is about whether the app can say the thing without guessing.

### Daily personalized training plan — **Proposed**

| | |
|---|---|
| Feasibility | High, after history is committed and a mistake index exists |
| Reuse | History reviews, `RetrySession`, puzzle catalog, drill catalog, unlocked rivals |
| Missing | Plan generator, completion tracking, empty state for new players |
| Data | Last N games’ reviews; puzzle rating; `chessLevel`; solved/missed puzzles |
| Performance | Building a plan from stored reviews is cheap. Fresh engine search is only needed if a stored best move is missing |
| Reliability | Retry of a stored position is reliable. “Targeting weaknesses” is reliable only for explainer kinds and puzzle themes |
| Complexity | M |
| Cold start | Brief is right: use skill level and puzzle results until several games exist |

### Mistake Trainer from previous matches — **Proposed**

| | |
|---|---|
| Feasibility | High. This is the strongest reuse |
| Reuse | `MoveReview.fenBefore`, `uci`, `bestUCI`, `reply`, `bestLine`, `MistakeExplainer`, `RetrySession`, `GameReviewView` |
| Missing | A durable mistake list that can outlive the 300-game cap if that is the product rule; spaced-repetition schedule; trainer UI |
| Data | Must copy FEN, played move, best move, rival, date, and explainer kind at save time. Kind is **not** stored today; it is recomputed from the review |
| Performance | Opening a stored FEN is cheap. Retry already searches |
| Reliability | High for retrying the position. Medium for the spoken reason: ~6.6% of the puzzle-mistake sample fell back to winning chance |
| Complexity | M |
| Caution | Deleting a game currently deletes its reviews. Decide whether trainer items survive that |

### Weakness detection — **Proposed**

| | |
|---|---|
| Feasibility | Medium |
| Reuse | Explainer kinds; puzzle theme solve/miss counts; accuracy by rival |
| Missing | Per-theme attempt history (today only solved IDs and a missed pile of 60). No pin/skewer/discovery labels on game mistakes |
| Data | Need dated puzzle attempts if “this week” is required. `solvedPuzzles` has no dates |
| Reliability | “Left pieces unprotected in 3 of 5 games” can be counted from explainer kinds. “Weakest theme: pins” is honest for **puzzles**, not yet for games |
| Complexity | M for kind counts; L if game tactics must be named |

### Training recommendations — **Proposed**

| | |
|---|---|
| Feasibility | High for simple rules: retry recent mistakes, practice the weakest puzzle theme, spar the rival with the worst recent accuracy |
| Missing | Recommendation copy and a single “today” object |
| Complexity | S–M |

### Spaced repetition — **Proposed**

| | |
|---|---|
| Feasibility | High as a schedule over stored mistakes |
| Reuse | Retry success/fail already exists inside one review session. Nothing is remembered after the screen closes |
| Missing | Next-due date, ease, success count |
| Complexity | M |
| Reliability | Scheduling is reliable. “Demonstrated improvement” needs a stored retry result |

### Weekly improvement report — **Proposed**

| | |
|---|---|
| Feasibility | Medium |
| Reuse | History dates, results, accuracy, reviews; daily streak fields |
| Missing | Dated puzzle log; stored weekly snapshot; report UI |
| Data gap | `DailyPuzzles.finishedDays` keeps 14 day numbers, not puzzle scores. `recentAccuracy` keeps 12 games, not weeks |
| Reliability | Games played, wins, accuracy change: yes, from history. Puzzle counts this week: **not** from current saves |
| Complexity | M, plus a small persistence change |
| Subscription note | This is the feature that most clearly creates weekly recurring value |

### Opening / middlegame / endgame accuracy — **Proposed**

| | |
|---|---|
| Feasibility | Medium |
| Reuse | Replay from saved moves; FEN on each review |
| Missing | A phase rule. Evaluator phase is not public |
| Reliability | A written rule (for example: opening = first 10 player moves; endgame = queens off or low material) can be tested. Do not present engine-internal phase as a fact until it is exposed |
| Complexity | S–M |

### Personalized Pathy coaching in practice — **Proposed**

| | |
|---|---|
| Feasibility | Medium |
| Reuse | Sparring notes already explain the current mistake. History can add “you have done this before” |
| Missing | Lookup from recent mistake kinds into coach lines |
| Reliability | Safe lines: “You’ve left a piece to be taken before.” Unsafe until classified: “You’ve missed this pin before” |
| Complexity | M |
| Keep free | Current beginner coach and sparring coach stay free, as the brief says |

### Recommended rival practice — **Proposed**

| | |
|---|---|
| Feasibility | High |
| Reuse | History rival id, result, accuracy; `practiceBots` unlocks |
| Missing | A picker that prefers the weakest unlocked rival |
| Complexity | S |

### Adaptive puzzle selection — **Existing**, can be reused

| | |
|---|---|
| Existing | Daily rating 600–1500; chapter rating bands; endless/theme runs move ±40; missed pile |
| Gap for Plus | Selection by **game** weakness, not only puzzle theme and rating |
| Complexity | S to point practice at a theme; M to mix in personal mistakes |

## 2.5 Performance notes (**Inspected** + **Unverified** on device)

- History list loads summaries only. Details load when a game opens.
- Rebuilding explanations from stored reviews does not need a new search.
- A daily plan that re-analyzes many positions would contend with the single `MoveEngine` actor. Prefer stored best moves.
- Device heat and battery during long analysis were not measured in this audit.

## 2.6 What not to promise

- Do not promise Chess.com-style “Game Review with Brilliant / Great / Miss” labels. KnightPath has its own verdicts.
- Do not promise opening names. There is no opening book for the player, only bot books.
- Do not promise cloud analysis or a human coach.
- Do not promise pin/skewer weakness from games until a classifier is tested the way `MistakeExplainer` is tested.
