---
phase: 33-visionos-app
plan: "08"
subsystem: ci-and-testing
tags: [visionos, xctestplan, uitests, xcscheme, github-actions, platforms-workflow]
requires: ["33-01", "33-02", "33-03", "33-04", "33-05", "33-06", "33-07"]
provides:
  - "AppPackage/Tests/FeatureTests-visionOS.xctestplan with 31 parallelizable visionOS unit test targets"
  - "UITests-visionOS.xctestplan with parallelizable EhPandaVisionUITests target and artifact-only screenshots"
  - "EhPandaVisionUITests UI smoke suite covering First Launch Setup Assistant, Tab Bar ornament, clean full-width grids, Gallery Detail push + scoped 4-tab inspector, Reader ornament + Escape precedence, and Settings VISION-06 exclusions"
  - "EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-visionOS.xcscheme referencing both visionOS test plans"
  - "Build visionOS job in .github/workflows/platforms.yml executing FeatureTests-visionOS on Apple Vision Pro simulator without renaming the required check"
  - "Updated actions-tool/tests/test_platforms_workflow.py and Scripts/lint/lint_check.py coverage"
affects:
  - "VISION-07"
tech-stack:
  added: []
  patterns:
    - "Parallelizable visionOS unit and UI test plans (`parallelizable: true`, `EHPANDA_UITEST_STUB_NETWORK = 1`)"
    - "Artifact-only XCTAttachment PNG screenshots (`lifetime = .keepAlways`) with zero pixel baseline"
    - "Debug-only `Copy Debug UITest Fixtures` support for `xrsimulator` (`@bundle/UITestFixtures`)"
key-files:
  created:
    - "AppPackage/Tests/FeatureTests-visionOS.xctestplan"
    - "UITests-visionOS.xctestplan"
    - "EhPandaVisionUITests/.swiftlint.yml"
    - "EhPandaVisionUITests/VisionAppTestCase.swift"
    - "EhPandaVisionUITests/VisionNavigationAndInspectorUITests.swift"
    - "EhPandaVisionUITests/VisionReaderAndSettingsUITests.swift"
    - "EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-visionOS.xcscheme"
  modified:
    - "EhPanda.xcodeproj/project.pbxproj"
    - ".github/workflows/platforms.yml"
    - "actions-tool/tests/test_platforms_workflow.py"
    - "Scripts/lint/lint_check.py"
metrics:
  completed: "2027-01-01"
---

# Phase 33 Plan 08: visionOS Test Plans, Scheme, UI Tests & CI Workflow Summary

## One-Liner

Added parallel `FeatureTests-visionOS` and `UITests-visionOS` test plans, the `EhPandaVisionUITests` smoke suite with artifact-only screenshots, the shared `EhPanda-visionOS` scheme, and `FeatureTests-visionOS` execution inside the `Build visionOS` workflow job.

## Changes Made

### Task 1: `FeatureTests-visionOS.xctestplan`, `EhPandaVisionUITests`, `UITests-visionOS.xctestplan`, and `EhPanda-visionOS.xcscheme`
- **`AppPackage/Tests/FeatureTests-visionOS.xctestplan`**:
  - Created mirroring `AppPackage/Tests/FeatureTests-macOS.xctestplan` with `"parallelizable": true` on all 31 package test targets, `"testTimeoutsEnabled": true`, and `"EHPANDA_UITEST_STUB_NETWORK": "1"`.
  - Includes `AppComponentsTests`, `AppFeatureTests`, `AppModelsTests`, `AppToolsTests`, `GalleryFeatureTests`, `DownloadsFeatureTests`, `FileClientTests`, `HomeFeatureTests`, `MarkdownExtTests`, `NetworkingFeatureTests`, `ParserFeatureTests`, `SettingFeatureTests`, `SystemNotificationTests`, `TagTranslationFeatureTests`, `ImageColorsTests`, `LibraryClientTests`, `LiveTextTranslationTests`, `GalleryListComponentsTests`, `CookieClientTests`, `ImageClientTests`, `ReadingFeatureTests`, `AnalyticsClientTests`, `QuickSearchFeatureTests`, `SearchFeatureTests`, `FavoritesFeatureTests`, `AgeAssuranceClientTests`, `AirFeedbackTests`, `FeedbackFeatureTests`, `CrashReportingTests`, `VolumeButtonClientTests`, and `FavoritesClientTests`.
  - Excludes iOS-only `HostedViewTests`, `VisualSnapshotTests`, `CatalogTextTests`, and live-network `LiveCheckTests`.
- **`EhPandaVisionUITests/`**:
  - `.swiftlint.yml`: Inherits `../.swiftlint.yml`.
  - `VisionAppTestCase.swift`: Launches `EhPanda` with `EHPANDA_UITEST_STUB_NETWORK=1`, `EHPANDA_UITEST_FIXTURE_DIR=@bundle/UITestFixtures`, `EHPANDA_UITEST_FIRST_LAUNCH=answered`, `EHPANDA_UITEST_READER_PAGES=1`, and isolated download root; attaches PNG `XCTAttachment` screenshots (`lifetime = .keepAlways`) as CI artifacts only (zero pixel baseline).
  - `VisionNavigationAndInspectorUITests.swift`: Covers two-column Setup Assistant (`Age Wall` -> `Analytics` -> `Home`), leading Tab Bar ornament (`Home`, `Library`, `Search`, `Settings`), clean full-width grids (no `GalleryLayoutPicker`, no `Select`, no inspector toggle on browse/library/search), push-based `Gallery Detail` (zero modal sheets) with scoped 4-tab `VisionGalleryInspector` (`Comments`, `Archives`, `Torrents`, `Metadata`), `Hide Inspector`/`Show Inspector` toggle, and `Option-Command-I` reopen.
  - `VisionReaderAndSettingsUITests.swift`: Covers `ReadingView` minimal top bar (`Close`, `Dual-Page Mode`, `Reading Settings`, zero `Live Text`/`Translate`), `VisionReaderOrnament` (`readingLowerPanel`), `Escape` dismissing `Reading Settings` sheet before closing the reader, and `Settings` `NavigationSplitView` exclusions (`Theme`, `App Icon`, `Privacy Mask`, `Allow Cellular Downloads`, `Automatic Layout`, `Turn Pages with Volume Buttons`).
- **`EhPanda.xcodeproj/project.pbxproj`**:
  - Added `EhPandaVisionUITests` target (`SDKROOT = auto`, `SUPPORTED_PLATFORMS = "xros xrsimulator"`, `TARGETED_DEVICE_FAMILY = "7"`, `XROS_DEPLOYMENT_TARGET = 27.0`, `CURRENT_PROJECT_VERSION = 1`, `MARKETING_VERSION = 1.0`, linked against `AutomationIdentifiers` and `SwiftLintBuildToolPlugin`).
  - Updated `Copy Debug UITest Fixtures` to copy `UITestFixtures` for `xrsimulator` Debug builds alongside `macosx` Debug builds (leaving `iphoneos`, `iphonesimulator`, `xros`, and all `Release` builds clean).
- **`UITests-visionOS.xctestplan`** & **`EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-visionOS.xcscheme`**:
  - Created `UITests-visionOS.xctestplan` with `"parallelizable": true`, `EHPANDA_UITEST_STUB_NETWORK = 1`, and `EHPANDA_UITEST_FIRST_LAUNCH = answered`.
  - Created `EhPanda-visionOS.xcscheme` referencing `FeatureTests-visionOS.xctestplan` (`default = "YES"`) and `UITests-visionOS.xctestplan`, leaving `EhPanda.xcscheme` and `EhPanda-macOS.xcscheme` untouched.
- **`Scripts/lint/lint_check.py`**:
  - Added `'EhPandaVisionUITests'` to `MODULES` so `lint_check.py --swiftlint all` and `test_lint_check.py` cover the new target directory.

### Task 2: `platforms.yml` and `test_platforms_workflow.py`
- **`.github/workflows/platforms.yml`**:
  - Preserved `jobs.BuildVisionOS.name` as `Build visionOS` unchanged.
  - Added `Run FeatureTests-visionOS` immediately after `Build the package and the app for the visionOS Simulator`:
    ```yaml
    xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-visionOS -testPlan FeatureTests-visionOS
    -destination "platform=visionOS Simulator,name=Apple Vision Pro"
    -derivedDataPath "$RUNNER_TEMP/platforms/derived-data"
    -resultBundlePath "$RUNNER_TEMP/platforms/FeatureTests-visionOS.xcresult"
    -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile
    CODE_SIGNING_ALLOWED=NO
    ```
  - Kept `UITests-visionOS` out of the automatic PR path to keep `Build visionOS` comfortably within the 90-minute timeout; documented manual/CI execution below.
- **`actions-tool/tests/test_platforms_workflow.py`**:
  - Updated assertions to verify both `Build macOS` and `Build visionOS` run their respective `FeatureTests-*` test plans while keeping job names and required check invariants intact.

## Remote CI & Simulator Verification Matrix

Execute on the hosted runner or authorized build Mac (never locally on the quiet host):

1. **Unit test gate (runs automatically in `Build visionOS`):**
   ```sh
   xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-visionOS -testPlan FeatureTests-visionOS \
     -destination "platform=visionOS Simulator,name=Apple Vision Pro" \
     -derivedDataPath "$RUNNER_TEMP/platforms/derived-data" \
     -resultBundlePath "$RUNNER_TEMP/platforms/FeatureTests-visionOS.xcresult" \
     -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile \
     CODE_SIGNING_ALLOWED=NO
   ```
2. **UI smoke test & screenshot artifacts (artifact-only, no pixel baseline):**
   ```sh
   xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-visionOS -testPlan UITests-visionOS \
     -destination "platform=visionOS Simulator,name=Apple Vision Pro" \
     -derivedDataPath "$RUNNER_TEMP/platforms/derived-data" \
     -resultBundlePath "$RUNNER_TEMP/platforms/UITests-visionOS.xcresult" \
     -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile \
     CODE_SIGNING_ALLOWED=NO
   ```
3. **Artifact screenshot inspection checklist:**
   - `Vision First Launch - Age Wall` & `Vision First Launch - Analytics`: two-column Setup Assistant layout on visionOS glass.
   - `Vision Home`, `Vision Search`, `Vision Library`: leading Tab Bar ornament, clean full-width grids (no layout picker, no inspector toggle, no `Select`).
   - `Vision Gallery Detail - Inspector Open` & `Inspector Reopened`: Direction A hero + 4-tab `VisionGalleryInspector` + `Option-Command-I` toggle.
   - `Vision Reader - Controls and Ornament` & `Reading Settings`: `VisionReaderOrnament`, minimal top bar without Live Text, excluded Volume Button Paging and Automatic Layout.
   - `Vision Settings - Appearance`, `Downloads`, `Reading`: excluded `Theme`, `App Icon`, `Privacy Mask`, `Allow Cellular Downloads`, `Automatic Layout`, and `Turn Pages with Volume Buttons`.
4. **First CI run watch-item (pre-existing test targets for `xrsimulator`):**
   - `AppPackage/Tests/LiveTextTranslationTests/LiveTextLanguageResolverTests.swift`, `AppPackage/Tests/LiveTextTranslationTests/LiveTextTranslatorTests.swift`, and `AppPackage/Tests/ReadingFeatureTests/LiveTextHandlerTranslationTests.swift` currently `import Translation` and reference `LanguageAvailability.Status` directly (whereas `LiveTextTranslationClient.swift` defines a separate `enum LiveTextTranslationAvailability` under `#if os(visionOS)`). Verify on the first hosted `Platforms` CI run whether any `#if !os(visionOS)` or `LiveTextTranslationAvailability` test-file adjustment is needed for `FeatureTests-visionOS`.

## Verification Results

- **`python3 Scripts/lint/check_repo.py`:** Passed (exit 0; verified `parallelizable: true` on both visionOS test plans, `.swiftlint.yml` coverage, and `project.pbxproj` allowlist).
- **`python3 -m unittest actions-tool/tests/test_platforms_workflow.py`:** Passed (17 tests OK).
- **Strict SwiftLint on `EhPandaVisionUITests/*.swift` (`swiftlint lint --strict --config .swiftlint.yml`):** Passed (`0 violations, 0 serious in 3 files`).
- **`python3 Scripts/lint/lint_check.py --swiftlint all`:** Passed (`SwiftLint: no violation.`).
- **`python3 Scripts/lint/app_storage_isolation.py check`:** Passed (`0 break(s) of the app-storage isolation rule.`).
- **`Scripts/lint/fast_check.sh`:** Passed (exit 0 after final edit).
- **Xcode builds and simulator tests:** Not run locally per quiet-Mac policy (`xcodebuild` and `swift build` prohibited on this host); deferred to hosted `Build visionOS` CI run.

## Working Tree State

- All changes remain unstaged and uncommitted in the working tree (no `git add`, `git commit`, or `git push` executed).
