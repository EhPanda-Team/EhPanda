---
phase: 30-image-limit
plan: "05"
type: execute
subsystem: reading-feature-image-limit
tags: [image-limit, reading-feature, macos, accessibility, hosted-view-tests, swift-testing]
requires:
  - phase: 30-image-limit
    provides: Placeholder byte/URL detection (30-01), ImageLimit parsers/request (30-02), standalone ImageLimitClient/ImageLimitFeature (30-03)
provides:
  - Byte-verified ByteRoutedReaderImage loader propagating AppError.imageLimitReached in ReadingViewComponents
  - Cross-platform ImageContainer integration embedding ReaderImageLimitView on .failed(.imageLimitReached)
  - Single-page post-purchase reload via pageReloadTokens and targeted refetch (never reloadAllWebImages or 4-attempt blind retry)
  - Modal/confirmationDialog guards for macOS Escape/keyboard shortcuts and iOS volume buttons, Auto-Play, and swipe-to-close
  - ReaderPagesAccessibility custom VoiceOver recovery action and AppError.imageLimitReached page announcement
  - Parallel ReadingImageLimitTests and HostedViewTests/ReaderImageLimitAccessibilityTests
affects: [30-06, 30-07]
actuals:
  tasks: 2
  plan_head_before: eee797b7d
tech-stack:
  added: []
  patterns:
    - "Single-page post-purchase reload via pageReloadTokens and targeted URL refetch without mass reloadAllWebImages"
    - "Unified hasActiveModalOrDialog guard suppressing macOS Escape/pan/shortcuts and iOS volume/Auto-Play/swipe-to-close during confirmation"
key-files:
  created:
    - AppPackage/Tests/ReadingFeatureTests/ReadingImageLimitTests.swift
    - AppPackage/Tests/HostedViewTests/ReaderImageLimitAccessibilityTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/ImageLimitFeature/ImageLimitReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift
    - AppPackage/Sources/ReadingFeature/ReadingReducer+ImageFetch.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift
    - AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift
    - AppPackage/Tests/ReadingFeatureTests/AnalyticsEmissionTests.swift
    - AppPackage/Tests/ReadingFeatureTests/ReadingReducerImageFetchTests.swift
key-decisions:
  - "Exposed LocalizedStringResource.ImageLimit.resetButton and unlockButton in ImageLimitFeature so ReaderPagesAccessibility shares canonical catalog labels"
  - "Kept default trailing parameters on ImageContainer.init so existing VisualSnapshotTests callers continue compiling unchanged"
  - "Preserved ReadingReducer.shouldObserveVolumeButtons and hasActiveModalOrDialog separation across iOS and macOS input guards"
requirements-completed: [LIMIT-05, LIMIT-06, LIMIT-07, LIMIT-09, LIMIT-10]
completed: 2027-01-01
status: complete
---

# Phase 30 Plan 05: Reader Image Limit Integration Summary

**Wired `ImageLimitFeature` and byte-verified `509.gif`/`509s.gif` detection into `ReadingFeature` (`ReadingReducer`, `ReadingViewComponents`, `ReadingView`, `ReadingView+Mac`, and `ReaderPagesAccessibility`) with single-page post-purchase reloads and full modal input guards.**

## Accomplishments

- Added `ImageLimitFeature` to `ReadingFeature` and `ImageClient`/`ImageLimitClient`/`ImageLimitFeature` to `ReadingFeatureTests` in `AppPackage/Package.swift`.
- Replaced blind image-failure assumptions in `ReadingViewComponents.swift` with `ByteRoutedReaderImage` backed by `ImageClient.fetchReaderImageAssetResult`, propagating `AppError` (`imageLimitReached` vs `webImageFailed`) to `ReadingReducer.Action.onWebImageFailed(Int, AppError)` and keying `.task(id: LoadKey(url:reloadToken:))` for targeted page reloads.
- Integrated `ReaderImageLimitView` inside `ImageContainer` across non-macOS and `#if os(macOS)` `UnloadedPage` paths whenever `.failed(.imageLimitReached)` is active, keeping Retry-All in `ReadingReducer+Body` scoped away from limit-blocked pages and routing context-menu reload on limit-blocked pages to `reloadLimitBlockedPage`.
- Added read-only `imageLimit.refreshIfIdle(host:)` probing on signed-in `.imageLimitReached` image/URL/thumbnail/MPV failures, zero network calls when signed out, and single-page post-purchase reload (`pendingLimitReloadPages` -> `pageReloadTokens` increment or 509/nil URL clear + `.fetchImageURLs`) without `reloadAllWebImages` or repeated auto-retry.
- Added `hasActiveModalOrDialog` and `autoPlayInterruptCount` guards across `ReadingReducer`, `ReadingView`, and `ReadingView+Mac` so active sheets, alerts, or the destructive purchase `.confirmationDialog` suspend Auto-Play, iOS volume-button paging, `closeSwipeGesture`, macOS `Escape`/pan/shortcuts, and handle focus restoration properly.
- Updated `ReaderPagesAccessibility` with `@SharedReader(.didLogin)`, canonical Reset/Unlock custom VoiceOver actions routed through `imageLimitPurchaseTapped`, single-page limit reload routing, and `AppError.imageLimitReached.localizedDescription` announcements.
- Added parallel unit tests in `ReadingFeatureTests/ReadingImageLimitTests.swift`, updated `AnalyticsEmissionTests` and `ReadingReducerImageFetchTests`, and added `HostedViewTests/ReaderImageLimitAccessibilityTests.swift`.

## Verification

- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
- `Scripts/lint/fast_check.sh`: passed (all script unit tests: 43 + 202 + 52 + 115 + 483 + 608 OK; catalog checks, allowlist/test-plan checks, cookie logging audit, lint-suppression check, Ruff, ShellCheck, shfmt, and actionlint all passed).
- Xcode build/test runs (`xcodebuild`, macOS/visionOS `platform_build_check.py`): deferred to remote build host per local executor policy.

## Deviations from Plan

- Added `resetButton` and `unlockButton` to `LocalizedStringResource.ImageLimit` in `AppPackage/Sources/ImageLimitFeature/ImageLimitReducer.swift` so `ReaderPagesAccessibility` uses the approved string catalog labels directly.

---
*Phase: 30-image-limit*
*Completed: 2027-01-01*
