---
phase: 26-mac-app-shell
plan: "06"
subsystem: macos-gallery-detail-and-inspector
tags: [macos, gallery-detail, inspector, menus, swiftui, tca, swift-testing]
requires: ["26-01", "26-02"]
provides:
  - "Typed `GalleryInspector` reducer and 339 pt trailing inspector container view (`GalleryInspectorView`) for `GalleryInfo`, `Previews`, `Archives`, `Torrents`, `TagDetail`, and `Comments`"
  - "Adaptive macOS two-column to one-column `GalleryView` reflow gated on `accessibilityReduceMotion` without altering `ReduceMotionGatingSourceTests` inventory"
  - "macOS `GalleryView` toolbar (`ShareLink`, `More` menu with Archives and Torrents, `sidebar.trailing` inspector toggle, truncated window/toolbar title)"
  - "Anchored Download folder `Menu` (`folder` items + `New Folder`) and secondary-click/Control-click/click-and-hold 10-category Favorite `Menu` on macOS"
  - "Inspector-width adaptations across `GalleryInfoView`, `PreviewsView`, `ArchivesView`, `TorrentsView`, `TagDetailView`, `CommentsView`, and grid/toolbar `GallerySearchView`"
  - "Unit test coverage in `GalleryInspectorTests`"
affects: []
tech-stack:
  added: []
  patterns:
    - "Testable `usesTrailingInspector` flag on `GalleryReducer.State` (default `true` on macOS, `false` on iOS/iPadOS/visionOS) driving trailing `.inspector` vs existing push/sheet routing"
key-files:
  created:
    - AppPackage/Sources/GalleryFeature/GalleryInspector.swift
    - AppPackage/Tests/GalleryFeatureTests/GalleryInspectorTests.swift
  modified:
    - AppPackage/Sources/GalleryFeature/GalleryNavigation.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
    - AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift
    - AppPackage/Sources/GalleryFeature/GalleryView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift
    - AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift
    - AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift
    - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
    - AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
    - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
    - AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings
key-decisions:
  - "Added `GalleryReducer.Delegate.pushGallery` and mapped it in `GalleryNavigation.swift` so linked gallery taps inside the `Comments` inspector push onto the host `NavigationStack` without modifying any file outside `GalleryFeature`."
  - "Added 6-locale keys (`copy`, `inspector.hide`, `inspector.show`, `more`) to `GalleryFeature/Resources/Localizable.xcstrings` so macOS toolbar labels and context menus satisfy SwiftLint and string-catalog checks."
  - "Intercepted `.pendingDeepLink.comments` in `GalleryReducer+Actions.swift` (`navigationReducer`) when `usesTrailingInspector` is true so `GalleryReducer+Fetch.swift` remains untouched and iOS deep-link routing stays unchanged."
requirements-completed: [MAC-03]
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 06: macOS Pushed Gallery Detail & Trailing Inspector Summary

**Implemented the native macOS two-column-to-one-column `GalleryView`, `339 pt` trailing `.inspector` routing for all six companion screens, macOS toolbar controls, anchored Download/Favorite menus, inspector-width sub-view adaptations, and `GalleryInspectorTests`.**

## Performance

- **Completed:** 2026-12-28T18:35:54+08:00
- **Tasks:** 4
- **Files changed:** 17 (2 created, 15 modified)

## Accomplishments

- Created `GalleryInspector.swift` defining `@Reducer public enum GalleryInspector`, `GalleryInspectorKind`, and `GalleryInspectorView` with a pinned header bar and `.inspectorColumnWidth(339)` on macOS.
- Added `@Presents public var inspector`, `lastInspectorKind`, `usesTrailingInspector`, `isInspectorPresented`, `toggleInspector`, `dismissInspector`, `galleryInfoButtonTapped`, `previewsButtonTapped`, and `commentsButtonTapped` to `GalleryReducer` and `GalleryReducer+Actions.swift`, routing inspector child delegates (`.comments(.delegate(...))`, `.previews(.destination(.dismiss))`) and deep-link comment IDs cleanly.
- Updated `GalleryView.swift` and `GalleryView+Subviews.swift` so macOS displays a two-column layout (metadata/actions/tags/comments on the left, `PreviewsSection` grid on the right) when the inspector is closed and reflows to a single column when the trailing `.inspector` opens, while preserving iOS/iPadOS/visionOS layouts and sheet modifiers.
- Updated `GalleryView+Navigation.swift` on macOS to expose `ShareLink`, `More` menu (Archives, Torrents), and `sidebar.trailing` inspector toggle (`Show Inspector` / `Hide Inspector`).
- Updated `GalleryView+HeaderSection.swift` on macOS to present an anchored Download folder `Menu` (folder items + divider + `New Folder`) and a secondary-click / Control-click / click-and-hold 10-category Favorite `Menu` with primary-click removal on filled hearts.
- Adapted `GalleryInfoView`, `PreviewsView`, `ArchivesView`, `TorrentsView`, `TagDetailView`, `CommentsView`, and `GallerySearchView` for `339 pt` inspector presentation, macOS modal `ReportFormView` / `QuickSearchView` / `FiltersView` sizing, and `DetailSearch` grid/toolbar layout.
- Added `GalleryInspectorTests.swift` covering all six inspector routes, `toggleInspector` reopen behavior, deep-link comment routing, `DetailSearch` delegate preservation, `Comments` inspector delegates, and iOS/iPadOS push/sheet preservation.

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `ebf6e6f7c` | `feat(gallery): add macOS adaptive detail layout and trailing inspector` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **SwiftLint (`0.65.1`):** 0 violations across all 101 files in `AppPackage/Sources/GalleryFeature` and `AppPackage/Tests/GalleryFeatureTests`.
- **String Catalogs (`Scripts/catalog/check_catalogs.py`):** 0 problems across 26 catalogs, 1,248 keys.
- **Fast Checks (`Scripts/lint/fast_check.sh`):** Passed (`1,502` script tests across 6 suites, cookie audit, lint suppression check, Ruff, ShellCheck, shfmt, actionlint).
- **Platform Builds (`Scripts/lint/platform_build_check.py`):**
  - macOS (`AppFeature` + `EhPanda` schemes): 0 compiler warnings/errors, 0 public AppKit API leaks, Info.plist check passed.
  - visionOS (`AppFeature` + `EhPanda` schemes): 0 compiler warnings/errors, 0 public UIKit API leaks, Info.plist check passed.
- **iOS Unit Tests (`FeatureTests` filtered to `GalleryFeatureTests`, `AppToolsTests`, `AppFeatureTests` on temporary simulator `EhPanda 26-06 iPhone Air`):** 621 tests (1,178 parameterized runs across 140 parameterized tests, 697 runs), 0 failed, 0 skipped, including `GalleryInspectorTests`, `ReduceMotionGatingSourceTests`, and `PointerHoverAuditTests`.

## Deviations from Plan

- **Added two non-overlapping `GalleryFeature` files:**
  - `AppPackage/Sources/GalleryFeature/GalleryNavigation.swift`: mapped `GalleryReducer.Delegate.pushGallery` so linked-gallery taps inside the `Comments` inspector push onto the host `NavigationStack`.
  - `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings`: added 6-locale strings (`copy`, `inspector.hide`, `inspector.show`, `more`) required by SwiftLint accessibility rules and `check_catalogs.py`.
  - Neither file overlaps with parallel Wave 2 plans (`26-04`, `26-05`).

## Cleanup

- Deleted temporary iOS simulator `EhPanda 26-06 iPhone Air` and temporary derived data `$HOME/Fork/EhPanda/.airbuild/derived/ehp-26-06` and job directory `.airbuild/jobs/26-06`.

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
