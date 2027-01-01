# Core Features

This document describes every major feature in Puzzle Buddy as shipped in version **1.0.0**, including user-facing behavior, data semantics, and how each feature is implemented. For architecture and file layout, see [architecture.md](architecture.md).

## Product overview

Puzzle Buddy is a native iOS app for jigsaw puzzle enthusiasts who want a personal catalog of puzzles they have completed or plan to finish. The app answers three questions for each puzzle:

1. **What is it?** — name, piece count, photo
2. **How was it?** — star rating, difficulty, time spent
3. **Where is it in my journey?** — To-Do, In-Progress, or Completed, plus completion date

Planned product work — **find & organize** (search, status tabs, custom tags, pick-next), collection stats polish, richer metadata, and competitive positioning vs. [Puzzle Tracker](https://apps.apple.com/us/app/puzzle-tracker/id1561473799) — is documented in [roadmap.md](roadmap.md#find--organize--user-driven-product-strategy).

Version 1.0.0 is **local-first**: all puzzle data lives on device via SwiftData. No account is required. Firebase provides **Analytics and Crashlytics only** — see [telemetry.md](telemetry.md) and [AGENTS.md](../AGENTS.md).

---

## App launch and first-run experience

### Splash screen

On every cold launch, the app shows a branded splash (`SplashView`) before routing to onboarding or the main experience.

| Element | Behavior |
|---------|----------|
| Brand crest | Animated pulse ring when Reduce Motion is off; static when Reduce Motion is on |
| Tagline | "Log · Track · Complete" |
| Loading indicator | Appears after a short fade-in with caption "Piecing things together…" |
| Accessibility | Splash is a single container with header trait on app name; loading progress view has `A11yID.splashLoading` |

The splash bridges the system launch screen (`LaunchScreen.storyboard`) and app initialization (SwiftData container, optional Firebase bootstrap).

### Onboarding

First-time users see a four-page onboarding carousel (`OnboardingView`) stored in `UserDefaults` under `PuzzleBuddy.OnboardingComplete`. A legacy key (`PuzzlePal_Onboarding_Complete`) is also checked for users upgrading from an earlier build.

| Page | Title | Message |
|------|-------|---------|
| 1 | Welcome to Puzzle Buddy | Personal jigsaw catalog — offline and private |
| 2 | Shop With Confidence | Offline barcode duplicate-check at the thrift store |
| 3 | Build Your Collection | Brands, piece counts, tags, ratings, **on loan**, pick-next |
| 4 | Ready to Puzzle? | Local-first — **undo or fix an accidental Complete** in history |

**1.1 upgraders** (onboarding already complete) see a one-time **What's New** sheet (`WhatsNewPrompt` / `WhatsNewView`) after splash: fix a finish, On loan, time a puzzle, iPhone Duo, Puzzle again. First-run users skip it because `OnboardingStorage.markComplete()` marks the notes as seen. Hidden during UI tests and marketing snapshots.

Navigation:

- **Skip** / **Next** on every page; **Back** from page 2 onward
- **Get Started** on the final page marks onboarding complete and dismisses the flow
- Completing onboarding logs `onboarding_completed` to Analytics (allowlisted); Skip logs `onboarding_skipped`
- Visual polish: branded ambient heroes, accent page dots, Reduce Motion–safe enter animation

Onboarding is skipped automatically during most UI tests (`-ui_testing_bypass_onboarding`). Dedicated onboarding coverage uses `-ui_test_reset -snapshot_onboarding` (`OnboardingUITests`).

### Root routing

`RootView` decides what the user sees after splash/onboarding:

```
Onboarding incomplete → OnboardingView
Otherwise             → PuzzleView (SwiftData)
```

See [architecture.md](architecture.md).

---

## Puzzle catalog

The catalog is the heart of the app. Users browse, add, edit, and delete puzzles from a scrollable list with a floating add button.

### Puzzle list (`PuzzleList`)

| Capability | Details |
|------------|---------|
| Display | One row per puzzle via `PuzzleCell`; brand (`source`) under name when set |
| Status filter | Segmented control: **To-Do**, **In-Progress**, **Completed**, **All** (default All) |
| Search | Matches puzzle name, brand (`source`), and barcode (case-insensitive; barcode digit-normalized) |
| Filters | Piece count (≤500, 1000, 1500+), **Needs photo**, missing pieces, **On loan**, **Overdue** |
| Sort | Toolbar menu: date, name, rating, difficulty, piece count; default **Name** on To-Do / In-Progress tabs |
| Barcode | Toolbar scan button opens scanner; optional **Shopping mode** for offline duplicate check |
| Add | Floating `+` button opens `PuzzleForm` as a sheet |
| Delete | Swipe-to-delete removes puzzles from SwiftData |
| Refresh | Pull-to-refresh reloads from SwiftData |
| Empty state | List renders empty until first puzzle is added; `fetchPuzzles()` runs on appear |
| Layout | Card-style rows with circular thumbnail, name, piece count, and completion date |
| Adaptive layout | Rows stack vertically at large Dynamic Type sizes or compact vertical size class |

Each row is a `NavigationLink` to `PuzzleDetail`. VoiceOver reads a combined label: name, piece count, rating (when set), status, and completion date.

### Puzzle row (`PuzzleCell`)

Visual summary shown in the list:

- **Thumbnail** — circular crop of attached photo, or puzzle-piece SF Symbol placeholder
- **Name** — headline, up to 3 lines, capitalized
- **Rating** — read-only `RatingsView` star summary when rating is set; hidden for unrated puzzles
- **Metadata** — piece count and completion date in footnote style

Rows use `brandCardSurface()` styling and adapt between horizontal and stacked layouts.

### Puzzle detail (`PuzzleDetail`)

Read-only detail view with inline edit mode toggled from the navigation bar.

**Read mode** (`PuzzleDetailContent`; rows come from `PuzzleDetailFacts`, and empty fields are left out):

| Card | Content |
|---------|---------|
| Summary | Swipeable photos (or placeholder), name, brand and year, status, missing pieces and loan badges, stars, difficulty, tiles for pieces, time, and days |
| Progress | Ring, percent, status, date, slider (hidden once completed), **Puzzle again** |
| Timer | To-Do and In progress only |
| On loan | Who, when, due back (overdue in the warning color), **Mark returned** |
| Completion history | Newest-first logs; tap to edit, trash to remove |
| Details | Notes, Your build, In your collection, The puzzle (barcode row copies), Tags |
| Undo banner | Same-session (5 min) **Undo** after marking Complete by accident |

**Edit mode** reuses `PuzzleFormInternal` inline. Tapping **Save** calls `PuzzleStore.update(puzzle:)` and returns to read mode.

**Adaptive layout**: Two columns when the page is at least 660pt wide (iPhone landscape, full-width iPad) and text is below the accessibility sizes; otherwise one.

### Stats and insights

#### Collection stats (`CollectionStatsView`)

A dedicated **Stats** tab shows collection-wide aggregates computed from existing puzzle fields — no extra schema or account required.

| Stat | Source | Display |
|------|--------|---------|
| Puzzles completed | `status == Completed` | Hero card |
| Total pieces assembled | Sum of `pieces` (completed) | Hero card |
| Backlog size | `status == To-Do` | "On your shelf" |
| Average rating | Mean of `rating` (completed, non-zero) | Shown when any rated completions exist |
| Go-to piece count | Mode of `pieces` (completed); median when all unique | Shown when completed puzzles have piece counts |
| Time at the table | Sum of `estimatedTimeSpent` (completed with hours and minutes set) | Friendly hours/minutes label |
| Finished this month / year | `completionDate` vs. current calendar period | "This year" section |
| Biggest / smallest completed | Max/min `pieces` (completed) | "Piece counts" section when applicable |

VoiceOver reads each card as a combined label (title + value + optional subtitle). UI tests target `A11yID.collectionStatsScreen` and hero card identifiers.

When the catalog is empty, hero cards show zeros and a short prompt encourages adding puzzles.

Logic lives in `CollectionStats.compute(from:)` (`CollectionStats.swift`) for unit testing without SwiftData.

#### Per-puzzle detail metrics

| Row | When shown |
|-----|------------|
| Status, completion date, time spent, piece count | When set on the puzzle |
| Puzzle pace | Time bucket — Quick finish / Weekend puzzle / Marathon project — when hours and minutes are both set |
| Pace | Hours (or minutes) per 1,000 pieces when piece count and full time estimate are set |

**Pieces per minute** was removed. Pace metrics live in `PuzzleDetailMetrics.swift` and only appear when time is fully entered (both hours and minutes), matching collection stats time aggregation.

#### Known gaps (planned)

Milestones, year-in-review, and widget are not implemented yet.

See [roadmap.md — Stats and collection insights](roadmap.md#stats-and-collection-insights) for the phased plan.

#### List and search (1.0)

`PuzzleList` includes status segments, name search, sort menu, and star ratings on rows when set.

---

The form is presented as a sheet for new puzzles or inline on the detail screen for edits.

#### Required and optional fields

| Field | Type | Required | Notes |
|-------|------|----------|-------|
| Name | Text | **Yes** | Submit disabled when empty |
| Pieces | Integer | No | Number pad keyboard |
| Status | Picker | No | `To-Do` (default), `In-Progress`, or `Completed` |
| Rating | Picker | No | 0 (N/A) through 5.0 in half-star steps |
| Difficulty | Picker | No | 0 (N/A) through 5 |
| Hours spent | Integer | No | Part of `PuzzleTime` |
| Minutes spent | Integer | No | Part of `PuzzleTime` |
| Completion date | Date picker | No | Graphical style; defaults to today |
| Photo | Image | No | Camera or photo library |

#### Rating scale

Ratings use half-star granularity:

```
0 (none), 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0
```

Stored as `Double` (`Puzzle.Rating.rawValue`). The form and detail use the visual `RatingsView` half-star control; tap left/right halves of each star to set half-step ratings. VoiceOver can adjust with swipe up/down.

#### Difficulty scale

Difficulty is an integer 0–5 stored as a string enum (`"0"` through `"5"`). `0` displays as N/A.

#### Time spent

`Puzzle.PuzzleTime` holds optional hours and minutes. Serialized as `"2hr:30min"` in export dictionaries and split into `estimatedTimeHours` / `estimatedTimeMinutes` on `PuzzleRecord`.

#### Photo attachment (`ImagePickerView`)

| Action | Source | Presentation |
|--------|--------|----------------|
| Choose photo | Photo library | Sheet |
| Take photo | Camera | Full-screen cover |

Photos are stored as JPEG at **0.30 compression quality** in SwiftData (`@Attribute(.externalStorage)` on `imageData`). Camera usage requires the `NSCameraUsageDescription` Info.plist key.

The form **Submit** button calls `PuzzleStore.add(puzzle:)` and dismisses the sheet on success. Errors surface via `ErrorHandling` alert.

---

## Data model and persistence

### Puzzle (`PuzzleObject.swift`)

`Puzzle` is an `ObservableObject` used in SwiftUI bindings. Each puzzle has a stable `UUID` primary key.

### PuzzleRecord (SwiftData)

`PuzzleRecord` is the `@Model` persisted on device:

| Field | Swift type | Maps to |
|-------|------------|---------|
| `id` | `UUID` | Puzzle identity |
| `name` | `String` | Title |
| `pieces` | `Int?` | Piece count |
| `rating` | `Double` | `Rating.rawValue` |
| `difficulty` | `String` | `Difficulty.rawValue` |
| `estimatedTimeHours` | `Int?` | Hours component |
| `estimatedTimeMinutes` | `Int?` | Minutes component |
| `completionDate` | `Date` | When finished (or target date for To-Do) |
| `status` | `String` | `To-Do`, `In-Progress`, or `Completed` |
| `imageData` | `Data?` | JPEG bytes, external storage |

Conversion helpers:

- `PuzzleRecord(from:)` — create record from `Puzzle`
- `apply(from:)` — update record in place
- `toPuzzle()` — hydrate `Puzzle` for the UI

### PuzzleStore

`PuzzleStore` is the single source of truth for the puzzle array in memory. All operations use **SwiftData** only.

| Operation | Behavior |
|-----------|----------|
| `fetchPuzzles()` | `FetchDescriptor` sorted by `completionDate` desc |
| `add(puzzle:)` | Insert `PuzzleRecord`, append to array |
| `update(puzzle:)` | Find record by ID, `apply(from:)`, save |
| `delete(at:)` | Delete records, remove from array |

State: `idle` → `fetching` → `done`.

Analytics events on CRUD and load failure — see [telemetry.md](telemetry.md).

---

## Navigation and shell

### Tab bar (`PuzzleTabbar`)

Three tabs inside a `NavigationStack`:

| Tab | Icon | Content |
|-----|------|---------|
| Puzzles | `list.bullet.circle.fill` | `PuzzleList` |
| Stats | `chart.bar.fill` | `CollectionStatsView` |
| Settings | `gearshape` | `SettingsView` |

Navigation title reflects the active tab ("Puzzle Buddy", "Collection Stats", or "Settings"). Brand background and accent tint applied globally.

### Settings (`SettingsView`)

| Section | Content |
|---------|---------|
| Display | Appearance picker |
| Collection | Demo data, delete all |
| Help & Legal | Privacy Policy, Support, Accessibility (GitHub Pages links) |
| About | App version from `PuzzleBuddyApp.version` |

**IPDb import / export:** Settings UI **removed in 1.1.0** (no usage since launch). Parsers/exporters remain in the tree for a possible re-ship — see [FutureIdeas/backlog.md](../FutureIdeas/backlog.md) and [specs/planned/collection-import-export.md](../specs/planned/collection-import-export.md).

Legal URLs point to `https://jacobrozell.github.io/PuzzleBuddy/`.

---

## Observability

All telemetry goes through `AppLog.shared`. Full allowlists, Crashlytics behavior, and bootstrap rules: **[telemetry.md](telemetry.md)**.

Summary:

| Principle | Implementation |
|-----------|----------------|
| Allowlist only | `PuzzleAnalyticsEventMapping` in `AppLogging.swift` |
| No PII | `LogRedaction` + breadcrumb format `[category] eventName` |
| Release-only remote | Debug off unless `-firebase_analytics_debug` |
| CI-safe | Placeholder plist → Firebase inactive |

Firebase products: **Analytics + Crashlytics** only ([firebase-setup.md](firebase-setup.md)).

---

## Future: accounts and cloud sync

Not in the app. Spec: [specs/planned/auth-cloud-sync.md](../specs/planned/auth-cloud-sync.md).

---

## Design system

Defined in `DesignTokens.swift`:

| Token group | Purpose |
|-------------|---------|
| `Brand` | Semantic colors — background, card, accent, text (light/dark adaptive) |
| `DS.Spacing` | Layout constants (`s2`–`s6`) |
| `DS.Radius` | Corner radii (`md`, etc.) |
| `BrandBackground` | Animated gradient; flat color when Reduce Motion is on |
| `BrandPrimaryButtonStyle` / `BrandSecondaryButtonStyle` | Capsule buttons |
| `A11yID` | Centralized accessibility identifiers for UI tests |

### Animations

- **Brand background** — animated gradient on splash and screens; flat color when Reduce Motion is on
- **Reduce Motion** — brand background and splash pulse respect `@Environment(\.accessibilityReduceMotion)`

### Adaptive layout

`AdaptiveLayout.swift` provides helpers for:

- Wide detail layout (side-by-side panels on iPad and iPhone landscape)
- Readable content width on iPad and iPhone landscape
- Stacked row layout (large Dynamic Type only — not landscape)
- Tab bar clearance for floating add button
- Filter controls wrap in landscape via `ViewThatFits`

---

## Accessibility (current state)

Phase 1 accessibility work is complete. See [wcag.md](wcag.md) and [../accessibility/accessibility_todo.md](../accessibility/accessibility_todo.md) for the full conformance picture.

### Implemented today

| Area | Coverage |
|------|----------|
| VoiceOver labels | Puzzle form, list rows, detail rows, settings, shopping mode, import summary |
| Accessibility identifiers | `A11yID` on list, form, settings, onboarding, splash, barcode, shopping, import/export |
| Reduce Motion | Brand background, splash pulse, shopping flash |
| Dynamic Type | Adaptive row layouts in `PuzzleCell` and detail rows; scroll chrome at accessibility sizes and in landscape |
| Automated audits | `XCUIAccessibilityAudit` on list, settings, stats, form, detail; landscape layout tests |

### Known gaps (planned)

- Image picker needs explicit accessibility labels for chosen photos (partially done)
- Localization not yet implemented

---

## Platform and permissions

| Requirement | Value |
|-------------|-------|
| iOS deployment target | 18.0+ (SwiftData) |
| Devices | iPhone and iPad |
| Camera | Required for "Take photo" — `NSCameraUsageDescription` |
| Photo library | Implicit via `UIImagePickerController` |

---

## Testing hooks

| Hook | Purpose |
|------|---------|
| `-ui_testing_bypass_onboarding` | Skip onboarding in UI tests |
| `-ui_testing_seed_puzzles` | Seed demo puzzles |
| `-disable_firebase_analytics` | Disable Analytics + Crashlytics |
| `UITestSupport` | Centralized UI test detection |
| Preview fixtures | `Puzzle.fixture()`, `PreviewSupport` |

See [testing.md](testing.md) for CI and test suite details.

---

## Related documentation

| Document | Topic |
|----------|-------|
| [architecture.md](architecture.md) | Layers, dependencies, SwiftData overview |
| [swiftdata-migrations.md](swiftdata-migrations.md) | Schema versions + how to migrate |
| [roadmap.md](roadmap.md) | Future releases and planned features |
| [firebase-setup.md](firebase-setup.md) | Firebase Console configuration |
| [analytics.md](analytics.md) | Logging and privacy rules |
| [wcag.md](wcag.md) | Accessibility conformance guide |
