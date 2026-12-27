# Generation

How pictures are made and put in the app. The catalog is `KnightPath/KnightPath/Assets.xcassets`. To swap a picture, replace the PNG inside its `.imageset`. No code change.

## Rules for every file

- PNG, transparent background. No text, no border, no floor shadow.
- Trim to the subject. Screens size by height, so empty margin makes the figure look small.
- Rivals and bosses end in a straight cut at the waist. Nothing else is cropped.
- Generate at 1024 px or more, then scale down. Never enlarge.
- Keep the exact file name.

Style paragraph, used in front of every prompt:

> 3D-rendered cartoon game asset in the style of premium mobile games. Soft studio lighting from the top left, smooth rounded shapes, warm friendly proportions, subtle subsurface scattering, high detail, clean silhouette. Palette: royal purple #7C3AED, gold #F5A623, ivory white, warm charcoal. Plain solid light-gray background for easy removal, no floor shadow. Subject centered and fully visible. No text, no numbers, no watermark.

Attach an approved picture of the same character. Words alone drift.

## What is in the app now

**Pathy:** `pathy-cheer`, `pathy-teach`, `pathy-think`, `pathy-wave`, `pathy-wince`.

**Young knight:** `hero-face`, `hero-point`, `hero-scepter`, `hero-celebrate`. Unused: `hero-sword`, `hero-staff`.

**Rivals, three moods each:** ryan, fiona, greg, castle-king, gwen, tara, sofia, eli, grandmaster. Names are `bot-{id}-neutral|taunt|defeated`.

**Bosses:** `bot-the-clock-neutral`, `bot-the-hoarder-neutral` only. If taunt or defeated is missing, the app shows neutral.

**Pieces:** `piece-w-*` and `piece-b-*` for king, queen, rook, bishop, knight, pawn. Also `king-white`, `king-black`.

**Boards:** no pictures. Four color themes.

**Avatars:** eight, built from `hero-face`, `pathy-cheer`, and the six white pieces.

**Badges:** `badge-first-victory`, `badge-7streak`, `badge-ch1`, `badge-blank`. Other badges stamp a symbol on the blank.

**Icons and scenes:** logo, coin, star, freeze, puzzles, practice, pass-play, boss, trophy, trophy-shield, sofa, map pieces and buildings, line drawings. Unused: `icon-chest`, `ghost-king`, `ghost-darkqueen`.

## Still to draw for 1.0 polish

Four pictures. Adding the files is enough.

| File | Pose |
|---|---|
| `bot-the-clock-taunt` | Finger tapping the glass of his clock face, sly half smile |
| `bot-the-clock-defeated` | Eyes wide, monocle popping off, spring and gears jumping out |
| `bot-the-hoarder-taunt` | Holds one ivory knight up, delighted grin |
| `bot-the-hoarder-defeated` | Pockets empty, holding out the last knight |

Waist-up, same framing as the approved neutral. Height about 480 px at the size the screens use, generated larger and scaled down.

The Clock must not look like the Castle King. The Hoarder must not look like Greedy Greg.

## Pipeline

`asset-pipeline/` can import raw PNGs and write contact sheets. The live catalog is the source of truth. `manifest.json` still lists old names such as `pathy-idle`, and its status flags are stale.

After a batch: put each picture beside `bot-ryan-neutral`, `pathy-cheer` and `hero-face` on white and on lavender. Light from the same side. Readable at 40 pt. Pieces readable at 44 pt on Meadow (`#7DA357` / `#F7F3DF`) and on the other three board themes.

## Not pictures

Do not generate buttons, the board grid, confetti, the tab bar, or any words. Those are SwiftUI.
