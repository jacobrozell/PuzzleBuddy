# Competitive gap analysis — Puzzle Buddy

**Purpose:** What the other puzzle trackers do, and which of those gaps are still worth building.

**Baseline:** [feature-inventory.md](feature-inventory.md) · **Backlog:** [FutureIdeas/backlog.md](../FutureIdeas/backlog.md)

**Last updated:** 2026-12-01

| Reference | Role | Where people meet it |
|-----------|------|----------------------|
| **Puzzle Tracker** 7.7 (Jul 2026) | The tracker puzzlers name first. Free, with a premium tier. | [App Store](https://apps.apple.com/us/app/puzzle-tracker/id1561473799) · [site](https://puzzletracker.proactivebit.com/) |
| **IPDb** | Shared catalog. The assistant fills a record from box photos. | [What’s new in 3.5](https://ipdb.tawk.help/article/what-is-new-in-ipdb-v-35) |
| **iCollect Everything** | Barcode autofill against their database, storage location, estimated value, sync. | [Puzzles](https://www.icollecteverything.com/puzzles/) |
| **Puzzlopedia** | Free catalog (tens of thousands of puzzles) plus own / wishlist / trade / sell. | Mentioned in r/Jigsawpuzzles, Apr 2026 |

Checked against the live 1.1.0 app and `release/1.2.0`. Usage is GA4 for 3–30 Nov 2026: people add, edit, scan, and finish. Import, export, and shopping-mode scans barely happen.

---

## What they have that we already do

Puzzle Tracker through 7.5 and the IPDb record itself overlap the catalog we ship: statuses including abandoned, photos, progress and days, a timer, barcode scan, tags, brand, price, type, missing pieces, disposition, stats, and a random pick. 1.2.0 adds the home screen widgets Puzzle Tracker shipped in 7.7 (theirs also show a cover and a timer).

Do not reopen those as gaps.

---

## What we learned

**A shared puzzle database is the feature people ask for, and the one that disappoints.** r/Jigsawpuzzles (Apr 2026) recommends Puzzle Tracker, iCollect, and Puzzlopedia because a scan can fill in the box. The same thread, and App Store reviews, say the fill-in is wrong about half the time for older and non-US boxes. IPDb’s own assistant is not a barcode API. It reads the photos you give it and asks you to confirm. That matches [box-photo-ocr.md](../specs/planned/box-photo-ocr.md). Building our own catalog, or estimated resale values, needs a database we do not have.

**Collectors with a real shelf care where the box is.** iCollect’s pitch is storage location. Puzzle Tracker’s custom fields are how people record the same thing. Our repeat users are the ones with large to-do piles. A free-text location was specified for the garage collector and never picked up: [spec-garage-collector.md](spec-garage-collector.md) `field-location`.

**Their timer and our timer are the same idea.** Puzzle Tracker keeps session history and a banner for the active puzzle. That is the session redesign and the list-row clock in [1.2.0-timer-redesign.md](implementation/1.2.0-timer-redesign.md), plus the widget we already show. Not a new project.

**Their “bulk scan” is our scan queue.** 7.5 lets you type a barcode when the camera misses. The add form already has a barcode field. Check duplicate does not, and that is the screen people use in a store.

**Unlimited folders, custom fields, and friend copies are their long tail.** Tags plus the status set cover personal categories. Copying a friend’s puzzle waits on the Friends list, which is still hidden. Cloud sync is why people pay Puzzle Tracker and iCollect. Our import events are zero, and local-first is the point. Leave those parked.

---

## Still missing — and what to do

| Their feature | Ours today | Decision |
|---------------|------------|----------|
| Storage location | Free text, searchable, on the list and detail | **On `release/1.2.0`.** Optional `storageLocation`. |
| Swipe between puzzles on detail (PT 7.6) | Open one puzzle at a time | **1.3.0.** No schema. Check iPhone, iPad, and Android before it ships. |
| Sale price when a puzzle is sold | Disposition includes Sold. Purchase price exists. No sale amount. | **Parked.** One optional amount would need another schema version. Unclear how many casual collectors sell a puzzle. |
| Type a barcode in the shopping scanner (PT 7.5) | Check duplicate takes 6 to 14 digits | **On `release/1.2.0`.** Same screen as the camera. |
| Widget button that starts a scan (PT 7.7) | Empty On the table opens Check duplicate. Medium widget has a button. | **On `release/1.2.0`.** The widget does not scan by itself. |
| Box photo → fields (IPDb assistant) | Not built | **Already planned.** [box-photo-ocr.md](../specs/planned/box-photo-ocr.md) |
| Artist, separate from brand | Not a field | **Already planned.** Backlog. |
| Manufacturer ID / SKU | Barcode, or notes | **Already planned.** |
| Scan a stack, then edit | One barcode, then leave | **Already planned.** Scan queue and the check-duplicate list. |
| Favorites on brand / tag lists (PT 7.5) | Not built | **Already planned.** Organize polish. |
| Exclude-mode filters (PT 7.5) | Include filters only | **Already on the roadmap.** Not a schema change. Stay behind the organize polish. |
| Session timer history, active-puzzle banner | One running timer. Widget shows it. | **Already planned.** Timer session redesign. |
| Import / export | Helpers in the tree. Settings UI removed. | **Stay removed** until someone asks. Zero events since launch. |
| Shared catalog, estimated value | No | **Won’t do.** Autofill is unreliable without photos, and we will not run a catalog. |
| Unlimited custom fields and folders | Tags and statuses | **Won’t do.** |
| Cloud sync, copy a friend’s puzzle | Local only. Friends UI hidden. | **Stay deferred.** Already on the backlog behind auth and the Friends list. |

---

## Maintenance

Update this file when a competitor ships a major feature, or when a row above ships or is dropped. New work goes in [FutureIdeas/backlog.md](../FutureIdeas/backlog.md), not a second list.
