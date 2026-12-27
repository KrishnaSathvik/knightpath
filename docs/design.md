# Design

Daylight Kingdom: white canvas, lavender surfaces, royal purple, gold for rewards. Tokens live in code. Feature views use the tokens, not raw hex.

Source files: `KPColor.swift`, `KPText.swift`, `KPSpacing.swift`, `KPButton.swift`, `KPSurfaces.swift`, `KPEffects.swift`, `KPIcons.swift`, `KPDialog.swift`.

## Color

| Token | Hex | Use |
|---|---|---|
| Background base | `#FFFFFF` | Canvas |
| Background soft | `#F7F4FF` | Soft fill |
| Background lavender | `#EFE9FE` | Selected tab, chips |
| Background gold | `#FFF6E0` | Reward wash |
| Card border | `#DFD8F2` | Cards |
| Brand primary | `#6D28E8` | Main purple |
| Brand light / dark / deep | `#8440F7` / `#4C14B8` / `#2F0C80` | Highlights, text, shadow |
| Gold | `#F5A623` | Coins, stars |
| Gold text | `#A65F00` | Gold words on white |
| Success | `#58CC02` | Wins, correct |
| Danger | `#FF4B4B` | Check, blunders |
| Streak | `#FF9600` | Flame |
| Text primary | `#1F1150` | Body |
| Text secondary | `#6B6485` | Supporting |

Board themes, dark / light:

| Theme | Dark | Light |
|---|---|---|
| Meadow | `#7DA357` | `#F7F3DF` |
| Royal | `#8A6FD1` | `#F0EBFC` |
| Walnut | `#B58863` | `#F0D9B5` |
| Ocean | `#6F9AC2` | `#E6EEF5` |

On the board: last move `#F4F05A`, selected `#B9A0FF`, hint `#FFB21A`.

## Type

All text is SF Rounded (`.fontDesign` via `kpText`). Sizes grow with Dynamic Type.

| Role | Size | Weight |
|---|---|---|
| display | 43 | black |
| hero | 34 | black |
| wordmark | 29 | black |
| title | 26 | black |
| heading | 19 | heavy |
| button | 21 | heavy |
| body | 16 | semibold |
| label | 14 | bold |
| caption | 13 | semibold |
| tiny | 11 | bold |

## Space and shape

Spacing: 4, 8, 12, 16, 24, 32, 48.

Radii: 8, 12, button 14, card 16, sheet 24.

Primary buttons are chunky: a face on a darker edge that drops when pressed (`KPButtonStyle`).

## What is drawn in code

Buttons, cards, tab bar, board squares, coordinates, legal-move dots, hint arrows, XP ring, progress bars, streak flame, confetti, star reveal, dialogs. No Lottie.

## What is a picture

Characters, Pathy, the young knight, chess pieces, logo, mode icons, badges, map scenery. See [Generation](generation.md).

Pieces are PNG images, not vectors. Board themes are colors, not textures.

## Motion and access

- Reduce Motion turns off shake and flying confetti.
- VoiceOver: squares speak coordinates; pieces speak color, name and square.
- Board squares stay at least 44 pt.
- Every screen has to work from iPhone SE to Pro Max.
- The app is light mode only.

## Sound and haptics

One `SoundService`, one `HapticsService`. Both follow Settings. Files and licenses: [`KnightPath/SOUNDS.md`](../KnightPath/SOUNDS.md).

Haptics: move light, capture medium, check heavy, checkmate success, ticks light.
