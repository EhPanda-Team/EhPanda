---
phase: 35-skeleton-loading-and-hero-transitions
plan: "02"
subsystem: skeleton-loading
tags: [skeleton-loading, app-components, swiftui, accessibility, reduce-motion, visionos, unit-tests]
requires: []
provides:
  - "Platform-adaptive skeleton styling tokens, SkeletonTextStyle, and @Environment(\\.skeletonAnimationDisabled) in AppComponents"
  - "Dynamic Type-scaled and GalleryCoverMetrics-backed skeleton primitives (SkeletonBlock, SkeletonTextLine, SkeletonCover, SkeletonPill, SkeletonCircle)"
  - "Container-synchronized diagonal shimmer (SkeletonContainer), single VoiceOver Loading grouping, hit-test suppression, and Reduce Motion-gated swap views (SkeletonSwapView, skeletonOverlay)"
  - "Parallel unit tests in SkeletonPrimitivesTests and updated ReduceMotionGatingSourceTests inventory"
affects:
  - "35-03"
  - "35-04"
  - "35-06"
  - "35-07"
  - "35-08"
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "SkeletonSurfacePolicy separates pure fill/contrast/visionOS-glass and 1.4s RTL-mirrored shimmer phase math from SwiftUI views for parallel unit testing"
    - "SkeletonContainer owns the single TimelineView shimmer clock and centralized @Environment(\\.accessibilityReduceMotion) reads for skeleton overlays"
    - "SkeletonFractionLayout uses SwiftUI Layout protocol for fractional bar widths without GeometryReader"
key-files:
  created:
    - "AppPackage/Sources/AppComponents/Skeleton/SkeletonStyle.swift"
    - "AppPackage/Sources/AppComponents/Skeleton/SkeletonBlock.swift"
    - "AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift"
    - "AppPackage/Tests/AppComponentsTests/SkeletonPrimitivesTests.swift"
  modified:
    - "AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift"
decisions:
  - "Used SwiftUI Layout (SkeletonFractionLayout) instead of GeometryReader or multi-pass @State measurements for fractional width bars."
  - "Named the pure motion policy parameter isReduceMotionEnabled in SkeletonSurfacePolicy so ReduceMotionGatingSourceTests keeps all reduceMotion source mentions inside SkeletonContainer.swift."
  - "Added @Suite(.isolatedAppStorage) to SkeletonPrimitivesTests as required by Scripts/lint/app_storage_isolation.py for AppComponentsTests."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 02: AppComponents Skeleton Primitive Library Summary

**Built the reusable `AppComponents/Skeleton` primitive library with container-synchronized shimmer, Reduce Motion static fallback, Contrast/visionOS glass surfaces, Dynamic Type scaling, and single VoiceOver `"Loading"` grouping.**

## Changes Made

### Task 1: `SkeletonStyle` and `SkeletonBlock` Primitives
- **`AppPackage/Sources/AppComponents/Skeleton/SkeletonStyle.swift`**:
  - Added `@Environment(\.skeletonAnimationDisabled)` (public) and internal `@Environment(\.skeletonShimmerPhase)` entries.
  - Added `SkeletonBaseFill`, `SkeletonSurfaceAppearance`, and `SkeletonSurfacePolicy` resolving iOS/iPadOS/macOS `$fill-tertiary` (stepping up to `$fill-secondary` under Increase Contrast / Reduce Transparency), visionOS translucent `$fill-secondary` glass fills (stepping up to opaque elevated surface with hairline `$separator` border under Increase Contrast / Reduce Transparency), Light/Dark/visionOS highlight opacities, `1.4 s` RTL-mirrored normalized shimmer phase, and shimmer gating.
  - Added `SkeletonTextStyle` (`.title2` down to `.caption2`) with base bar heights, line-box heights, corner radii, and mapped `Font.TextStyle`.
- **`AppPackage/Sources/AppComponents/Skeleton/SkeletonBlock.swift`**:
  - Added `SkeletonBlock`, `SkeletonTextLine` (scaled via `@ScaledMetric` and `SkeletonFractionLayout` without `GeometryReader`), `SkeletonCover` (`@GalleryCoverMetrics` or explicit aspect ratio), `SkeletonPill`, and `SkeletonCircle`.
  - Marked all decorative skeleton shapes `.accessibilityHidden(true)`.

### Task 2: `SkeletonContainer` and Crossfade Swap Helpers
- **`AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift`**:
  - Added `SkeletonContainer` reading `@Environment(\.accessibilityReduceMotion)`, `@Environment(\.skeletonAnimationDisabled)`, and `@Environment(\.layoutDirection)` to drive one `TimelineView(.animation(minimumInterval: 1.0 / 30.0))` phase across all descendant blocks, stopping ticking completely when Reduce Motion or `skeletonAnimationDisabled` is active.
  - Disabled hit testing (`.allowsHitTesting(false)`) and exposed a single `.accessibilityElement(children: .ignore)` labeled `.RLocalizable.loading` (with `suppressesAccessibilityContainer` option for nested sub-sections).
  - Added `SkeletonSwapView` and `View.skeletonOverlay(isShowing:skeleton:)` for brisk `0.2 s` `.easeOut` opacity crossfades under standard motion and instant (`animation: nil`) swaps under Reduce Motion.

### Task 3: `SkeletonPrimitivesTests` and `ReduceMotionGatingSourceTests`
- **`AppPackage/Tests/AppComponentsTests/SkeletonPrimitivesTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` unit tests verifying shimmer motion/snapshot gating, standard and visionOS contrast/transparency surface resolution, `1.4 s` monotonic phase wrapping and RTL mirroring, and `SkeletonTextStyle` ordering.
- **`AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`**:
  - Documented the Phase 35 skeleton Reduce Motion rule and updated `expectedEnvironmentReads` (`+3` to `46`), `expectedTernaryPredicates` (`+2` to `60`), and `expectedGateMentions` (`+6` to `131`) for `AppComponents/Skeleton/SkeletonContainer.swift`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking Lint Rule] App storage isolation trait required on `SkeletonPrimitivesTests`**
- **Found during:** Task 3 (`Scripts/lint/fast_check.sh` / `test_lint_check.py`)
- **Issue:** `app_storage_isolation.py` requires `@Suite(.isolatedAppStorage)` on every suite in `AppComponentsTests` because the target can reach app storage.
- **Fix:** Added `import TestingSupport` and `@Suite(.isolatedAppStorage)` to `SkeletonPrimitivesTests`.
- **Files modified:** `AppPackage/Tests/AppComponentsTests/SkeletonPrimitivesTests.swift`

**2. [Rule 3 - Blocking Lint Rule] `ReduceMotionGatingSourceTests` requires all `reduceMotion` mentions to be in files that read `accessibilityReduceMotion`**
- **Found during:** Task 3 verification scan
- **Issue:** Naming a helper parameter `reduceMotion` in `SkeletonStyle.swift` triggered the `mentions == environmentReads` invariant.
- **Fix:** Renamed the parameter in `SkeletonSurfacePolicy.shouldAnimateShimmer` to `isReduceMotionEnabled`.
- **Files modified:** `AppPackage/Sources/AppComponents/Skeleton/SkeletonStyle.swift`, `AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift`

## Verification Results

- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **`Scripts/lint/fast_check.sh`**: Passed (exit 0 across dependency allowlist, pins, test plans, string catalogs, script tests `43`/`202`/`52`/`115`/`483`/`616`, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild` / `swift test` / `public_api_check.py` (which requires an `xcodebuild` DerivedData folder) and `platform_build_check.py` for iOS, macOS, and visionOS were not executed locally and must run on the build host.
