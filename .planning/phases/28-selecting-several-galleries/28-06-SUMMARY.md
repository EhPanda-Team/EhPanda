---
phase: 28-selecting-several-galleries
plan: "06"
subsystem: favorites
tags: [selection, macos, finder, menu, alert, voiceover]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Favorites batch actions, confirmations, and addBatch in GalleryFavoritesReducer (28-03)"
provides:
  - "Finder-style select-on-click and reducer-owned selection for macOS Favorites"
  - "Batch favorites confirmation for 2+ removals and batch-add routing from context menus"
  - "macOS VoiceOver selection count announcements (paused during marquee drags)"
affects: [28-07, 28-09]

key-files:
  created:
    - AppPackage/Tests/GalleryListComponentsTests/MacFinderSelectionTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesMacSelectionTests.swift
  modified:
    - AppPackage/Sources/GalleryListComponents/Selection/GalleryListSelection.swift
    - AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/GalleryListComponents/GalleryGridSelectionMenu.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesBatchTests.swift

key-decisions:
  - "GalleryList keeps local selection state for browse pages that pass no selection, while Favorites owns its selection in FavoritesReducer and uses MacGalleryClickStyle.select"
  - "GalleryFavoritesPresentation presents removeConfirmation on macOS so every browse page and Downloads share the same single alert when removing 2+ favorites"
  - "VoiceOver announces each selection count change on macOS and pauses intermediate marquee drag updates until mouseUp"

requirements-completed: [SELECT-03, SELECT-04, SELECT-07]

completed: 2027-01-01
status: complete
---

# Phase 28 Plan 06: Selecting Several Favorites on macOS Summary

**Finder-style select-on-click on macOS Favorites, batch menu layout verification, single confirmation alert for 2+ removals, and VoiceOver count announcements.**

## Task Commits

1. **Finder-style clicks on the macOS Favorites page** - `18e2f1136` (feat)
2. **The menu for several favorites, one alert and spoken counts** - `7100990a0` (feat)

## What Changed

- `GalleryListSelection` gained `MacGalleryClickStyle` (`.open` default for browse pages, `.select` for Favorites) and macOS reducer callbacks (`selectMac`, `selectAllMac`, `updateMacMarquee`, `clearMac`, `onMacMarqueeStateChange`), plus macOS `selectionAnnouncements(_:isPaused:)` support.
- `GalleryGridTile` uses immediate selection on plain click and double-click-to-open (including on the cover) when `macClickStyle == .select`, leaving `Read` in the single-gallery context menu and accessibility actions, while other browse pages retain `.open`.
- `GridList` delegates to `FavoritesReducer` when `selection` is passed, adds `.focusable()` + `.focusEffectDisabled()` + `.onKeyPress(.return)` to open a single focused selection, and keeps local state for all other pages.
- `FavoritesReducer` handles `.selectGallery`, `.selectAllVisible`, `.updateMarqueeSelection`, and prunes macOS selections whenever loaded galleries change.
- `GalleryGridSelectionMenu` separates `GalleryGridBatchMenuLayout` for cross-platform testing of section/item order (`Copy Link`, `Open in Browser` | `Add to Favorites`, `Change Category`, `Remove from Favorites`).
- `View+GalleryFavorites` routes `onAddBatch` to `.addBatch`, asks `.openRemoveConfirmation` for 2+ removals (keeping single removal immediate per G-09), and presents `.confirmationDialog` on macOS.

## Test Results

- `t1-mac` (macOS, `GalleryListComponentsTests` + `FavoritesFeatureTests/FavoritesMacSelectionTests`): 41 of 41 passed (36 test methods).
- `t1-iphone` (iPhone simulator, `GalleryListComponentsTests` + `FavoritesFeatureTests`): 108 of 108 passed (86 test methods).
- `t2-mac` (macOS, `GalleryFeatureTests` + `GalleryListComponentsTests` + `AppToolsTests/SelectionPlatformSourceTests`): 636 of 636 passed (385 test methods).
- `t3-mac` (macOS, `GalleryListComponentsTests` + `FavoritesFeatureTests` + `GalleryFeatureTests`): 701 of 701 passed (433 test methods).
- `t3-iphone` (iPhone simulator, `GalleryListComponentsTests` + `FavoritesFeatureTests` + `GalleryFeatureTests` + `AppToolsTests/SelectionPlatformSourceTests`): 718 of 718 passed (442 test methods).
- `Scripts/lint/lint_check.py --swiftlint all`: no violations.
- `Scripts/lint/platform_build_check.py --platform macos`: passed with zero warnings or errors, public API check clean, Info.plist check clean.

## Not Verified

- Live comparison of the running macOS app against `Favorites-Selection-Mac` (light/dark, interactive mouse/keyboard/VoiceOver walkthrough): not launched because opening a macOS app window on screen is disallowed under the headless rule (`common-rules.md`).
- Full `FeatureTests` / `FeatureTests-macOS` test plans (scheduled for the second machine).
