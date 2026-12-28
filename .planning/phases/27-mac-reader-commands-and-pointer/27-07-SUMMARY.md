---
phase: 27-mac-reader-commands-and-pointer
plan: "07"
subsystem: macos-ui-testing
tags: [macos, xctest, xcuitest, test-plan, swiftlint, keyboard, sidebar, reader]
requires: [27-05, 27-06]
provides:
  - "`EhPandaMacUITests` native macOS UI test target (`SUPPORTED_PLATFORMS = macosx`, `MACOSX_DEPLOYMENT_TARGET = 27.0`, `TEST_TARGET_NAME = EhPanda`, linking `AutomationIdentifiers` and `SwiftLintBuildToolPlugin`) with `EhPandaMacUITests/.swiftlint.yml` (`parent_config: ../.swiftlint.yml`)"
  - "`UITests-macOS.xctestplan` (`parallelizable: true`, stubbed network & first-launch preset env) attached exclusively to `EhPanda-macOS.xcscheme`, leaving `EhPanda.xcscheme`, `EhPandaUITests`, and iOS/iPadOS pixel baselines untouched"
  - "`MacAppTestCase`, `MacWindowAndSidebarUITests` (single main window, sidebar destinations without a Settings row, `⌘1`-`⌘4` shortcuts, `⌘,` Settings window + `⌘W` close, pushed `GalleryView`), and `MacReaderKeyboardUITests` (`→`/`←`/RTL/`Space`/`Esc` and `⌘W` closing standalone `Reader-Mac` without closing main window)"
  - "`Scripts/lint/lint_check.py` updated to include `EhPandaMacUITests` in `MODULES`"
affects: [27-08]
tech-stack:
  added: []
  patterns:
    - "Pure `XCTest` + `AutomationIdentifiers` macOS UI tests with isolated temporary `EHPANDA_UITEST_DOWNLOAD_ROOT` and `EHPANDA_UITEST_STUB_NETWORK = 1` so runs never touch live network, Documents TCC prompts, or login Keychain"
    - "Explicit `-framework AppIntents` in `EhPandaMacUITests` `OTHER_LDFLAGS` matching `EhPandaUITests` so `appintentsmetadataprocessor` runs with zero warnings"
key-files:
  created:
    - .planning/phases/27-mac-reader-commands-and-pointer/27-07-SUMMARY.md
    - EhPandaMacUITests/.swiftlint.yml
    - EhPandaMacUITests/MacAppTestCase.swift
    - EhPandaMacUITests/MacReaderKeyboardUITests.swift
    - EhPandaMacUITests/MacWindowAndSidebarUITests.swift
    - UITests-macOS.xctestplan
  modified:
    - EhPanda.xcodeproj/project.pbxproj
    - EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme
    - Scripts/lint/lint_check.py
requirements-completed: [MAC-16]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 07: macOS UI Test Target & UITests-macOS Test Plan Summary

**Added the dedicated `EhPandaMacUITests` macOS UI test target, `UITests-macOS.xctestplan` (`parallelizable: true`), `EhPanda-macOS.xcscheme` reference, and `Scripts/lint/lint_check.py` module registration, covering window lifecycle, sidebar/`⌘1`-`⌘4` navigation, `Settings` (`⌘,`), and `Reader-Mac` keyboard paging/dismissal (`MAC-16`).**

## Performance

- **Completed:** 2026-12-29T06:22:00+08:00
- **Tasks:** 4
- **Files created:** 6 (including this summary)
- **Files modified:** 3

## Accomplishments

- **Task 1 (`EhPandaMacUITests` target & `UITests-macOS.xctestplan`):**
  - Added `EhPandaMacUITests/.swiftlint.yml` (`parent_config: ../.swiftlint.yml`).
  - Added native macOS UI test target `EhPandaMacUITests` (`A19000000000000000000006`) in `EhPanda.xcodeproj/project.pbxproj` (`SUPPORTED_PLATFORMS = macosx`, `SDKROOT = macosx`, `MACOSX_DEPLOYMENT_TARGET = 27.0`, `TEST_TARGET_NAME = EhPanda`, linking `AutomationIdentifiers`, `SwiftLintBuildToolPlugin`, and `-framework AppIntents`).
  - Created `UITests-macOS.xctestplan` with `parallelizable: true`, `testTimeoutsEnabled: true`, `EHPANDA_UITEST_STUB_NETWORK = 1`, and `EHPANDA_UITEST_FIRST_LAUNCH = answered`.
  - Attached `UITests-macOS.xctestplan` only to `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme` (preserving `FeatureTests-macOS.xctestplan` as default and leaving `EhPanda.xcscheme`, `EhPandaUITests`, and `.swiftlint.yml` untouched).
  - Updated `Scripts/lint/lint_check.py` (`MODULES = ('EhPandaUITests', 'EhPandaMacUITests')`).
- **Task 2 (`MacAppTestCase` & `MacWindowAndSidebarUITests`):**
  - Added `MacAppTestCase.swift` configuring stubbed launches (`EHPANDA_UITEST_STUB_NETWORK = "1"`, `EHPANDA_UITEST_FIRST_LAUNCH = "answered"`, `EHPANDA_UITEST_READER_PAGES = "1"`, and isolated temporary `EHPANDA_UITEST_DOWNLOAD_ROOT`), zero Keychain access, and `AutomationIdentifiers`-based helpers.
  - Added `MacWindowAndSidebarUITests.swift` covering single main window + sidebar items (asserting no `Settings` sidebar row), sidebar clicks + `⌘1`-`⌘4` tab shortcuts, `⌘,` separate `Settings` window + `⌘W` close, and pushed `GalleryView` in the main window with enabled `Gallery > Read` command.
- **Task 3 (`MacReaderKeyboardUITests`):**
  - Added `MacReaderKeyboardUITests.swift` covering `→` / `Space` / `←` paging and `Escape` close, Right-to-Left arrow reversal (`←` forward, `Space` forward, `→` backward), and `⌘W` closing the Stage 2 standalone `Reader-Mac` window while leaving the main `EhPanda` window open and responsive, with zero pixel/screenshot baseline assertions.
- **Task 4 (Build-for-testing & cross-platform verification):**
  - Verified `xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS -destination "platform=macOS,arch=arm64" ... CODE_SIGNING_ALLOWED=NO` succeeded (`** TEST BUILD SUCCEEDED **`) with 0 repo warnings. (Live `xcodebuild test` execution of `UITests-macOS` is deferred to Plan `27-08` per the desktop focus safety rule.)

## Verification

- **`UITests-macOS` macOS `build-for-testing`:** Passed (`** TEST BUILD SUCCEEDED **`, 0 repo warnings).
- **iOS `EhPanda` scheme (`UITests` test plan) `build-for-testing`:** Passed (`** TEST BUILD SUCCEEDED **`).
- **Platform Gates (`Scripts/lint/platform_build_check.py`):**
  - macOS (`--platform macos`): Passed (`0` compiler warnings/errors, public API guard and Info.plist checks passed).
  - visionOS (`--platform visionos`): Passed (`0` compiler warnings/errors, public API guard and Info.plist checks passed).
- **SwiftLint (`swiftlint lint --strict --config .swiftlint.yml App AppPackage EhPandaMacUITests`):** `0` violations, `0` serious across `1,271` files (`SwiftLint 0.65.1`).
- **Repo, Fast Checks, Isolation, and Catalogs:**
  - `python3 Scripts/lint/check_repo.py`: Passed (`0` findings).
  - `Scripts/lint/fast_check.sh`: Passed (`43 + 201 + 52 + 115 + 483 + 608 = 1,502` script tests OK, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, actionlint passed).
  - `python3 Scripts/lint/app_storage_isolation.py check`: `0` breaks.
  - `python3 Scripts/catalog/check_catalogs.py`: `0` problems in `26` catalogs, `1,280` keys.

## Deviations from Plan

- Added `-framework AppIntents` to `OTHER_LDFLAGS` in `EhPandaMacUITests` build configurations (matching `EhPandaUITests`) to eliminate Xcode's `appintentsmetadataprocessor` warning (`Metadata extraction skipped, no AppIntents.framework dependency found`).
- Left `.swiftlint.yml` unchanged because `EhPandaMacUITests` uses pure `XCTest`, `Foundation`, and `AutomationIdentifiers` with zero `AppKit` or `UIKit` references.

## Next Phase Readiness

- Plan `27-08` can run `UITests-macOS` live during an owner-approved desktop verification slot or on a CI `xcode-27` runner.

---
*Phase: 27-mac-reader-commands-and-pointer*
*Completed: 2026-12-29*
