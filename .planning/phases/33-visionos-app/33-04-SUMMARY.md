---
phase: 33-visionos-app
plan: "04"
subsystem: gallery-grids
tags: [visionos, gallery-list, downloads, search, filters, grid-layout]
requires: ["33-01"]
provides:
  - "Forced .grid display mode on visionOS across GalleryList, DownloadsView, and GallerySearchView"
  - "Hidden GalleryLayoutPicker on both macOS and visionOS"
  - "visionOS 192 pt minimum cell width with 16 pt column spacing and 24 pt row spacing (6 cols full / 4 cols split)"
  - "Disabled GalleryListSelection multi-select on visionOS (G-17)"
  - "FiltersView 720 x 640 VisionSheet ideal sizing for 5 x 2 CategoryView layout"
  - "Unit tests for visionOS grid column arithmetic and visionOS UI exclusions"
affects:
  - "33-05"
  - "33-07"
key-files:
  created:
    - "AppPackage/Tests/GalleryListComponentsTests/GalleryGridLayoutTests.swift"
  modified:
    - "AppPackage/Sources/GalleryListComponents/GalleryGridLayout.swift"
    - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
    - "AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift"
    - "AppPackage/Sources/DownloadsFeature/DownloadsView.swift"
    - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift"
    - "AppPackage/Sources/FiltersFeature/FiltersView.swift"
    - "AppPackage/Tests/HostedViewTests/GalleryLayoutPickerTests.swift"
decisions:
  - "Suppressed GalleryListSelection inside GalleryList via effectiveSelection (#if os(visionOS) nil) so callers such as FavoritesView cannot expose Select actions in visionOS context menus or accessibility rotors (G-17)."
  - "Preserved GalleryGridLayout.columns(minimumCellWidth:gridWidth:dynamicTypeSize:keepsTwoColumns:) signature while adding effectiveMinimumWidth(...) and columnCount(...) helpers for cross-platform column-count verification."
  - "Placed .frame(minWidth: 640, idealWidth: 720, minHeight: 540, idealHeight: 640) under #if os(visionOS) on FiltersView's NavigationStack so every Filters sheet call site inherits VisionSheet dimensions uniformly."
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 04: visionOS Clean Full-Width Grids Summary

## One-Liner

Forced fixed `.grid` presentation (`192 pt` cells, `16 x 24` spacing) with hidden `GalleryLayoutPicker`, disabled multi-select (`G-17`), and `720 x 640` `FiltersView` `VisionSheet` sizing across all visionOS browse, list, search, and Library sidebar pages.

## Changes Made

### Task 1: Forced `.grid`, Hidden `GalleryLayoutPicker`, and visionOS `192 pt` (`16 x 24`) Grid Metrics
- **`AppPackage/Sources/GalleryListComponents/GalleryGridLayout.swift`**:
  - Defined `#if os(visionOS)` constants `minimumCellWidth = 192`, `columnSpacing = 16`, and `rowSpacing = 24`, keeping `#else` (iOS/iPadOS) unchanged at `180`, `12`, and `16`.
  - Added `@MainActor` pure helpers `effectiveMinimumWidth(...)` and `columnCount(forWidth:minimumCellWidth:columnSpacing:dynamicTypeSize:keepsTwoColumns:)` while keeping `columns(...)` source-compatible for all callers.
- **`AppPackage/Sources/GalleryListComponents/GalleryList.swift`**:
  - Updated `effectiveDisplayMode` to `#if os(macOS) || os(visionOS) .grid #else displayMode #endif`.
  - Added `effectiveSelection` returning `nil` under `#if os(visionOS)` so `DetailList` and `GridList` (`GalleryGridTile`) leave `GalleryListSelection` unused on visionOS (`G-17`), while keeping iOS select mode and macOS Finder/marquee selection intact.
  - Replaced hardcoded `16 pt` `rowSpacing` in `GridList` with `GalleryGridLayout.rowSpacing` (`24 pt` on visionOS, `16 pt` on iOS; macOS `LazyVGrid` keeps `8 pt`).
- **`AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift`**:
  - Widened `#if os(macOS)` / `#if !os(macOS)` guards to `#if os(macOS) || os(visionOS)` / `#if os(iOS)` so `GalleryLayoutPicker` renders `EmptyView()` on both macOS and visionOS.
- **`AppPackage/Sources/DownloadsFeature/DownloadsView.swift`**:
  - Forced `effectiveDisplayMode` to `.grid` under `#if os(macOS) || os(visionOS)`.
  - Switched the `#else` `LazyVGrid(spacing:)` from hardcoded `16` to `GalleryGridLayout.rowSpacing` (`24 pt` on visionOS, `16 pt` on iOS).
  - Guarded `GalleryLayoutPicker(scope: .downloads)` with `#if os(iOS)` (`SelectGalleriesMenuSection` and `DownloadGalleryItem` `selectSection`/`selectButton` were already `#if os(iOS)`).
- **`AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift`**:
  - Forced `displayMode` to `.grid` under `#if os(macOS) || os(visionOS)`.
  - Guarded `GalleryLayoutPicker(scope: .search)` inside `toolbar()` with `#if os(iOS)`, keeping `Filters`, `Quick Search`, and `Save Search` visible.

#### Grid Margin & Column Fit Arithmetic
- **Full `1280 pt` window:** `6 * 192 + 5 * 16 = 1152 + 80 = 1232 pt`, fitting inside `1280 pt` with `24 pt` side margins (`1280 - 48 = 1232 pt`, `floor((1232 + 16) / (192 + 16)) = 6` columns) as well as standard `16 pt` / `20 pt` side margins (`1248 pt` / `1240 pt`, both `6` columns).
- **`960 pt` split detail beside `320 pt` `NavigationSplitView` sidebar:** `4 * 192 + 3 * 16 = 768 + 48 = 816 pt`, fitting cleanly inside `960 pt` minus `16..24 pt` side margins (`928 pt` / `912 pt`, `floor((912 + 16) / 208) = 4` columns, while 5 columns would require `1024 pt`).

### Task 2: `FiltersView` `VisionSheet` Audit & Stray Inspector Audit
- **`AppPackage/Sources/FiltersFeature/FiltersView.swift`**:
  - Added `#if os(visionOS)` `.frame(minWidth: 640, idealWidth: 720, minHeight: 540, idealHeight: 640)` on `NavigationStack` inside `FiltersView.body`.
  - Audited `AppPackage/Sources/AppComponents/CategoryView.swift`: under `.regular` size class at default text size, `CategoryView` sizes adaptive columns at `100 pt` (`regularColumnMinimum = 100`, `columnMaximum = 100`, `LazyVGrid` default `8 pt` spacing). Inside a `720 pt` grouped `Form` sheet (`~80-96 pt` combined horizontal sheet/section insets leaving `~624-640 pt`), `5 * 100 + 4 * 8 = 532 pt` fits cleanly in 5 columns x 2 rows without clipping or horizontal overflow.
- **Inspector / `sidebar.trailing` grep audit:**
  - Ran `grep -rnE "\.inspector\(|sidebarTrailing|sidebar\.trailing"` across `HomeFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature`, `GalleryListComponents`, and `GalleryFeature/GallerySearch/`.
  - Confirmed zero `.inspector(` view modifiers and zero `sidebarTrailing` / `sidebar.trailing` usages outside `GalleryFeature/GalleryView.swift` and `GalleryView+Navigation.swift` (the two matches in `DownloadsReducer.swift` are `.inspector(.init(gid: gid))` destination enum cases for the `DownloadInspectorView` sheet).

### Task 3: Unit Tests
- **`AppPackage/Tests/GalleryListComponentsTests/GalleryGridLayoutTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` suite verifying `columnCount(...)` across visionOS full-window (`1232 pt`, `1248 pt` -> `6`), visionOS split-detail (`912 pt`, `928 pt` -> `4`), iPhone `402 pt` (`370 pt` -> `2` at `.large`, `1` at `.accessibility1`), and iPad `402 pt` (`370 pt` -> `1`), plus platform constant assertions and `GalleryGridLayout.columns(...)` spacing/alignment checks.
- **`AppPackage/Tests/HostedViewTests/GalleryLayoutPickerTests.swift`**:
  - Preserved existing iOS hosted accessibility test `theButtonSaysTheLayoutAndTheSecondChoice` unchanged.
  - Added `visionOSGuardsLayoutPickerRowModeAndMultiSelect()` checking `#if os(visionOS)` preprocessed sources of `GalleryLayoutPicker.swift`, `GalleryList.swift`, `DownloadsView.swift`, `GallerySearchView.swift`, and `FiltersView.swift`.

## Verification Results

- **Strict SwiftLint (`0.65.1 --strict`) on all 8 touched files:** Passed (`0 violations, 0 serious`).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`:** Passed (`SwiftLint: no violation.`).
- **`python3 Scripts/lint/app_storage_isolation.py check`:** Passed (`0 break(s) of the app-storage isolation rule.`).
- **`Scripts/lint/fast_check.sh`:** Passed (`Fast lint passed`, exit 0, covering Xcode dependency allowlist, pins, test plans, string catalogs, script tests `43`, `202`, `52`, `115`, `483`, `608`, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Xcode builds & unit tests (`platform_build_check.py`, `GalleryGridLayoutTests`, `GalleryLayoutPickerTests`):** Not run locally per quiet-Mac policy (`xcodebuild` and `swift build` prohibited on this host); deferred to CI / authorized build host.

## Working Tree State

- Changes left unstaged and uncommitted in the working tree as instructed (no `git add`, `git commit`, or `git push` run).
