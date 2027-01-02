---
phase: 33-visionos-app
plan: "06"
subsystem: gallery-inspector-tabs
tags: [visionos, archives, comments, torrents, gallery-info, glass, symbols]
requires: ["33-01", "33-04"]
provides:
  - "visionOS ArchivesView inspector layout with non-fill .gCircle/.cCircle outline balance symbols and translucent glass platters"
  - "visionOS CommentsView pinned text-only CommentComposer footer with Command-Return submit and Escape cancel-edit"
  - "visionOS TorrentsView and GalleryInfoView inspector glass styling without AppKit calls"
  - "ArchivesViewBalanceTests unit and preprocessed-source tests"
affects:
  - "33-07"
  - "33-08"
tech-stack:
  added: []
  patterns:
    - "Shared #if os(macOS) || os(visionOS) inspector tab layouts with #if os(visionOS) translucent .regularMaterial platters and GalleryInspectorView.usesOpaqueSurface accessibility fallbacks"
    - "Platform-scoped balance symbol helpers (galleryPointsBalanceSymbol / creditsBalanceSymbol) returning .gCircle / .cCircle on visionOS and .gCircleFill / .cCircleFill elsewhere"
key-files:
  created:
    - "AppPackage/Tests/GalleryFeatureTests/ArchivesViewBalanceTests.swift"
  modified:
    - "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift"
    - "AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift"
    - "AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift"
decisions:
  - "Moved .interactiveHover(...) before .disabled(...) in MacArchiveRadioRow and GalleryInfoView.macRow so InteractiveHoverModifier reads isEnabled accurately and suppresses gaze hover on disabled rows."
  - "Kept MacCommentEditButton strictly #if os(macOS) because CommentModerationMenuButton.macHitTargetSize is macOS-only; visionOS own-comment editing remains accessible via the context menu and accessibility actions."
  - "Added Command-Return submit and Escape cancel-edit handling around CommentComposer in CommentsView.swift without modifying CommentComposer.swift, keeping zero file overlap with sibling Wave 3 work."
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 06: visionOS Inspector Tab Contents Summary

## One-Liner

Adapted `ArchivesView`, `CommentsView`, `TorrentsView`, and `GalleryInfoView` for the 4-tab `VisionGalleryInspector` with non-fill `.gCircle`/`.cCircle` outline balance symbols, translucent glass platters, and a pinned text-only `CommentComposer` (`Command-Return` submit).

## Changes Made

### Task 1: `ArchivesView` Glass Platters & Non-Fill Outline Balance Symbols
- **`AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift`**:
  - Widened `#if os(macOS)` branches for `reduceTransparency`, `colorSchemeContrast`, `signedOutContent`, `loadedArchiveBody`, `macArchiveBody`, `MacArchiveRadioGroup`, and `MacDownloadFooterButton` to `#if os(macOS) || os(visionOS)`.
  - Added `galleryPointsBalanceSymbol` (`.gCircle` on `#if os(visionOS)`, `.gCircleFill` elsewhere) and `creditsBalanceSymbol` (`.cCircle` on `#if os(visionOS)`, `.cCircleFill` elsewhere), applying them in both `macBalanceStrip` and `ArchiveFundsView`.
  - Replaced opaque charcoal disabled fills (`0x48 / 255`) in `MacArchiveDownloadButtonStyle` on `#if os(visionOS)` with translucent `.regularMaterial` (falling back to `GalleryInspectorView.inspectorSurfaceBackground` when `usesOpaqueSurface` is true), `Color.secondary` label, and a `Color(system: .separator)` hairline border.
  - Updated `macBalancePill` and `MacArchiveRadioGroup` backgrounds on `#if os(visionOS)` to use `.regularMaterial` with the same `usesOpaqueSurface` fallback, preserving macOS fills unchanged.
  - Added `.interactiveHover(.highlight, in: .capsule)` to the signed-out `Log In` button (which dispatches `.loginButtonTapped` to open the modal `LoginView` `VisionSheet` from Plan `33-01`) and placed `.interactiveHover` before `.disabled` on `MacArchiveRadioRow`.

### Task 2: `CommentsView`, `TorrentsView`, and `GalleryInfoView` Inspector Glass Styling
- **`AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift`**:
  - Widened `reduceTransparency`, `colorSchemeContrast`, `.listRowBackground(Color.clear)`, `.listStyle(.inset)`, `.scrollContentBackground(.hidden)`, `.contentMargins(.bottom, ...)`, and the pinned `CommentComposer` footer (`GalleryInspectorView.chromeSurfaceStyle`) to `#if os(macOS) || os(visionOS)`.
  - Widened the `ReportFormView` sheet `.frame(minWidth: 440, idealWidth: 500, minHeight: 500, idealHeight: 580)` to `#if os(macOS) || os(visionOS)`.
  - Added `Command-Return` submission (disabled when empty or in flight, hidden from layout/hit-testing/accessibility) and `Escape` inline edit cancellation on `commentComposer` under `#if os(macOS) || os(visionOS)`.
- **`AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift`**:
  - Widened `.listRowBackground(Color.clear)`, row `.contextMenu` (`Copy Magnet Link` and `Download`), `.listStyle(.inset)`, `.scrollContentBackground(.hidden)`, `TorrentRow.macBody`, and `macCounter` to `#if os(macOS) || os(visionOS)`.
  - Kept `presentMacErrorInfo` `#if os(macOS)` and `.sheet` (`ActivityView` share / `ErrorInfoView`) `#if !os(macOS)` so `.torrent` downloads and error details present cleanly on visionOS.
- **`AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift`**:
  - Widened `macBody`, `macSectionCard`, and `macRow` to `#if os(macOS) || os(visionOS)` with `reduceTransparency` / `colorSchemeContrast` reading `GalleryInspectorView.usesOpaqueSurface` for visionOS `.regularMaterial` section cards.
  - Placed `.interactiveHover(.highlight, in: .rect(cornerRadius: 0))` before `.disabled(info.value == nil)` so disabled `None` rows suppress gaze highlight.

### Task 3: `ArchivesViewBalanceTests`
- **`AppPackage/Tests/GalleryFeatureTests/ArchivesViewBalanceTests.swift`**:
  - Created parallel `@Suite(.isolatedAppStorage)` tests verifying `ArchivesView.resolvedBalances(for:)` across valid integers, zero balances, missing fields, and non-numeric strings.
  - Verified `ArchivesView.galleryPointsBalanceSymbol` and `creditsBalanceSymbol` match the platform contract.
  - Added preprocessed-source checks for `ArchivesView.swift`, `CommentsView.swift`, `TorrentsView.swift`, and `GalleryInfoView.swift` under `.visionOS` (confirming `.gCircle`/`.cCircle` outline symbols, absence of `.gCircleFill`/`.cCircleFill` and opaque `0x48 / 255` charcoal, `.regularMaterial` glass platters, `GalleryInspectorView.chromeSurfaceStyle` composer footer, `Command-Return` shortcut, and `macBody` inspector layouts).

## Symbol & Forward Parity Notes

- **SFSafeSymbols verification:** Confirmed `.gCircle` (`"g.circle"`) and `.cCircle` (`"c.circle"`) are defined in `SFSafeSymbols` 7.0.0 (`SFSymbol+1.0.swift`).
- **XROS 27.3 SDK verification:** Confirmed `help(_:)`, `InsetListStyle` (`.inset`), `scrollContentBackground(_:)`, `keyboardShortcut(_:modifiers:)`, `menuIndicator(_:)`, and `onKeyPress` are available in `XROS27.3.sdk`.
- **Phase 30 `AccountImageLimitSection` follow-up parity:** `AccountImageLimitSection` is not yet present on `feat/phase-33-visionos` (ships in Phase 30). When Phase 30 is merged, `AccountImageLimitSection` should mirror the same non-fill `.gCircle` / `.cCircle` outline symbols on `#if os(visionOS)`.

## Verification Results

- **Strict SwiftLint (`0.65.1 --strict`) on all 5 touched Swift files:** Passed (`0 violations, 0 serious in 5 files`).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`:** Passed (`SwiftLint: no violation.`).
- **`python3 Scripts/lint/app_storage_isolation.py check`:** Passed (`0 break(s) of the app-storage isolation rule.`).
- **`Scripts/lint/fast_check.sh`:** Passed (`Fast lint passed`, exit 0, covering Xcode dependency allowlist, pins, test plans, string catalogs, script tests `43`, `202`, `52`, `115`, `483`, `608`, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **Xcode builds & unit tests (`platform_build_check.py`, `ArchivesViewBalanceTests`):** Not run locally per quiet-Mac policy (`xcodebuild` and `swift build` prohibited on this host); deferred to CI / authorized build host.

## Working Tree State

- All changes remain unstaged and uncommitted in the working tree as requested (no `git add`, `git commit`, or `git push` executed).
