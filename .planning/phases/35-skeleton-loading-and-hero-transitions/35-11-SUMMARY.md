---
phase: 35-skeleton-loading-and-hero-transitions
plan: "11"
subsystem: verification
tags: [accessibility, hosted-tests, visual-snapshots, ui-tests, hero-transitions, skeleton-loading]
requires:
  - "35-04"
  - "35-05"
  - "35-10"
provides:
  - "App-hosted VoiceOver, Dynamic Type, Reduce Motion, and gating tests in SkeletonAccessibilityAndGatingTests"
  - "Deterministic skeletonAnimationDisabled wiring across VisualSnapshotTests loading scenarios"
  - "End-to-end Hero Transition and CloseSwipeGesture coexistence UI tests in SkeletonAndHeroTransitionUITests"
  - "Advisory visual report and rendered PNG inspection across loading scenarios"
affects: []
requirements-completed:
  - LOAD-01
  - HERO-01
  - HERO-02
  - HERO-03
  - HERO-04
tech-stack:
  added: []
  patterns:
    - "SkeletonContainer hides the underlying skeleton subtree (including UIKit-backed List/Form views) and exposes a single SwiftUI overlay node labeled with RLocalizable.loading ('Loading…')"
    - "AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift: compactPopularCard stacks stats below the cover at accessibility sizes and uses minHeight at standard sizes, and HomeFrontPageWallSkeleton clamps minWidth to 0 so ScrollView content stays within the viewport"
key-files:
  created:
    - "AppPackage/Tests/HostedViewTests/SkeletonAccessibilityAndGatingTests.swift"
    - "EhPandaUITests/SkeletonAndHeroTransitionUITests.swift"
    - ".planning/phases/35-skeleton-loading-and-hero-transitions/35-11-SUMMARY.md"
  modified:
    - "AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift"
    - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
    - "AppPackage/Sources/GalleryFeature/Skeletons/GalleryDetailSkeletonView.swift"
    - "AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift"
    - "AppPackage/Tests/HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests.swift"
    - "AppPackage/Tests/SettingFeatureTests/VisionSettingSplitViewTests.swift"
    - "AppPackage/Tests/SettingFeatureTests/VisionSettingsExclusionsTests.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingScenarios.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingStepTests.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Matrix/SnapshotMatrixCase.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Snapshots/FrontPageViewSnapshot.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Snapshots/GalleryViewSnapshot.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Snapshots/HomeViewSnapshot.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Snapshots/PopularViewSnapshot.swift"
    - "AppPackage/Tests/VisualSnapshotTests/Snapshots/PreviewsViewSnapshot.swift"
decisions:
  - "Moved SkeletonContainer's single accessibility element onto a SwiftUI overlay while hiding the wrapped subtree so UIKit-backed List and Form skeletons expose one 'Loading…' node without cell leaks."
  - "Updated SkeletonAccessibilityAndGatingTests to match RLocalizable.loading ('Loading…') and updated HomeSkeletonAndHistoryRefreshTests to reflect ToplistsSection's 1025 pt two-column breakpoint."
  - "Clamped HomeFrontPageWallSkeleton minWidth to 0 after advisory PNG inspection revealed horizontal ScrollView widening and header/card clipping on iPhone and iPad."
metrics:
  completed: "2027-01-02"
---

# Phase 35 Plan 11: Hosted Accessibility, Snapshot Determinism & Hero UI Verification Summary

**Completed Phase 35 hosted accessibility tests, deterministic visual snapshot wiring, end-to-end Hero Transition UI tests, cross-platform build/lint verification, and advisory visual review of all loading skeleton scenarios.**

## Changes Made

### Task 1: Hosted Accessibility, Gating & Cross-Platform Test Fixes
- **`AppPackage/Tests/HostedViewTests/SkeletonAccessibilityAndGatingTests.swift`**:
  - Added app-hosted iOS window tests covering single VoiceOver `"Loading…"` exposure across all 11 skeleton surfaces, initial-load-only gating (`GalleryList` with populated rows and `isOpeningReader == true`), Dynamic Type `.accessibility1`/`.accessibility3`/`.accessibility5` stacking and 1-column grid collapse, warm-entry vs cold-entry `GalleryView` skeleton gating, and Reduce Motion static fill stability.
- **`AppPackage/Sources/AppComponents/Skeleton/SkeletonContainer.swift`**:
  - Updated `SkeletonAccessibilityModifier` to apply `.accessibilityHidden(true)` to the wrapped skeleton subtree (including UIKit-backed `List`/`Form` containers) and expose a single SwiftUI `.overlay` node with `.accessibilityElement(children: .ignore).accessibilityLabel(label)`, placing `.allowsHitTesting(false)` on the outer container.
- **`AppPackage/Tests/HomeFeatureTests/HomeSkeletonAndHistoryRefreshTests.swift`**:
  - Aligned the `HomeSkeletonMetrics.usesTwoToplistColumns` expectation with `ToplistsSection`'s real `1025 pt` threshold (`1024 pt` stays single-column; `1194 pt` uses two columns).
- **`AppPackage/Tests/SettingFeatureTests/VisionSettingsExclusionsTests.swift`** and **`VisionSettingSplitViewTests.swift`**:
  - Updated `appearanceMainBody` to require `"struct AppIconView"` (matching `AppearanceSettingView.swift` after comment stripping) and wired `$0.imageLimitClient = .noop` for post-login `AccountSettingReducer.loadCookies` refreshes.

### Task 2: Deterministic Visual Snapshots & Hero UI Tests
- **`AppPackage/Tests/VisualSnapshotTests/`** (`BrowsingScenarios.swift`, `BrowsingStepTests.swift`, `GalleryScenarios.swift`, `LibraryScenarios.swift`, `SnapshotMatrixCase.swift`, and `*ViewSnapshot.swift`):
  - Injected `.environment(\.skeletonAnimationDisabled, true)` across loading scenarios so skeleton shimmer freezes deterministically while preserving `reader-loading` (`UnloadedPage`) and `report-form-loading` (`LoadingView`) still assertions.
- **`EhPandaUITests/SkeletonAndHeroTransitionUITests.swift`**:
  - Added UI tests verifying card-to-Detail warm-entry navigation and back scroll-position restoration, Detail/Preview-to-Reader navigation with `CloseSwipeGesture` coexistence, and manual pull-to-refresh non-flash on populated lists.

### Task 3: Visual Advisory Inspection & Home Layout Fixes
- **`AppPackage/Sources/HomeFeature/Skeletons/HomeSkeletonView.swift`**:
  - Advisory PNG inspection caught horizontal clipping in `home-loading` on both iPhone (`420 pt`) and iPad (`834 pt`) caused by `HomeFrontPageSkeletonWallContent`'s `.fixedSize(horizontal: true, vertical: false)` pushing `VStack(spacing: 0)` past the viewport width.
  - Added `minWidth: 0` to `HomeFrontPageWallSkeleton`'s `.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)` (macOS and iOS/visionOS) and constrained `HomeSkeletonView`'s outer `VStack` with `.frame(minWidth: 0, maxWidth: .infinity)`.
  - Follow-up inspection of `home-loading` at `de-accessibility5` caught vertical clipping inside `compactPopularCard` due to its fixed `.frame(height: compactCoverSize.height)` constraint. Updated `compactPopularCard` to use `.frame(minHeight: compactCoverSize.height)` at standard sizes (preserving exact `165 pt` height at `.large`) and to stack the three stat lines below the cover when `dynamicTypeSize.isAccessibilitySize` is `true` (matching `HomeCompactSlideshowLayout.Arrangement.below`).

## Verification Results

- **iOS `FeatureTests` + `HostedViewTests` (remote build host on `1a21a1a8d`)**: `2,226` passed (`3,516` passing runs, `7` expectedFailures, `0` failed, `0` skipped).
- **`EhPandaUITests/SkeletonAndHeroTransitionUITests` (remote build host on `1a21a1a8d`, iPhone Air iOS 27.3)**: `3/3` passed (`0` failures, `0` skipped, `exit=0`).
- **Platform builds & public API guard (remote build host on `1a21a1a8d`)**:
  - `Scripts/lint/public_api_check.py --platform ios`: passed (`exit=0`).
  - `Build macOS`: passed (`exit=0`).
  - `Build visionOS`: passed (`exit=0`).
- **Local lint & fast checks (after `c73a5e3ce` and summary edits)**:
  - `python3 Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
  - `Scripts/lint/fast_check.sh`: passed (`exit=0`).
- **Advisory visual report (`Scripts/visual/snapshot_advisory.py` on `1bfdd542d` and `c73a5e3ce`)**:
  - 6-scenario run on `1bfdd542d` (`.capture/advisory/phase-35-loading/report/index.html`, `.capture/advisory/phase-35-loading/advisory.json`): `python3 Scripts/visual/snapshot_advisory.py --scenarios home-loading,front-page-loading,popular-loading,gallery-detail-loading,detail-pages-previews-loading,reader-loading --base HEAD --phone "EhPanda Phase35 iPhone Air" --pad "EhPanda Phase35 iPad Pro 11-inch (M5)" --out .capture/advisory/phase-35-loading` (`--base HEAD` used because `develop` predates Xcode 27.3 `#MemberImportVisibility` fixes in `ReadingView+LiveText.swift`). Counts: `changed = 0` (`beyond-tolerance: 0`, `size-differs: 0`, `unreadable: 0`), `noisy = 0` (`noise-floor: 0`), `identical-digest = 6`, `unrecorded = 36` (12 per pass across `base`/`head1`/`head2` due to pre-Phase-35 spinner heights committed in `HomeViewSnapshot`, `GalleryListViewSnapshot`, and `GalleryDetailViewSnapshot`, plus `detail-pages-previews-loading` iPhone portrait `large` at `1752 pt` vs committed `1748 pt`), `added = 0`, `removed = 0`, `notApplicable = 0`.
  - Follow-up `home-loading` run on `c73a5e3ce` (`.capture/advisory/phase-35-home-loading/report/index.html`, `.capture/advisory/phase-35-home-loading/advisory.json`): `changed = 0`, `noisy = 0`, `identical-digest = 0`, `unrecorded = 9` (3 per pass across `base`/`head1`/`head2` due to pre-Phase-35 committed `home-loading` spinner heights: iPhone `en-large` `1727 pt` vs `934 pt`, iPad `en-large` `2236 pt` vs `1298 pt`, iPhone `de-accessibility5` `3031 pt` vs `2272 pt`), `added = 0`, `removed = 0`, `notApplicable = 0`.
  - Visual inspection of rendered `head1` PNGs confirmed crisp structured skeletons across all scenarios, zero horizontal clipping in `home-loading` after `1bfdd542d`, zero vertical clipping in `compactPopularCard` at `de-accessibility5` after `c73a5e3ce`, AX5 stacking/scaling in `front-page-loading`/`popular-loading`/`gallery-detail-loading`, and intact `UnloadedPage` in `reader-loading`.
  - Both temporary `EhPanda Phase35` simulators were deleted immediately after each capture.
- **Note**: `1bfdd542d` and `c73a5e3ce` (`HomeSkeletonView.swift`) landed after the `1a21a1a8d` remote `FeatureTests`/`UITests`/macOS/visionOS pass and should be included in the final Phase 35 verification pass.
