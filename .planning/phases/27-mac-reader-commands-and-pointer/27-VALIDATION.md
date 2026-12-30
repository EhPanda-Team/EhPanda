---
phase: 27
slug: mac-reader-commands-and-pointer
status: verified
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-29"
updated: "2026-12-31"
---

# Phase 27: Validation Strategy (Verified)

> Per-phase validation contract mapping every Phase 27 requirement (`MAC-06`, `MAC-07`, `MAC-08`, `MAC-09`, `MAC-11`, `MAC-16`, plus Phase 21 `IN-02` carryover) to exact automated commands, background `cua-driver` verification, and owner-approved live macOS verification.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Frameworks** | Swift Testing (`FeatureTests`, `FeatureTests-macOS`), XCTest UI (`EhPandaUITests`, `EhPandaMacUITests`), Python (`Scripts/lint/*`, `Scripts/catalog/*`, `Scripts/visual/*`) |
| **Config files** | `AppPackage/Tests/FeatureTests-macOS.xctestplan`, `AppPackage/Tests/FeatureTests.xctestplan`, `UITests-macOS.xctestplan`, `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme`, `App/EhPanda-macOS.entitlements`, `App/Info-macOS.plist` |
| **Simulators** | `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` for iOS/iPadOS regression and advisory visual capture |
| **macOS Unit Gate** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` |
| **macOS UI Suite** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` |
| **Multiplatform Gate** | `python3 Scripts/lint/platform_build_check.py --platform macos` and `python3 Scripts/lint/platform_build_check.py --platform visionos` |
| **Lint & Catalogs** | `Scripts/lint/fast_check.sh` and `python3 Scripts/lint/lint_check.py` |
| **Concurrency** | Serialize heavy `xcodebuild` / lint invocations; keep Keychain untouched (`EHPANDA_UITEST_STUB_NETWORK=1`); run background `cua-driver` with `self_activation_suppressed: true` |

---

## Phase 27 Gate Results

| Gate | Command / Scope | Verified Result | Status |
|------|-----------------|-----------------|--------|
| **Fast lint & catalogs (final)** | `Scripts/lint/fast_check.sh` (repo checks, `check_catalogs.py` across `26` catalogs / `1,341` keys, `1,503` script tests: `43 + 202 + 52 + 115 + 483 + 608`, cookie audit, Ruff, ShellCheck, shfmt, actionlint) | Exit `0`, `0` violations | verified |
| **Full SwiftLint & iOS test-plan builds** | `python3 Scripts/lint/lint_check.py --swiftlint all` (final tree) and `python3 Scripts/lint/lint_check.py` (`FeatureTests`, `VisualTests`, `SnapshotMatrix`, `LiveCheck`, `UITests`, `UITests-iPad`, `AppshotCapture`, `SwiftLintBuildToolPlugin`, `public_api_check.py`, `bundle_keys.py`, `app_storage_isolation.py`) | Exit `0`, `0` warnings/errors, `0` SwiftLint violations | verified |
| **Multiplatform builds (final)** | `platform_build_check.py --platform macos` and `--platform visionos` | Both exited `0`, `0` compiler warnings/errors, `0` UIKit/AppKit public API leaks, clean `Info.plist` keys | verified |
| **macOS entitlements & Photos boundary (`MAC-11`)** | `plutil -p App/EhPanda-macOS.entitlements`, `plutil -p Info.plist`, `otool -L EhPanda.app/Contents/MacOS/EhPanda` | `app-sandbox = true`, `files.user-selected.read-write = true`, `network.client = true`; `0` Photos frameworks linked; no `NSPhotoLibraryAddUsageDescription` | verified |
| **macOS unit suite (`FeatureTests-macOS`, `MAC-16`, `IN-02`, final)** | Full parallel `FeatureTests-macOS` (`31` SPM test targets) | Passed: `3,063` total (`3,054` passed, `9` expected failures, `0` failed, `0` skipped; `5,041` parameterized runs) | verified |
| **macOS UI suite (`UITests-macOS`, `MAC-16`)** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation` | Passed: `7` total (`7` passed, `0` failed, `0` skipped: `3` `MacReaderKeyboardUITests` + `4` `MacWindowAndSidebarUITests`) | verified |
| **iPhone `FeatureTests`** | Full `FeatureTests` on `EhPanda iPhone Air` | Passed: `3,599` total (`3,421` passed, `0` failed, `169` skipped, `9` expected failures) | verified |
| **iPhone `CommentModerationUITests`** | `EhPandaUITests/CommentModerationUITests` on `EhPanda iPhone Air` | Passed: `10` total (`10` passed, `0` failed) | verified |
| **iPad `FeatureTests`** | Full `FeatureTests` on `EhPanda iPad Pro 11-inch (M5)` | `3,599` total (`3,424` passed, `164` skipped, `9` expected failures, `2` pre-existing iPad 2x 1 pt `ReaderListPositionTests` rounding diffs: `topPixel: -1.0` vs `0.0`; `AppFeatureTests` and `ReadingFeatureTests` 100% passed) | verified (with pre-existing iPad 1 pt note) |
| **Advisory visual report** | `Scripts/visual/snapshot_advisory.py --base ce4bae565 --groups comments,reader,quick-search,downloads` on `EhPanda iPhone Air` & `EhPanda iPad Pro 11-inch (M5)` | `0` changed pairs (`82` identical-digest, `0` noise, `3` notApplicable, `24` unrecorded pre-existing Xcode 27.3 `page-height` diffs whose SHA-256 digests are also 100% identical between base and head) | verified |
| **Background `cua-driver` macOS walkthrough** | Dedicated session (`self_activation_suppressed: true`, stubbed network & pages) | Verified `Reader-Mac` (Dark Single, Dark Dual, Dark Vertical, Light Single with aspect-fitted page + bottom thumbnail strip + visible scrubber thumb), `NavigationSplitView` sidebar tab switching + push recovery, `FolderManager-Mac`, `QuickSearch-Mac`, `GalleryDetail-Mac`, `Comments-Mac`, menu bar commands (`File`, `Edit`, `View`, `Gallery`), Settings key-window disabled state, and `File > Save Page...` opening `NSSavePanel` | verified |
| **Owner interactive macOS verification & polish** | Live signed macOS verification across `45edf9b96`..`216a506c8` | Verified Gallery Detail hero/glass, Inspector, Report, Tag Editor, Torrents, borderless full-display fullscreen Reader + traffic lights + `Escape` exit + trackpad pan, small `controlSize` indicators, and Home single-`NavigationStack` tab switching; signed off with `continue` | verified |

---

## Requirement-to-Verification Matrix

| Requirement | Plan(s) | Wave | Automated Verification & Exact Counts | Acceptance Status |
|-------------|---------|------|-------------------------------------|-------------------|
| `IN-02` carryover (macOS unit coverage) | `27-01`, `27-08` | 1, 6 | `AppToolsTests` (`75` passed, `PlatformImageTests`: `17` passed, `PlatformColorTests`: `6` passed), `AppComponentsTests` (`11` passed, `FirstLineCapMetricsTests`: `4` passed), `QuickSearchFeatureTests` (`12` passed, `QuickSearchListEditingTests`: `1` passed) in `FeatureTests-macOS` | verified |
| `MAC-06` (Native macOS Reader Stage 2 window & modes) | `27-04`, `27-05`, `27-08` | 2, 3, 6 | `27-05-SPIKE.md` (Stage 2 `Reader-Mac` verdict); `AppFeatureTests` (`256` passed, `MacReaderRoutingTests`: `8`), `ReadingFeatureTests` (`238` passed); background `cua-driver` captures; live interactive fullscreen/pan/pinch verification | verified |
| `MAC-07` (macOS reader chrome, strip, scrubber & keyboard/zoom) | `27-04`, `27-08` | 2, 6 | `ReadingFeatureTests` (`MacReaderKeyboardTests`: `13` passed, `MacReaderZoomTests`: `4` passed); `UITests-macOS` (`MacReaderKeyboardUITests`: `3` passed); `cua-driver` & live interactive verification | verified |
| `MAC-08` (Menu bar Commands, shortcuts & `⇧⌘O`) | `27-06`, `27-08` | 4, 6 | `AppFeatureTests` (`MacCommandsTests`: `10` passed); `UITests-macOS` (`MacWindowAndSidebarUITests`: `4` passed); `cua-driver` menu bar inspection; live interactive shortcut verification (`Check for Updates...` deferred to Phase 32 / `MACDIST-03`) | verified |
| `MAC-09` (Mouse & keyboard parity for all 9 swipe sites) | `27-03`, `27-08` | 2, 6 | `DownloadsFeatureTests` (`583` total: `577` passed, `6` expected failures; `FolderManagerReducerTests`: `13`), `GalleryFeatureTests` (`333` passed, `CommentsEditParityTests`: `4`, `FolderManagerDeleteConfirmationTests`: `4`, `FolderManagerMacParityTests`: `3`, `GalleryDownloadRepairPredicateTests`: `5`), `QuickSearchFeatureTests` (`12`, `QuickSearchMacParityTests`: `3`), `AppToolsTests` (`PointerHoverAuditTests`: `5`, `PointerHoverScannerTests`: `12`); `cua-driver` & live verification | verified |
| `MAC-11` (`NSSavePanel` saving & zero Photos entitlement) | `27-02`, `27-04`, `27-08` | 2, 6 | `ImageClientTests` (`13`, `ImageSavePanelTests`: `3`), `FileClientTests` (`8`), `GalleryFeatureTests` (`TorrentsSavePanelTests`: `5`), `ReadingFeatureTests` (`MacReaderSaveTests`: `6`); entitlements + `otool -L` + `Info.plist` checks; `cua-driver` confirmed `File > Save Page...` opens `NSSavePanel` | verified |
| `MAC-16` (`FeatureTests-macOS` & `UITests-macOS`) | `27-01`, `27-07`, `27-08` | 1, 5, 6 | `FeatureTests-macOS` (`3,063` total: `3,054` passed, `9` expected failures, `0` failed, `0` skipped); `UITests-macOS` (`7` total: `7` passed, `0` failed, `0` skipped across `MacReaderKeyboardUITests` and `MacWindowAndSidebarUITests`) | verified |

---

**Status:** All Phase 27 gates verified (`nyquist_compliant: true`); detailed evidence recorded in `27-VERIFICATION.md`.
