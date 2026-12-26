# Is KnightPath fun to play? Gameplay audit

December 26, 2026. Part 1 was written **before** any difficulty or reward was changed.

## How it was measured

The rivals played 538 complete games, using the same move-choosing code as the app, against Maia-2.
Maia is a chess model trained to play like people of a given strength, mistakes included. Ratings are Lichess rapid ratings.

- **New**: Maia at about 900, with 15% of moves played at random. A stand-in for someone who has just learned the rules.
- **Beginner** 1000, **casual** 1300, **club** 1600, **strong** 1900.
- Nobody used hints, so real players with three hints a game should do somewhat better.
- About 13 games per pairing up to Gwen and for both bosses, so read each figure as give or take 25 points.
  Only 1 to 6 per pairing from Tara on.
- The Mac was busy during the last games. That weakens the rivals that think by the clock, so their figures are, if anything, kind.

No real person has played these games. This shows how hard the rivals are, not how much fun someone has.

## Part 1: what was found

### Games won by the player

| Rival (Path stop) | New | Beginner | Casual | Club | Strong |
|---|---|---|---|---|---|
| Ryan (1) | 14% | 21% | 92% | 77% | 79% |
| Fiona (3) | 0% | 15% | 43% | 71% | 38% |
| Greg (5) | 0% | 8% | 21% | 23% | 62% |
| Castle King (8) | 0% | 0% | 0% | 8% | 8% |
| Gwen (10) | 0% | 0% | 0% | 8% | 7% |
| Tara, Sofia, Eli, Grandmaster | 0% | 0% | 0% | 0% | 0% |
| The Clock (boss) | 0% | 0% | 0% | 14% | 7% |
| The Hoarder (boss) | 0% | 0% | 0% | 15% | 14% |

1. **Beginner rivals are not for beginners (severe).** Someone new loses six of seven games to the very first rival, and passing a rival needs a win.
2. **Chapter 2 opens with a wall (severe).** From Castle King on, almost nobody wins without help. Most players would stop at stop 8 of 20.
3. **The last four rivals are all the same difficulty: unbeatable.** The Grandmaster can't feel like the final test when Tara already is.
4. **The Clock is unfair in a frustrating way.** Players are ahead in 54 to 93% of games, then run out of moves.

### What works well

- **Variety:** every game's first eight half-moves were different, even against the same rival.
- **Character:** each rival's taste for certain moves shows, and nobody misses a mate in one.
- **Speed:** rivals through Gwen need well under a tenth of a second. The Grandmaster needs 2.2 seconds. A short pretend pause makes each feel like a person.
- **Length:** 41 to 48 moves in Chapter 1.

### Do the lessons prepare you?

- Forks before Fiona: some chance to use it, 0.1 to 0.7 per game. The idea lands better in a rematch with Ryan (0.6 to 1.4).
- Mate in one before the first trophy: useful at once, up to 1.5 chances a game.
- The most common chance by far is **a free piece**, 1.3 to 3.9 a game, and players miss about a quarter of them. No lesson teaches it. Ryan's tip does point at it.

### Rewards

- **Stars hardly tell games apart.** 85 of 87 hint-free wins earned three stars: accuracy in a won game is usually 88 to 97%.
  In practice, three stars means "won without a hint".
- **Levels:** clearing the whole Path gives roughly 4,500 XP, about level 9 of 50. Early levels come every stop or two. That feels right.
- **Coins:** clearing the Path gives over 2,000 coins, and the only things to buy are hints (20) and streak freezes (50).
  Coins will pile up. Fixing that needs something new to buy, which is outside this phase.
- **After a loss** the only big button is Rematch. Nothing points a stuck player to the free practice game against the same rival.

### Goals for the change

Win rates to aim for, without hints. They leave the engine alone and change only how each rival uses it.

| Rival | Meant for | Goal |
|---|---|---|
| Ryan | new | about 60%, beginner 80% or more |
| Fiona | beginner | about 60% |
| Greg | beginner | about 50% |
| Castle King | casual | 55 to 60%, beginner about 35% |
| Gwen | casual | about 50% |
| Tara | club | about 60%, casual about 40% |
| Sofia | club | about 50% |
| Eli | strong | about 55%, club about 40% |
| Grandmaster | strong | about 40%, club 20 to 25% |
| The Clock | casual | about 50%, beginner about 30% |
| The Hoarder | casual | about 40% |

## Part 2: what changed, and the result

Changed: how far each rival looks ahead, how loosely it picks, and how often it makes a tempting mistake (`BotRoster.swift`, `BossRoster.swift`).
The chess engine is untouched. Rewards are untouched. Each rival keeps its own taste in moves, opening habits and pauses.

Then 770 new full games, 14 for every pairing, with the values that are now in the app:

| Rival (Path stop) | New | Beginner | Casual | Club | Strong |
|---|---|---|---|---|---|
| Ryan (1) | 79% | 79% | 93% | 86% | 93% |
| Fiona (3) | 36% | 71% | 100% | 79% | 86% |
| Greg (5) | 21% | 64% | 71% | 71% | 86% |
| Castle King (8) | 7% | 29% | 64% | 64% | 57% |
| Gwen (10) | 7% | 14% | 36% | 57% | 86% |
| Tara (12) | 0% | 21% | 21% | 71% | 43% |
| Sofia (15) | 7% | 29% | 21% | 50% | 64% |
| Eli (17) | 0% | 21% | 36% | 21% | 21% |
| Grandmaster (19) | 7% | 0% | 7% | 21% | 43% |
| The Clock (boss) | 14% | 14% | 36% | 43% | 64% |
| The Hoarder (boss) | 0% | 29% | 57% | 64% | 50% |

With 14 games per box, a single figure can be off by 25 points. The two middle groups together are steadier (28 games each):
Ryan 89, Fiona 89, Greg 71, Castle King 64, Gwen 46, Tara 46, Sofia 36, Eli 29, Grandmaster 14. No walls, and no step back.

- **The Clock** now allows 40 moves, not 30. A normal win takes about 40, and 16 of 22 clock losses in a trial at 30 moves came while clearly winning.
  He is still the boss you beat by attacking: running out of moves decides most losses.
- **Bosses feel different from each other and from the Path.** One is about speed, the other about winning back a missing knight.
- **After a loss** on the Path, a Practice button opens sparring with that same rival, with free hints and take-backs.
- Rivals now answer in a few hundredths of a second, so the pause you feel is only the pretend thinking. That also spares the battery.

### Still open

- Someone brand new should beat Ryan, then lose more than they win from Fiona on. That is a fair climb with hints, sparring and lessons, but only real beginners can confirm it.
- Later rivals now make human mistakes. Strong players (1900 and up) will find even the Grandmaster beatable almost half the time.
- Stars still mean "won without a hint". If they should reward good play, raise the three-star line from 85% to about 92% accuracy. That is a product choice, so it was left alone.
- No lesson teaches "take the free piece", the most common chance in every game. A good next lesson.
- Coins pile up with little to buy.
- The streak counts daily puzzles only. A day spent beating rivals doesn't keep it going, which may surprise people.

## Pictures that are too small

All nine rivals have final art in three moods. These are smaller than an iPhone needs, listed worst first. Sharp means three pixels per point.

| Picture | Size now | Needed | Where |
|---|---|---|---|
| `icon-chest` | 128 × 102 | 630 wide | Introduction |
| `icon-trophy-shield` | 168 × 143 | 570 wide | Trophy page, Home, Path |
| `hero-celebrate` | 214 × 275 | 570 high | Victory, Home, set done |
| `icon-trophy` | 128 × 138 | 290 | Pop-ups, results |
| `icon-puzzles`, `icon-practice` | 157 × 161, 188 × 163 | 350 | Home |
| `icon-passplay` | 208 × 151 | 310 high | Home |
| `pathy-wave` | 184 × 197 | 360 | Welcome |
| `hero-point` | 187 × 226 | 370 | Path |
| `hero-scepter` | 231 × 227 | 340 | Puzzles |
| `logo-shield` | 500 × 520 | 730 wide | Opening screen |

New pictures wanted: The Clock and The Hoarder, each neutral, taunt and defeated. They borrow Castle King and Greg today.
