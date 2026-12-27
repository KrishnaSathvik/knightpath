# Artwork inventory

> Update, December 27, 2026: the ten redraws, the six optional ones and both neutral boss pictures are in the app. Still to draw: the taunt and defeated poses of The Clock and The Hoarder.

What to draw next, at what size, and the prompt for each. Measured on December 26, 2026 from the files in the app and the sizes the screens draw them at.

**In short: 6 new boss pictures, 10 pictures to redraw, 6 that are only a little small, and 5 that nothing uses.** Every other picture is sharp enough.

"Needed" is the size at which the picture is drawn, in points, times three, because a modern iPhone has three pixels per point.

## 1. Rules for every file

- PNG with a transparent background. No shadow on the ground, no text, no border.
- Trim to the subject, leaving no empty margin. Screens size pictures by height, so a margin makes the character look small.
- Nothing cut off, except rivals, who end in a straight line at the waist.
- Keep the exact file name. Replace the PNG inside `KnightPath/KnightPath/Assets.xcassets/<folder>/<name>.imageset/`. No code changes.
- Generate at 1024 px or more and scale down. Never enlarge.

### Style paragraph

Put this in front of every prompt below. It is the paragraph from the [asset guide](../knightpath-asset-implementation-guide.md), with the background and framing made exact.

> 3D-rendered cartoon game asset in the style of premium mobile games. Soft studio lighting from the top left, smooth rounded shapes, warm friendly proportions, subtle subsurface scattering, high detail, clean silhouette. Palette: royal purple #7C3AED, gold #F5A623, ivory white, warm charcoal. Plain solid light-gray background for easy removal, no floor shadow. Subject centered and fully visible. No text, no numbers, no watermark.

Attach the reference picture named with each prompt. Words alone drift away from the look; a picture holds it.

## 2. The two bosses

Both borrow another rival's face today, so a player meets "The Clock" and sees the Castle King again.

![The Boss Battles screen today](artwork/bosses.png)

| | Neutral | Taunt | Defeated |
|---|---|---|---|
| Height | 660 px | 480 px | 480 px |
| Width | 540 to 700 px | 390 to 510 px | 390 to 510 px |
| Shown | Before the battle (194 pt), Home (136 pt) | Boss list (112 pt), during a battle, after a loss | After a win (114 pt) |

Framing for all six: waist up, facing the viewer, head and hat filling the top half, straight cut at the waist, readable at 84 points across.

Once the files are in, change `art:` in [`BossRoster.swift`](../../KnightPath/KnightPath/Bots/BossRoster.swift) from `"castle-king"` to `"the-clock"` and from `"greg"` to `"the-hoarder"`. That is the only code change.

### The Clock

**Rule:** checkmate him within 40 moves. **Files:** `bot-the-clock-neutral.png`, `bot-the-clock-taunt.png`, `bot-the-clock-defeated.png`

**Personality:** a patient old gentleman who is never in a hurry, because time is on his side. Polite, dry and a little smug. He never shouts. His lines: "Forty moves. Tick, tock." "Take your time. Please." "Stopped. Well, I never."

**What makes him himself:** a living grandfather clock. The round clock face is his face, and a gold crown sits on the case like a cornice. He must not look like the Castle King: no beard, no stone towers, no crossed arms.

| Pose | What it shows |
|---|---|
| Neutral | Hands folded over a silver-topped cane, heavy eyelids, a small patient smile, pendulum hanging straight |
| Taunt | One finger tapping the glass of his own face, one eyebrow up, sly half smile, pendulum swung to one side |
| Defeated | Eyes wide, monocle popping off on its chain, one spring and two small gears jumping from the open case door, clock hands bent |

**Neutral prompt** (attach `bot-castle-king-neutral.png` for style only)

> Waist-up portrait of The Clock, a living grandfather clock who is a dignified old gentleman chess villain. His head is a round ivory clock face with a gold rim, plain tick marks and no numerals; two ornate charcoal clock hands curl like a moustache under a small round nose. Half-closed patient eyes, a gold monocle on a fine chain, a small knowing smile. The top of his tall dark walnut case is a scalloped gold crown with one purple gem. A royal purple velvet waistcoat with gold trim, and a round glass window in his chest showing a gold pendulum hanging still. White-gloved hands folded over a silver-topped cane. Calm, unhurried, slightly smug. Same material finish and lighting as the reference picture, but a completely different character. Straight cut at the waist.

**Taunt prompt** (attach the approved neutral)

> The same character, same outfit, same lighting and same framing. Now he taps the glass of his own clock face with one white-gloved finger, one eyebrow raised, a sly half smile. The pendulum in his chest has swung to the left.

**Defeated prompt** (attach the approved neutral)

> The same character, same outfit, same lighting and same framing. Now he is astonished: eyes wide, mouth a small round O, monocle popping off on its chain. The glass window in his chest hangs open with one coiled gold spring and two small gears jumping out. The clock hands are bent. Funny, not sad or scary.

### The Hoarder

**Rule:** he starts with an extra knight. **Files:** `bot-the-hoarder-neutral.png`, `bot-the-hoarder-taunt.png`, `bot-the-hoarder-defeated.png`

**Personality:** a cheerful collector who can't leave a chess piece alone and won't say where the last one came from. Fond, fussy and shifty, never cruel. His lines: "Three knights. Two felt stingy." "One more for the shelf." "Fine. Take them all back."

**What makes him himself:** a round raccoon in a coat with far too many pockets, a chess piece in every one, and three ivory knights. He must not look like Greedy Greg: no green skin, no goblin ears, no fur collar.

| Pose | What it shows |
|---|---|
| Neutral | Hugging three ivory knights to his chest, eyes sliding to the side, innocent smile |
| Taunt | Holding one knight up to admire it, other arm round the rest, wide delighted grin |
| Defeated | Coat pockets turned out and empty, pieces tumbling away, ears flat, holding out the last knight to give it back |

**Neutral prompt** (attach `bot-greg-neutral.png` for style only)

> Waist-up portrait of The Hoarder, a plump raccoon who collects chess pieces. Soft gray-brown fur, a charcoal eye mask, round ears, and a small tilted gold crown that is clearly too small for him. He wears a royal purple patchwork coat with gold buttons and far too many bulging pockets; ivory and charcoal chess pawns and rooks poke out of them. He hugs three ivory chess knights tightly to his chest. His eyes slide to one side and his smile is a little too innocent. Same material finish and lighting as the reference picture, but a completely different character. Straight cut at the waist.

**Taunt prompt** (attach the approved neutral)

> The same character, same outfit, same lighting and same framing. Now he holds one ivory chess knight up beside his face and admires it with a wide delighted grin, his other arm wrapped around the other two knights.

**Defeated prompt** (attach the approved neutral)

> The same character, same outfit, same lighting and same framing. Now every coat pocket is turned inside out and empty, a few pawns tumble away, his ears lie flat and his crown has slipped over one eyebrow. He sadly holds out the last ivory knight with both paws to give it back. Funny and sweet.

## 3. Pictures to redraw

Worst first. "Has" is the share of the needed pixels, measured on the side that sets the size.

Each one as a large iPhone draws it today, enlarged to three pixels per point. The trophy is shrunk to fit. The two at the end are from section 4.

![The pictures in this list as they look today](artwork/low-resolution.png)

Where they appear: welcome, Home, the map, Puzzles, victory, Pass & Play.

![Six screens that use these pictures](artwork/on-screen.jpg)

| # | File | Folder | Now | Needed | Has | Where it's largest |
|---|---|---|---|---|---|---|
| 1 | `icon-trophy-shield` | Icons | 168 × 143 | 670 × 570 | 25% | Trophy page (190 pt), Home, map |
| 2 | `pathy-wave` | Coach | 184 × 197 | 572 × 612 | 32% | Welcome (204 pt), first drill |
| 3 | `icon-puzzles` | Icons | 157 × 161 | 339 × 348 | 46% | Home's main card (116 pt) |
| 4 | `icon-practice` | Icons | 188 × 163 | 401 × 348 | 47% | Home's main card (116 pt) |
| 5 | `icon-trophy` | Icons | 128 × 138 | 267 × 288 | 48% | Pass & Play result (96 pt), daily puzzles |
| 6 | `hero-celebrate` | Hero | 214 × 275 | 444 × 570 | 48% | Puzzle set finished (190 pt), victory |
| 7 | `icon-passplay` | Icons | 208 × 151 | 430 × 312 | 48% | Home, when a two-player game waits (104 pt) |
| 8 | `hero-point` | Hero | 187 × 226 | 308 × 372 | 61% | Path map (124 pt) |
| 9 | `hero-scepter` | Hero | 231 × 227 | 348 × 342 | 66% | Puzzles tab (114 pt) |
| 10 | `icon-freeze` | Icons | 98 × 99 | 120 × 120 | 82% | Puzzles tab (40 pt). Its right edge is also cut off |

Deliver each at the needed size or up to a third larger. Keep the proportions, or the picture will sit differently on the page.

### Prompts

**1. `icon-trophy-shield`** (attach the current file and `logo-shield.png`)

> A polished gold trophy cup with two rounded handles, standing on a complete round gold foot. On the front, a royal purple shield with a gold rim carrying an ivory chess knight head facing left. Seen straight on. Celebratory and solid.

The foot is cut off in the current file. Show all of it.

**2. `pathy-wave`** (attach `pathy-cheer.png`, which is sharp and shows the right character)

> The same ivory chess-knight horse character, with the same purple cape, gold chain and gold crown medallion. He waves hello with one raised white-gloved hand, the other hand on his hip, a warm open smile, looking at the viewer. Whole body including the round chess-piece base.

**3. `icon-puzzles`** (attach the current file)

> One thick royal purple jigsaw piece with softly rounded edges and a gentle highlight along the top left, tilted slightly.

**4. `icon-practice`** (attach the current file)

> A round red and white archery target seen slightly from the left, with one royal purple arrow in the exact center. Thick, toy-like and glossy.

**5. `icon-trophy`** (attach the new `icon-trophy-shield`)

> The same gold trophy cup, smaller and simpler, with one embossed gold star on the front in place of the shield. Complete round foot. Seen straight on.

**6. `hero-celebrate`** (attach `hero-face.png` and the current file)

> The same young knight, with black hair, silver armor with gold trim, a purple cape, a gold crown with purple velvet and a purple shield with an ivory knight head. Whole body. He jumps for joy with one fist raised high, the shield on his other arm, a big open smile.

**7. `icon-passplay`** (attach the current file)

> Two chess knights standing side by side and facing each other, the left one glossy royal purple, the right one glossy gold. Equal in size, with a small gap between them.

**8. `hero-point`** (attach `hero-face.png` and the current file)

> The same young knight, whole body, standing and pointing to the left of the picture with a straight arm, his shield on the other arm, looking excitedly at the viewer.

He must point left. The map mirrors the picture when the stop is on the other side.

**9. `hero-scepter`** (attach `hero-face.png` and the current file)

> The same young knight from the waist up, holding up a gold scepter with a large purple gem on the left of the picture, his shield on the other arm, a confident smile. Straight cut at the waist.

**10. `icon-freeze`** (attach the current file)

> A chunky translucent ice cube with rounded corners in light blue, a white snowflake on its front face, small frosty highlights. All edges fully inside the picture.

## 4. Only a little small

These look fine on a phone. Redraw them when you're making others in the same family.

| File | Now | Needed | Has | Where it's largest |
|---|---|---|---|---|
| `logo-shield` | 500 × 520 | 732 wide | 68% | Opening screen (244 pt wide), for about a second |
| `scene-sofa` | 267 × 154 | 366 wide | 73% | Pass & Play setup (122 pt wide) |
| `badge-first-victory`, `badge-7streak`, `badge-ch1`, `badge-blank` | about 297 × 349 | 332 × 390 | 89% | A badge opened from the profile (130 pt) |

**`logo-shield`** (attach the current file)

> A royal purple shield with a gold rim carrying an ivory chess knight head facing left, a gold crown with purple gems above it, and a gold laurel branch on each side. Seen straight on and symmetrical.

**`scene-sofa`** (attach the current file)

> A cozy royal purple sofa with one gold cushion, a round wooden table in front of it with a chessboard set up for a game, and a potted plant on the right.

**Badges:** make all four in one go. Attach `badge-first-victory.png`, ask for "the same badge, identical shape, colors and symbol, in higher resolution", and check that the four outlines still match.

`pathy-teach` (381 px high, 408 needed) and `map-tower` (182, 198 needed) are under 10% short. The map pictures are soft on purpose. Leave them.

## 5. Not used anywhere

`icon-chest`, `hero-sword`, `hero-staff`, `ghost-king` and `ghost-darkqueen` aren't drawn by any screen. Nothing needs redrawing. `icon-chest`, `hero-sword` and `hero-staff` could serve the shop and the avatars in the [feature proposal](feature-proposal.md), at a larger size.

## 6. Order of work

1. The Clock and The Hoarder, neutral first. Approve each neutral before asking for the other two.
2. `icon-trophy-shield`, `pathy-wave`, `hero-celebrate`: the biggest pictures at the proudest moments.
3. The other seven in section 3.
4. Section 4, if there is time.

Before accepting a batch, put it beside `bot-ryan-neutral`, `pathy-cheer` and `hero-face` on white and on lavender. The light should come from the same side and the purple should match. Then look at each one 40 points tall.
