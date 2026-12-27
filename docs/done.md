# What's done

Version 1.0, as the code stands on 27 December 2026. Nothing in this list is a plan.

## Play

- Chess rules, clocks, undo and draws, checked by ChessKit.
- Own engine in `Packages/KnightEngine`. No Stockfish.
- Nine rivals, from Rookie Ryan to The Grandmaster. Each picks among the engine's moves in its own way.
- Two bosses: The Clock (mate within 40 moves) and The Hoarder (starts with an extra knight).
- The Path: 3 chapters, 20 stops. Matches, puzzle sets, drills and chapter trophies.
- Pass & Play: two people, one phone, optional clock, board that can turn.
- Sparring against any unlocked rival, with Pathy's notes, free hints and take-backs. Does not pay.
- Unfinished path, sparring, boss and Pass & Play games save after every move.

## Learn

- Chess Basics: 12 lessons, from the board to meeting Ryan. Free, skippable, no coins.
- Rules pages: check, checkmate, stalemate, castling, promotion, en passant, draws.
- First match against Ryan: Pathy explains illegal moves and danger. He never names the best move.
- Guided puzzle when a new idea first appears on the Path.
- Hints: puzzles, drills and reviews light the piece, then the move. Matches draw the move at once.
- Game review after a rival or boss game, with Try again on mistakes. Explanations only say what the board proves.

## Puzzles

- 735 puzzles from the Lichess database (CC0). 487 show the opponent's last move.
- Five daily puzzles, streak, streak freeze, Perfect Day.
- Practice by theme, mixed puzzles, and a pile of puzzles that took more than one try.

## Progress

- XP, levels 1 to 50, coins, stars, eight badges.
- Match stars are Win, No hints, No blunders. A first win at 85% accuracy still pays a bonus.
- Losses pay. Resigning never pays. Practice and Pass & Play never pay.
- Coins buy an extra hint (20) and a streak freeze (50).
- Optional name and one of eight pictures.
- Game History: last 300 finished games, replay, review, delete.
- Four free board themes: Meadow, Royal, Walnut, Ocean.

## App

- iOS 17+, SwiftUI, four tabs: Home, Path, Puzzles, Profile.
- Offline. No account, no ads, no purchases.
- Sound and haptics, both can be turned off.
- Settings: chess level, sound, haptics, eval bar, taunts, board theme, Basics, rules, introduction, about, privacy.
- VoiceOver labels, Reduce Motion, Dynamic Type up to accessibility 1.

## Tests

Logic tests live in `KnightPath/KnightPathTests`. Run `swift test` in `KnightPath/`.
