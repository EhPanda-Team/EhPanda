---
quick_id: 261202-kus
status: complete
date: 2026-12-02
description: Load the accessibility runtime in hosted view tests and narrow the custom-height compare
commits:
  - cdf625b30 docs(261202-kus) pre-dispatch plan
  - 814d21e96 test: load the accessibility runtime before reading elements
key-files:
  created:
    - AppPackage/Sources/VisualSnapshotSupport/AccessibilityRuntime.swift
  modified:
    - AppPackage/Tests/HostedViewTests/AccessibilityElements.swift
    - AppPackage/Tests/HostedViewTests/ActivityLogsTitleTests.swift
    - AppPackage/Tests/HostedViewTests/ArchiveFileSizeTests.swift
    - AppPackage/Tests/HostedViewTests/CatalogTextCalibrationTests.swift
    - AppPackage/Tests/HostedViewTests/CommentAccessibilityActionsTests.swift
    - AppPackage/Tests/HostedViewTests/FrontPageCellPageCountTests.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift
    - AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift
    - AppPackage/Tests/HostedViewTests/LeadingEdge.swift
    - AppPackage/Tests/HostedViewTests/NewDawnLayoutTests.swift
    - AppPackage/Tests/HostedViewTests/ReportFormCentredStateTests.swift
    - AppPackage/Tests/HostedViewTests/RevealedCommentLineLayoutTests.swift
    - AppPackage/Tests/HostedViewTests/SlideshowInformationLayoutTests.swift
    - AppPackage/Tests/HostedViewTests/ToastPlacementTests.swift
    - AppPackage/Tests/HostedViewTests/TorrentFileSizeTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/RevealStepTests.swift
    - AppPackage/Tests/VisualSnapshotTests/VisualTracerTests.swift
---

# Load the accessibility runtime where tests read elements

## Cause

The Xcode 27.2 CI run failed nine FeatureTests tests. Eight read accessibility labels. A process
has the accessibility runtime only while the simulator-wide `ApplicationAccessibilityEnabled`
setting is on; the local capture scripts turn it on, and a simulator made for one CI run (and its
parallel clones) has it off. `AccessibilityElements` switched the runtime on inside a synchronous
main-actor test, but the runtime loads from the main queue, so only once the main actor is free;
the read in the same test found an empty tree. `RevealStepTests` never switched it on. The same
failures appear on iOS 27.0 (run 46686540699), so this is not a 27.2 change.

The ninth, `VisualTracerTests.testSnapshotTestingCustomHeightPreservesHomeLayout`, compared two
captures exactly. In the CI attachment 101 pixels inside the Liquid Glass refresh button differ by
one level, a maximum CIE Lab delta E of 1.31.

## Changes

- `AccessibilityRuntime` (VisualSnapshotSupport, new): switches the runtime on and suspends until a
  UIKit label reports its accessibility label; named errors when the switch is missing or the
  runtime has not loaded within the timeout.
- `AccessibilityElements`: the same `load(timeout:)`, a `.accessibilityRuntime` suite and test
  trait that loads the runtime before each test, and `read` throws `runtimeNotLoaded` instead of
  reading an empty tree. The 15 HostedViewTests suites that read elements have the trait.
- `RevealStepTests.setUp` is `async throws` and awaits `AccessibilityRuntime.load()`.
- The custom-height compare is `.image(precision: 1, perceptualPrecision: 0.98)`: every pixel must
  stay within delta E 2.

## Tolerance check

The matrix tolerance (precision 0.9999, perceptual precision 1, D-10) was rejected for this test.
Checked on the simulator with swift-snapshot-testing's own comparison, against the CI pair and
copies of the CI viewport with one region moved:

| Case | Exact | 0.9999 / 1 | 1 / 0.98 |
|------|-------|------------|----------|
| CI noise (refresh button glass) | fail | pass | pass |
| Unchanged control | pass | pass | pass |
| "Pages 24" column moved 1 px down, 3 px down, 3 px right | fail | **pass** | fail (delta E 96) |
| Refresh button moved 1 or 3 px | fail | fail | fail (delta E 67 to 71) |
| "25 pages" label moved 1 or 3 px | fail | fail | fail (delta E 21) |

The matrix tolerance lets a one-point move of the small column through; the perceptual bound does
not, and still passes the measured runner noise.

## Verification

Xcode 27.2, iOS 27.2 (24B8117), a dedicated iPhone Air simulator, freshly erased, with
`ApplicationAccessibilityEnabled` confirmed absent. `xcodebuild test` of the FeatureTests plan with
the plan's parallel testing, as CI runs it:

- `** TEST SUCCEEDED **`: 2306 tests, 2152 passed, 0 failed, 145 skipped, 9 expected failures.
- The CI run on the same plan had 2306 tests, 145 skipped, 9 expected failures and the 9 failures;
  all 9 now pass (`RevealStepTests` 6 cases, `VisualTracerTests` 3, the six HostedViewTests suites).
- No build warnings; SwiftLint ran in the build without violations.

Earlier, on the same kind of simulator, the unpatched code reproduced CI's failures with the same
messages.

## Not covered

- The VisualTracer noise does not reproduce locally, so the new bound is checked against the CI
  attachment, not against a fresh runner capture.
