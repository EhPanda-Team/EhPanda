---
phase: 27
slug: mac-reader-commands-and-pointer
status: awaiting-human-verify
nyquist_compliant: false
wave_0_complete: true
created: "2026-12-29"
---

# Phase 27: Validation Strategy (Tasks 1-2 Complete, Task 3 Pending)

> Per-phase validation contract mapping every Phase 27 requirement (`MAC-06`, `MAC-07`, `MAC-08`, `MAC-09`, `MAC-11`, `MAC-16`, plus Phase 21 `IN-02` carryover) to exact automated commands, background `cua-driver` verification, and pending Task 3 foreground acceptance checks.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Frameworks** | Swift Testing (`FeatureTests`, `FeatureTests-macOS`), XCTest UI (`EhPandaUITests`, `EhPandaMacUITests`), Python (`Scripts/lint/*`, `Scripts/catalog/*`, `Scripts/visual/*`) |
| **Config files** | `AppPackage/Tests/FeatureTests-macOS.xctestplan`, `AppPackage/Tests/FeatureTests.xctestplan`, `UITests-macOS.xctestplan`, `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme`, `App/EhPanda-macOS.entitlements`, `App/Info-macOS.plist` |
| **Simulators** | `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` for iOS/iPadOS regression and advisory visual capture |
| **macOS Unit Gate** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` |
| **macOS UI Build** | `xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` |
| **Multiplatform Gate** | `python3 Scripts/lint/platform_build_check.py --platform macos` and `python3 Scripts/lint/platform_build_check.py --platform visionos` |
| **Lint & Catalogs** | `Scripts/lint/fast_check.sh` and `python3 Scripts/lint/lint_check.py` |
| **Concurrency** | Serialize heavy `xcodebuild` / lint invocations; keep Keychain untouched (`EHPANDA_UITEST_STUB_NETWORK=1`); run background `cua-driver` with `self_activation_suppressed: true` |

---

## Phase 27 Gate Results (Tasks 1-2 Verified)

| Gate | Command / Scope | Verified Result | Status |
|------|-----------------|-----------------|--------|
| **Fast lint & catalogs** | `Scripts/lint/fast_check.sh` (repo checks, `check_catalogs.py` across 26 catalogs / 1,280 keys, 1,502 script tests: 43 + 201 + 52 + 115 + 483 + 608, cookie audit, Ruff, ShellCheck, shfmt, actionlint) | Exit `0`, `0` violations | verified |
| **Full lint & iOS test-plan builds** | `python3 Scripts/lint/lint_check.py` (`FeatureTests`, `VisualTests`, `SnapshotMatrix`, `LiveCheck`, `UITests`, `UITests-iPad`, `AppshotCapture`, `SwiftLintBuildToolPlugin`, `public_api_check.py`, `bundle_keys.py`, `app_storage_isolation.py`) | Exit `0`, `0` warnings/errors, `0` SwiftLint violations | verified |
| **Multiplatform builds** | `platform_build_check.py --platform macos` and `--platform visionos` | Both exited `0`, `0` compiler warnings/errors, `0` UIKit/AppKit public API leaks, clean `Info.plist` keys | verified |
| **macOS entitlements & Photos boundary (`MAC-11`)** | `plutil -p App/EhPanda-macOS.entitlements`, `plutil -p Info.plist`, `otool -L EhPanda.app/Contents/MacOS/EhPanda` | `app-sandbox = true`, `files.user-selected.read-write = true`, `network.client = true`; `0` Photos frameworks linked; no `NSPhotoLibraryAddUsageDescription` | verified |
| **macOS unit suite (`FeatureTests-macOS`, `MAC-16`, `IN-02`)** | Full parallel `FeatureTests-macOS` (31 SPM test targets) | Passed: `3,005` total (`2,996` passed, `9` expected failures, `0` failed, `0` skipped) | verified |
| **macOS UI test target build (`UITests-macOS`)** | `xcodebuild build-for-testing ... -testPlan UITests-macOS` | Exit `0` (`EhPandaMacUITests` builds cleanly; execution deferred to Task 3 foreground slot / CI) | build verified |
| **iPhone `FeatureTests`** | Full `FeatureTests` on `EhPanda iPhone Air` | Passed: `3,599` total (`3,421` passed, `0` failed, `169` skipped, `9` expected failures) | verified |
| **iPhone `CommentModerationUITests`** | `EhPandaUITests/CommentModerationUITests` on `EhPanda iPhone Air` | Passed: `10` total (`10` passed, `0` failed) | verified |
| **iPad `FeatureTests`** | Full `FeatureTests` on `EhPanda iPad Pro 11-inch (M5)` | `3,599` total (`3,424` passed, `164` skipped, `9` expected failures, `2` pre-existing iPad 2x 1 pt `ReaderListPositionTests` rounding diffs: `topPixel: -1.0` vs `0.0`; `AppFeatureTests` and `ReadingFeatureTests` 100% passed) | verified (with pre-existing iPad 1 pt note) |
| **Advisory visual report** | `Scripts/visual/snapshot_advisory.py --base ce4bae565 --groups comments,reader,quick-search,downloads` on `EhPanda iPhone Air` & `EhPanda iPad Pro 11-inch (M5)` | `0` changed pairs (`82` identical-digest, `0` noise, `3` notApplicable, `24` unrecorded pre-existing Xcode 27.3 `page-height` diffs whose SHA-256 digests are also 100% identical between base and head) | verified |
| **Background `cua-driver` macOS walkthrough** | Dedicated session (`self_activation_suppressed: true`, stubbed network & pages) | Verified `Reader-Mac` (Dark Single, Dark Dual, Dark Vertical, Light Single with aspect-fitted page + bottom thumbnail strip + visible scrubber thumb), `NavigationSplitView` sidebar tab switching + push recovery, `FolderManager-Mac`, `QuickSearch-Mac`, `GalleryDetail-Mac`, `Comments-Mac`, menu bar commands (`File`, `Edit`, `View`, `Gallery`), Settings key-window disabled state, and `File > Save Page…` opening `NSSavePanel`; `Torrents-Mac` inspector showed `Couldn't Read Page` without a stub torrent fixture | verified (stubbed) |

---

## Requirement-to-Verification Matrix

| Requirement | Plan(s) | Wave | Automated Verification & Exact Counts | Acceptance Status |
|-------------|---------|------|-------------------------------------|-------------------|
| `IN-02` carryover (macOS unit coverage) | `27-01`, `27-08` | 1, 6 | `AppToolsTests` (`74` passed, `PlatformImageTests`: `17` passed), `AppComponentsTests` (`10` passed, `FirstLineCapMetricsTests`: `4` passed), `QuickSearchFeatureTests` (`12` passed, `QuickSearchListEditingTests`: `1` passed) in `FeatureTests-macOS` | verified |
| `MAC-06` (Native Mac Reader Stage 2 window & modes) | `27-04`, `27-05`, `27-08` | 2, 3, 6 | `27-05-SPIKE.md` (Stage 2 `Reader-Mac` verdict); `AppFeatureTests` (`252` passed, `MacReaderRoutingTests`: `8`), `ReadingFeatureTests` (`230` passed); background `cua-driver` captures (`10`..`13`) | Task 3 pending (trackpad pinch, smart zoom, full-screen `⌃⌘F`) |
| `MAC-07` (Mac reader chrome, strip, scrubber & keyboard/zoom) | `27-04`, `27-08` | 2, 6 | `ReadingFeatureTests` (`MacReaderKeyboardTests`: `6` passed, `MacReaderZoomTests`: `3` passed); `cua-driver` captures confirm thumbnail strip + visible slider thumb | Task 3 pending (live hover/auto-hide, trackpad pinch, Live Text `⌘C`) |
| `MAC-08` (Menu bar Commands, shortcuts & `⇧⌘O`) | `27-06`, `27-08` | 4, 6 | `AppFeatureTests` (`MacCommandsTests`: `7` passed); `cua-driver` `invoke_menu` verified `File`, `Edit`, `View`, `Gallery` structure, `⌘S` in Reader, and disabled state in `Settings` | Task 3 pending (foreground keyboard shortcuts `⌘1`..`⌘4`, `⌘F`, `⌘R`, `⌘↩`, `⌘D`, `⇧⌘L`, `⇧⌘B`, `⇧⌘C`, `⇧⌘O`, `⌘W`) |
| `MAC-09` (Mouse & keyboard parity for all 9 swipe sites) | `27-03`, `27-08` | 2, 6 | `DownloadsFeatureTests` (`570` passed, `FolderManagerReducerTests`: `13`), `GalleryFeatureTests` (`312` passed, `CommentsEditParityTests`: `4`, `FolderManagerDeleteConfirmationTests`: `4`, `FolderManagerMacParityTests`: `3`, `GalleryDownloadRepairPredicateTests`: `5`), `QuickSearchFeatureTests` (`12`), `AppToolsTests` (`PointerHoverAuditTests`: `5`, `PointerHoverScannerTests`: `12`); `cua-driver` captures `02`..`07` | verified (unit + stubbed CUA) |
| `MAC-11` (`NSSavePanel` saving & zero Photos entitlement) | `27-02`, `27-04`, `27-08` | 2, 6 | `ImageClientTests` (`13`), `FileClientTests` (`8`), `ReadingFeatureTests` (`MacReaderSaveTests`: `6`); entitlements + `otool -L` + `Info.plist` checks; `cua-driver` confirmed `File > Save Page…` opens `NSSavePanel` | Task 3 pending (file write + 3 s `"Saved"` toast + Cancel no-op + Torrent `NSSavePanel`) |
| `MAC-16` (`FeatureTests-macOS` & `UITests-macOS`) | `27-01`, `27-07`, `27-08` | 1, 5, 6 | `FeatureTests-macOS` (`3,005` total: `2,996` passed, `9` expected failures, `0` failed, `0` skipped); `UITests-macOS` `build-for-testing` succeeded | Task 3 pending (`UITests-macOS` execution under CI or owner-approved foreground desktop slot) |

---

## Manual / Foreground Verification Items (`27-08` Task 3)

| Behavior | Requirement | Why Foreground / Owner Check | Verification Steps |
|----------|-------------|------------------------------|--------------------|
| `UITests-macOS` (`EhPandaMacUITests`) live execution | `MAC-16` | Launches foreground macOS UI test runner windows (`MacWindowAndSidebarUITests`, `MacReaderKeyboardUITests`) | Run `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS -destination "platform=macOS" -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` |
| Trackpad pinch zoom, smart zoom, pan, `⌃⌘F` full screen, hover auto-hide, Live Text `⌘C` | `MAC-06`, `MAC-07` | Physical trackpad gestures, pointer hover auto-hide, and Live Text selection require active foreground focus | Follow `27-08-PLAN.md` Task 3 Step 2 |
| `NSSavePanel` end-to-end save, cancel, and `"Saved"` toast (Reader + Torrents) | `MAC-11` | Verifies sandbox file export write via user-selected `NSSavePanel` and 3 s toast feedback | Follow `27-08-PLAN.md` Task 3 Step 3 |
| Interactive menu bar shortcuts across active windows and modals | `MAC-08` | Hardware keyboard shortcut routing (`⌘1`..`⌘4`, `⌘F`, `⌘R`, `⌘↩`, `⌘D`, `⇧⌘L`, `⇧⌘B`, `⇧⌘C`, `⇧⌘O`, `⌘W`) | Follow `27-08-PLAN.md` Task 3 Step 4 |

---

**Status:** Tasks 1 and 2 complete; awaiting Task 3 (`checkpoint:human-verify`) before Task 4 (`27-VERIFICATION.md` sign-off and `ROADMAP.md` / `REQUIREMENTS.md` / `STATE.md` updates).
