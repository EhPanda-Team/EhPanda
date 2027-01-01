---
phase: 33-visionos-app
plan: "05"
subsystem: gallery-detail
tags: [visionos, gallery-detail, direction-a, inspector, toolbar, swiftui]
requires: ["33-01", "33-04"]
provides:
  - "Direction A Gallery Detail on visionOS (Ambient Hero Header, 5-button glass pill rail, 2-column inset TagsSection card, 5/6-column PreviewsSection)"
  - "GalleryReducer.defaultUsesTrailingInspector enabled on both macOS and visionOS"
  - "Strictly scoped 340 pt trailing 4-tab VisionGalleryInspector on GalleryView with opaque accessibility fallback"
  - "visionOS detail toolbar with ShareLink, sidebar.trailing inspector toggle, and Option-Command-I shortcut (no ellipsis overflow menu)"
  - "Extended GalleryInspectorTests covering default inspector state, 4-tab collapse/reopen persistence, column widths, and strict scoping source invariants"
affects:
  - "33-06"
  - "33-09"
tech-stack:
  added: []
  patterns:
    - "visionOS trailing inspector hosted via HStack(spacing: 0) with leading Divider() and 340 pt width because SwiftUI's .inspector(isPresented:) and .inspectorColumnWidth(_:) are @available(visionOS, unavailable) in XROS27.3.sdk"
    - "Shared trailingInspectorToolbarItems ViewBuilder across macOS and visionOS with Option-Command-I shortcut on visionOS"
    - "Dynamic Type stacking for visionOS TagRow namespace labels under accessibility text sizes"
key-files:
  created: []
  modified:
    - "AppPackage/Sources/GalleryFeature/GalleryReducer.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryInspector.swift"
    - "AppPackage/Tests/GalleryFeatureTests/GalleryInspectorTests.swift"
decisions:
  - "Implemented the 340 pt trailing VisionGalleryInspector in GalleryView and GalleryInspectorView using HStack(spacing: 0) + Divider() + .frame(width: 340) under #if os(visionOS) after verifying in XROS27.3.sdk SwiftUI.swiftinterface that .inspector(isPresented:content:) and .inspectorColumnWidth(_:) are marked @available(visionOS, unavailable)."
  - "Kept .backgroundExtensionEffect(isEnabled:) gated behind #if os(macOS) so the ambient cover wash on visionOS bleeds into top/bottom safe areas via .ignoresSafeArea(.container, edges: [.top, .bottom]) without bleeding horizontally into the HStack trailing inspector."
  - "Kept PreviewsSection.macPreviewLimit at 10 (5 columns x 2 rows beside open inspector, expanding to 6 columns when collapsed) to preserve GalleryHeroHelperTests parity."
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 05: visionOS Direction A Gallery Detail & Scoped Inspector Summary

## One-Liner

Enabled Direction A Gallery Detail (Ambient Hero Header, 5-button glass rail, 2-column inset `TagsSection`, 5/6-column `PreviewsSection`) and the strictly scoped `340 pt` trailing 4-tab `VisionGalleryInspector` (`ShareLink`, `sidebar.trailing`, `Option-Command-I`) on visionOS.

## Changes Made

### Task 1: Direction A Hero Header, Ambient Wash, TagsSection, and PreviewsSection
- **`AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift`**:
  - Widened file guard from `#if os(macOS)` to `#if os(macOS) || os(visionOS)`.
  - Guarded `@Environment(\.controlActiveState)` with `#if os(macOS)` (absent on visionOS).
  - Added `.interactiveHover(.highlight, in: .rect(cornerRadius: 6, style: .continuous))` inside `MacHeroPopoverRowButtonStyle` for visionOS eye-gaze and indirect-pointer highlights on download folder and favorite category popovers.
- **`AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift`**:
  - Widened `TagsSection` and `TagsSection.TagRow` Direction A branches to `#if os(macOS) || os(visionOS)`.
  - Added `cardSurfaceStyle` using `.regularMaterial` on visionOS with automatic fallback to `GalleryInspectorView.inspectorSurfaceBackground` under `reduceTransparency` or `colorSchemeContrast == .increased`, paired with a `1 px` `Color(system: .separator)` border.
  - Set visionOS right-aligned namespace column width to `76 pt` (preserving `72 pt` on macOS) and stacked namespace labels above the tag cloud when `dynamicTypeSize.isAccessibilitySize` is true on visionOS.
  - Consolidated duplicated `TagsSection` row builders, `ActionSection` button styling, and preview helpers to stay under the `1000`-line SwiftLint `file_length` limit.
- **`AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift`**:
  - Widened `#if os(macOS)` branches to `#if os(macOS) || os(visionOS)` so `PreviewsSection` renders the 5-column (inspector open) / 6-column (inspector collapsed) thumbnail grid with `View All` pushing `PreviewsView` and `.interactiveHover(.lift, ...)` on each tile.
- **`AppPackage/Sources/GalleryFeature/GalleryView.swift`**:
  - Widened `reduceTransparency`, `colorSchemeContrast`, `macHeroColors`, `macScrollOffset`, scroll-geometry tracking, `MacGalleryAmbientWash` background, and `detailColumn` Direction A branches to `#if os(macOS) || os(visionOS)`.
  - Kept `presentMacErrorInfo` strictly `#if os(macOS)` so visionOS error info, `NewDawnView`, and `TagDetailView` continue presenting as `VisionSheet` modals.
  - Kept `detailColumn` top `25 pt` padding restricted to `#if !os(macOS) && !os(visionOS)` and kept `.backgroundExtensionEffect(isEnabled:)` behind `#if os(macOS)`.

### Task 2: Scoped `340 pt` `VisionGalleryInspector`, `ShareLink`, `sidebar.trailing`, and `Option-Command-I`
- **`AppPackage/Sources/GalleryFeature/GalleryReducer.swift`**:
  - Updated `defaultUsesTrailingInspector` to return `true` on `#if os(macOS) || os(visionOS)` and `false` elsewhere, leaving `usesMacWindowRouting` strictly `#if os(macOS)`.
- **`AppPackage/Sources/GalleryFeature/GalleryInspector.swift`**:
  - Added `macColumnWidth = 339` and `visionColumnWidth = 340` constants.
  - Updated `backdropStyle(reduceTransparency:colorSchemeContrast:)` to return `.regularMaterial` on visionOS when translucent (falling back to `inspectorSurfaceBackground` under Reduce Transparency or Increased Contrast) while keeping `.clear` on macOS.
  - Mounted a leading `Divider()` + `content` inside `.frame(width: Self.visionColumnWidth)` (`340 pt`) under `#elseif os(visionOS)`.
- **`AppPackage/Sources/GalleryFeature/GalleryView.swift`**:
  - Added `modalHostContent` hosting `content` alongside `if store.isInspectorPresented { inspectorContent }` in an `HStack(spacing: 0)` under `#if os(visionOS)`, while keeping `.inspector(isPresented: $store.isInspectorPresented)` under `#if os(macOS)`.
- **`AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift`**:
  - Added `#elseif os(visionOS)` `ToolbarItemGroup(placement: .platformTopBarTrailing)` sharing `trailingInspectorToolbarItems` (`ShareLink(item: galleryURL)` + `sidebar.trailing` button dispatching `.toggleInspector` with `.keyboardShortcut("i", modifiers: [.option, .command])`), omitting the iOS `PlatformToolbarOverflowMenu`.

### Task 3: `GalleryInspectorTests` Extensions & Scoping Invariant
- **`AppPackage/Tests/GalleryFeatureTests/GalleryInspectorTests.swift`**:
  - Added `defaultUsesTrailingInspectorMatchesPlatform` verifying `defaultUsesTrailingInspector` and initial `inspector` state on `GalleryReducer.State(gallery:)`.
  - Added `inspectorColumnWidthsMatchPlatformDesign` verifying `macColumnWidth == 339` and `visionColumnWidth == 340`.
  - Extended `toggleInspectorClosesActiveInspectorAndReopensLastKind` to verify collapse/reopen restoration across all 4 tabs (`.comments`, `.galleryInfo`, `.archives`, `.torrents`).
  - Added `trailingInspectorAndToggleAreStrictlyScopedToGalleryDetail` scanning `AppPackage/Sources/` to verify `.inspector(isPresented:` and `GalleryInspectorView(` appear only in `GalleryFeature/GalleryView.swift`, `.sidebarTrailing` / `"sidebar.trailing"` appear only in `GalleryFeature/GalleryView+Navigation.swift`, and `ShareLink` + `Option-Command-I` are wired there.

## SDK & API Findings (`XROS27.3.sdk`)

- Inspected `SwiftUI.swiftinterface` in `XROS27.3.sdk`:
  - `.inspector(isPresented:content:)` and `.inspectorColumnWidth(_:)` / `.inspectorColumnWidth(min:ideal:max:)` are declared inside `@available(visionOS, unavailable) extension SwiftUICore.View`. Hosting the visionOS inspector with `HStack(spacing: 0)` in `GalleryView` plus `Divider()` and `.frame(width: 340)` in `GalleryInspectorView` avoids a visionOS compile failure while delivering the exact `940 pt` + `340 pt` split geometry.
  - `@Environment(\.controlActiveState)` is unavailable on visionOS and was guarded behind `#if os(macOS)`.
  - `.backgroundExtensionEffect(isEnabled:)` is available starting in visionOS 26.0, and was kept `#if os(macOS)` so the hero wash does not extend sideways across the `HStack` boundary into the trailing inspector.
  - `ShareLink`, `.keyboardShortcut(_:modifiers:)`, `.toolbar(removing: .title)`, `.help(_:)`, and `.onHover(perform:)` are all available in `XROS27.3.sdk`.

## Verification Results

- **Strict SwiftLint (`0.65.1 --strict`) on all 8 touched files:** Passed (`0 violations, 0 serious` across the 7 `GalleryFeature` source files and `GalleryInspectorTests.swift`).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`:** Passed (`SwiftLint: no violation.`).
- **`python3 Scripts/lint/app_storage_isolation.py check`:** Passed (`0 break(s) of the app-storage isolation rule.`).
- **`Scripts/lint/fast_check.sh`:** Passed (exit 0 across Xcode dependency allowlist, pins, test plans, string catalogs, script test suites `43`, `202`, `52`, `115`, `483`, `608` tests, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Xcode builds and tests (`platform_build_check.py`, `GalleryInspectorTests`):** Not run locally per quiet-Mac policy (`xcodebuild` and `swift build` prohibited on this host); deferred to CI / authorized build host.

## Working Tree State

- Changes are left unstaged and uncommitted in the working tree (no `git add`, `git commit`, or `git push`) so parallel Plan `33-06` and the coordinator can inspect and commit cleanly without `.git/index.lock` contention.
