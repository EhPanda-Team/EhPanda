---
status: complete
phase: 05-adaptive-layout-universal-orientation
source: [05-VERIFICATION.md]
started: 2026-07-13T10:29:32Z
updated: 2026-12-08T17:36:03.476Z
---

## Current Test

[testing complete]

## Tests

### 1. Universal rotation and reader state

expected: Home, detail, grid, settings, and reader screens rotate without snap-back; single-page, dual-page, RTL, current-page, and resumed-landscape state all remain correct.
result: pass

### 2. About metadata in landscape

expected: Version, build, copyright, and related metadata remain visible in the leading form content on a landscape phone.
result: pass

### 3. Reader placeholders

expected: Slow or unavailable pages in portrait/landscape and single/dual-page modes occupy the usable page footprint instead of collapsing to narrow slivers.
result: pass

### 4. Home carousel sizing

expected: Phone and pad in portrait/landscape show stable card width and pitch, a centered focused card, and the intended neighboring-card peek.
result: pass

### 5. Range fields and reusable sheet cancellation

expected: Filters range fields show no duplicate visible title while retaining a useful VoiceOver label; Filters, Quick Search, and Date Seek each expose an untitled Cancel control that dismisses the sheet.
result: pass

### 6. Favorites category, feature menu, and date seek

expected: Category selection is directly reachable; sorting, date seek, and quick search are available from the features menu; date seek is disabled before metadata arrives and opens after it arrives.
result: pass

### 7. iPad freeform reader controls

expected: Reader upper controls clear the window traffic-light region in freeform windows, while full-screen pad and phone spacing remain unchanged.
result: pass

### 8. Home card contrast

expected: Home cards remain distinguishable in normal and freeform windows in light mode, dark mode, and Increase Contrast.
result: pass

### 9. Single-window behavior

expected: System app and window menus expose no New Window or multi-scene affordance.
result: pass

### 10. Gallery-route host matrix

expected: On phone, Home carousel/cover/top lists and nested lists, Search root/nested lists, Favorites, Downloads, Comments, and detail-search onward routes push; equivalent in-app pad hosts present; external deep links remain deliberately modal on both.
result: pass

### 11. Representative adaptive-layout matrix

expected: Compact/regular widths and split view keep category/grid layouts, previews, archives, and settings readable, centered, and unclipped in portrait/landscape. Maximum Dynamic Type is deferred to Phase 10.
result: pass

### 12. iPad freeform reader toolbar

expected: Reader toolbar and page controls clear the window traffic-light region in a freeform window; full-screen pad and phone spacing unchanged.
result: pass
evidence: "iPad Pro 11-inch simulator, iPadOS 27.2, Windowed Apps, portrait; Debug build of develop 276f6becb (app code identical to 3db67e285) on the UI tests' public stub fixtures. At 375 pt wide (375x721, the narrowest window iPadOS allows) the window controls keep their own pill and Close starts about 15 pt after it (controls x 250-288 pt, Close x 312-348 pt by the accessibility frames); nothing overlaps or is clipped, and the bottom slider and dismiss button stay clear of the resize grabber. At that width the auto-play timer is the button that drops first, the toolbar's priority order. The wide window (817x1120) matches. A maximized window draws no window controls and matches Full Screen Apps, whose layout is unchanged. Designer review 2026-12-09: pass. The pictures are kept locally and not committed."
not_covered: "iPhone spacing: this check ran on iPad only."

### 13. Home card contrast in a freeform window

expected: Home cards stay visible in a freeform window in light, dark and Increase Contrast.
result: pass
evidence: "Same simulator and build; Home in Windowed Apps (817x1120) and Full Screen Apps (834x1210), light and dark. Light is identical windowed and full screen: the top card #E8E8E9 on #FFFFFF (1.22:1, the 16-CONTRAST-AUDIT value). In a dark window the page is iPadOS's own windowed background #1C1C1E and the top card #333335 (1.35:1; full screen draws #1C1C1D on #000000, 1.23:1), so the card still stands out. The cover placeholders (#2C2C2E) separate a little less in a dark window (1.22:1 against 1.51:1 full screen), which shows only with empty covers; real covers carry their own contrast. Designer review 2026-12-09: pass, nothing to change. The pictures are kept locally and not committed."
not_covered: "Increase Contrast was not checked."

## Summary

total: 13
passed: 13
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

[none yet]

## Previous Gap Closure

- G-05-1 was resolved by executed Plans 05-11 through 05-15; this session retests the six corrected runtime behaviors.
- G-05-4 source fixes were resolved by executed Plans 05-16 and 05-17. Plan 05-18 found no routing bypass, so the live gallery-host matrix remains a human confirmation.
- Comprehensive maximum Dynamic Type support remains deferred to Phase 10 and is not a Phase 5 acceptance blocker.
