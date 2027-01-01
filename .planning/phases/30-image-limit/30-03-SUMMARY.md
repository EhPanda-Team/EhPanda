---
phase: 30-image-limit
plan: "03"
type: execute
subsystem: image-limit-client-and-feature
tags: [image-limit, image-limit-client, image-limit-feature, localization, swiftui, tca, swift-testing]
requires:
  - phase: 30-image-limit
    provides: ImageLimit models, parsers, and write-once requests (30-02)
provides:
  - Standalone ImageLimitClient dependency module with live, noop, unimplemented, and failing implementations
  - Standalone ImageLimitFeature module with spend-safe ImageLimitReducer, AccountImageLimitSection, and ReaderImageLimitView
  - Approved 29-key 6-locale String Catalog in AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings
  - AutomationIdentifiers for Account Settings and Reader Image Limit UI elements
  - Updated ReduceMotionGatingSourceTests inventory for AccountImageLimitSection and ReaderImageLimitView
affects: [30-04, 30-05]
actuals:
  tasks: 3
  plan_head_before: 1beaab436
tech-stack:
  added: []
  patterns:
    - "Standalone ImageLimitClient and ImageLimitFeature modules keep SettingFeature and ReadingFeature decoupled with zero dependency cycles"
    - "Confirmation dialog anchored directly on stable Reset / 24-Hour Unlock trigger Button; spend invoked only from destructive confirm"
key-files:
  created:
    - AppPackage/Sources/ImageLimitClient/.swiftlint.yml
    - AppPackage/Sources/ImageLimitClient/ImageLimitClient.swift
    - AppPackage/Sources/ImageLimitFeature/.swiftlint.yml
    - AppPackage/Sources/ImageLimitFeature/ImageLimitReducer.swift
    - AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift
    - AppPackage/Sources/ImageLimitFeature/Views/ReaderImageLimitView.swift
    - AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings
    - AppPackage/Tests/ImageLimitClientTests/.swiftlint.yml
    - AppPackage/Tests/ImageLimitClientTests/ImageLimitClientTests.swift
    - AppPackage/Tests/ImageLimitFeatureTests/.swiftlint.yml
    - AppPackage/Tests/ImageLimitFeatureTests/ImageLimitReducerTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Tests/FeatureTests.xctestplan
    - AppPackage/Tests/FeatureTests-macOS.xctestplan
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
key-decisions:
  - "Exposed LocalizedStringResource.ImageLimit public forwarders for cross-module strings needed by Wave 3 hosts while keeping module catalog symbols internal"
  - "Passed Int (matching Xcode formatSpecifier lld symbol generation) for image_limit.usage_numbers, image_limit.accessibility_progress, and confirm_message substitutions"
  - "Isolated ImageLimitReducerTests with @Suite(.isolatedAppStorage) and TestingSupport per AppStorageIsolationTests"
requirements-completed: [LIMIT-01, LIMIT-02, LIMIT-03, LIMIT-04, LIMIT-05, LIMIT-06, LIMIT-07, LIMIT-08, LIMIT-11]
completed: 2027-01-01
status: complete
---

# Phase 30 Plan 03: Standalone ImageLimitClient and ImageLimitFeature Summary

**Created standalone `ImageLimitClient` and `ImageLimitFeature` modules with the approved 29-key 6-locale String Catalog, spend-safe `ImageLimitReducer`, cross-platform `AccountImageLimitSection` and `ReaderImageLimitView`, and parallel unit test suites.**

## Accomplishments

- Added `ImageLimitClient`, `ImageLimitFeature`, `ImageLimitClientTests`, and `ImageLimitFeatureTests` to `AppPackage/Package.swift` with `.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) in every module and test directory, and registered both test targets with `parallelizable: true` in `FeatureTests.xctestplan` and `FeatureTests-macOS.xctestplan`.
- Implemented `ImageLimitClient` (`fetchStatus` concurrently combining `ImageLimitsHomeRequest` and `ExchangeBalancesRequest`, `fetchPurchaseQuote` live pre-confirm check, and single-attempt `purchaseResetOrUnlock` refreshing balances afterward).
- Installed all 29 approved 6-locale entries from `.planning/phases/30-image-limit/30-STRINGS.json` verbatim into `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings` (`Scripts/catalog/check_catalogs.py`: 0 problems in 27 catalogs, 1,386 keys).
- Implemented spend-safe `ImageLimitReducer` (live cost re-read before `.confirmationDialog`, dialog suppression when live check shows insufficient funds, destructive-confirm-only spend, preserved balances on failure, zero timers or polling, and clean logout cancellation).
- Built cross-platform `AccountImageLimitSection` and `ReaderImageLimitView` (UIKit/AppKit-free, hover helpers ordered before `.disabled(...)`, `.confirmationDialog` anchored on trigger `Button`, AX5/Dynamic Type reflow, Reduce Motion gating on non-numeric transitions, ungated `.contentTransition(.numericText())`, and high-contrast/opaque Reader capsule support), updated `ReduceMotionGatingSourceTests`, and added `ImageLimitClientTests` and `ImageLimitReducerTests`.

## Verification

- `Scripts/lint/fast_check.sh`: passed (all script tests including `AppStorageIsolationTests`, `check_catalogs.py`, `check_repo.py`, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
- Xcode build/test runs (`xcodebuild`, `public_api_check.py`, macOS/visionOS `platform_build_check.py`): deferred to remote build host per local executor policy.

## Deviations from Plan

- Added `TestingSupport` dependency to `ImageLimitFeatureTests` and `@Suite(.isolatedAppStorage)` to `ImageLimitReducerTests` as required by `AppStorageIsolationTests`.
- Used `AppError.imageLimitReached.localizedDescription` in `ReaderImageLimitView` because `AppModels`'s `.appErrorImageLimitReached` catalog symbol is module-internal, and exposed `LocalizedStringResource.ImageLimit` forwarders for strings used by Wave 3 hosts.

---
*Phase: 30-image-limit*
*Completed: 2027-01-01*
