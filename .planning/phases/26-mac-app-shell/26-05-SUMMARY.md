---
phase: 26-mac-app-shell
plan: "05"
type: execute
subsystem: macos-gallery-lists-home-search-and-library
tags: [macos, gallery-list, home, browse, search, favorites, downloads]
requires:
  - phase: 26-mac-app-shell
    plan: "01"
    provides: "Plain trash and arrow.up.arrow.down toolbar icons across History and Favorites"
  - phase: 26-mac-app-shell
    plan: "02"
    provides: "SearchFieldPlacement .platformDrawer and .platformDrawerAlwaysVisible mapped to .toolbar on macOS"
provides:
  - "Public visibility for FrontPageView, PopularView, WatchedView, ToplistsView, and HistoryView so AppFeature can host Browse sidebar roots directly"
  - "Hidden GalleryLayoutPicker and grid-only macOS density (~133 pt 7-column rhythm at 1040 pt width, 12/16 spacing, 16/20 padding) in GalleryList and DownloadsView without mutating Setting.galleryListPresentation"
  - "Home-Mac layout omitting MiscGridSection, centering filtered-empty state, preserving Popular carousel with HomeSlideshowTags, rendering 7-column GalleryThumbnailCell Front Page row, keeping Toplists ranks 1-3, and exposing Command-R Reload"
  - "macOS toolbar search, Command-R Reload, MacSheet modal dimensions (Filters 560x700, Quick Search 520 pt), and navigationSubtitle on Toplists and Search"
  - "FavoritesView macOS toolbar pull-down Menu for All (-1) and Favorites 0-9 alongside plain arrow.up.arrow.down Sort Order, Date Seek, Quick Search, and Command-R Reload"
affects: [26-04, 26-06, 26-08]
actuals:
  tasks: 4
  commits: 5
  plan_head_before: abd92cf38
  plan_head_after: dbd3326e5
tech-stack:
  added: []
  patterns:
    - "effectiveDisplayMode resolves .grid unconditionally on macOS without mutating persisted Setting.galleryListPresentation"
    - "Adaptive grid column minimum 132 pt with 20 pt horizontal padding fits 7 columns (~132.6 pt) cleanly inside a 1040 pt macOS content column"
    - "macOS Views treat horizontalSizeClass != .compact as regular width for Home slideshow and Toplists sizing"
key-files:
  created: []
  modified:
    - AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/HomeFeature/HomeView.swift
    - AppPackage/Sources/HomeFeature/HomeSectionsView.swift
    - AppPackage/Sources/HomeFeature/HomeView+Sections.swift
    - AppPackage/Sources/HomeFeature/HomeNavigationView.swift
    - AppPackage/Sources/HomeFeature/FrontPage/FrontPageView.swift
    - AppPackage/Sources/HomeFeature/Popular/PopularView.swift
    - AppPackage/Sources/HomeFeature/Watched/WatchedView.swift
    - AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift
    - AppPackage/Sources/HomeFeature/History/HistoryView.swift
    - AppPackage/Sources/SearchFeature/SearchRootView.swift
    - AppPackage/Sources/SearchFeature/SearchView.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
key-decisions:
  - "Kept adaptive grid minimum at 132 pt (maximum 170 pt) with 20 pt horizontal padding so 7 columns (132.57 pt each with 12 pt gaps) fit inside 1040 pt without dropping to 6 columns"
  - "Placed Favorites category selection in a dedicated macOS toolbar pull-down Menu (All -1 and Favorites 0-9) matching Downloads-Mac Filters placement and keeping the sidebar free of per-category rows"
  - "Set MacSheet frame bounds at presentation sites in HomeFeature, SearchFeature, FavoritesFeature, and DownloadsFeature rather than editing QuickSearchFeature or FiltersFeature outside 26-05 file ownership"
requirements-completed: [MAC-02, MAC-03]
coverage:
  - id: T1
    description: "Grid-only macOS layout and density in GalleryListComponents with hidden GalleryLayoutPicker"
    requirement: MAC-02, MAC-03
    verification:
      - kind: unit
        ref: "GalleryListComponentsTests (23 passed, 0 failed)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
  - id: T2
    description: "Public Browse views, macOS Home layout, Front Page GalleryThumbnailCell row, Toplists subtitle, and Command-R Reload"
    requirement: MAC-02, MAC-03
    verification:
      - kind: unit
        ref: "HomeFeatureTests (135 passed, 0 failed)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
  - id: T3
    description: "SearchRoot and SearchView macOS toolbar search, subtitle, Command-R Reload, and MacSheet dimensions"
    requirement: MAC-02, MAC-03
    verification:
      - kind: unit
        ref: "SearchFeatureTests (32 passed, 0 failed)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
  - id: T4
    description: "Favorites macOS toolbar category Menu and grid-only DownloadsView at macOS column density"
    requirement: MAC-02, MAC-03
    verification:
      - kind: unit
        ref: "FavoritesFeatureTests (28 passed, 0 failed), DownloadsFeatureTests (571 passed, 6 expected, 0 failed)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 05: macOS Gallery Lists, Home, Search & Library Summary

**Adapted `GalleryListComponents`, `HomeFeature`, `SearchFeature`, `FavoritesFeature`, and `DownloadsFeature` to grid-only macOS density, `Home-Mac` section layout, macOS `.toolbar` search and filter/category menus, and `⌘R` Reload with zero iOS/iPadOS regression.**

## Accomplishments

- **Grid-only `GalleryListComponents` (`4bab26e02`):** `GalleryLayoutPicker` returns `EmptyView()` on macOS, and `GalleryList` resolves `effectiveDisplayMode` to `.grid` unconditionally on macOS without mutating persisted `Setting.galleryListPresentation`. Tuned macOS `GridList` columns to `GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 12)` with `16 pt` vertical spacing and `20 pt` horizontal / `16 pt` vertical padding so a `1040 pt` content column renders 7 `GalleryThumbnailCell` columns while retaining context menus with zero cover drag.
- **Public Browse views & `Home-Mac` adaptation (`8f1d61863`, `90837781c`):** Exposed `FrontPageView`, `PopularView`, `WatchedView`, `ToplistsView`, and `HistoryView` publicly with neutral APIs so `AppFeature` can host Browse sidebar destinations directly. Disabled Duo split-hinge layout on macOS in `HomeView`, omitted `MiscGridSection` in `HomeSectionsView`, centered Home's filtered-empty state in the macOS content column, kept the Popular carousel with `HomeSlideshowTags` and Toplists ranks 1-3, replaced the Front Page wall with a horizontal `GalleryThumbnailCell` row (`132.5 pt` tile width, `12 pt` spacing), set `ToplistsView`'s period as `.navigationSubtitle`, added `⌘R` Reload on `Home`, `FrontPage`, `Popular`, `Watched`, and `Toplists`, and applied `MacSheet` sizing at `.sheet` presentation sites.
- **`SearchFeature` macOS adaptation (`96189db56`):** Kept `.searchable(..., placement: .platformDrawerAlwaysVisible / .platformDrawer)` in the macOS toolbar, ensured regular-width `SuggestionsPanel` two-column Recent Searches on macOS, added `.navigationSubtitle` ("Search") and `⌘R` Reload to `SearchView`, and sized `FiltersView` (`560x700`), `QuickSearchView` (`520 pt` width), `NewSavedSearchView`, and `DateSeekPickerView` sheets on macOS.
- **`FavoritesFeature` & `DownloadsFeature` (`dbd3326e5`):** Added a macOS toolbar pull-down `Menu` for Favorites categories (`All` `-1`, `Favorites 0-9`) and `⌘R` Reload in `FavoritesView` alongside plain `.arrowUpArrowDown` Sort Order, Date Seek, Quick Search, and toolbar search. Enforced grid-only rendering (`effectiveDisplayMode == .grid`) in `DownloadsView` at the same 7-column macOS density (`DownloadBadgeLabel` on each cover), kept `DownloadInspectorView` and `FolderManagerView` cleanly sized as macOS sheets, and preserved iOS/iPadOS row/grid switching and compact `LibraryTitleMenu` untouched.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Coordination | `8f1d61863` | `feat(home): expose browse list views publicly for macOS shell` |
| Task 1 | `4bab26e02` | `feat(lists): enforce grid-only macOS gallery density and hide layout picker` |
| Task 2 | `90837781c` | `feat(home): adapt Home and Browse views for macOS sidebar shell` |
| Task 3 | `96189db56` | `feat(search): adapt Search root and results toolbars and sheets for macOS` |
| Task 4 | `dbd3326e5` | `feat(library): add macOS Favorites category menu and grid-only Downloads` |

All commits are local and GPG-signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `Scripts/lint/fast_check.sh`: passed (dependency allowlist, pin & test plan checks, string catalogs, 43 + 201 + 52 + 115 + 483 + 608 script unit tests, cookie logging audit, Ruff, ShellCheck, shfmt, actionlint).
- `Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
- `Scripts/lint/platform_build_check.py --platform macos`:
  - `AppFeature` and `EhPanda` built cleanly (`No compiler warning or error in repository code for macOS.`).
  - `No public declaration of a shared module names an AppKit type on macOS.` (`public_api_check.py`).
  - `The built Info.plist of macOS has the right iOS-only keys.` (`bundle_keys.py`).
- `Scripts/lint/platform_build_check.py --platform visionos`:
  - `AppFeature` and `EhPanda` built cleanly (`No compiler warning or error in repository code for visionOS.`).
  - `No public declaration of a shared module names a UIKit type on visionOS.` (`public_api_check.py`).
  - `The built Info.plist of visionOS has the right iOS-only keys.` (`bundle_keys.py`).
- iOS Simulator `FeatureTests` on temporary `EhPanda 26-05 iPhone Air` (iOS 27.3, deleted after run):
  - `GalleryListComponentsTests`: 23 passed, 0 failed, 0 skipped
  - `HomeFeatureTests`: 135 passed, 0 failed, 0 skipped
  - `SearchFeatureTests`: 32 passed, 0 failed, 0 skipped
  - `FavoritesFeatureTests`: 28 passed, 0 failed, 0 skipped
  - `DownloadsFeatureTests`: 571 passed, 0 failed, 0 skipped, 6 expected failures

## Deviations from Plan

- Exposed `FrontPageView`, `PopularView`, `WatchedView`, `ToplistsView`, and `HistoryView` as `public` structs in `HomeFeature` (in response to parallel `26-04` integration) so `AppFeature`'s macOS sidebar can host each Browse destination directly without crossing module ownership boundaries.
- `QuickSearchFeature/QuickSearchView.swift` is outside `26-05`'s file ownership, so Delete/Backspace keyboard handling inside `QuickSearchView` remains owned by `QuickSearchFeature`; `26-05` sized the `QuickSearchView` sheet presentation (`520 pt` width) at all host call sites (`WatchedView`, `SearchRootView`, `SearchView`, `FavoritesView`).

## Next Phase Readiness

- Ready for Wave 2 merge (`26-04`, `26-05`, `26-06` disjoint across `AppFeature/`, list/browse modules, and `GalleryFeature/`) and Phase 26 verification gate (`26-08`).

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
