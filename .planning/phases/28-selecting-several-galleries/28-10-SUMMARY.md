---
phase: 28-selecting-several-galleries
plan: "10"
subsystem: gallery-lists
tags: [selection, favorites, toolbar, grid, ios, ipados]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Select mode on Favorites (28-01)"
provides:
  - "SelectionBarContent: Select All or Deselect All, the count, a one-tap layout switch and an icon-only confirm button"
  - "SelectionToolbar and SelectionToolbarButton: the one-line action row, placed clear of the fold of iPhone Duo"
  - "Tabs that stay in a regular width and leave in a compact width while selecting"
  - "Two gallery grid columns only on iPhone; iPad back to adaptive columns"
affects: [28-03, 28-04, 28-05]

key-files:
  created:
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionBarContent.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionToolbar.swift
    - AppPackage/Sources/GalleryListComponents/Platform/GalleryGridIdiom.swift
    - AppPackage/Tests/AppToolsTests/SelectionPlatformSourceTests.swift
    - AppPackage/Tests/HostedViewTests/SelectionToolbarTests.swift
  modified:
    - .swiftlint.yml
    - AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift
    - AppPackage/Sources/AppFeature/View/Library/LibraryView.swift
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryListComponents/GalleryGridLayout.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Tests/AppToolsTests/PointerHoverAuditTests.swift
    - AppPackage/Tests/AppToolsTests/PointerHoverScanner.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesSelectionTests.swift
    - AppPackage/Tests/HostedViewTests/GalleryGridColumnsTests.swift

key-decisions:
  - "Only the confirm button is pinned at the trailing edge: on iOS 27.3 the bar showed just the first of two items placed there"
  - "The action row's type stops at Extra Large, with a lint rule that allows only that cap in that file (owner decision)"
  - "While selecting, the tabs stay in a regular width and leave in a compact one (owner decision, G-06)"
  - "Changing the Favorites category ends select mode already here; the plan for it was 28-03"

requirements-completed: []

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 10: Selection Bar and Action Row Summary

**Favorites has the finished bar of select mode and its action row, both as shared components. Move and Remove are shown and off; 28-03 wires them up.**

## Task Commits

1. **Category change ends select mode** - `690ace5ff` (fix)
2. **Hover audit allowance for the layout menu of 28-01** - `9e2d084b0` (test)
3. **Selection bar and action row on Favorites** - `ac7caf2fd` (feat)
4. **Planning records** - `ab9e1667b` (docs)
5. **No way back while selecting in a narrow window** - `cd2a34934` (fix)

A separate fix, `6d4928ad5`, keeps two grid columns only on iPhone. The earlier `664a47334` had applied that floor to iPad too.

## Test Results

The tree of the commits above was tested as build fs16. The back button fix that followed was tested as build fs17.

| Run | Result |
| --- | --- |
| iOS (`FeatureTests`, iPhone Air simulator, iOS 27.3): `SelectionToolbarTests`, `GallerySelectionCellTests`, `GalleryLayoutPickerTests`, `GalleryListFavoritesAccessibilityTests`, `GalleryGridColumnsTests`, `FavoritesFeatureTests`, `AppToolsTests`, `LibraryNavigationTests`, `GalleryListComponentsTests` | 195 tests (396 runs with arguments) passed, 0 failed |
| macOS build | No warning in repository code |
| visionOS build | No warning in repository code |

fs17 ran the same iOS test list on an iPhone 18 Pro simulator, iOS 27.3: 196 tests (397 runs with arguments) passed, 0 failed, among them the new `selectingTakesTheWayBackAway`. The macOS and visionOS builds showed no warning in repository code.

Five probes each broke one behaviour on purpose, and each turned the intended test of `SelectionToolbarTests` red: a text label on the confirm button, a confirm button that is not pinned, no confirm button (five tests), tabs kept by the view, and tabs kept in a compact width.

SwiftLint, the app storage isolation check, `check_repo.py` and `check_catalogs.py` (26 catalogs, 1,358 keys) passed on the committed tree.

## Live Check

Simulators on iOS 27.3, stubbed network with fixture data.

Build fs16:

- iPhone (402 x 874 pt): list and grid match `Favorites-Selection-iPhone` and `Favorites-Grid-Selection-iPhone`, light and dark. While selecting, the tabs and the search field are gone. After the confirm button both are back.
- 11-inch iPad Pro, landscape: compared with `Favorites-Selection-iPad`, light and dark. The tabs stay at the top while selecting, and the sidebar and the search field stay. The Front Page grid has six columns.
- iPhone SE (375 pt), German, largest text size: compared with the board at that size. A long press shows the Large Content Viewer for `Deselect All`, the layout switch, the confirm button, Move and Remove. The viewer calls the confirm button by the system's word for it.
- iPhone Duo, closed, open and half folded: the action row stays clear of the fold when the fold is active. Open and flat, the fold is inactive and the row crosses the middle.

Differences from the boards, and what was decided:

- The grid ground stays white. The boards were wrong and are being corrected; `28-CONTEXT.md` D-03 and the expected text of this plan now say so.
- The count on iPhone Duo may sit where iOS places it, even on the fold: it is a label, and only buttons move off the fold. G-16 records the exception.
- Move and Remove are drawn enabled and are off until 28-03.

iPad window 375 pt wide:

- The grid has one column (two in a build without the fix). While selecting, the tabs are gone and the count is left out.
- The collapsed split view kept its back button next to `Select All`, and tapping it left the column with select mode open. Fixed in fs17: while selecting there is no back button, and a swipe that goes back while browsing does nothing. After confirming, the button and the swipe are back. Photos behaves the same on a pushed page: `Select All` takes the back button's place and the swipe does nothing.
- After confirming, the title comes back as the small inline title, not the large one, until the list is pulled. It follows from switching the title display to inline while selecting; accepted.
- After the window is widened again the search field is missing, as on Downloads. This is the system's behavior; accepted.

Pictures: `.airbuild/jobs/phase-28/10/live/` (`boards-iphone.png`, `boards-ipad.png`, `se-ax5.png`, `se-lcv.png`, `duo.png`, `narrow-back-and-title.png`, `narrow-search.png`, `fix/compare-photos.png`).

## Deviations from Plan

- The tabs are hidden by the width, not always on iPad (G-06 was answered differently).
- `.swiftlint.yml` changed for the type cap of the action row.
- `ReduceMotionGatingSourceTests` did not change: this plan adds no motion.
- The iPad grid fix is outside this plan.

## Not Verified

- A change of tab or sidebar destination ends select mode only with 28-05.
- VoiceOver was not run by hand; hosted tests cover the order and the names.
- No physical device was used.

## Next Phase Readiness

28-03 and 28-04 can add their actions to `SelectionToolbar` without changing the components.
