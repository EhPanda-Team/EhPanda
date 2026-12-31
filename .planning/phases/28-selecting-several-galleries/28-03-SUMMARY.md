---
phase: 28-selecting-several-galleries
plan: "03"
subsystem: favorites
tags: [selection, favorites, batch, confirmation, ios, ipados]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Select mode on Favorites (28-01), the selection bar and the action row (28-10)"
provides:
  - "One move and one remove request for a whole selection, with one failure toast"
  - "A Favorites selection that ends, stays or is pruned as the design says"
  - "Move and Remove on the Favorites page, with the running state and the VoiceOver count"
affects: [28-04, 28-05, 28-08]

key-files:
  created:
    - AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesBatchTests.swift
    - AppPackage/Tests/GalleryListComponentsTests/GallerySelectionAnnouncementTests.swift
    - AppPackage/Tests/HostedViewTests/FavoritesSelectionViewTests.swift
  modified:
    - AppPackage/Sources/AppComponents/AppAlertState.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift
    - AppPackage/Sources/GalleryListComponents/Selection/GalleryListSelection.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionBarContent.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionToolbar.swift
    - AppPackage/Tests/AppComponentsTests/FavoritesComponentsTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesSelectionTests.swift
    - AppPackage/Tests/HostedViewTests/DownloadsFavoritesAccessibilityTests.swift

key-decisions:
  - "The list does not reload at all while selecting, whoever asks, because a reload reads the first page alone"

requirements-completed: []

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 03: Move and Remove on Favorites Summary

**A selection on Favorites can be moved or removed, with one request each. Two things are open: the pull gesture still shows its spinner while selecting (G-14), and VoiceOver, pointer and arrow keys were not tried in the running app.**

## Task Commits

1. **One request each for move and remove** - `83a744f93` (feat)
2. **End, keep and prune the selection** - `0cd917c5b` (feat)
3. **The Favorites page** - `948f0c716` (feat)

## Test Results

| Run | Result |
| --- | --- |
| iOS (`FeatureTests`, iPhone 18 Pro simulator, iOS 27.3): `FavoritesSelectionViewTests`, `SelectionToolbarTests`, `GallerySelectionCellTests`, `GalleryLayoutPickerTests`, `GalleryListFavoritesAccessibilityTests`, `DownloadsFavoritesAccessibilityTests`, `GalleryGridColumnsTests`, `FavoritesFeatureTests`, `GalleryFeatureTests`, `AppComponentsTests`, `AppToolsTests`, `GalleryListComponentsTests`, `LibraryNavigationTests`, `DownloadsFavoritesTests` | 592 tests passed, 0 failed |
| iPad simulator, iPadOS 27.3: `FavoritesSelectionViewTests` | 4 passed, 0 failed |
| macOS build | No warning in repository code; no shared public declaration names an AppKit type |
| visionOS build | No warning in repository code; no shared public declaration names a UIKit type |

After the full run, only the order test of `FavoritesSelectionViewTests` changed. It expected one layout on both devices; it now compares top edges and order. The suite ran again on both simulators, 4 of 4 each. That rerun replaced the result bundle of the full run.

SwiftLint, the app storage isolation check, `check_repo.py`, `check_catalogs.py` (26 catalogs, 1,358 keys) and `git diff --check` passed on the committed tree.

## Live Check

iPhone 18 Pro and 11-inch iPad Pro simulators on iOS 27.3, stubbed network with fixture data, built from the committed sources.

- iPhone: list, grid and confirmation match `Favorites-Selection-iPhone`, `Favorites-Grid-Selection-iPhone` and `Favorites-Remove-Confirmation-iPhone`, light and dark. At the largest text size the list and the grid match the boards of that size; the confirmation and the picker show all of their text.
- Confirmation: the text is that of `28-STRINGS.json` ("removed from Favorites"); the board sheet draws "removed from your Favorites". The popover points at Remove.
- Remove of two galleries: both leave the list and the mode ends. Move of two galleries in All: they stay, show the favorite heart, and the mode ends.
- Forced failures of move and of remove: one toast each, with the right title, and the selection stays.
- A layout switch keeps the selection and, on iPhone, the gallery at the top. A rotation keeps the selection and the open confirmation.
- Reduce Motion: bars and badges appear and leave without sliding.
- iPad: compared with `Favorites-Selection-iPad`. The tabs, the sidebar and the search field stay; the ground is grouped over the list and white over the grid; the list fades under the action row. The grid matches the board in light and dark; the confirmation and the move picker are as expected.
- iPad keyboard: Escape ends select mode. Tab goes to the search field, and typing there ends select mode, as the behavior file says.

Pictures: `.airbuild/jobs/phase-28/03/live/`.

## Open

- **Pull to refresh while selecting (G-14): closed.** Nothing reloads and the selection stays, but a pull still shows the refresh spinner. SwiftUI has no switch for `refreshable`, and edit mode does not remove the control either (tried in a probe). Attaching the modifier only outside select mode would rebuild the list and lose the exact scroll position. The designer's answer (2026-12-31): the spinner stays.
- **iPad grid pushed to the side: closed.** With the grid scrolled, a rotation moved its content right by part of the sidebar's width, also outside select mode. `1f09fc668` keeps the grid in place; `038199889` also shows the whole text of a long toast. Run on a second Mac at `6a8483f95`: the iPad tests for the grid position and the toast pass with the fixes and fail without them (the grid's columns at 976 to 1804 pt instead of 336 to 1164 pt, and every toast height test); `GallerySelectionCellTests` and `GalleryGridColumnsTests` pass on iPhone in both trees. A wide run of the same commit (iPhone tests, macOS build, visionOS build) passed.

## Deviations from Plan

- `FavoriteCategoryPickerSheet.swift` did not change: the existing picker already marks a category from the request.
- The selection components of 28-10 changed for the running state, the Escape shortcut and the announcement.
- The reload is refused in the reducer for every caller, not only for the pull.

## Not Verified

- VoiceOver was not run: the simulator has none. Hosted and unit tests cover names, order and announcements.
- Hover, pointer click and secondary click: the tools used send touches and keys only.
- Arrow keys, Space and Return: the injected keys put no focus on a gallery, in select mode or outside it, also after setting the Full Keyboard Access default.
- The progress view of a running request was not seen live, because the stubbed requests answer at once.
- No physical device was used.

## Next Phase Readiness

28-04 and 28-08 can use the batch requests and the running state. 28-05 must keep a second tap on the Library tab from reloading while Favorites is selecting.
