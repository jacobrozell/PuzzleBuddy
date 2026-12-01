# Home screen widget

**Target:** 1.2.0, started on `release/1.2.0`  
**Plan:** [1.2.0-extensions-and-tips.md](../../docs/implementation/1.2.0-extensions-and-tips.md)

## In this slice

- **On the table:** the current puzzle (title, brand, pieces, progress bar, timer or days out, cover on medium). The footer names the next to-do. When nothing is in progress, the headline is that to-do. Tap opens that puzzle.
- **Collection:** shelf counts and a status mix bar, plus the name of the puzzle on the table. Small shows finishes this month. Medium shows two stat lines. Large and extra large add this year’s finish chart, a pace chart, and up to four stat lines. Tap opens Stats.
- **Analytics:** `widget_opened` with `widget_kind` and `widget_action`. No puzzle id or title.
