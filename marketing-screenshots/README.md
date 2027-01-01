# Marketing Screenshots

Professional App Store and marketing assets for **Puzzle Buddy**.

## 1.1.0 recapture list

Before 1.1.0 Connect upload, recapture at least:

1. Puzzle list showing **On loan** / **Overdue** chips
2. Puzzle detail with **completion history** (Floral Arch)
3. iPad / `sidebarAdaptable` tabs
4. **iPhone Duo** outer + inner (Connect badge) — [`../Scripts/capture-duo-marketing-screenshots.sh`](../Scripts/capture-duo-marketing-screenshots.sh)
5. Keep the first frame reading as a **catalog**, not a kids’ game

Paste-ready Connect copy: [`../docs/release/1.1.0-connect-paste.md`](../docs/release/1.1.0-connect-paste.md)

## Folder layout

Screenshots are sorted by **device → appearance → orientation**:

```
marketing-screenshots/
  iphone/
    dark/
      portrait/          ← App Store iPhone 6.5" upload
      landscape/
    light/
      portrait/
      landscape/
  ipad/
    dark/
      portrait/          ← App Store iPad upload
      landscape/
    light/
      portrait/
      landscape/
  iphone-duo/
    outer/light/portrait/   ← 1398×2034 Connect Duo outer
    inner/light/landscape/  ← 2853×2007 Connect Duo inner (Open pose)
  framed/
    iphone/
      dark/portrait/     ← bezels for web/social only
      light/portrait/
```

Legacy flat folders (`raw/`, `ipad/raw/`) are migrated with:

```bash
./Scripts/sort-marketing-screenshots.sh
```

## Quick start

```bash
# iPhone only (dark, portrait + landscape)
./Scripts/capture-marketing-screenshots.sh

# iPad only
./Scripts/capture-ipad-marketing-screenshots.sh

# Full matrix: iphone + ipad × dark + light × portrait + landscape
./Scripts/capture-all-marketing-screenshots.sh

# iPhone Duo outer + inner (Device Hub must show the Duo window)
./Scripts/capture-duo-marketing-screenshots.sh

# Optional bezels (portrait iPhone only)
brew install imagemagick   # once
./Scripts/frame-marketing-screenshots.sh
```

## App Store Connect dimensions

Upload from **`iphone/`** and **`ipad/`** subfolders only — no device frames.

**ASO:** Order uploads so the first screenshot reads as a **jigsaw collection catalog** (list or stats), not a puzzle game. Suggested Connect overlay copy: “Your jigsaw collection,” “Catalog your shelf,” “Duplicate check while you shop.” Full metadata: [`docs/release/app-store-connect.md`](../docs/release/app-store-connect.md#app-store-optimization-aso).

| Slot | Portrait | Landscape |
|------|----------|-----------|
| iPhone 6.5" | 1284 × 2778 | 2778 × 1284 |
| iPad 13" | 2064 × 2752 | 2752 × 2064 |
| iPhone Duo outer | 1398 × 2034 | 2034 × 1398 |
| iPhone Duo inner | 2007 × 2853 | 2853 × 2007 |

Fix existing PNGs without re-capturing:

```bash
./Scripts/app-store-screenshot-size.sh resize marketing-screenshots/iphone/dark/portrait/*.png
```

## Screens captured

1. **Puzzle list**: demo collection
2. **Puzzle detail**: Paris in a Day
3. **In progress**: Venice Romance
4. **Duplicate check**: barcode match sheet
5. **Collection stats**: summary dashboard
6. **Add puzzle** on iPhone and iPad, **Floral Arch** (finished twice) on Duo

For Duo, open or fold the simulator in Device Hub first and pass `SKIP_POSE=1 DISPLAYS=inner` (or `outer`) if the script cannot change the pose itself.

## Options

```bash
APPEARANCE=light ./Scripts/capture-marketing-screenshots.sh
ORIENTATIONS=portrait ./Scripts/capture-marketing-screenshots.sh
ORIENTATIONS=landscape ./Scripts/capture-marketing-screenshots.sh
SIM_NAME="iPhone 17 Pro Max" APP_STORE_RESIZE=0 ./Scripts/capture-marketing-screenshots.sh
RAW_DIR=marketing-screenshots/iphone/light/portrait ./Scripts/frame-marketing-screenshots.sh
```

## Launch arguments reference

| Screen | Arguments |
|--------|-----------|
| Reset + seed demo | `-ui_test_reset -disable_firebase_analytics -ui_testing_seed_puzzles` |
| Tab | `-snapshot_tab puzzles` / `stats` / `settings` |
| Appearance | `-snapshot_appearance light` / `dark` |
| Puzzle detail | `-snapshot_puzzle_detail Paris in a Day` |
| Add puzzle form | `-snapshot_add_puzzle` |
| Duplicate check sheet | `-snapshot_duplicate_check The Bizarre Bookshop` |
| Onboarding | `-snapshot_onboarding` |
| Onboarding page (0–3) | `-snapshot_onboarding_page 1` |

## Framing tips

- **App Store:** upload from `iphone/` and `ipad/` sorted folders — Apple rejects device frames.
- **Marketing:** use `framed/` for a polished look; landscape shots are skipped (frameit is portrait-only).
- **Colors:** iPhone 17 Pro — Deep Blue (default), Cosmic Orange, Silver
