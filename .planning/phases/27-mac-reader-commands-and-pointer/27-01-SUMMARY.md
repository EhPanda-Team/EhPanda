---
phase: 27-mac-reader-commands-and-pointer
plan: "01"
subsystem: macos-unit-test-infrastructure
tags: [macos, test-plan, scheme, ci, swift-testing, in-02, mac-16]
requires: []
provides:
  - Parallel macOS unit test plan (`AppPackage/Tests/FeatureTests-macOS.xctestplan`) covering all 31 macOS-compatible SPM test targets with `parallelizable: true`
  - Dedicated `EhPanda-macOS.xcscheme` referencing `FeatureTests-macOS.xctestplan` while leaving `EhPanda.xcscheme` untouched
  - Cross-platform test helpers (`UserRatingTintColorTests`, `PlatformColorTests`, `ImageClientTestHelpers`, `DownloadFeatureTestFactories`, `ImageColorsParityTests`, `CrashReportScrubberTests`) and macOS platform/URL fixes (`SystemVersionParameters`, `DownloadStore`)
  - Continuous `FeatureTests-macOS` execution inside the `Build macOS` job in `.github/workflows/platforms.yml`
affects: [27-02, 27-03, 27-04, 27-05, 27-06, 27-07]
tech-stack:
  added: []
  patterns:
    - "Separate `EhPanda-macOS.xcscheme` owns macOS test plans so iOS `lint_check.py` continues building `EhPanda.xcscheme` plans against `generic/platform=iOS Simulator`"
    - "CoreGraphics + ImageIO test fixture generation (`makePNGData`, `makeSolidJPEGData`, `CGContext`-backed `ImageColorsParityTests`) replaces `UIGraphicsImageRenderer` across shared SPM test targets"
key-decisions:
  - "Included all 31 macOS-compatible SPM test targets from `FeatureTests.xctestplan` (including `LiveTextTranslationTests` and `GalleryListComponentsTests` alongside the 29 targets noted in research; excluding only `VisualSnapshotTests`, `HostedViewTests`, `CatalogTextTests`, and `LiveCheckTests`)."
  - "Updated `SystemVersionParameters.platform` (`#elseif os(macOS)`) to return `macOS` matching TelemetryDeck SwiftSDK, and standardized `DownloadStore` root/directory/asset URLs via `.standardizedFileURL` to eliminate `/var` vs `/private/var` URL equality mismatches on macOS."
  - "Updated `actions-tool/tests/test_platforms_workflow.py` so workflow tests enforce `FeatureTests-macOS` in `Build macOS` while keeping `Build visionOS` build-only and permitting `-skipMacroValidation` / `-skipPackagePluginValidation`."
requirements-completed: [MAC-16]
completed: 2026-12-29
status: complete
---

# Phase 27 Plan 01: macOS Unit Test Plan, EhPanda-macOS.xcscheme & Phase 21 IN-02 Carryover Summary

**Established parallel macOS unit testing via `FeatureTests-macOS.xctestplan` and `EhPanda-macOS.xcscheme`, unlocked all 31 macOS-compatible SPM test targets (2,957 tests passing with 0 failures), and wired `FeatureTests-macOS` into the `Build macOS` CI job to verify Phase 21 `IN-02` carryover tests continuously.**

## Performance

- **Completed:** 2026-12-29T01:58:00+08:00
- **Tasks:** 4
- **Files changed:** 48 (2 created, 45 modified, plus this summary)

## Accomplishments

- **Task 1 (`FeatureTests-macOS.xctestplan` and `EhPanda-macOS.xcscheme`):**
  - Created `AppPackage/Tests/FeatureTests-macOS.xctestplan` with `parallelizable: true` on all 31 macOS-compatible SPM test targets and `EHPANDA_UITEST_STUB_NETWORK = 1`, excluding iOS-only `VisualSnapshotTests`, `HostedViewTests`, `CatalogTextTests`, and `LiveCheckTests`.
  - Created `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme` referencing `FeatureTests-macOS.xctestplan` (`default = "YES"`), leaving `EhPanda.xcscheme` untouched so `Scripts/lint/lint_check.py` remains green on iOS Simulator.
- **Task 2 (Cross-platform test helper porting & UIKit gating):**
  - Ported pure image/color test helpers to cross-platform CoreGraphics/ImageIO/AppKit: `UserRatingTintColorTests` (AppKit `NSAppearance` sRGB resolution), `PlatformColorTests` (`#elseif canImport(AppKit)` tests for `SystemColor`, `SystemColor.table`, `Color(light:dark:)`, and `Codable`), `ImageClientTestHelpers` & `ImageClientTests` (`CGContext` + `CGImageDestinationCreateWithData` PNG helper and `PlatformImage.cgImageValue`), `DownloadFeatureTestFactories` + `DownloadCoordinatorCaptureTests` / `DownloadZeroPagePayloadTests` / `DownloadProcessCacheTests` / `DownloadLegacyCacheKeyTests` (`makeSolidJPEGData`), and `ImageColorsParityTests` (`CGContext` + SwiftUI `Color.resolve(in:)`).
  - Removed unused `import UIKit` from `FirstLaunchGateTests`, `WaveFormReduceMotionTests`, `DownloadFeatureTestHelpers`, `DownloadCoordinatorStorageTests`, and `DownloadPauseAndReconcileTests`.
  - Gated genuine UIKit/iOS-only layout or routing assertions with `#if canImport(UIKit)` / `#if !os(macOS)` / `#if os(iOS)`: `CaptureScreenDiagnosticsTests` (only `renderingNamesEachTraitAsCoordinatesDo`), `BlockedCommentCardPillColorTests`, `RevealedCommentCellLayoutTests`, `CommentCardLayoutTests`, `GalleryCoverLayoutTests`, `CardColorTestSupport` (`CardText` + dependent `CardGradientCeilingTests` / `CardGradientTintTests` assertions), `HomeDuoPresentationTests` (`physicalPresentationSidesRespectRightToLeftText`), `UITestStubTests` (`pageImage(number: 5)` PNG check), `TabBarSettingPresentationTests`, `GalleryDetailRoutingTests` (regular-window modal tests), `CaptureRouteTests` (regular-window/Setting-tab tests), `AnalyticsEmissionTests` (tab-setting tests), and `AppDownloadGalleryRoutingTests` (`aRegularWindowPresentsTheDownloadModally`).
  - Passed `usesMacWindowRouting: false` in `PresentationReducerTests`, `PresentationLifecycleTests`, `AnalyticsEmissionTests.makePresentationStore`, `SettingReducerNavigationTests`, `MyTagsSessionTests`, and `SiteProfileCopyTests+Support` for tests covering the in-stack/modal non-macOS routing path; pre-seeded `homeState.popularGalleries = [.preview]` and `homeClient = .noop` in `FirstLaunchGateTests` and `AgeAssuranceTests`.
- **Task 3 (CI workflow & script tests):**
  - Updated `.github/workflows/platforms.yml` to run `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" -derivedDataPath "$RUNNER_TEMP/platforms/derived-data" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` inside `BuildMacOS` (preserving the exact required check name `Build macOS` and keeping `Build visionOS` build-only).
  - Updated `actions-tool/tests/test_platforms_workflow.py` for the new `Build macOS` test step and xcodebuild validation flags.
- **Task 4 (macOS test execution & root-cause fixes):**
  - Fixed `SystemVersionParameters.platform` (`AppPackage/Sources/AnalyticsClient/SystemVersionParameters.swift`) to return `"macOS"` on `#elseif os(macOS)` (matching TelemetryDeck SwiftSDK) and updated `SystemVersionParametersTests` accordingly.
  - Fixed `DownloadStore` (`AppPackage/Sources/DownloadClient/DownloadStore.swift`) to normalize `rootURL`, `directoryURLs(in:)`, and `existingAssetFileURLs(folderURL:)` with `.standardizedFileURL` so macOS `/var` vs `/private/var` URL comparisons match consistently.
  - Updated `CrashReportScrubberTests.foundationStrings` to fall back to `FoundationErrors.loctable` when `.strings` is absent on macOS.
  - Updated `TagSuggestionRowStyleTests` (`.automatic` resolves to `.menu` on macOS) and `FeedbackReducerTests` (`closeTapped` preserves `focus` on macOS).

## Task Commits

| Scope | Commit | Message |
| --- | --- | --- |
| Tasks 1-4 | `28a1fa8c5` | `test(macos): add FeatureTests-macOS plan, EhPanda-macOS scheme, and CI gate` |

Local GPG-signed commit (`G`, `+08:00`); not pushed.

## Verification

- **macOS Unit Tests (`xcodebuild -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS,arch=arm64" -skipPackagePluginValidation -skipMacroValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO test`):**
  - **Overall:** 2,957 test cases (4,934 total test runs), **2,948 passed, 9 expected failures, 0 failed, 0 skipped** across all 31 SPM test targets.
  - **Phase 21 `IN-02` Carryover Targets & Suites:**
    - `AppToolsTests`: 74 passed (`PlatformImageTests`: 17 passed; `PlatformColorTests`: 5 passed)
    - `AppComponentsTests`: 10 passed (`FirstLineCapMetricsTests`: 4 passed)
    - `QuickSearchFeatureTests`: 9 passed (`QuickSearchListEditingTests`: 1 passed on macOS leg)
  - **Additional Key Targets & Suites:**
    - `ReadingFeatureTests`: 215 passed
    - `AppFeatureTests`: 237 passed (`MacRoutingReducerTests`: 6 passed)
    - `GalleryFeatureTests`: 300 passed (`GalleryInspectorTests`: 6 passed)
    - `SettingFeatureTests`: 262 passed, 1 expected failure (`MacSettingsTests`: 4 passed)
    - `DownloadsFeatureTests`: 570 passed, 6 expected failures (`DownloadSleepAssertionTests`: 4 passed)
    - Remaining 23 targets (`AppModelsTests` 262, `HomeFeatureTests` 117, `NetworkingFeatureTests` 181, `ParserFeatureTests` 149, `TagTranslationFeatureTests` 12, `FileClientTests` 8, `LibraryClientTests` 14, `LiveTextTranslationTests` 77, `GalleryListComponentsTests` 23, `CookieClientTests` 23, `ImageColorsTests` 4, `AnalyticsClientTests` 137 + 2 expected failures, `ImageClientTests` 10, `SearchFeatureTests` 32, `FavoritesFeatureTests` 28, `AgeAssuranceClientTests` 10, `AirFeedbackTests` 56, `FeedbackFeatureTests` 37, `CrashReportingTests` 63, `VolumeButtonClientTests` 2, `FavoritesClientTests` 11, `MarkdownExtTests` 11, `SystemNotificationTests` 4): 0 failed, 0 skipped.
- **macOS Platform Build Gate (`Scripts/lint/platform_build_check.py --platform macos`):** Exit 0 (`AppFeature` + `EhPanda` schemes, 0 compiler warnings/errors, 0 AppKit public API leaks, Info.plist bundle key check passed).
- **iOS Simulator Parity Build (`xcodebuild build-for-testing -scheme EhPanda -testPlan FeatureTests -destination "generic/platform=iOS Simulator" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO`):** `** TEST BUILD SUCCEEDED **` (exit 0).
- **SwiftLint 0.65.1:** 0 violations across all `AppPackage/Sources/*`, `AppPackage/Tests/*`, `EhPandaUITests`, `App`, `ShareExtension`, `AppPackage/Package.swift`, and `Scripts/visual`.
- **Fast Checks (`Scripts/lint/fast_check.sh` & `app_storage_isolation.py check`):** Exit 0 (`check_repo.py` test plan parallelization passed, `check_catalogs.py` passed, all Python script test suites passed including `test_platforms_workflow.py`, Ruff/ShellCheck/shfmt/actionlint passed, `app_storage_isolation.py check` reported 0 breaks).

## Deviations from Plan

- **31 macOS SPM test targets instead of 29:** `FeatureTests.xctestplan` contains 33 SPM targets (`LiveTextTranslationTests` and `GalleryListComponentsTests` were omitted from the research target list, and `AirFeedbackTests` was already macOS-ready). All 31 non-iOS-only SPM targets compile and pass in `FeatureTests-macOS.xctestplan`.
- **Additional files touched for root-cause macOS compatibility:** Fixed `AppPackage/Sources/AnalyticsClient/SystemVersionParameters.swift`, `AppPackage/Sources/DownloadClient/DownloadStore.swift`, `AppPackage/Tests/AnalyticsClientTests/SystemVersionParametersTests.swift`, `AppPackage/Tests/AppComponentsTests/TagSuggestionRowStyleTests.swift`, `AppPackage/Tests/CrashReportingTests/CrashReportScrubberTests.swift`, `AppPackage/Tests/CrashReportingTests/CrashReporterOptionsTests.swift`, `AppPackage/Tests/FeedbackFeatureTests/FeedbackReducerTests.swift`, `AppPackage/Tests/AppFeatureTests/{AgeAssuranceTests,AnalyticsEmissionTests,CaptureRouteTests,GalleryDetailRoutingTests,PresentationLifecycleTests,PresentationReducerTests,TabBarSettingPresentationTests,UITestStubTests}.swift`, `AppPackage/Tests/DownloadsFeatureTests/AppDownloadGalleryRoutingTests.swift`, `AppPackage/Tests/HomeFeatureTests/{CardGradientCeilingTests,CardGradientTintTests,HomeDuoPresentationTests}.swift`, `AppPackage/Tests/SettingFeatureTests/{MyTagsSessionTests,SettingReducerNavigationTests,SiteProfileCopyTests+Support}.swift`, and `actions-tool/tests/test_platforms_workflow.py`.

## Issues Encountered

- An intermediate universal (`arm64` + `x86_64`) iOS Simulator test build hit disk space pressure; temporary `.derivedData-p27-01*` directories were removed and the `arm64` iOS Simulator `build-for-testing` completed cleanly.

## Next Phase Readiness

- `FeatureTests-macOS.xctestplan` and `EhPanda-macOS.xcscheme` are ready for Waves 2-4 (`27-02` through `27-07`) to add macOS unit tests and `UITests-macOS.xctestplan`.
