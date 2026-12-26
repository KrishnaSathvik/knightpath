# Status, December 26, 2026

Everything is on `main`. The files in [`docs/history`](../docs/history) describe earlier versions and are kept as history.

| Area | State |
|---|---|
| Rules, clocks, undo, draws | Done, tested against ChessKit |
| Engine | Our own, no Stockfish. Tested for move counts, mates and tactics |
| Nine bots | Done. Each one beats the one before in test matches |
| Path: 3 chapters, 20 stops | Done: matches, puzzle sets, drills, trophies. One set of rules (`PlayerProgress.currentNode`, `isOpen`) decides what's next and what's locked, for Home, the map and every button. Puzzles get harder by chapter, a stop keeps your place, and stronger players start further along |
| Teaching | Each new idea opens with a guided puzzle. A drill's first run has arrows and no clock |
| Hints | Puzzles, drills and reviews light the piece, then draw the move. Matches draw it at once |
| Daily puzzles, streaks, freezes | Done, 735 puzzles from Lichess (CC0). 487 of them show the opponent's last move |
| Puzzles tab | One place for all of it: today's five, practice by theme, and the ones you missed. The tab shows how many of today's are left |
| Sparring with coach notes | Done, with Show me. Doesn't pay |
| Game review | Done, with Try again on mistakes |
| Pass and play | Done. Doesn't pay |
| Unfinished games | Path, sparring, boss and Pass & Play games each save after every move and can be resumed or abandoned (`GameShelf`). Drills start over |
| Settings | Done: chess level, sound, haptics, eval bar, taunts, board theme, the introduction again, about, privacy |
| Pop-ups | Done: every question and game menu uses the app's own card (`DesignSystem/KPDialog.swift`), no system alerts |
| XP, coins, levels, badges | Done, saved on the phone. Finished games pay, win or lose. Resigned ones never do |
| Screens | Rebuilt to the mockups. Home now has one big card for what's next and three ways to play |
| Boss Battles | The Clock and The Hoarder. The Phoenix and The Fog come later |

## Before release

- Character art: seven bots still have older pictures, and the art cut from the mockups is small
- Sounds are in (sources and licenses in `SOUNDS.md`). Listen to the mix on a real iPhone
- A privacy policy page and App Store screenshots
- Play through on a real iPhone, with VoiceOver and large text
