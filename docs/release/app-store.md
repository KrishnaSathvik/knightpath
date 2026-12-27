# App Store release

Version 1.0. Nothing has been uploaded. Bundle id `com.knightpath.app`. Price: free, no purchases.

Work through [Pending for release](../pending-release.md) first.

## Listing

| Field | Text |
|---|---|
| Name | KnightPath: Learn Chess |
| Subtitle | Play, Practice & Master Chess |
| Categories | Games (Board, Strategy), Education |
| Copyright | 2026, owner's legal name |

If the name is taken: KnightPath Chess · KnightPath: Chess Adventure · KnightPath: Chess for All.

**Promotional text**

> Nine rivals, two bosses and a patient coach. Learn chess from the very first move, then win your way along the Path. Free, offline, with no ads and no account.

**Description**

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

**Keywords**

`puzzle,beginner,tactics,offline,checkmate,coach,lessons,board,strategy,bot,rival,endgame,two player`

## Screenshots

Eight pictures, 1320 × 2868, no transparency. They still need to be captured. Headlines:

1. Your Chess Adventure Starts Here
2. Never Played Chess? Start Here.
3. Learn One Move at a Time
4. Meet Your Rivals
5. Every Mistake Teaches You
6. Five Fresh Puzzles Every Day
7. Can You Beat the Bosses?
8. Play Together, Anywhere

Debug screenshots: `xcrun simctl launch booted com.knightpath.app -demo home` (and `path`, `game`, `puzzles`, `profile`, `history`, and the other `DemoScreen` names).

## Age, privacy, encryption

- Age rating: answer None / No. Expect 4+. Do not use the Kids category for 1.0.
- App privacy: Data Not Collected.
- Encryption: none of its own. `ITSAppUsesNonExemptEncryption` is `NO`.
- Content rights: yes, once artwork rights are confirmed. Puzzles CC0, ChessKit MIT, sounds in `SOUNDS.md`.

Full privacy reasoning: [licenses.md](licenses.md). Public pages: [privacy-policy.md](privacy-policy.md), [support.md](support.md). TestFlight text: [testflight.md](testflight.md).

## Review notes

> KnightPath is an offline chess game. There is no account, no sign-in, no purchase and no network use, so no demo login is needed.
>
> To see the main parts quickly:
> 1. In the introduction choose "I'm a strong player".
> 2. Home, Boss Battles: The Clock and The Hoarder.
> 3. Home, Pass & Play.
> 4. Puzzles: five daily puzzles and practice by theme.
> 5. Profile: name, picture and Game History. To fill history quickly, open a match, make two moves, then Menu, Resign.
>
> Coins are earned by playing and only buy extra hints and streak freezes.
>
> Puzzles come from the Lichess puzzle database (CC0). Chess rules are checked with ChessKit (MIT, shown in Settings, About). The chess engine was written for this app.

## TestFlight

See [testflight.md](testflight.md). Internal testers first. Submit a build testers have played. Release by hand. Tag `v1.0`.

## Submission order

1. Device test and beginner watch.
2. Artwork rights, privacy URL, support URL.
3. App Store Connect: name, listing, age, privacy, screenshots, price Free.
4. Archive with a higher build number than the last upload (`CURRENT_PROJECT_VERSION` is 1).
5. TestFlight, then submit.
