# What to build next

> Update, December 27, 2026: Game History and the player's name and picture are built. What was built is described in [`STATUS.md`](../../KnightPath/STATUS.md).

A proposal, dated December 26, 2026. Nothing here is built. Pick what you want, change what you don't, and the work starts after that.

## Recommendation

| | Feature | Release | Size | Why then |
|---|---|---|---|---|
| 1 | Game history with permanent reviews | **1.0** | Medium | A game that isn't saved is gone for good. Every day the app is out without this loses games players may want back |
| 2 | Player name and avatar | **1.0** | Small | Makes the profile theirs from the first minute, and needs no new art |
| 3 | Themes, frames and titles | 1.1 | Medium | They are what the shop sells, so they come with it |
| 4 | Cosmetic shop | 1.1 | Medium | Coins already buy hints and Streak Freezes, so 1.0 isn't broken without it. Prices are better set from real players' coin counts |
| 5 | Goals after the Path | 1.1 | Large | Nobody reaches the Grandmaster on day one, so there's time |
| 6 | Daily reminders | 1.2 | Small | Asking for permission too early gets a "no" that's hard to undo |

If 1.0 should ship as soon as possible, a smaller first step is enough: **save every finished game from day one, and add the list in 1.1.** Nothing is lost that way.

Three rules hold for all six:

- Nothing sold or earned makes chess easier. Learning, hints for learning and explanations stay free.
- No real money, no accounts, nothing leaves the phone.
- Every old save still opens. New fields start empty, as they do today.

---

## 1. Game history and permanent reviews

**Today:** the review is there right after a game. Leave the report, and it's gone.

**Player's journey:** Maya loses to Greg and closes the report to catch a bus. In the evening Maya opens Profile, presses "Your games", sees "Greedy Greg, lost, 71%, today", and opens the same review with the same "Try again" on the mistake.

**Entry points**
- Profile: a "Your games" row under Journey, showing the last three.
- After a game: nothing new. It's saved without asking.

**Screens**
1. **Your games.** Newest first, grouped by day. Each row has the rival's face, won, lost or draw, stars, accuracy and number of moves. Filters: All, Won, Lost. Empty state: Pathy and "Play a game and it will be kept here."
2. **One game.** The existing review page, plus stepping through every move of both sides, not only the player's.
3. **Delete.** Swipe a row, or "Delete all" at the bottom, each with a question first.

**What is saved:** path, boss and sparring games that end, including ones given up after ten moves, the point at which they count today. Pass & Play games are saved with both names but have no review, because the engine doesn't judge them.

**Storage**
- A new SwiftData table, one row per game. It must not go inside the current save, which is rewritten in full after every change.
- Each row: date, mode, rival, color, result, stars, accuracy, hints, the moves, and the engine's notes.
- About 15 KB for a 40-move game (estimated from one typical note). Keep the latest 300 games, so about 4.5 MB at most.
- Deleting the app deletes the history. An iPhone backup includes it.

**Main work:** the review page reads a live match today. It has to read a saved record instead, which the live match can also produce.

**Belongs in: 1.0**

---

## 2. Player name and avatar

**Today:** every player is the same young knight with no name.

**Player's journey:** at the end of the introduction, after the level question: "What should Pathy call you?" with a name field, a row of faces, and Skip. The name then appears on the profile and in a few of Pathy's lines, and is filled in as Player 1 in Pass & Play.

**Entry points**
- One page at the end of the introduction, which can be skipped.
- Profile: press the picture or the name.

**Screens**
1. **Name and face.** One page used in both places: a large preview, a name field (up to 16 characters), a grid of avatars.

**Avatars for 1.0:** eight, all from pictures the app already has: the young knight, Pathy, and the six white pieces on colored circles. More come with the shop.

**Storage:** two fields in the current save, `playerName` and `avatar`. Both can be missing.

**Take care**
- The name stays on the phone. The privacy page should say so.
- Don't ask for a real name. "What should Pathy call you?" is enough.
- An empty name shows the level title, as now, never "Player".

**Belongs in: 1.0**

---

## 3. Board themes, profile frames and titles

**Today:** four board themes, all free. Titles come from the level only. No frames.

**Player's journey:** Maya reaches level 10, earns the title "Fork Master" for solving 25 forks, buys the Midnight board, and sees all of it on the profile.

**Entry points**
- Profile: press the picture, then "Customize".
- Settings: the board theme row stays where it is and shows the new ones too.

**Screens**
1. **Customize.** Three tabs, Boards, Frames and Titles, with a live preview at the top. Locked items say how to get them: a price, or what to do.

**What's in it**

| Kind | Free now | New | How |
|---|---|---|---|
| Boards | Meadow, Royal, Walnut, Ocean | Midnight, Candy, Marble, Forest | Coins |
| Frames | Plain | Silver, Gold, Laurel, Crown | Two for coins, two earned (all path stars, a 30-day streak) |
| Titles | Eight, from levels | Fork Master, Early Bird, Unbroken, Clockstopper, Giant Slayer | Earned only |

Titles are never for sale. A title says what someone did, so buying one would make all of them worth less.

**Storage:** three choices (`frame`, `title`, and the existing `boardTheme`) and one list, `owned`. Earned items are worked out from the save, not stored twice.

**Art:** boards are colors, so none. Four frames need drawing. Every new board must pass the same contrast check as the current ones, for pieces and for hint colors.

**Belongs in: 1.1**

---

## 4. Cosmetic shop

**Today:** coins buy a hint in a match (20) and a Streak Freeze (50). After a while there's nothing left to want.

**Player's journey:** Maya presses the coin count on Home, sees the Midnight board for 400 coins, previews it with real pieces, buys it, and is asked "Use it now?"

**Entry points**
- The coin count at the top of Home and Puzzles becomes a button.
- Customize: any item with a price.

**Screens**
1. **Shop.** One page: boards, frames, avatars, and the Streak Freeze, which moves here as well as staying in Puzzles.
2. **Preview.** The item in use, its price, how many coins are left after buying, Buy, and Not now.

**Prices, worked out from what the app pays today**

| Income | Coins |
|---|---|
| The start | 100 |
| Whole Path, first time | 1,935, or up to 2,250 with every bonus |
| Both bosses | 500 |
| A perfect day of puzzles, plus the first win of the day | 100 a day |
| Streaks of 7, 30 and 100 days | 100, 500 and 2,000 |

| Item | Price |
|---|---|
| Avatar | 200 to 300 |
| Board | 400 to 600 |
| Frame | 800 to 1,000 |

Four boards, six avatars and two frames come to about 5,300 coins: the whole Path, both bosses, and about four weeks of good days. A first item is affordable after two or three rivals.

**Rules:** no timers, no "only today", no random boxes, no real money. Nothing bought can be lost.

**Storage:** the same `owned` list as in feature 3. Buying takes the coins and adds the item in one step, so a crash can't take one without the other.

**Belongs in: 1.1, together with feature 3**

---

## 5. Goals after the Path

**Today:** beating the Grandmaster ends the story. What's left is missing stars, bosses, sparring and puzzles, all without a direction.

**Player's journey:** Maya beats the Grandmaster. The Path's last page says "The Path is yours. Now try the Crown Road." Home's main card then offers one weekly challenge instead of a finished Path.

**Three parts, in the order I'd build them**

1. **Weekly challenge.** One known rival with one bent rule, new every Monday. "Beat Tara without your queen." "Beat Eli in 50 moves." Chosen by the date from a fixed list, so it needs no server and everyone gets the same one. It uses the same machinery as the bosses.
2. **Crown Road.** All nine rivals again, each two steps stronger, playing Black against them. One crown for each.
3. **Mastery.** Per puzzle theme: solve 10, 25 and 50 forks, pins, mates and so on. The app already knows which puzzles are solved.

**Entry points:** Home's main card once the Path is finished, a second page of the Path, and Profile for the crowns.

**Screens:** the weekly card and its opponent page (both exist for bosses), the Crown Road map (the existing map with new stops), and a mastery list in Puzzles.

**Storage:** `weekly` (week number, best stars, weeks won), `crowns` (rivals beaten again). Mastery is worked out from solved puzzles.

**Take care:** the bots were tuned by playing many games against human-like opponents. Every stronger version and bent rule needs the same measuring, or "hard" becomes "unfair". This is most of the work.

**Belongs in: 1.1 for the weekly challenge, 1.2 for the rest**

---

## 6. Optional daily reminders

**Today:** the app never sends anything.

**Player's journey:** on the third day of a streak, after the celebration: "Want a nudge if you haven't played by evening?" with "Yes, at 7 PM" and "No thanks". Only after Yes does iOS ask for permission. A "no" is never asked again.

**Entry points**
- Once, after a three-day streak.
- Settings: "Daily reminder", off at first, with a time.

**Screens:** one card, one row in Settings, and a line that explains how to turn it on in iOS Settings if permission was refused there.

**What it says:** one message a day at most, and none on a day that already counts. "Five puzzles are waiting. Your 6-day streak is safe until midnight." Never guilt, never a sad Pathy.

**Storage:** `reminderTime`, empty when off, and `reminderAsked`. The phone schedules the message itself, with no server. Playing cancels that day's message.

**Belongs in: 1.2**

---

## What I need from you

1. **Does game history go into 1.0?** I recommend yes. If not, at least save the games from day one.
2. **Do the name and avatar go into 1.0?** I recommend yes, with the eight free faces.
3. **Are earned-only titles right?** The alternative is selling some.
4. **Is one new weekly challenge enough** as the first goal after the Path?
