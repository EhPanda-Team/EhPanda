---
phase: 35-skeleton-loading-and-hero-transitions
plan: "05"
subsystem: reading-live-text-feedback
tags: [reading-feature, live-text, localization, reduce-motion, visionos, unit-tests]
requires:
  - "35-02"
provides:
  - "6-locale live_text.scanning string catalog entry in ReadingFeature"
  - "Observable scanningPages state and isScanning(page:) API on LiveTextHandler"
  - "Non-obscuring #if !os(visionOS) LiveTextScanCapsuleView with Reduce Motion static fallback"
  - "ReadingView overlay wiring on iOS, iPadOS, and macOS while preserving UnloadedPage exception"
  - "Parallel LiveTextScanFeedbackTests covering scanning lifecycle and UnloadedPage source guard"
affects:
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "LiveTextHandler tracks per-page recognition lifecycles with RunningRecognition UUID tokens so stale cancellations never clear newer requests"
    - "LiveTextScanCapsuleView reuses SkeletonSurfacePolicy shimmer phase and contrast/transparency highlight opacity over .platformGlassEffect(.regular, in: .capsule)"
    - "ReadingView gates scanning capsule visibility on shownPages via ReaderPagesAccessibility.shownPages so single and dual-page spreads both report active scans"
key-files:
  created:
    - "AppPackage/Sources/ReadingFeature/Support/LiveTextScanCapsuleView.swift"
    - "AppPackage/Tests/ReadingFeatureTests/LiveTextScanFeedbackTests.swift"
  modified:
    - "AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings"
    - "AppPackage/Sources/ReadingFeature/Support/LiveTextHandler.swift"
    - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
    - "AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift"
decisions:
  - "Used @Environment(\\.accessibilityReduceMotion) directly inside LiveTextScanCapsuleView and updated ReduceMotionGatingSourceTests because ReduceMotionGatingSourceTests enforces Set(mentions.keys) == Set(expectedEnvironmentReads.keys)."
  - "Resolved visible scanning state in ReadingView via ReaderPagesAccessibility.shownPages(at: store.position.displayedPage, state: store.state, isLandscape: isLandscape) because PageHandler does not own page state."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 05: Live Text Scan Capsule Feedback and UnloadedPage Exception Summary

**Preserved the `UnloadedPage` page-numbered progress bar exception across all four platforms and added non-obscuring `LiveTextScanCapsuleView` feedback on iOS, iPadOS, and macOS (`#if !os(visionOS)`).**

## Changes Made

### Task 1: 6-Locale Scanning String, `LiveTextHandler` Scanning State, and `LiveTextScanCapsuleView`
- **`AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings`**:
  - Added manual key `live_text.scanning` in all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with native translations and `translated` state.
- **`AppPackage/Sources/ReadingFeature/Support/LiveTextHandler.swift`**:
  - Added `private(set) var scanningPages = Set<Int>()` and `func isScanning(page: Int) -> Bool` (`enablesLiveText && scanningPages.contains(page)`).
  - Inserted queued/active pages into `scanningPages` when Vision recognition is scheduled while `enablesLiveText` is true, cleared per-page state via `RunningRecognition.id`-guarded completion/failure/cancellation handlers, and cleared `scanningPages` immediately in `cancelRequests()` and `enablesLiveText` `didSet`.
- **`AppPackage/Sources/ReadingFeature/Support/LiveTextScanCapsuleView.swift`**:
  - Created `#if !os(visionOS)` capsule view displaying `Image(systemSymbol: .textViewfinder)` + `Text(.liveTextScanning)` over `.platformGlassEffect(.regular, in: .capsule)` with `.allowsHitTesting(false)` and single VoiceOver `.accessibilityLabel(.liveTextScanning)`.
  - Added subtle `TimelineView` + `SkeletonSurfacePolicy` shimmer sweep clipped to `.capsule` in standard motion and a completely static capsule under `accessibilityReduceMotion` or `skeletonAnimationDisabled`.
- **`AppPackage/Sources/ReadingFeature/ReadingView.swift`**:
  - Wired `liveTextScanCapsuleOverlay(topClearance:)` inside `#if !os(visionOS)` for both iOS/iPadOS (`content` overlay with panel-aware top clearance) and macOS (`macReaderBody` overlay clearing `MacReaderTopBar` and `fullScreenTopClearance`), using opacity-only `.transition(.opacity)`.
  - Left `AppPackage/Sources/ReadingFeature/Support/UnloadedPage.swift` completely untouched.

### Task 2: `LiveTextScanFeedbackTests` and `ReduceMotionGatingSourceTests` Inventory
- **`AppPackage/Tests/ReadingFeatureTests/LiveTextScanFeedbackTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` tests verifying in-flight `isScanning(page:)`, completion clearing, failure clearing, `cancelRequests()` immediate clearing, `enablesLiveText = false` immediate clearing, already-recognized page skip behavior, and a source guard confirming `UnloadedPage.swift` never references skeleton primitives.
- **`AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`**:
  - Added `ReadingFeature/Support/LiveTextScanCapsuleView.swift` to `expectedEnvironmentReads` (`+1` to `47`) and `expectedGateMentions` (`+2` to `133`).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking Invariant] `ReduceMotionGatingSourceTests` enforces file-level read/mention parity**
- **Found during:** Task 1 design check against `ReduceMotionGatingSourceTests.swift`
- **Issue:** Passing `reduceMotion` from `ReadingView.swift` into `LiveTextScanCapsuleView.swift` without `@Environment(\.accessibilityReduceMotion)` in `LiveTextScanCapsuleView.swift` would break `Set(mentions.keys) == Set(expectedEnvironmentReads.keys)` in `ReduceMotionGatingSourceTests`.
- **Fix:** Read `@Environment(\.accessibilityReduceMotion)` directly inside `LiveTextScanCapsuleView` and updated the pinned `ReduceMotionGatingSourceTests` inventory (`+1` read, `+2` mentions).
- **Files modified:** `AppPackage/Sources/ReadingFeature/Support/LiveTextScanCapsuleView.swift`, `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`

**2. [Rule 1 - Adaptation] Current page lookup uses `ReaderPagesAccessibility.shownPages`**
- **Found during:** Task 1 (`ReadingView.swift`)
- **Issue:** `PageHandler` is a stateless mapper (`mapToPager` / `mapFromPager`) with no `.index` property; current displayed page lives in `store.position.displayedPage` and dual-page spreads expose up to two pages via `ReaderPagesAccessibility.shownPages`.
- **Fix:** Computed `isScanningVisiblePage` across `ReaderPagesAccessibility.shownPages(at: store.position.displayedPage, state: store.state, isLandscape: isLandscape)`.
- **Files modified:** `AppPackage/Sources/ReadingFeature/ReadingView.swift`

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0; all catalog checks `0 problems in 27 catalogs, 1412 keys`, script tests `43`/`202`/`52`/`115`/`483`/`616`, cookie audit, Ruff, ShellCheck, shfmt, and actionlint).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild` / `swift test` / `public_api_check.py` (requires `--derived-data` from an Xcode build) and `platform_build_check.py` for macOS and visionOS were not executed locally and must run on the build host.
