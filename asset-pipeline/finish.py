#!/usr/bin/env python3
"""Turn a generated picture into an app picture: clean the cut-out, trim it, shrink it, put it in the catalog.

    python3 asset-pipeline/finish.py <folder with the generated pictures>

Background removal leaves two flaws that this repairs: insides that are 1 or 2 percent see-through,
and faint colored specks floating around the outline. The picture itself is never redrawn or enlarged.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

CATALOG = Path(__file__).resolve().parent.parent / "KnightPath/KnightPath/Assets.xcassets"

# Generated file, folder, name in the app, and the side that sets its size, in pixels.
ART = [
    ("The Clock, Dapper Timekeeper", "Bots", "bot-the-clock-neutral", ("height", 660)),
    ("The Clock taunt", "Bots", "bot-the-clock-taunt", ("height", 480)),
    ("The Clock defeated", "Bots", "bot-the-clock-defeated", ("height", 480)),
    ("The Hoarder Raccoon and Three Knights", "Bots", "bot-the-hoarder-neutral", ("height", 660)),
    ("The Hoarder taunt", "Bots", "bot-the-hoarder-taunt", ("height", 480)),
    ("The Hoarder defeated", "Bots", "bot-the-hoarder-defeated", ("height", 480)),
    ("A-trophy-shield", "Icons", "icon-trophy-shield", ("height", 570)),
    ("B-pathy-waving", "Coach", "pathy-wave", ("height", 612)),
    ("C-hero-celebrating", "Hero", "hero-celebrate", ("height", 570)),
    ("D-puzzles", "Icons", "icon-puzzles", ("height", 348)),
    ("E-practice", "Icons", "icon-practice", ("height", 348)),
    ("F-trophy", "Icons", "icon-trophy", ("height", 288)),
    ("G-pass-and-play", "Icons", "icon-passplay", ("width", 430)),
    ("H-hero-pointing", "Hero", "hero-point", ("height", 372)),
    ("I-hero-scepter", "Hero", "hero-scepter", ("height", 342)),
    ("J-streak-freeze", "Icons", "icon-freeze", ("height", 120)),
    ("K-shield-logo", "Icons", "logo-shield", ("width", 732)),
    ("L-sofa-scene", "Scenes", "scene-sofa", ("width", 366)),
    ("M-first-victory", "Badges", "badge-first-victory", ("height", 390)),
    ("N-seven-day-streak", "Badges", "badge-7streak", ("height", 390)),
    ("O-chapter-1", "Badges", "badge-ch1", ("height", 390)),
    ("P-blank-badge", "Badges", "badge-blank", ("height", 390)),
]


def clean(image):
    """Solid inside, soft at the edge, nothing outside."""
    alpha = image.getchannel("A")
    near = alpha.point(lambda a: 255 if a >= 128 else 0).filter(ImageFilter.MaxFilter(5))
    alpha = ImageChops.multiply(alpha, near).point(lambda a: 0 if a < 12 else 255 if a >= 245 else a)
    image.putalpha(alpha)
    return image.crop(alpha.getbbox())


def fit(image, side, pixels):
    now = image.height if side == "height" else image.width
    if now < pixels:
        raise SystemExit(f"too small: {now} pixels, {pixels} needed")
    scale = pixels / now
    return image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    found = {path.stem: path for path in Path(sys.argv[1]).expanduser().rglob("*.png")}
    for source, folder, name, (side, pixels) in ART:
        if source not in found:
            print(f"MISSING  {name}  (looked for '{source}.png')")
            continue
        picture = fit(clean(Image.open(found[source]).convert("RGBA")), side, pixels)
        home = CATALOG / folder / f"{name}.imageset"
        home.mkdir(parents=True, exist_ok=True)
        picture.save(home / f"{name}.png", optimize=True)
        contents = home / "Contents.json"
        if not contents.exists(): contents.write_text(json.dumps(
            {"images": [{"filename": f"{name}.png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
        print(f"ok       {name}  {picture.width}x{picture.height}")


if __name__ == "__main__":
    main()
