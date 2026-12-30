---
phase: 27-mac-reader-commands-and-pointer
verified: "2026-12-31T02:04:00+08:00"
status: passed
score: 7/7 must-haves verified
---

# Phase 27: macOS Reader, Commands, and Pointer Verification Report

**Phase Goal:** Deliver a resizable native macOS reader with trackpad zoom and keyboard paging, menu bar commands and focused-value shortcuts, mouse/keyboard equivalents for every iOS swipe action, native `NSSavePanel` page/torrent saving with zero Photos entitlements, and parallel macOS unit (`FeatureTests-macOS`) and UI (`UITests-macOS`) test plans.

**Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-29` in `../ehpanda-design/app/STATUS.md`).

**Spike Decision (`27-05-SPIKE.md`):** **Ship Stage 2 (`Reader-Mac`)** (`WindowGroup(id: MacWindowSceneID.reader, for: String.self)` backed by `AppReducer.macReaderSessions`), having passed all 4 spike criteria while retaining Stage 1 (`Reader-InWindow-Mac`) overlay compatibility.

**Status:** PASSED (`MAC-06`, `MAC-07`, `MAC-08`, `MAC-09`, `MAC-11`, `MAC-16`, and Phase 21 `IN-02` carryover verified; `Check for Updates...` in `MAC-08` stays scoped to Sparkle integration in Phase 32 / `MACDIST-03` per `.planning/ROADMAP.md`).

---

## 1. Final Post-`216a506c8` Verification Pass (with Final Warning/Lint Cleanups)

During final gate verification on `216a506c8`, `platform_build_check.py` caught 12 pre-existing compiler/SwiftLint warnings across 3 files introduced during post-checkpoint polish (`TabBarView.swift` deprecated `store.scope(state:action:)` labels, `MacReaderWindowConfigurator.swift` nested `WindowedSnapshot` struct and `.intersection(_:).isEmpty`, and `DateSeekPickerView.swift` unconditional `public import ComposableArchitecture` on visionOS). All 3 files were fixed cleanly and all gates below were re-run after the final Swift edit:

| Gate | Command / Scope | Verified Result |
|------|-----------------|-----------------|
| **Fast lint & catalogs** | `Scripts/lint/fast_check.sh` (`check_repo.py`, `check_catalogs.py` across `26` catalogs / `1,341` keys, `1,503` script tests: `43 + 202 + 52 + 115 + 483 + 608`, cookie audit, lint suppression check, Ruff, ShellCheck, shfmt, actionlint) | Exit `0`, `0` violations |
| **SwiftLint strict (all modules)** | `python3 Scripts/lint/lint_check.py --swiftlint all` | Exit `0`, `0` violations across `App`, `AppPackage`, `EhPandaUITests`, `EhPandaMacUITests` |
| **App-storage isolation** | `python3 Scripts/lint/app_storage_isolation.py check` | Exit `0` (`0` breaks) |
| **macOS platform build** | `python3 Scripts/lint/platform_build_check.py --platform macos` | Exit `0` (`AppFeature` + `EhPanda`, `0` compiler warnings/errors, `0` AppKit leaks in shared public API, clean `Info.plist`) |
| **visionOS platform build** | `python3 Scripts/lint/platform_build_check.py --platform visionos` | Exit `0` (`AppFeature` + `EhPanda`, `0` compiler warnings/errors, `0` UIKit leaks in shared public API, clean `Info.plist`) |
| **macOS entitlements & Photos boundary (`MAC-11`)** | `plutil -p App/EhPanda-macOS.entitlements`, built `EhPanda.app/Contents/Info.plist`, `otool -L EhPanda.app/Contents/MacOS/EhPanda` | `com.apple.security.app-sandbox = true`, `com.apple.security.files.user-selected.read-write = true`, `com.apple.security.network.client = true`; `0` Photos framework linkage; no `NSPhotoLibraryAddUsageDescription` |
| **Full `FeatureTests-macOS` (`MAC-16`, `IN-02`)** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` | Exit `0`: **`3,063` total test cases** (`3,054` passed, `9` expected failures, `0` failed, `0` skipped; `5,041` parameterized runs + `9` expected failures) across all `31` SPM test targets (an earlier post-fix run hit one parallel `@Shared` timing flake in `MyTagsDeleteTagsTests.aConfirmedDeleteSendsTheSelectedTagsAndEndsSelectMode()`, and the full suite passed `3,054/3,054` non-expected tests on re-run) |

### Exact `FeatureTests-macOS` Target & Suite Counts

- **Phase 21 `IN-02` Carryover:**
  - `AppToolsTests`: `75` passed (`PlatformImageTests`: `17` passed, `PlatformColorTests`: `6` passed, `PointerHoverAuditTests`: `5` passed, `PointerHoverScannerTests`: `12` passed)
  - `AppComponentsTests`: `11` passed (`FirstLineCapMetricsTests`: `4` passed)
  - `QuickSearchFeatureTests`: `12` passed (`QuickSearchListEditingTests`: `1` passed on macOS leg, `QuickSearchMacParityTests`: `3` passed)
- **Phase 27 Feature & Client Targets:**
  - `ReadingFeatureTests`: `238` passed (`MacReaderKeyboardTests`: `13` passed, `MacReaderZoomTests`: `4` passed, `MacReaderSaveTests`: `6` passed)
  - `AppFeatureTests`: `256` passed (`MacReaderRoutingTests`: `8` passed, `MacCommandsTests`: `10` passed)
  - `GalleryFeatureTests`: `333` passed (`CommentsEditParityTests`: `4` passed, `FolderManagerMacParityTests`: `3` passed, `FolderManagerDeleteConfirmationTests`: `4` passed, `GalleryDownloadRepairPredicateTests`: `5` passed, `TorrentsSavePanelTests`: `5` passed)
  - `DownloadsFeatureTests`: `583` total (`577` passed, `6` expected failures; `FolderManagerReducerTests`: `13` passed)
  - `ImageClientTests`: `13` passed (`ImageSavePanelTests`: `3` passed)
  - `FileClientTests`: `8` passed
  - Remaining 22 SPM targets (`AppModelsTests` `262`, `HomeFeatureTests` `121`, `NetworkingFeatureTests` `181`, `ParserFeatureTests` `149`, `TagTranslationFeatureTests` `15`, `GalleryListComponentsTests` `27`, `SettingFeatureTests` `266` (`265` passed, `1` expected failure), `CookieClientTests` `23`, `LibraryClientTests` `14`, `AnalyticsClientTests` `139` (`137` passed, `2` expected failures), `AgeAssuranceClientTests` `10`, `SearchFeatureTests` `33`, `LiveTextTranslationTests` `77`, `AirFeedbackTests` `56`, `FavoritesFeatureTests` `29`, `FeedbackFeatureTests` `37`, `CrashReportingTests` `63`, `VolumeButtonClientTests` `2`, `FavoritesClientTests` `11`, `MarkdownExtTests` `11`, `SystemNotificationTests` `4`): `0` failed, `0` skipped.

---

## 2. Pre-Polish Regression, `UITests-macOS`, Visual Review & Background Walkthrough

Verified in `27-VALIDATION.md` Tasks 1 and 2 (retained across macOS-gated post-checkpoint polish):

- **Full iOS Test-Plan Build & Lint (`python3 Scripts/lint/lint_check.py`):** Exit `0` across `FeatureTests`, `VisualTests`, `SnapshotMatrix`, `LiveCheck`, `UITests`, `UITests-iPad`, and `AppshotCapture`, `0` warnings, `0` SwiftLint violations, `0` shared-API UIKit leaks.
- **macOS UI Suite (`UITests-macOS`, `MAC-16`):** `7` total (`7` passed, `0` failed, `0` skipped: `3` `MacReaderKeyboardUITests` + `4` `MacWindowAndSidebarUITests`).
- **iPhone `FeatureTests`:** `3,599` total (`3,421` passed, `0` failed, `169` skipped, `9` expected failures).
- **iPhone `CommentModerationUITests`:** `10` total (`10` passed, `0` failed).
- **iPad `FeatureTests`:** `3,599` total (`3,424` passed, `164` skipped, `9` expected failures, `2` pre-existing iPad 2x 1 pt `ReaderListPositionTests` rounding diffs; `AppFeatureTests` and `ReadingFeatureTests` 100% passed).
- **Advisory Visual Report (`Scripts/visual/snapshot_advisory.py --groups comments,reader,quick-search,downloads`):** `0` changed pairs (`82` identical-digest, `0` noise, `3` notApplicable, `24` unrecorded pre-existing Xcode 27.3 `page-height` diffs with identical SHA-256 digests).
- **Background `cua-driver` macOS Walkthrough:** Verified `Reader-Mac` (Light/Dark Single, Dark Dual, Dark Vertical with aspect-fitted page, bottom thumbnail strip, and visible scrubber thumb), sidebar tab navigation, `FolderManager-Mac`, `QuickSearch-Mac`, `GalleryDetail-Mac`, `Comments-Mac`, menu bar commands (`File`, `Edit`, `View`, `Gallery`), Settings key-window disabled state, and `File > Save Page...` opening `NSSavePanel`.

---

## 3. Owner-Approved Interactive macOS Verification & Post-Checkpoint Polish

Following the initial Task 3 checkpoint, live interactive testing of the signed macOS app drove a verified sequence of macOS polish and performance fixes (`45edf9b96` through `216a506c8`), all live-verified and approved (`continue`):

- `45edf9b96` / `7594e4fb1` / `db2a005e4` / `2d26d7fbb` / `2adb1e99d`: Gallery Detail Direction A hero glass & translucent `Read` tint, Inspector/Report/Tag Editor/Torrents macOS layout and counter alignment, `Settings` window toolbar isolation, marquee grid selection, and anchored popovers.
- `e82ecda52` / `9b6d8a11e` / `9ce9afbb4`: Borderless full-display fullscreen for standalone `Reader-Mac` preserving traffic lights, `Escape` exit, fullscreen chrome auto-hide, and zoomed trackpad pan.
- `ecbfcad32`: Small `controlSize` on compact and toolbar loading indicators.
- `216a506c8`: Kept `Home` mounted in a single `NavigationStack`, eliminating the 5.4 s tab-switch main-thread stall on macOS.

---

## 4. Requirement Traceability Matrix

| Requirement | Plan(s) | Verification Basis | Status |
|-------------|---------|--------------------|--------|
| `IN-02` carryover | `27-01`, `27-08` | `FeatureTests-macOS` (`AppToolsTests` `75`, `PlatformImageTests` `17`, `AppComponentsTests` `11`, `FirstLineCapMetricsTests` `4`, `QuickSearchFeatureTests` `12`, `QuickSearchListEditingTests` `1`) | **Verified** |
| `MAC-06` | `27-04`, `27-05`, `27-08` | `27-05-SPIKE.md` Stage 2 verdict, `AppFeatureTests` (`MacReaderRoutingTests` `8`), `ReadingFeatureTests` (`238`), background `cua-driver` captures, live interactive fullscreen/pan/pinch verification (`e82ecda52`..`9ce9afbb4`) | **Verified** |
| `MAC-07` | `27-04`, `27-05`, `27-06`, `27-08` | `ReadingFeatureTests` (`MacReaderKeyboardTests` `13`, `MacReaderZoomTests` `4`), `UITests-macOS` (`MacReaderKeyboardUITests` `3`), live interactive `Escape`/fullscreen/chrome verification | **Verified** |
| `MAC-08` | `27-02`, `27-06`, `27-08` | `AppFeatureTests` (`MacCommandsTests` `10`), `cua-driver` menu bar inspection, `UITests-macOS` (`4` `MacWindowAndSidebarUITests`), live interactive shortcut verification (`Check for Updates...` deferred to Phase 32 / `MACDIST-03`) | **Verified** |
| `MAC-09` | `27-02`, `27-03`, `27-08` | `GalleryFeatureTests` (`CommentsEditParityTests` `4`, `FolderManagerMacParityTests` `3`, `FolderManagerDeleteConfirmationTests` `4`), `DownloadsFeatureTests` (`FolderManagerReducerTests` `13`), `QuickSearchFeatureTests` (`QuickSearchMacParityTests` `3`), `AppToolsTests` (`PointerHoverAuditTests` `5`, `PointerHoverScannerTests` `12`), `cua-driver` captures | **Verified** |
| `MAC-11` | `27-02`, `27-04`, `27-08` | `ImageClientTests` (`ImageSavePanelTests` `3`), `FileClientTests` (`8`), `GalleryFeatureTests` (`TorrentsSavePanelTests` `5`), `ReadingFeatureTests` (`MacReaderSaveTests` `6`), entitlements + `Info.plist` + `otool -L` zero-Photos boundary, `cua-driver` `NSSavePanel` check | **Verified** |
| `MAC-16` | `27-01`, `27-07`, `27-08` | `FeatureTests-macOS` (`3,063` total: `3,054` passed, `9` expected failures, `0` failed, `0` skipped); `UITests-macOS` (`7` total: `7` passed, `0` failed) | **Verified** |
