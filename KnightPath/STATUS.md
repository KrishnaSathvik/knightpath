# Status, December 27, 2026: version 1.0, release candidate

Everything for the release is in [`docs/release`](../docs/release): the readiness report, the store text, the privacy audit and the submission checklist. Ideas for later are in [`docs/next`](../docs/next). The files in [`docs/history`](../docs/history) describe earlier versions and are kept as history.

| Area | State |
|---|---|
| Rules, clocks, undo, draws | Done, tested against ChessKit |
| Engine | Our own, no Stockfish. Tested for move counts, mates and tactics |
| Nine bots | Done. Tuned against human-like players over full games, from beginners to club level: see [`docs/gameplay-audit.md`](../docs/gameplay-audit.md) |
| Path: 3 chapters, 20 stops | Done: matches, puzzle sets, drills, trophies. One set of rules (`PlayerProgress.currentNode`, `isOpen`) decides what's next and what's locked, for Home, the map and every button. Puzzles get harder by chapter, a stop keeps your place, and stronger players start further along |
| Chess Basics | Done: twelve lessons from "what is this board" to a first win, with unlimited tries, Show Me, Skip and a list to replay from. It opens by itself only for someone new, keeps its place, and pays no coins (`BasicsCourse`, `BasicsSession`) |
| Rules pages | Done: check, checkmate, stalemate, castling, promotion, en passant and draws, free to open from a match menu or Settings |
| First match | Pathy helps beside Ryan: why a move isn't allowed, what's in danger, what Black just did. It never says which move is best, costs nothing and can be turned off (`MatchCoach`) |
| Teaching ideas | Each new idea opens with a guided puzzle, on a replay too, where it can be skipped. A drill's first run has arrows and no clock, and can be seen again at any time without paying twice |
| Hints | Puzzles, drills and reviews light the piece, then draw the move. Matches draw it at once |
| Daily puzzles, streaks, freezes | Done, 735 puzzles from Lichess (CC0). 487 of them show the opponent's last move |
| Puzzles tab | One place for all of it: today's five, practice by theme, and the ones you missed. The tab shows how many of today's are left |
| Sparring with coach notes | Done, with Show me. Doesn't pay |
| Game review | Done, with Try again on mistakes. Opens at the biggest mistake, and says what was wrong, what the rival could do and what the better move does. It only says what the position proves, and falls back to the winning chances when nothing is certain (`MistakeExplainer`) |
| Pass and play | Done. Doesn't pay |
| Unfinished games | Path, sparring, boss and Pass & Play games each save after every move and can be resumed or abandoned (`GameShelf`). Drills keep the position, the clock, mistakes and hints too |
| Settings | Done: chess level, sound, haptics, eval bar, taunts, board theme, Chess Basics, the rules, the introduction again, about, privacy |
| Pop-ups | Done: every question and game menu uses the app's own card (`DesignSystem/KPDialog.swift`), no system alerts |
| XP, coins, levels, badges | Done, saved on the phone. Finished games pay, win or lose. Resigned ones never do |
| Screens | Rebuilt to the mockups. Home has one big card for what's next, today's puzzles in a row, and three ways to play. A casual game waits in its own row, so it never hides the Path. The map names every stop and says what opens a locked one |
| Profile | Stops, stars, rivals, bosses, different puzzles solved, streak now and best, coins and badges. |
| Player identity | Done: eight pictures and an optional name, changed by pressing the top of Profile. Shown in every header and beside the board. Two-player names stay their own (`PlayerIdentity`) |
| Game History | Done: rival, boss, sparring and Pass & Play games that were finished, newest first. Each can be played through move by move, reviewed with Try again, and deleted. See below |
| Boss Battles | The Clock (win within 40 moves) and The Hoarder (an extra knight). The Phoenix and The Fog come later |

## How Game History is kept

- One row per finished game in its own file, `KnightPathHistory.store`, apart from the player's progress. A problem in one can't touch the other, and saves from earlier versions open unchanged
- Kept: any game that reached a result after both sides had moved, resigned ones included. Not kept: abandoned games, and games from before the history existed
- The latest 300 stay and the oldest make room. A long game is under 25 KB, so the file stays under about 8 MB, and usually far smaller
- Looking back never pays: rewards are given once, when a game ends (`BotGameViewModel.settle`), and nothing in the history can call that
- New fields in `GameSummary` and `GameRecord.Details` must be optional, or older games stop opening

## Before release

- Art: the nine rivals, both bosses and every redrawn picture are in. The bosses have only their neutral pose, which stands in for the other two. Four pictures would complete them: `bot-the-clock-taunt`, `bot-the-clock-defeated`, `bot-the-hoarder-taunt`, `bot-the-hoarder-defeated`. Adding the files is enough, no code changes
- Sounds are in (sources and licenses in `SOUNDS.md`). Listen to the mix on a real iPhone
- A web address and an email address for the privacy policy and support pages
- Play through on a real iPhone ([checklist](../docs/next/device-test-checklist.md)) and watch two or three beginners ([checklist](../docs/next/beginner-observation.md))
