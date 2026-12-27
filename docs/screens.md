# Screens

How the app is put together, from the SwiftUI files. Four tabs: Home, Path, Puzzles, Profile.

## First open

| Screen | File | What happens |
|---|---|---|
| Splash | `Features/Onboarding/SplashView.swift` | Logo, then the rest of the app |
| Introduction | `Features/Onboarding/OnboardingView.swift` | Two pages: meet Pathy and the rivals, then "How much chess do you know?" |
| Chess Basics | `Features/Basics/BasicsView.swift` | Opens for someone who chose "I'm new." Twelve lessons. Can be skipped |

Chess levels: new (start at Ryan, Basics on), rules (start at Fiona), regular (start at Castle King), strong (start at Sofia).

Basics lessons, in order: The Board, The Pawn, The Rook, The Bishop, The Knight, The Queen, The King, Taking and Guarding, Check!, Checkmate, A Little Match, Meet Ryan.

## Tabs

### Home — `Features/Home/HomeView.swift`

One big card for what to play next (`HomeStep`): resume a game, Basics, the next rival, a lesson, puzzles, a drill, a boss, a replay, or practice.

Then today's puzzles, and three ways to play: Spar with a Rival, Pass & Play, Boss Battles. An unfinished casual game waits on its own row.

Home also opens sparring setup, Pass & Play setup, and the boss list.

### Path — `Features/Path/PathMapView.swift`

Twenty named stops. A locked stop says what opens it. Pressing a rival opens the opponent card.

Stops:

1. Ryan, Forks, Fiona, Queen Mate drill, Greg, Quick Mates, Chapter 1 trophy
2. Castle King, Pins & Skewers, Gwen, Crown the Pawn drill, Tara, Surprise Attacks, Chapter 2 trophy
3. Sofia, Rook Mate drill, Eli, Mate in 2, Grandmaster, Chapter 3 trophy

White against everyone except Gwen and Sofia, where the player is Black.

### Puzzles — `Features/Puzzles/PuzzlesView.swift`

Streak, today's five, missed puzzles, practice by theme, mixed puzzles. The tab badge is how many of today's five are left.

### Profile — `Features/Profile/ProfileView.swift`

Name and picture (press to edit), level, XP, coins, path and boss progress, games, win rate, recent accuracy, Game History, badges.

## Full-screen play

| Screen | File |
|---|---|
| Rival or boss match | `Features/Game/BotGameView.swift` |
| Pass & Play | `Features/PassAndPlay/PassAndPlayGameView.swift` |
| Puzzle set or trophy | `Features/Puzzles/PuzzleViews.swift` |
| Drill | `Features/Path/DrillGameView.swift` |
| Daily puzzle / practice run | `PuzzleViews.swift` |
| After a match | `Features/PostGame/PostGameView.swift` |
| Game review | `Features/PostGame/GameReviewView.swift` |
| One saved game | `Features/History/SavedGameView.swift` |
| Game History list | `Features/History/GameHistoryView.swift` |
| Rules | `Features/Basics/RulesView.swift` |

A match menu can resign, offer a draw, restart, abandon, open the rules, and ask for a hint. Path and boss games have three free hints. Practice hints are free. Extra path hints cost 20 coins.

## Sheets and cards

| Screen | File |
|---|---|
| Settings | `Features/Profile/SettingsView.swift` |
| Edit name and picture | `Features/Profile/EditProfileView.swift` |
| Board theme | `ThemePicker` in `ProfileView.swift` |
| About, privacy, chess level | Settings sheets |
| Opponent card | `Features/Path/OpponentCard.swift` |
| Questions and game menus | `DesignSystem/KPDialog.swift` |

Settings rows: chess level, Chess Basics, rules, replay introduction, sound, haptics, board theme, eval bar, rival taunts, about, privacy, version.

## Empty and locked

- History empty: "Play a game and it will be kept here." Profile's history row says "Your finished games will be here."
- Missed puzzles empty: "None waiting. Puzzles you miss come here for another go."
- Bosses locked until enough Path stops are passed: The Clock after 3, The Hoarder after 6.
- A new game asks before it replaces an unfinished one of the same kind.
