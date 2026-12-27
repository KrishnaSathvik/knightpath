# App Store listing

Draft for version 1.0. Everything here describes what the app does today. Limits are Apple's.

| Field | Text | Length |
|---|---|---|
| Name | KnightPath: Learn Chess | 23 of 30 |
| Subtitle | Play, Practice & Master Chess | 29 of 30 |
| Primary category | Games (Board, Strategy) | |
| Secondary category | Education | |
| Price | Free, no purchases | |
| Copyright | 2026 **[owner's legal name]** | |

Only App Store Connect can say whether the name is free. If it isn't:

- **Names:** KnightPath Chess · KnightPath: Chess Adventure · KnightPath: Chess for All
- **Subtitles:** Beat rivals. Learn chess. (25) · Chess lessons and rivals (24) · Your chess adventure (20)

## Promotional text (170 characters at most)

> Nine rivals, two bosses and a patient coach. Learn chess from the very first move, then win your way along the Path. Free, offline, with no ads and no account.

## Description

> Every move writes your story.
>
> KnightPath turns learning chess into an adventure. Follow a winding path, meet rivals with real personalities, and get better one game at a time.
>
> NEVER PLAYED BEFORE? START HERE
> Twelve short lessons take you from "what is this board?" to your first checkmate. Try as often as you like. Pathy, your chess coach, stays beside you in your first match.
>
> MEET YOUR RIVALS
> Nine characters, nine ways to play. Rookie Ryan leaves pieces lying around. Greedy Greg can't resist a free pawn. The Grandmaster misses very little. Each one has a weakness for you to find.
>
> BEAT THE BOSSES
> The Clock gives you forty moves to checkmate him. The Hoarder brings an extra knight.
>
> LEARN FROM EVERY GAME
> See your best move and your biggest mistake, explained in plain words. Then try the moment again. Finished games are kept, so you can look back at any time.
>
> FIVE FRESH PUZZLES EVERY DAY
> Forks, pins, skewers and checkmates, from a collection of 735 puzzles. Keep your streak going, and practice any idea you like.
>
> PLAY TOGETHER
> Two people, one phone. Add a clock, or take your time.
>
> KIND TO YOU
> • Free, with no ads and nothing to buy
> • No account
> • Works offline, on a plane or a mountain
> • Your progress stays on your phone
> • Works with VoiceOver, larger text and Reduce Motion

## Keywords (100 bytes at most)

`puzzle,beginner,tactics,offline,checkmate,coach,lessons,board,strategy,bot,rival,endgame,two player`

Words already in the name and subtitle are left out, because Apple counts those anyway.

## Links

| Link | Needed | State |
|---|---|---|
| Privacy policy | Yes | Text ready in [privacy-policy.md](privacy-policy.md). **Needs a web address** |
| Support | Yes. It has to lead to real contact details | Text ready in [support.md](support.md). **Needs a web address and an email address** |
| Marketing | No | Leave empty |

## Age rating

Recommended answers: **None** or **No** to every question, which should give **4+**. App Store Connect works out the rating itself.

| Topic | Answer | Why |
|---|---|---|
| Violence of any kind | None | Pieces are taken off a board. Nobody is hurt |
| Horror, profanity, sex, drugs, medical | None | None in the app |
| Gambling, simulated gambling, contests, loot boxes | None | Coins are earned by playing. They can't be bought, bet or won by chance |
| Web access, chat, social media, shared location, advertising | No | None in the app |
| User-generated content | No | A name typed by the player is only ever shown on that phone |

Don't choose the Kids category for 1.0. It has extra rules, and leaving it later is hard. A 4+ rating is enough for families.

## App privacy answers

**Data Not Collected.** Choose "No, we do not collect data from this app". The reasons are in [privacy-and-licenses.md](privacy-and-licenses.md).

## Encryption

The app contains no encryption of its own. `ITSAppUsesNonExemptEncryption` is already `NO`, so App Store Connect shouldn't ask.

## Content rights

The app contains third-party content (puzzles, ChessKit, some sounds) and has the rights to it. Answer **Yes** and **Yes**, once the owner has confirmed the artwork (see the checklist).

## Notes for App Review

> KnightPath is an offline chess game. There is no account, no sign-in, no purchase and no network use, so no demo login is needed.
>
> To see the main parts quickly:
> 1. In the introduction choose "I'm a strong player". This opens most of the Path at once.
> 2. Home, Boss Battles: The Clock and The Hoarder.
> 3. Home, Pass & Play: two people on one phone.
> 4. Puzzles: five daily puzzles and practice by theme.
> 5. Profile: name, picture and Game History. History fills up as games end. To see one quickly, open a match, make two moves, then Menu, Resign.
>
> Coins are earned by playing and only buy extra hints and streak freezes. They can't be bought.
>
> Puzzles come from the Lichess puzzle database (CC0). Chess rules are checked with ChessKit (MIT license, shown in Settings, About). The chess engine was written for this app.

**Contact for the review team:** [name], [phone], [email]

## Screenshots

Eight pictures at 1320 × 2868 in [`screenshots/`](screenshots). They are plain captures from the simulator with sample progress; the headline is not on the picture yet.

| # | File | Headline |
|---|---|---|
| 1 | `1-path.png` | Your Chess Adventure Starts Here |
| 2 | `2-basics.png` | Never Played Chess? Start Here. |
| 3 | `3-coach.png` | Learn One Move at a Time |
| 4 | `4-rivals.png` | Meet Your Rivals |
| 5 | `5-review.png` | Every Mistake Teaches You |
| 6 | `6-puzzles.png` | Five Fresh Puzzles Every Day |
| 7 | `7-bosses.png` | Can You Beat the Bosses? |
| 8 | `8-together.png` | Play Together, Anywhere |

Apple's page now also lists a medium-size iPhone as required. App Store Connect usually scales the large ones down; check when uploading.
