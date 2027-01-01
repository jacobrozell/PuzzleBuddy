# Puzzle Buddy — future ideas

Prioritized backlog. Shipped behavior: [`docs/feature-inventory.md`](../docs/feature-inventory.md).

**Active:** [`docs/implementation/1.1.0-completion-history.md`](../docs/implementation/1.1.0-completion-history.md) on `release/1.1.0`  
**Next (engineering):** [`docs/implementation/1.1.1-file-split.md`](../docs/implementation/1.1.1-file-split.md) — split `PuzzleList` / `PuzzleStore` after 1.1.0 ships

**Competitor gaps:** [`docs/competitive-gap-analysis.md`](../docs/competitive-gap-analysis.md)

**Last updated:** 2026-12-31

---

## Next: real photos for the sample puzzles

- [ ] **Replace the sample data images with real puzzle photos.** The 13 samples share five stock photos, so most don’t match their names (Venice Romance is a mountain, Floral Arch is a drummer). Use photos we own or have the rights to, ideally one box or finished-puzzle photo per sample. Names and photos are set in `App/Helpers/DemoDataCatalog.swift`.
- [ ] Then recapture the App Store screenshots and replace them in Connect. Add a Home Screen widget shot.

---

## Deferred — collection import / export

Settings UI **removed in 1.1.0** (GA4: zero `puzzle_import_completed` / `settings_collection_exported` / `puzzle_backup_restored` since launch).

| Keep for now | Re-ship later |
|--------------|---------------|
| `IPDbCSVImporter`, exporters, JSON backup parsers + `PuzzleStore` import APIs | Settings entry points + summary sheet |

**Spec:** [`specs/planned/collection-import-export.md`](../specs/planned/collection-import-export.md) · also [`json-backup-restore.md`](../specs/planned/json-backup-restore.md)

- [ ] Revisit when there is clear demand (support / research / dogfood)
- [ ] Or delete helpers entirely if the feature stays unused for another major release

---

## 1.1.0 — in progress

| Idea | Spec | Notes |
|------|------|-------|
| **Completion history edit/delete** | [`1.1.0-completion-history.md`](../docs/implementation/1.1.0-completion-history.md) | Accidental-finish recovery |
| **Analytics depth** | [`ga4-analytics-spec.md`](../docs/ga4-analytics-spec.md) | User properties, session snapshot (code on branch) |
| **Onboarding + review prompt** | — | Review prompt shipped; 1.1 What's New sheet + onboarding copy for loan/undo |

---

## 1.1.1 — engineering (no product)

| Idea | Spec | Notes |
|------|------|-------|
| **Split oversized files** | [`1.1.1-file-split.md`](../docs/implementation/1.1.1-file-split.md) | `PuzzleList` 1.3k, `PuzzleStore` 800, stats/form/detail. Move code only — no behavior or schema. |

---

## 1.1.x / 1.2.0 — timer & enrichment

| Idea | Spec | Notes |
|------|------|-------|
| **In-app timer (stopwatch)** | [`in-app-timer.md`](../specs/planned/in-app-timer.md) | Ships in **1.1.0** on `release/1.1.0` (schema V3). Do not redesign it in that binary. |
| **Timer sessions redesign** | [`1.2.0-timer-redesign.md`](../docs/implementation/1.2.0-timer-redesign.md) | After 1.1 ships. New schema (not an edit to V3). Sessions, Focus, 4-hour forgot-to-pause, list-row clock. No pause-progress prompt, no mini-bar. |
| **Timer Live Activity** | [`1.2.0-timer-redesign.md`](../docs/implementation/1.2.0-timer-redesign.md) | After the session redesign. Phase 6. No widget target until then. |
| **Re-ship import/export UI** | [`collection-import-export.md`](../specs/planned/collection-import-export.md) | Helpers already in tree |
| **Attach barcode to existing puzzle** | [`barcode-scan-polish.md`](../ongoing/barcode-scan-polish.md) §13 | |
| **Tappable similar-match prefills** | Same §8 | |
| **Box photo OCR (Vision)** | [`box-photo-ocr.md`](../specs/planned/box-photo-ocr.md) | |
| **Artist field** | Roadmap | Separate from brand |
| **Manufacturer ID / SKU field** | Roadmap | First-class vs notes hack |
| **On loan / leased out** | [`on-loan-friends.md`](../docs/implementation/on-loan-friends.md) | Shipped foundation on 1.1.0 branch (Friends UI hidden). |
| **Preset color themes** | [`color-themes.md`](../specs/planned/color-themes.md) | Free Settings presets (Classic / Sunset / Forest / Midnight). iOS only; separate from review thank-you unlock. |

---

## Later — from the other trackers (2026-12-01)

Compared Puzzle Tracker 7.7, IPDb’s photo assistant, iCollect, and Puzzlopedia with the live app and `release/1.2.0`. Full notes: [`docs/competitive-gap-analysis.md`](../docs/competitive-gap-analysis.md).

These are the gaps that are not already a row above. Artist, SKU, box-photo OCR, the scan queue, favorites, and the timer sessions stay where they are.

| Idea | Why it is worth it |
|------|--------------------|
| **Storage location** | On `release/1.2.0`. Free text, included in search, shown on the list and detail. Not a shelf map. |
| **Swipe between puzzles** | **1.3.0.** Puzzle Tracker 7.6. Detail opens one puzzle. Swipe moves to the next and previous in the current list. No schema. Stays out of 1.2.0 so the gesture can be checked on iPhone, iPad, and Android, including VoiceOver and the swipes already on the detail screen. |
| **Sale price** | Parked. Disposition already includes Sold, and purchase price exists, but there is no amount for what it sold for. One optional number, shown only when disposition is Sold, would need another schema version. Not scheduled: it is unclear how many casual collectors sell puzzles. |
| **Type a barcode in Check duplicate** | On `release/1.2.0`. Check duplicate takes 6 to 14 digits when the camera cannot read the box. |
| **Widget opens Check duplicate** | On `release/1.2.0`. An empty On the table opens Check duplicate. The medium widget keeps a Check duplicate button while a puzzle is showing. It does not scan inside the widget. |

Looked at and left alone: a shared puzzle catalog and resale estimates (autofill is wrong without photos, and we will not run a database), unlimited custom fields, and bringing import back just because they have it (zero import events since launch). Cloud sync and copying a friend’s puzzle stay in the Later section below.

---

## Later — scan queue

Not in the current scanner on either platform. iOS and Android both stop after one barcode. **Scan another** reads the next box. Adding a puzzle leaves the scanner, and the next open starts empty.

**Idea (2026-11-17):** a list that keeps the barcodes you scan. You can leave and come back. From the list:

- Scan more barcodes onto it later, or add a puzzle to the list without scanning
- Open one row and edit the details when you want
- Remove a row
- Save a row into the collection when the details are ready

Same behavior on iOS and Android. Do not build this into the current one-at-a-time scanner, the 1.2.0 iOS release, or the first Play release. The older note in [`docs/spec-barcode-scanner.md`](../docs/spec-barcode-scanner.md) Phase E (“scan N barcodes → review list → batch save”) is this idea.

---

## Later — check duplicate list

Not built. Check duplicate on iOS and Android shows one card and a count, such as “3 scanned · 1 duplicate · 2 new”. Earlier barcodes are not listed, so a few boxes in one trip are hard to tell apart.

**Idea:** while Check duplicate stays open, show a list of this session. Each row is either a duplicate (the puzzle you already own) or new (the barcode). Same list on iOS and Android.

This is only the session list. Leaving it, editing details later, and saving when ready stays in the scan queue above.

---

## Later

### Deployment target

**1.1.0 minimum is iOS 18.** GA4 Tech details, 2026-09-25 showed only 2 active users on iOS 18, and the device models in that report (iPhone 12 Pro through iPhone 17 Pro Max) can all run iOS 26 — no hardware in the installed base was stuck below 18.

| Idea | Spec | Notes |
|------|------|-------|
| **Auth + cloud sync** | [`auth-cloud-sync.md`](../specs/planned/auth-cloud-sync.md) | Removed from app — future only |
| **Push notifications** | — | Prerequisite for remote nudges; FCM was removed with Auth |
| **Friends / People list UI** | — | Model + `FriendStore` may ship with On loan (flagged off). Enable Settings entry when ready; no cloud stubs until Auth. |
| Year in review (full) | [`milestones-year-in-review.md`](../specs/planned/milestones-year-in-review.md) | |
| Home screen widget | [`home-screen-widget.md`](../specs/planned/home-screen-widget.md) | On `release/1.2.0`. An empty On the table opens Check duplicate. |
| **Cosmetic thank-you after App Store review** | — | Optional unlock only (extra theme/style beyond free presets, alternate app icon, higher progress-photo limit). Never gate core catalog features. Design so it does not look like “pay with a review” (Guideline 5.6 / review-manipulation risk) — e.g. thank-you after Settings write-review, or honor-system toggle, not a star-gate. |

### After friends + push — loan poke

| Idea | Depends on | Notes |
|------|------------|-------|
| **Loan poke / nudge** | Linked friends (`remoteId`) + **push notifications** | Facebook-style poke: remind a friend they still have your puzzle. Uses reserved `lastLoanNudgeAt`; overdue can use `dueBackDate`. Rate-limit / cooldown. Not in local On loan v1. |

### Organize polish

- Tag cloud in Collection Stats
- Favorites on brand / tag lists
- `urlLink` (manufacturer / review URL)
