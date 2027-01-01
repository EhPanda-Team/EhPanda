---
phase: 29-image-search
plan: "03"
type: execute
subsystem: image-search-entry-ui-and-reducer
tags: [image-search, swiftui, tca, photos-picker, accessibility, reduce-motion, pointer-hover]
requires:
  - phase: 29-image-search
    plan: "02"
provides:
  - ImageSearchReducer managing picker preparation, option toggles, streaming upload progress, cancellation, and Stage 1 error banners
  - ImageSearchView cross-platform sheet (iPhone, iPad, macOS modal sheet, visionOS) with zero-permission PhotosPicker and inline progress/error recovery
  - ImageSearchButton and ImageSearchStrings shared command label accessor
  - ImageSearchReducerTests and ImageSearchViewAccessibilityTests (large and accessibility5)
  - Updated ReduceMotionGatingSourceTests inventory
affects: [29-04]
actuals:
  tasks: 3
  plan_head_before: 39e4403ba
tech-stack:
  added: []
  patterns:
    - "PhotosPickerItem stays view-local via @State and .onChange(of: pickerItem) (avoiding lifecycle modifiers) and passes prepared bytes into ImageSearchReducer without reading itemIdentifier or filenames"
    - "Pointer hover modifiers (.cellRowHover, .interactiveHover, SwitchTrackHoverShape) precede .disabled(...) on every control chain so PointerHoverAuditTests stays clean with zero new allowances"
key-files:
  created:
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchView.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchButton.swift
    - AppPackage/Tests/SearchFeatureTests/ImageSearchReducerTests.swift
    - AppPackage/Tests/HostedViewTests/ImageSearchViewAccessibilityTests.swift
  modified:
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
key-decisions:
  - "Loaded PhotosPickerItem asynchronously inside .onChange(of: pickerItem) with a cancellable Task instead of SwiftUI .task(id:) to satisfy the repository lifecycle_modifiers SwiftLint rule"
  - "Single Reduce Motion gate in ImageSearchView (.animation(reduceMotion ? nil : .default, value: transitionKey)) updates ReduceMotionGatingSourceTests cleanly by +1 read, +1 ternary predicate, and +2 mentions"
  - "Zero new allowances needed in PointerHoverAuditTests because all buttons and toggles place hover helpers before .disabled(_:) and avoid .plain/.unhighlighted styles"
requirements-completed: [ISEARCH-01, ISEARCH-03, ISEARCH-04, ISEARCH-05, ISEARCH-08, ISEARCH-09]
completed: 2027-01-01
status: complete
---

# Phase 29 Plan 03: ImageSearchReducer, ImageSearchView, and ImageSearchButton Summary

**Implemented the sheet-first Image Search entry flow (`ImageSearchReducer`, `ImageSearchView`, `ImageSearchButton`) across iPhone, iPad, macOS, and visionOS with out-of-process `PhotosPicker`, inline progress/cancel, all five Stage 1 error banners, AX5 reflow, and parallel tests.**

## Accomplishments

- **Task 1 (`ImageSearchReducer` and `ImageSearchReducerTests`):**
  - Created `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift` with `ImageSearchSession`, `ImageSearchBannerError`, `ImageSearchReducer` (defaults: `useSimilarityScan = true`, `onlySearchCovers = false`), signed-out ExHentai pre-flight detection on `onPresented`, automatic re-preparation on `useSimilarityScan` toggle, one-tap `enableSimilarityScanRecoveryTapped`, streaming progress `0...1`, cancellation preserving the chosen photo and options, immediate raw-byte cleanup on `.completed` and `.closeButtonTapped`, and error haptic + VoiceOver focus trigger on Stage 1 errors.
  - Added exhaustive parallel `TestStore` coverage in `AppPackage/Tests/SearchFeatureTests/ImageSearchReducerTests.swift`.

- **Task 2 (`ImageSearchView` and `ImageSearchButton`):**
  - Created `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchButton.swift` (`ImageSearchButton` with `photoBadgeMagnifyingglass` and `ImageSearchStrings.searchByImageCommandLabel`).
  - Created `AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchView.swift` using out-of-process `PhotosPicker(selection:matching:preferredItemEncoding:)` with zero `PHPhotoLibrary` access and zero `NSPhotoLibraryUsageDescription`, neutral aspect-fit `PlatformImage` thumbnail preview, `"Options"` toggles with verbatim privacy footer, inline Section 0 error banners (`rateLimited`, `exactFileRefused` with one-tap `Match Similar Images` recovery, `refusedFile`, `networkFailed`, and `signedOutExHentai` with `NotLoginView.messageResource` + `Log In`), bottom `.safeAreaBar` with `⌘↩` / `Return` Search and determinate progress + `Esc` Cancel, `MacSheet` modal framing on macOS, `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`, and AX1-AX5 vertical reflow.

- **Task 3 (`ReduceMotionGatingSourceTests`, `PointerHoverAuditTests`, and `ImageSearchViewAccessibilityTests`):**
  - Updated `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift` for `SearchFeature/ImageSearch/ImageSearchView.swift` (`expectedEnvironmentReadTotal = 40`, `expectedTernaryPredicateTotal = 53`, `expectedGateMentionTotal = 117`).
  - Verified `PointerHoverAuditTests.swift` needs no new allowances.
  - Added `AppPackage/Tests/HostedViewTests/ImageSearchViewAccessibilityTests.swift` covering empty, photo-selected (neutral label, zero filename), uploading (progress label, disabled controls), and exact-file-refused recovery states at both `large` and `accessibility5`.

## Verification

- `Scripts/lint/fast_check.sh`: passed (including `check_repo.py`, `check_catalogs.py`, Python script tests, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.` across all modules).
- `python3 Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
- Note: `xcodebuild` / `swift test` were not executed locally per workspace policy; multi-platform builds (`iOS`, `macOS`, `visionOS`) and `AppToolsTests` / `SearchFeatureTests` / `HostedViewTests` run on the remote build host.

## Deviations from Plan

- Loaded `PhotosPickerItem` inside `.onChange(of: pickerItem)` using a cancellable `Task` rather than `.task(id:)` because the repository's `lifecycle_modifiers` SwiftLint rule forbids `.task`.

## Next Phase Readiness

- `ImageSearchReducer`, `ImageSearchView`, and `ImageSearchButton` are ready for Wave 4 (`29-04`) wiring into `SearchRootReducer`, `SearchRootView`, `SearchReducer`, `SearchView`, `MacCommands`, `AppReducer+MacCommands`, and `SCROLL-EDGE-INVENTORY.md`.

---
*Phase: 29-image-search*
*Completed: 2027-01-01*
