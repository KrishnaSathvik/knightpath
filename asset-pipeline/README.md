# KnightPath asset pipeline

Pictures that ship live in `KnightPath/KnightPath/Assets.xcassets`. Names and drawing rules are in [`docs/generation.md`](../docs/generation.md). That catalog is the source of truth. `manifest.json` and the old placeholder map are stale.

This folder can still import a raw PNG and write a contact sheet.

## Setup

```bash
python3 -m pip install Pillow
```

## Workflow

1. Save a transparent PNG in `asset-pipeline/raw/` using the exact asset name, for example `bot-the-clock-taunt.png`.
2. Import:

   ```bash
   python3 asset-pipeline/import.py
   ```

3. Check what is still missing:

   ```bash
   python3 asset-pipeline/status.py
   ```

4. Make a contact sheet:

   ```bash
   python3 asset-pipeline/contact_sheet.py
   ```

QA output goes to `asset-pipeline/qa/`. Pieces must stay readable at 44 pt on every board theme in `docs/design.md`.

Replacing a raw PNG and running the importer again replaces that image set. Unknown filenames are not imported.

You can also replace the PNG inside the matching `.imageset` in Xcode. No code change is needed.
