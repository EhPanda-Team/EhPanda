---
phase: 30-image-limit
plan: "06"
type: execute
subsystem: image-limit-ui-tests-and-snapshots
tags: [image-limit, ui-tests, visual-snapshots, accessibility, scroll-edge-inventory]
requires:
  - phase: 30-image-limit
    provides: Account Settings integration (30-04) and Reader integration (30-05)
provides:
  - Stubbed HTTP fixture handlers in UITestStubURLProtocol and UITestAutomation for home.php, exchange.php?t=gp, and 509 reader pages
  - Cross-platform stubbed UI tests (EhPandaUITests/ImageLimitUITests, AccessibilityAuditUITests+ImageLimit, EhPandaMacUITests/MacImageLimitUITests)
  - Deterministic visual snapshot scenarios across settings and reader groups (170 total scenarios, 24,480 coordinates)
  - Audited SCROLL-EDGE-INVENTORY.md confirming zero new uninventoried scroll hosts
affects: [30-07]
actuals:
  tasks: 2
  plan_head_before: a15686e4e
tech-stack:
  added: []
  patterns:
    - "Single-attempt home.php / exchange.php?t=gp stub state ledger under #if DEBUG in UITestStubURLProtocol"
    - "PagesAccessibilityAttachment and single-host presentsConfirmationDialog ownership for blocked reader pages"
key-files:
  created:
    - AppPackage/Tests/AppFeatureTests/UITestImageLimitStubTests.swift
    - EhPandaMacUITests/MacImageLimitUITests.swift
    - EhPandaUITests/AccessibilityAuditUITests+ImageLimit.swift
    - EhPandaUITests/Fixtures/ImageLimit509.gif
    - EhPandaUITests/ImageLimitUITests.swift
  modified:
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
    - AppPackage/Package.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift
    - AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift
    - AppPackage/Sources/ImageLimitFeature/Views/ReaderImageLimitView.swift
    - AppPackage/Sources/ReadingFeature/ReadingView.swift
    - AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift
    - AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift
    - AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/GallerySnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/SettingsSnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/AccountSettingViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/ReadingViewSnapshot.swift
    - AppPackage/Tests/VisualSnapshotTests/UnloadedPageTests.swift
    - EhPanda.xcodeproj/project.pbxproj
    - EhPandaUITests/AccessibilityAuditUITests.swift
    - EhPandaUITests/Support/StubFixtureCopy.swift
    - EhPandaUITests/Support/UITestConstants.swift
    - Scripts/visual/README.md
    - Scripts/visual/snapshot_matrix.py
    - Scripts/visual/test_snapshot_matrix.py
    - UITests-iPad.xctestplan
key-decisions:
  - "Kept AccountImageLimitSection's section identifier on sectionHeader so Form row accessibility identifiers are not overwritten on iOS"
  - "Changed ReaderImageLimitView's outer container from Group to VStack with .accessibilityElement(children: .contain) so child button identifiers stay intact"
  - "Detached ReaderPagesAccessibility to a non-hit-testing background and suspended double-tap PageTapGesture on blocked reader pages so ReaderImageLimitView remains accessible and tappable"
  - "Scoped active confirmationDialog ownership to the tapped active ReaderImageLimitView page so LazyHStack and spread cells do not conflict"
requirements-completed: [LIMIT-01, LIMIT-02, LIMIT-03, LIMIT-04, LIMIT-05, LIMIT-06, LIMIT-07, LIMIT-08, LIMIT-09, LIMIT-10, LIMIT-11]
completed: 2027-01-01
status: complete
---

# Phase 30 Plan 06: UI Tests, Snapshot Scenarios, and Scroll-Edge Audit Summary

**Added `#if DEBUG` stubbed UI tests across iPhone, iPad, and macOS, registered deterministic `settings` and `reader` visual snapshot scenarios, audited `SCROLL-EDGE-INVENTORY.md`, and resolved all iOS/iPadOS UI, accessibility, and gesture/dialog integration findings.**

## Accomplishments

- Extended `UITestStubURLProtocol` and `UITestAutomation` (`EHPANDA_UITEST_IMAGE_LIMIT_MODE` and `EHPANDA_UITEST_READER_509S`) with synthetic scrubbed `home.php`, `exchange.php?t=gp`, and `ImageLimit509.gif` stubs, covered by `AppPackage/Tests/AppFeatureTests/UITestImageLimitStubTests.swift` (`beae7b62c`).
- Added `EhPandaUITests/ImageLimitUITests.swift`, `EhPandaUITests/AccessibilityAuditUITests+ImageLimit.swift`, and `EhPandaMacUITests/MacImageLimitUITests.swift`, plus `UITests-iPad.xctestplan` and `EhPanda.xcodeproj` target registrations.
- Added visual snapshot scenarios (`settings-account-image-limit-over-limit`, `settings-account-image-limit-ip-restricted`, `settings-account-image-limit-error`, `settings-account-image-limit-confirmation`, `reader-image-limit`, `reader-image-limit-signed-out`) and updated `settings-account-signed-in`, registering 170 scenarios / 24,480 coordinates (`24,120` expected) across `scenarios.json`, `snapshot_matrix.py`, `test_snapshot_matrix.py`, and `Scripts/visual/README.md`.
- Audited `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` confirming inline `AccountImageLimitSection` and `ReaderImageLimitView` sit inside existing inventoried scroll hosts with zero new scroll containers.
- Resolved follow-up Swift 6.4 strict compilation, warning, and iOS/iPadOS runtime fixes (`24348c5e1` through `99c7f722f`):
  - `AccountImageLimitSection.swift`: moved `image_limit_section` from `Section` onto `sectionHeader` and added `.accessibilityElement(children: .combine)` on `image_limit_insufficient_funds_reason`.
  - `ReaderImageLimitView.swift`: replaced `Group` with `VStack(spacing: 0)` + `.accessibilityElement(children: .contain)`, placed `reader_image_limit_purchase_button` before `.confirmationDialog`, and added `presentsConfirmationDialog` single-host ownership.
  - `ReadingView.swift`, `ReadingViewComponents.swift`, `AdvancedList.swift`, `ReaderPagesAccessibility.swift`: passed `isSignedIn` directly into `ReaderPagesAccessibility`, detached `ReaderPagesAccessibility` to `.background` while `hasBlockedShownPage` is active, and disabled double-tap `PageTapGesture` and `magnificationGesture` on blocked pages so `Reset Image Limit` / `Reload` buttons receive taps and present one confirmation dialog.

## Verification

- `EhPandaUITests/ImageLimitUITests` on iPhone Simulator (`99c7f722f`): **7 / 7 PASSED** (0 failures).
- `EhPandaUITests/ImageLimitUITests` on iPad Simulator (`UITests-iPad`, `99c7f722f`): **7 / 7 PASSED** (0 failures).
- `FeatureTests` on iOS Simulator (`HostedViewTests`, `ImageLimitFeatureTests`, `ImageLimitClientTests`, `ReadingFeatureTests`, `SettingFeatureTests`, `AppFeatureTests` on `985c235ae` + re-verified `12 / 12` `HostedViewTests` on `99c7f722f`): **1,026 / 1,026 PASSED** (1,809 runs, 0 failures).
- `FeatureTests-macOS` (`ParserFeatureTests`, `NetworkingFeatureTests`, `ImageLimitClientTests`, `ImageLimitFeatureTests`, `SettingFeatureTests`, `ReadingFeatureTests`, `AppFeatureTests` on `99c7f722f`): **1,142 / 1,142 PASSED** (1,799 runs, 0 failures, 1 expected failure).
- `python3 Scripts/visual/snapshot_heights.py check-sources`: passed (`170 states, heights read back`).
- `python3 Scripts/visual/snapshot_matrix.py --totals`: passed (`170` scenarios, `24,480` coordinates, `24,120` expected).
- `Scripts/lint/fast_check.sh` and `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (0 violations).

## Pending Items

- Remote visual snapshot height measurement (`Scripts/visual/snapshot_heights.py --measure-heights`) and visual advisory capture/inspection (`Scripts/visual/snapshot_advisory.py --groups settings,reader`) remain pending against the `.pen` boards for the new `.screen` placeholder scenarios.
- `EhPandaMacUITests/MacImageLimitUITests` compiled cleanly in `UITests-macOS` and awaits interactive execution under an authorized macOS UI test runner.

---
*Phase: 30-image-limit*
*Completed: 2027-01-01*
