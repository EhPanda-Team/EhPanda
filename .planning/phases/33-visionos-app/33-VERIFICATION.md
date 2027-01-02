---
phase: 33-visionos-app
verified: 2027-01-02T01:25:00Z
status: human_needed
commit: 2cd7bfb2e
score: "9/9 requirements code-complete and SDK-compiled; 0/1 full simulator runtime run (xrsimulator runtime not installed locally); hardware, signed-in, and live release checks pending"
covered_files:
  - .github/workflows/deploy.yml
  - .github/workflows/platforms.yml
  - .planning/phases/33-visionos-app/33-01-PLAN.md
  - .planning/phases/33-visionos-app/33-01-SUMMARY.md
  - .planning/phases/33-visionos-app/33-02-PLAN.md
  - .planning/phases/33-visionos-app/33-02-SUMMARY.md
  - .planning/phases/33-visionos-app/33-03-PLAN.md
  - .planning/phases/33-visionos-app/33-03-SUMMARY.md
  - .planning/phases/33-visionos-app/33-04-PLAN.md
  - .planning/phases/33-visionos-app/33-04-SUMMARY.md
  - .planning/phases/33-visionos-app/33-05-PLAN.md
  - .planning/phases/33-visionos-app/33-05-SUMMARY.md
  - .planning/phases/33-visionos-app/33-06-PLAN.md
  - .planning/phases/33-visionos-app/33-06-SUMMARY.md
  - .planning/phases/33-visionos-app/33-07-PLAN.md
  - .planning/phases/33-visionos-app/33-07-SUMMARY.md
  - .planning/phases/33-visionos-app/33-08-PLAN.md
  - .planning/phases/33-visionos-app/33-08-SUMMARY.md
  - .planning/phases/33-visionos-app/33-09-PLAN.md
  - .planning/phases/33-visionos-app/33-09-SUMMARY.md
  - .planning/phases/33-visionos-app/33-RESEARCH.md
  - .planning/phases/33-visionos-app/33-UI-SPEC.md
  - .planning/phases/33-visionos-app/33-VALIDATION.md
  - AltStore.json
  - App/EhPandaApp.swift
  - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppFeature/DataFlow/PresentationReducer.swift
  - AppPackage/Sources/AppFeature/DataFlow/WindowSizeClasses.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AgeRestrictedView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/MacFirstLaunchSidebar.swift
  - AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift
  - AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift
  - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
  - AppPackage/Sources/FiltersFeature/FiltersView.swift
  - AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift
  - AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift
  - AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift
  - AppPackage/Sources/GalleryFeature/GalleryInspector.swift
  - AppPackage/Sources/GalleryFeature/GalleryReducer.swift
  - AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+PreviewsSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
  - AppPackage/Sources/GalleryFeature/GalleryView.swift
  - AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift
  - AppPackage/Sources/GalleryListComponents/GalleryGridLayout.swift
  - AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift
  - AppPackage/Sources/ReadingFeature/ReadingView+MacKeyboard.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift
  - AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift
  - AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift
  - AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift
  - AppPackage/Sources/Resources/ResourceStringSymbols.swift
  - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
  - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
  - AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift
  - AppPackage/Sources/SettingFeature/Components/AboutView.swift
  - AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift
  - AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift
  - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift
  - AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
  - AppPackage/Sources/SettingFeature/SettingReducer.swift
  - AppPackage/Sources/SettingFeature/SettingView.swift
  - AppPackage/Tests/AppFeatureTests/CaptureScreenDiagnosticsTests.swift
  - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift
  - AppPackage/Tests/AppFeatureTests/TabBarSettingPresentationTests.swift
  - AppPackage/Tests/AppFeatureTests/VisionRoutingTests.swift
  - AppPackage/Tests/CrashReportingTests/CrashReporterOptionsTests.swift
  - AppPackage/Tests/FeatureTests-visionOS.xctestplan
  - AppPackage/Tests/GalleryFeatureTests/ArchivesViewBalanceTests.swift
  - AppPackage/Tests/GalleryFeatureTests/GalleryInspectorTests.swift
  - AppPackage/Tests/GalleryListComponentsTests/GalleryGridLayoutTests.swift
  - AppPackage/Tests/HomeFeatureTests/HomeDuoPresentationTests.swift
  - AppPackage/Tests/HostedViewTests/GalleryLayoutPickerTests.swift
  - AppPackage/Tests/LiveTextTranslationTests/LiveTextLanguageResolverTests.swift
  - AppPackage/Tests/LiveTextTranslationTests/LiveTextTranslatorTests.swift
  - AppPackage/Tests/ReadingFeatureTests/VisionReaderKeyboardTests.swift
  - AppPackage/Tests/SettingFeatureTests/VisionSettingSplitViewTests.swift
  - AppPackage/Tests/SettingFeatureTests/VisionSettingsExclusionsTests.swift
  - EhPanda.xcodeproj/project.pbxproj
  - EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-visionOS.xcscheme
  - EhPandaVisionUITests/.swiftlint.yml
  - EhPandaVisionUITests/VisionAppTestCase.swift
  - EhPandaVisionUITests/VisionNavigationAndInspectorUITests.swift
  - EhPandaVisionUITests/VisionReaderAndSettingsUITests.swift
  - Scripts/lint/lint_check.py
  - UITests-visionOS.xctestplan
  - actions-tool/altstore-add-version.jq
  - actions-tool/tests/test_altstore_add_version.py
  - actions-tool/tests/test_altstore_json.py
  - actions-tool/tests/test_platforms_workflow.py
  - actions-tool/tests/test_source_templates.py
  - actions-tool/tests/test_workflows.py
  - actions-tool/thin-payload.sh
---

# Phase 33: visionOS App Verification Report

**Phase Goal:** Apple Vision Pro users can browse, read and download galleries in a native visionOS app, installed from its own entry in the existing EhPanda source.
**Verified:** 2027-01-02T01:25:00Z
**Branch / Code HEAD:** `feat/phase-33-visionos` at `2cd7bfb2e` (`fix(33): resolve XROS27.3 SDK compilation and visionOS test assertions`)
**Status:** `human_needed` (all 9 plans `33-01` through `33-09` are implemented on `2cd7bfb2e`, real-SDK visionOS device and simulator compilation passed, and static/lint/catalog/workflow gates passed; full `FeatureTests-visionOS` and `UITests-visionOS` simulator execution, signed-in Cloudflare verification, visual artifact review, live release upload, and optional headset checks remain open until a visionOS Simulator runtime or Apple Vision Pro device is exercised).

---

## 1. Automated Verification Evidence on `2cd7bfb2e`

### Real-SDK Builds and Targeted Tests (Secondary Apple Silicon Build Host)

| Check | Command / Scope | Result | Notes |
|---|---|---|---|
| visionOS device SDK build (`XROS27.3.sdk`) | `xcodebuild build -project EhPanda.xcodeproj -scheme EhPanda-visionOS -destination "generic/platform=visionOS" CODE_SIGNING_ALLOWED=NO` | **PASS** (`exit=0`) | Verified native multiplatform target compiles against `XROS27.3.sdk` on `2cd7bfb2e`. |
| visionOS Simulator test build (`XRSimulator27.3.sdk`) | `xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda-visionOS -testPlan FeatureTests-visionOS -destination "generic/platform=visionOS Simulator" CODE_SIGNING_ALLOWED=NO` | **PASS** (`exit=0`) | Verified `FeatureTests-visionOS` (all 31 package test targets) compiles cleanly against `XRSimulator27.3.sdk` on `2cd7bfb2e`. |
| iOS Simulator `FeatureTests` regression + fixed suites | Full iOS Simulator `FeatureTests` on `2cd7bfb2e` base (`2,204/2,207` passed before final 3 assertion fixes) + targeted confirmation of `SettingFeatureTests/VisionSettingsExclusionsTests`, `SettingFeatureTests/VisionSettingSplitViewTests`, and `AppFeatureTests/VisionRoutingTests` on `2cd7bfb2e` | **PASS** (`exit=0`, `** TEST SUCCEEDED **`, 0 failures) | Confirms zero iOS/iPadOS regression across the shared package and passes all 3 fixed visionOS test suites on `2cd7bfb2e`. |

### Local Static, Catalog, Lint, and Workflow Gates (This Host, `2cd7bfb2e`)

| Check | Command | Result | Scope Verified |
|---|---|---|---|
| Fast lint & Python script suites | `Scripts/lint/fast_check.sh` | **PASS** (`exit=0`) | `check_repo.py` (dependency allowlist, `SwiftLintPlugins` pins, `parallelizable: true` on all test plans including `FeatureTests-visionOS` and `UITests-visionOS`), `check_catalogs.py` (`0 problems in 26 catalogs, 1359 keys`), cookie logging audit, lint suppression check, Python script tests (`43 + 202 + 52 + 115 + 480 [1 skipped] + 616 = 1,508` tests across `Scripts` and `actions-tool`, including `test_platforms_workflow.py`, `test_altstore_add_version.py`, `test_altstore_json.py`, `test_source_templates.py`, `test_workflows.py`), Ruff (`All checks passed!`), ShellCheck, shfmt, and actionlint. |
| Strict SwiftLint across all modules | `python3 Scripts/lint/lint_check.py --swiftlint all` | **PASS** (`exit=0`) | `0` violations across all package modules and `EhPandaVisionUITests`. |
| AppStorage isolation audit | `python3 Scripts/lint/app_storage_isolation.py check` | **PASS** (`exit=0`) | `0` isolation breaks (`@Suite(.isolatedAppStorage)` verified on new Phase 33 suites). |

---

## 2. Deliverable & Configuration Audit (`HEAD` = `2cd7bfb2e`)

Checked directly against the repository at `2cd7bfb2e`:

| Area | Files Audited | Verified Findings |
|---|---|---|
| **Package & Xcode Project** | `AppPackage/Package.swift`, `EhPanda.xcodeproj/project.pbxproj`, `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-visionOS.xcscheme` | `Package.swift` declares `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`. Main `EhPanda` app target sets `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator"`, `TARGETED_DEVICE_FAMILY = "1,2,7"`, and `XROS_DEPLOYMENT_TARGET = 27.0` (not iPad compatibility mode). `EhPandaVisionUITests` target is configured for `xros xrsimulator`, `TARGETED_DEVICE_FAMILY = "7"`, `XROS_DEPLOYMENT_TARGET = 27.0`. `EhPanda-visionOS.xcscheme` attaches `FeatureTests-visionOS.xctestplan` (default) and `UITests-visionOS.xctestplan`; `EhPanda.xcscheme` and `EhPanda-macOS.xcscheme` remain untouched. |
| **App Shell, Routing & Settings (`33-01`, `33-02`)** | `App/EhPandaApp.swift`, `WindowSizeClasses.swift`, `PresentationReducer.swift`, `TabBarReducer.swift`, `AppReducer.swift`, `LibraryReducer.swift`, `LibraryNavigationTitle.swift`, `SettingView.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`, `AgeAssuranceClient+Live.swift`, `LaboratorySettingView.swift`, `AppearanceSettingView.swift`, `DownloadSettingView.swift`, `ReadingSettingView.swift`, `AboutView.swift`, `GeneralSettingView.swift`, `AppActivityLogsView.swift`, `SettingFeature/Resources/Localizable.xcstrings` | `EhPandaApp` defines `#elseif os(visionOS)` `WindowGroup` with `.defaultSize(width: 1280, height: 720)` and `.handlesExternalEvents(matching: ["*"])`. Gallery details push onto the active tab's stack (`pushesGalleryDeepLinks`); `errorInfo` and `newDawn` stay modal sheets (`usesMacWindowRouting == false`). `LibraryReducer.State.usesSidebar` is `true` on visionOS. `SettingView` renders a `320 pt` `NavigationSplitView` (`selectedSidebarScreen` / `selectSidebarScreen`) with modal `LoginView` `VisionSheet` (`640 x 640`). `DeclaredAgeRange` stays bypassed (`isVisionOS: true`) because `DeclaredAgeRange.framework` is absent from `XROS27.3.sdk`. `AppearanceSettingView` hides `Theme`, `App Icon`, and `Privacy Mask`; `DownloadSettingView` hides `Allow Cellular Downloads` and displays the 6-locale `downloads_foreground_only_footer`; `ReadingSettingView` hides `Automatic Layout` and `Turn Pages with Volume Buttons`; `LaboratoryOptionRow.isVision` returns `true` under `#if os(visionOS)`. |
| **First Launch & Clean Grids (`33-03`, `33-04`)** | `FirstLaunchGateView.swift`, `MacFirstLaunchSidebar.swift`, `AgeWallView.swift`, `AnalyticsChoiceView.swift`, `AgeRestrictedView.swift`, `Resources/Localizable.xcstrings`, `ResourceStringSymbols.swift`, `GalleryGridLayout.swift`, `GalleryList.swift`, `GalleryLayoutPicker.swift`, `DownloadsView.swift`, `GallerySearchView.swift`, `FiltersView.swift` | Two-column Setup Assistant (`320 pt` glass rail + `960 pt` content pane + `84 pt` bottom bar) renders `AgeWallView` and `AnalyticsChoiceView` with keyboard navigation; `AgeRestrictedView` uses 6-locale `age_range.restricted.footnote_visionos` centered on glass. `GalleryList`, `DownloadsView`, and `GallerySearchView` force `.grid` mode (`192 pt` cells, `16 pt` column spacing, `24 pt` row spacing) with `GalleryLayoutPicker` hidden and `GalleryListSelection` suppressed (`nil`) on visionOS (`G-17`). `FiltersView` sizes its `VisionSheet` `NavigationStack` to `720 x 640` ideal. |
| **Direction A Gallery Detail & Inspector (`33-05`, `33-06`)** | `GalleryReducer.swift`, `GalleryView.swift`, `GalleryView+Navigation.swift`, `GalleryView+MacHeroHeader.swift`, `GalleryView+PreviewsSection.swift`, `GalleryView+Subviews.swift`, `GalleryInspector.swift`, `ArchivesView.swift`, `CommentsView.swift`, `TorrentsView.swift`, `GalleryInfoView.swift` | Direction A Ambient Hero Header, 5-button glass rail, 2-column inset `TagsSection` (`76 pt` namespace column + `regularMaterial` / opaque fallback), and `PreviewsSection` render on visionOS. `GalleryInspectorView` (`340 pt`, `HStack(spacing: 0)` with `Divider()` because `.inspector(isPresented:)` is unavailable on visionOS in `XROS27.3.sdk`) and `sidebar.trailing` + `ShareLink` + `Option-Command-I` are scoped exclusively to `GalleryView`. `ArchivesView` uses non-fill `.gCircle` and `.cCircle` symbols with translucent `.regularMaterial` platters; `CommentsView` pins text-only `CommentComposer` with `Command-Return` submit and `Escape` cancel-edit; `TorrentsView` and `GalleryInfoView` use glass inspector styling. |
| **Spatial Reader & Platform Exclusions (`33-07`)** | `ReadingView.swift`, `ReadingView+Gestures.swift`, `ReadingView+MacKeyboard.swift`, `MacReaderChrome.swift`, `ReadingToolbar.swift`, `VisionReaderOrnament.swift`, `BackgroundProcessingClient`, `HapticsClient`, `VolumeButtonClient`, `LiveTextTranslation` | `ReadingView` routes `#elseif os(visionOS)` to `visionReaderBody`, hosting `VisionReaderOrnament` inside `.ornament(visibility:attachmentAnchor:.scene(.bottom),contentAlignment:.center)` with `VisionSliderPreviewTray`, RTL-aware slider layout, and opaque accessibility fallback. `ReadingToolbar` shows only `Close`, centered title + page range, `Dual-Page Mode`, and `Reading Settings`. `ControlPanel`, `CloseSwipeGesture`, `SwipeCloseBubbleView`, and Live Text translation are omitted on visionOS. `HapticsClient`, `VolumeButtonClient`, and `BackgroundProcessingClient` use `#if os(iOS)` live implementations and safe no-op/refusal defaults off iOS. Hardware `Left`/`Right` (RTL-aware), `Up`/`Down`/`PageUp`/`PageDown`, `Space`/`Shift-Space`, and `Escape` (sheet-first) are wired. |
| **Test Plans, UI Tests & Workflows (`33-08`, `33-09`)** | `AppPackage/Tests/FeatureTests-visionOS.xctestplan`, `UITests-visionOS.xctestplan`, `EhPandaVisionUITests/*`, `.github/workflows/platforms.yml`, `.github/workflows/deploy.yml`, `actions-tool/thin-payload.sh`, `actions-tool/altstore-add-version.jq`, `AltStore.json`, `actions-tool/tests/*` | `FeatureTests-visionOS.xctestplan` defines 31 parallelizable package test targets (`EHPANDA_UITEST_STUB_NETWORK = 1`). `UITests-visionOS.xctestplan` defines `EhPandaVisionUITests` (`parallelizable: true`, PNG `XCTAttachment` screenshots kept as artifacts only, no pixel baseline). `platforms.yml` preserves job name `Build visionOS`, downloads `visionOS` `27.3`, builds via `platform_build_check.py --platform visionos`, and runs `FeatureTests-visionOS` on `Apple Vision Pro`. `thin-payload.sh` supports `iphoneos` and `xros` with single-arch `arm64` guard. `altstore-add-version.jq` matches `.apps` by `bundleIdentifier`. `AltStore.json` preserves `apps[0]` (`app.ehpanda`) and appends `apps[1]` (`EhPanda (Vision Pro)`, `app.ehpanda.visionos`, `versions: []`, 6 locales clearly stating Apple Vision Pro only). `deploy.yml` archives `generic/platform=visionOS` with `PRODUCT_BUNDLE_IDENTIFIER="app.ehpanda.visionos"`, verifies analytics/Sentry/AirFeedback credentials, uploads visionOS dSYMs, thins with `xros`, packages `EhPanda-VisionOS.ipa`, validates matching version/build number, attaches `EhPanda-VisionOS.ipa` to the GitHub Release, and updates both `app.ehpanda` and `app.ehpanda.visionos` in `AltStore.json`. |

---

## 3. Requirements & Roadmap Coverage (`VISION-01` through `VISION-09`)

| Requirement | Plan(s) | Code & SDK Status | Simulator / Human / Release Status |
|---|---|---|---|
| **VISION-01** | `33-01`, `33-03`, `33-08` | **Verified** in project settings (`TARGETED_DEVICE_FAMILY = "1,2,7"`, `XROS_DEPLOYMENT_TARGET = 27.0`), `EhPandaApp` `1280 x 720` `WindowGroup`, Setup Assistant onboarding, `XROS27.3.sdk` / `XRSimulator27.3.sdk` builds, and `VisionRoutingTests`. | Pending `FeatureTests-visionOS` + `UITests-visionOS` execution on an installed `xrsimulator` runtime (`Apple Vision Pro`). |
| **VISION-02** | `33-01`, `33-03`, `33-04`, `33-05`, `33-06`, `33-08` | **Verified** in code, unit suites (`VisionRoutingTests`, `VisionSettingSplitViewTests`), `GalleryInspectorTests`, `GalleryGridLayoutTests`, `GalleryLayoutPickerTests`, `ArchivesViewBalanceTests`, and `EhPandaVisionUITests` definitions. | Pending simulator `FeatureTests-visionOS` + `UITests-visionOS` execution and visual artifact inspection against design boards. |
| **VISION-03** | `33-07`, `33-08` | **Verified** in `ReadingView`, `VisionReaderOrnament`, `ReadingToolbar`, `ReadingView+MacKeyboard`, `VisionReaderKeyboardTests`, and `XROS27.3.sdk` / `XRSimulator27.3.sdk` builds. | Pending simulator `FeatureTests-visionOS` + `UITests-visionOS` execution; physical Apple Vision Pro eye-gaze/pinch-zoom check only if hardware is available. |
| **VISION-04** | `33-01`, `33-06` | **Verified** in `SettingView` modal `LoginView` `VisionSheet`, `VisionSettingSplitViewTests`, and SDK compatibility (`WebView.swift` / `ChallengeWebView.swift`). | **Open signed-in check:** run `LoginView` + ephemeral Cloudflare `ChallengeWebView` on visionOS Simulator or Apple Vision Pro with a real account (scrubbing identifiers before committing any notes). Note from `33-01`: verify `LoginView`'s `webView` sheet dismissal ergonomics (`Escape` / close button) during runtime testing. |
| **VISION-05** | `33-02`, `33-08` | **Verified** in `DownloadSettingView` (`downloads_foreground_only_footer`, no cellular section), `BackgroundProcessingClient` (`#if os(iOS)` gating), `SettingFeatureTests/VisionSettingsExclusionsTests` (passed on `2cd7bfb2e`), and `check_catalogs.py`. | Pending runtime confirmation on visionOS Simulator that active downloads progress while open without a `BGContinuedProcessingTask` system card. |
| **VISION-06** | `33-01`, `33-02`, `33-07`, `33-08` | **Verified** in `AppearanceSettingView`, `DownloadSettingView`, `ReadingSettingView`, `LaboratorySettingView`, `ReadingView`, `ReadingToolbar`, `VolumeButtonClient`, `HapticsClient`, `LiveTextTranslation`, and `SettingFeatureTests/VisionSettingsExclusionsTests` (passed on `2cd7bfb2e`). | Pending `UITests-visionOS` screenshot artifact verification across Settings pages and Reader. |
| **VISION-07** | `33-08` | **Verified** in `FeatureTests-visionOS.xctestplan`, `UITests-visionOS.xctestplan`, `EhPandaVisionUITests`, `EhPanda-visionOS.xcscheme`, `platforms.yml` (`Build visionOS`), `check_repo.py`, and `XRSimulator27.3.sdk` `build-for-testing` (with `LiveTextLanguageResolverTests` and `LiveTextTranslatorTests` updated for visionOS in `2cd7bfb2e`). | Pending hosted `Build visionOS` CI run executing `FeatureTests-visionOS` (all 31 targets) and CI/manual `UITests-visionOS` execution with PNG artifact review (no pixel baseline); physical headset check only if hardware is available. |
| **VISION-08** | `33-09` | **Verified** in `.github/workflows/deploy.yml`, `actions-tool/thin-payload.sh`, `actions-tool/tests/test_workflows.py`, `shfmt`, `shellcheck`, and `actionlint`. | **Open release check:** confirm `EhPanda-VisionOS.ipa` (same commit, version, and build number as iOS) and visionOS dSYMs on the next owner-authorized `Deploy` run on `main`. |
| **VISION-09** | `33-09` | **Verified** in `AltStore.json` (`apps[0]` unchanged, `apps[1]` `app.ehpanda.visionos` with 6-locale Vision Pro-only copy), `actions-tool/altstore-add-version.jq`, `deploy.yml`, `test_altstore_add_version.py`, `test_altstore_json.py`, and `test_source_templates.py`. | **Open release / optional hardware check:** confirm live `AltStore.json` `apps[1]` version update on the next `Deploy` run on `main`; sideload install check only if Apple Vision Pro hardware is available. |

---

## 4. Remaining Open Items (Simulator Runtime, Signed-In, Release, Hardware)

Because the `xrsimulator` simulator runtime is not installed locally (compilation against both `XROS27.3.sdk` and `XRSimulator27.3.sdk` succeeded on the secondary build host), the following runtime and release checks remain open outside this verification run:

1. **Hosted CI `FeatureTests-visionOS` & `UITests-visionOS` (`VISION-01`..`VISION-07`):** Run `Build visionOS` in `.github/workflows/platforms.yml` (executes `FeatureTests-visionOS` on `Apple Vision Pro` Simulator) and run `UITests-visionOS` to inspect the generated `EhPandaVisionUITests` PNG `XCTAttachment` artifacts (no pixel baseline).
2. **Signed-In Sign-In & Cloudflare Check (`VISION-04`):** Exercise `LoginView` and ephemeral `ChallengeWebView` inside the modal `VisionSheet` (`640 x 640`) on visionOS Simulator or headset with a real account, including `webView` sheet dismissal ergonomics.
3. **Foreground Downloads Runtime Check (`VISION-05`):** Confirm a gallery download completes while the visionOS app remains open with no `BGContinuedProcessingTask` progress card.
4. **First Live `Deploy` Release Verification (`VISION-08`, `VISION-09`):** Verify on the next owner-authorized `Deploy` workflow run on `main` that `EhPanda-VisionOS.ipa` is attached alongside the iOS IPAs with matching marketing version/build number, visionOS dSYMs upload cleanly, and `AltStore.json` updates `apps[1]` (`app.ehpanda.visionos`) while keeping `apps[0]` (`app.ehpanda`) intact.
5. **Physical Apple Vision Pro Hardware Check (`VISION-03`, `VISION-07`, `VISION-09` - optional, only if hardware becomes available):** Verify eye-gaze hover highlights, look-and-tap zones, two-hand pinch zoom, and sideloading installation from the `AltStore.json` Vision Pro entry on physical Vision Pro hardware.
