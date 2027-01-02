---
phase: 35-skeleton-loading-and-hero-transitions
plan: "04"
subsystem: skeleton-loading
tags: [skeleton-loading, setting-feature, swiftui, accessibility, reduce-motion, unit-tests]
requires: ["35-02"]
provides:
  - "Matched-layout initial-load skeleton views (MyTagsSkeletonView, EhSettingSkeletonView, AppActivityLogsSkeletonView) in SettingFeature"
  - "Initial-load-only skeleton gating on MyTagsView, EhSettingView, and AppActivityLogsView that keeps loaded content mounted across refreshes and tag-set switches"
  - "Parallel unit tests in SettingSkeletonGatingTests covering all gating states"
affects:
  - "35-11"
requirements-completed:
  - LOAD-01
tech-stack:
  added: []
  patterns:
    - "SkeletonContainer and SkeletonSwapView/skeletonOverlay centralize Reduce Motion and shimmer timing in AppComponents with zero new accessibilityReduceMotion reads in SettingFeature"
    - "Static showsSkeleton(...) helpers isolate pure gating predicates for parallel unit testing"
key-files:
  created:
    - "AppPackage/Sources/SettingFeature/Skeletons/SettingSkeletonViews.swift"
    - "AppPackage/Tests/SettingFeatureTests/SettingSkeletonGatingTests.swift"
  modified:
    - "AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift"
    - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift"
    - "AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift"
decisions:
  - "Used SkeletonSwapView in MyTagsView so initial empty loads swap smoothly to the loaded tag-set list while tag-set switches and refreshes keep the existing list mounted."
  - "Replaced both .revealed(...) and the LoadingView() overlay in AppActivityLogsView with .skeletonOverlay(...) so empty loaded pages keep their large navigation title unobstructed and loading pages preserve the single Loading accessibility label from SkeletonContainer."
  - "Verified AccountImageLimitSection remains untouched with its compact inline ProgressView status indicator per Section 22."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 04: Settings Initial-Load Skeleton Views Summary

**Replaced primary-content `LoadingView()` states in `MyTagsView`, `EhSettingView`, and `AppActivityLogsView` with initial-load-only matched-layout skeletons built on `AppComponents/Skeleton`.**

## Changes Made

### Task 1: `SettingSkeletonViews` and View Gating
- **`AppPackage/Sources/SettingFeature/Skeletons/SettingSkeletonViews.swift`**:
  - Added `MyTagsSkeletonView` (grouped `Form` on macOS / inset-grouped `List` elsewhere, top Tag Set selector controls, and 6 `MyTagRow`-matched rows with leading status circle, title/subheadline bars, weight pill, and color swatch circle).
  - Added `EhSettingSkeletonView` (grouped `Form` with 3 section header footnote bars and 4 labeled control rows per section).
  - Added `AppActivityLogsSkeletonView` (`Form` on macOS / `.plain` `List` elsewhere with 8 log row skeletons matching level badge pill, timestamp bar, and 2-line message bars).
  - Wrapped every skeleton in `SkeletonContainer` and applied `.platformScrollEdgeEffect(.soft, for: .top)` on every scroll host.
- **`AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift`**:
  - Replaced `LoadingView()` with `SkeletonSwapView` displaying `MyTagsSkeletonView()` strictly when signed in, session active, `selectedTagSet == nil`, and `loadingState == .loading`, keeping `list(tagSet)` mounted during tag-set switches and refreshes.
  - Added `MyTagsView.showsSkeleton(didLogin:isSessionExpired:hasSelectedTagSet:loadingState:)`.
- **`AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift`**:
  - Replaced the `LoadingView()` overlay with `.skeletonOverlay` displaying `EhSettingSkeletonView()` strictly when `ehSetting == nil && loadingState == .loading`, keeping the loaded form mounted during subsequent refetches.
  - Added `EhSettingView.showsSkeleton(hasEhSetting:loadingState:)`.
- **`AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift`**:
  - Replaced `.revealed(...)` and the `LoadingView()` overlay with `.skeletonOverlay` displaying `AppActivityLogsSkeletonView()` strictly when `displayedLogs.isEmpty && loadingState == .loading`, preserving the `"Loading"` accessibility label from `SkeletonContainer`.
  - Added `AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty:loadingState:)`.
- **`AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift`**:
  - Audited and left untouched (retains compact inline status check `ProgressView`).

### Task 2: `SettingSkeletonGatingTests`
- **`AppPackage/Tests/SettingFeatureTests/SettingSkeletonGatingTests.swift`**:
  - Added parallel `@Suite(.isolatedAppStorage)` unit tests verifying initial-load-only skeleton gating across `MyTagsView`, `EhSettingView`, and `AppActivityLogsView`.

## Verification Results

- **`Scripts/lint/fast_check.sh`**: Passed (exit 0 across dependency allowlist, pins, test plans, string catalogs, script tests `43`/`202`/`52`/`115`/`483`/`616`, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`**: Passed (`SwiftLint: no violation.`).
- **Deferred to build host / CI (quiet-Mac policy)**: `xcodebuild` / `swift test` / `public_api_check.py` / `platform_build_check.py` (`macos`, `visionos`), `SettingFeatureTests`, `HostedViewTests/ActivityLogsTitleTests`, and `ReduceMotionGatingSourceTests` were not run locally.
