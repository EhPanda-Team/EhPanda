---
phase: 24-favorites-actions
plan: "03"
type: execute
subsystem: gallery-list-favorites-actions
tags: [favorites, gallery-list, tca, sharing, accessibility, cross-platform]
requires:
  - phase: 24-01
    provides: FavoritesClient, FavoriteMark, @Shared(.favoriteMarks), Gallery.applying(favoriteMarks:user:)
  - phase: 24-02
    provides: 6-locale favorites copy, FavoriteCategoryPickerSheet, GalleryFavoritesMenuSection, GalleryFavoritesAccessibilityActions, AppAlertState.favoritesFailure
provides:
  - GalleryFavoritesReducer and View.galleryFavorites reusable favorites mutation, toast/ErrorInfoView, and VoiceOver category picker sheet mechanism (with batch move/remove seams for Phase 28 and Downloads reuse for Plan 24-04)
  - Live @Shared(.favoriteMarks) heart indicators in GalleryDetailCell and GalleryThumbnailCell across all 8 GalleryList surfaces and Downloads
  - Unified GalleryList row and grid context menus (with lifted grid preview and isSelectionActive seam) and VoiceOver rotor actions
  - Full wiring across all 8 GalleryList screens (Favorites, Front Page, Popular, Watched, Toplists, History, Search Results, Detail Search) with signed-in HTML mark reconciliation (excluding History gdata fetches)
  - FavoritesReducer FAV-09 cache mutation, target-slot invalidation, empty-state, pagination refill, Reduce Motion-gated removal animation, VoiceOver focus restoration, and AppReducer cross-surface forwarding
  - Unit, cache, wiring, and hosted UIKit accessibility tests across GalleryFeatureTests, FavoritesFeatureTests, HomeFeatureTests, and HostedViewTests
affects: [24-04, 24-05, 28, 29]
actuals:
  tasks: 3
  commits: 4
key-files:
  created:
    - AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesReducerTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift
    - AppPackage/Tests/HomeFeatureTests/GalleryListFavoritesWiringTests.swift
    - AppPackage/Tests/HostedViewTests/GalleryListFavoritesAccessibilityTests.swift
    - .planning/phases/24-favorites-actions/24-03-SUMMARY.md
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/AppComponents/GalleryReadInteraction.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageReducer.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
    - AppPackage/Sources/HomeFeature/History/HistoryReducer.swift
    - AppPackage/Sources/HomeFeature/History/HistoryView.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularReducer.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
    - AppPackage/Sources/SearchFeature/SearchReducer.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - AppPackage/Tests/HomeFeatureTests/PaginationContinuationTests.swift
    - AppPackage/Tests/SearchFeatureTests/AnalyticsEmissionTests.swift
key-decisions:
  - "Added optional marksUnfavorited parameter (defaulting to true) on GalleryFavoritesReducer.State.reconcileFetchedGalleries so FavoritesReducer (whose rows are known favorites and whose preview fixtures may omit favoriteTagIndex) records .favorited marks without writing false .notFavorited marks"
  - "Declared GalleryFavoritesAccessibilityActions before Read inside GalleryList.accessibilityActions because SwiftUI hands custom actions to UIKit in reverse declaration order, ensuring VoiceOver reads Read, then Add to Favorites or Change Category, then Remove from Favorites"
  - "Preserved existing @Shared(.favoriteMarks) in HistoryReducer across gdata fetches because gdata responses omit per-user favorite flags"
  - "Gated async client stubs with AsyncStream in GalleryFavoritesReducerTests and FavoritesCacheMutationTests so TestStore asserts intermediate inFlightGIDs and footerLoadingState before subsequent async completions mutate @Shared(.favoriteMarks)"
  - "Renamed dictionary iteration variable from index to category in FavoritesReducer cache helpers to satisfy the custom unchecked_subscript_index_access SwiftLint rule"
requirements-completed: [FAV-04, FAV-05, FAV-06, FAV-07, FAV-08, FAV-09, FAV-10]
design-updated: "2026-12-19"
completed: 2026-12-19
status: complete
---

# Phase 24 Plan 03: GalleryFavoritesReducer, Live Favorite-Mark Cells, and All 8 GalleryList Surfaces

**Implemented reusable `GalleryFavoritesReducer` and `View.galleryFavorites`, live `@Shared(.favoriteMarks)` heart rendering in list/grid cells, unified `GalleryList` context menus and VoiceOver rotor actions across all 8 `GalleryList` screens, and `FavoritesReducer` cache/focus sync with cross-surface forwarding in `AppReducer`.**

## Commits

| Scope | Commit | Description |
| --- | --- | --- |
| Task 1 | `68f3b13dc` | `feat(24-03): add GalleryFavoritesReducer, live favorite-mark cells, and unified GalleryList menus` |
| Task 2 | `ec5f04f69` | `feat(24-03): wire favorites actions across all 8 GalleryList screens and Favorites caches` |
| Task 3 | `02f842023` | `test(24-03): add GalleryList favorites unit, cache, and hosted accessibility tests` |
| Summary | (recorded on commit) | `docs(24-03): record plan 24-03 summary and verification results` |

## What Was Built

### Task 1: Reusable `GalleryFavoritesReducer`, Live Favorite-Mark Cells, and Unified `GalleryList` Menus (`68f3b13dc`)

- Added `AppPackage/Sources/GalleryFeature/GalleryFavorites/GalleryFavoritesReducer.swift`:
  - Scopes `@SharedReader(.setting)`, `@SharedReader(.user)`, `@Shared(.favoriteMarks)`, `inFlightGIDs`, persistent `toast`, and `@Presents destination` (`categoryPicker`, `errorInfo`).
  - Handles single `add`, single/batch `move(gids:slot:)` (`POST favorites.php` only), and single/batch `remove(gids:)` (directly from GID without detail fetch) with per-GID single-flight gating, no optimistic mark switches, `.success`/`.error` haptics, persistent diagnostic error toasts opening `ErrorInfoView`, and signed-in `reconcileFetchedGalleries`.
- Added `AppPackage/Sources/GalleryFeature/GalleryFavorites/View+GalleryFavorites.swift`:
  - Provides `GalleryListFavoriteActions.from(_:isSignedIn:)` and `View.galleryFavorites(_:onCategoryPickerDismiss:)` attaching `.toast`, `ErrorInfoView` sheet, and `FavoriteCategoryPickerSheet` sheet with VoiceOver focus restoration.
- Updated `AppPackage/Sources/AppComponents/GalleryReadInteraction.swift` with `includesAccessibilityAction: Bool = true` so `GalleryList` emits one deterministic `.accessibilityActions` block in exact order (`Read`, then favorites actions).
- Updated `GalleryDetailCell` and `GalleryThumbnailCell` to overlay `@SharedReader(.favoriteMarks)` via `gallery.applying(favoriteMarks: favoriteMarks, user: user)` before rendering `GalleryFavoriteHeart`.
- Unified `GalleryList` row and grid menus (`OptionalContextMenuModifier`, `OptionalPreviewContextMenuModifier` with lifted card preview on grid tiles, `GalleryRowContextMenuContent`), `isSelectionActive` Phase 28 seam, signed-out omission, and VoiceOver `.accessibilityActions`.

### Task 2: All 8 `GalleryList` Screens, `FavoritesReducer` Caches, and Cross-Surface Forwarding (`ec5f04f69`)

- Wired `GalleryFavoritesReducer`, `favoriteActions:`, `galleryFocus:`, and `.galleryFavorites(...)` across all 8 `GalleryList` surfaces: `Favorites`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Search Results`, and `GallerySearch` (Detail Search).
- Reconciled fetched galleries into `@Shared(.favoriteMarks)` when signed in across the 7 HTML-backed surfaces; intentionally preserved existing marks on `HistoryReducer` gdata fetches.
- Implemented all `FAV-09` rules in `FavoritesReducer` (`favorites(.delegate(...))`, pushed `GalleryReducer`, and cross-surface `externalFavoritesRemoved` / `externalFavoritesMoved` / `externalFavoriteAdded`): immediate removal from cached folders, moving out of specific folders while updating rows in `All` (`-1`) and invalidating target-folder caches, empty-state tracking, automatic `fetchMoreGalleries` refill when a visible folder empties with a next page, `pendingVoiceOverFocus` restoration, and Reduce Motion-gated membership removal animation in `FavoritesView`.
- Forwarded confirmed mutations from `gallerySheet`, `homeState`, and `searchState` into `favoritesState` in `AppReducer`.
- Left Home Root non-list cards (`HomeView`, `HomeSectionsView`, `GalleryCardCell`, `GalleryRankingCell`) and Search Root Recently Viewed (`SearchRootView`, `GalleryHistoryCell`) untouched.

### Task 3: Unit, Cache, Wiring, and Hosted Accessibility Tests (`02f842023`)

- Added `AppPackage/Tests/GalleryFeatureTests/GalleryFavoritesReducerTests.swift` (7 tests / 9 runs): server-confirmed add, single + batch move via `moveFavorites`, direct-GID single + batch remove, overlapping in-flight deduplication, parameterized failure handling (`add`, `changeCategory`, `remove`) with persistent toast and `ErrorInfoView`, login-gated category picker routing, and `reconcileFetchedGalleries`.
- Added `AppPackage/Tests/FavoritesFeatureTests/FavoritesCacheMutationTests.swift` (5 tests): remove across `-1` and specific categories with next/previous/empty VoiceOver focus targets, remove-empties-page pagination refill, move removing from specific category while updating `-1` and invalidating target cache, move-empties-page pagination refill, and external cross-surface cache updates.
- Added `AppPackage/Tests/HomeFeatureTests/GalleryListFavoritesWiringTests.swift` (2 tests): signed-in vs signed-out `FrontPageReducer` mark reconciliation, and `HistoryReducer` gdata mark preservation + favorites mutations.
- Added `AppPackage/Tests/HostedViewTests/GalleryListFavoritesAccessibilityTests.swift` (5 tests / 9 runs): hosted UIKit accessibility assertions across both `.row` and `.grid` layouts for signed-out omission, signed-in non-favorite (`["Read", "Add to Favorites"]`), signed-in favorite (`["Read", "Change Category", "Remove from Favorites"]`) with callback invocation, `isSelectionActive` omission, and live `@Shared(.favoriteMarks)` heart visibility on `GalleryDetailCell` and `GalleryThumbnailCell`.

## Reduce Motion Inventory Delta

Updated `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift` for `FavoritesFeature/FavoritesView.swift` membership removal animation gating (`reduceMotion ? nil : .default`):
- `expectedEnvironmentReads`: added `"FavoritesFeature/FavoritesView.swift": 1` (+1 total)
- `expectedTernaryPredicates`: added `"FavoritesFeature/FavoritesView.swift": 1` (+1 total)
- `expectedGateMentions`: added `"FavoritesFeature/FavoritesView.swift": 2` (+2 total)

## Verification Results

1. **Targeted iOS unit and hosted tests (`EhPanda iPhone Air`, iOS 27.3, `FeatureTests` plan):** 475 tests / 835 runs passed, 0 failed, 0 skipped, 0 runtime warnings (`** TEST SUCCEEDED **`).
   - `AppToolsTests`: 10 tests / 10 runs (`PointerHoverAuditTests`: 5/5, `ReduceMotionGatingSourceTests`: 5/5)
   - `FavoritesFeatureTests`: 28 tests / 30 runs (including `FavoritesCacheMutationTests`: 5/5)
   - `GalleryFeatureTests`: 296 tests / 545 runs (including `GalleryFavoritesReducerTests`: 7/9, `GalleryDetailFavoritesTests`: 9/9)
   - `GalleryListComponentsTests`: 16 tests / 21 runs
   - `HomeFeatureTests`: 91 tests / 189 runs (including `GalleryListFavoritesWiringTests`: 2/2)
   - `SearchFeatureTests`: 27 tests / 27 runs
   - `HostedViewTests`: 7 tests / 12 runs (`GalleryListFavoritesAccessibilityTests`: 5/9, `GalleryListErrorViewTests`: 2/3)
2. **App-storage isolation (`Scripts/lint/app_storage_isolation.py check`):** exit 0 (`0 break(s) of the app-storage isolation rule.`).
3. **macOS cross-platform build (`Scripts/lint/platform_build_check.py --platform macos --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 AppKit public API leaks, valid `Info.plist`).
4. **visionOS cross-platform build (`Scripts/lint/platform_build_check.py --platform visionos --scheme AppFeature --scheme EhPanda`):** exit 0 (0 compiler warnings/errors, 0 UIKit public API leaks, valid `Info.plist`).
5. **Full lint gate (`Scripts/lint/lint_check.py`):** exit 0 across all 7 test plans (`FeatureTests`, `VisualTests`, `SnapshotMatrix`, `LiveCheck`, `UITests`, `UITests-iPad`, `AppshotCapture`), SwiftLint over every module, app-storage isolation, public API guard, and `Info.plist` keys (0 findings).
