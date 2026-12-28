---
phase: 26
slug: mac-app-shell
status: verified
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-28"
---

# Phase 26: Validation Strategy

> Per-phase validation contract mapping every Phase 26 requirement (`MAC-01`..`MAC-05`, `MAC-10`, `MAC-12`..`MAC-15`, `IN-05`, and `2026-12-28` cross-platform UI updates) to exact automated commands and acceptance checks.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Frameworks** | Swift Testing (`FeatureTests`), XCTest (`EhPandaUITests`), Python (`Scripts/lint/*`, `Scripts/catalog/*`, `Scripts/visual/*`) |
| **Config files** | `AppPackage/Tests/FeatureTests.xctestplan`, `.swiftlint.yml`, `Scripts/lint/bundle_keys.py`, `App/EhPanda-macOS.entitlements`, `App/Info-macOS.plist` |
| **Simulators** | `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` for iOS/iPadOS regression and advisory visual capture |
| **Module quick run** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:<Module>Tests` |
| **Multiplatform gate** | `python3 Scripts/lint/platform_build_check.py --platform macos` and `python3 Scripts/lint/platform_build_check.py --platform visionos` |
| **Lint & catalogs** | `Scripts/lint/fast_check.sh` and `python3 Scripts/lint/lint_check.py` |
| **Concurrency** | Run one heavy `xcodebuild` / lint invocation at a time; never touch host login Keychain in automated macOS runs |

---

## Sampling Rate

- **After every task commit:** SwiftLint on touched modules (`python3 Scripts/lint/lint_check.py --swiftlint <Modules>`) + targeted macOS build (`python3 Scripts/lint/platform_build_check.py --platform macos --module <Module>`).
- **After every plan:** Touched module `FeatureTests` on `EhPanda iPhone Air` + `Scripts/catalog/check_catalogs.py` (when strings change) + `platform_build_check.py --platform macos`.
- **Phase gate (Plan `26-08`):** Full `fast_check.sh`, `lint_check.py`, `platform_build_check.py` (macOS & visionOS), `bundle_keys.py`, full iPhone + iPad `FeatureTests`, `CommentModerationUITests`, advisory visual report (`Scripts/visual/snapshot_advisory.py`), sandbox container audit (`MAC-15`), and live signed-in `MAC-05` verification.

---

## Requirement-to-Verification Matrix

| Requirement | Plan(s) | Wave | Automated Verification Command | Acceptance Check | Status |
|-------------|---------|------|--------------------------------|------------------|--------|
| `2026-12-28` History/Favorites icons & `CommentComposer` | `26-01` | 1 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:GalleryFeatureTests -only-testing:HomeFeatureTests -only-testing:FavoritesFeatureTests && xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:EhPandaUITests/CommentModerationUITests && python3 Scripts/catalog/check_catalogs.py` | Plain `.trash` in `HistoryView`, plain `.arrowUpArrowDown` in `FavoritesView`; `PostCommentView` and `CommentButton` removed; bottom floating Liquid Glass `CommentComposer` over `[.top, .bottom]` soft scroll edge; edit + moderation warning preserve draft; advisory report matches `2026-12-28` boards | verified |
| `IN-05` (`Info-macOS.plist` cleanup) | `26-02`, `26-08` | 1, 4 | `plutil -lint App/Info-macOS.plist && python3 -m unittest Scripts/lint/test_bundle_keys.py && python3 Scripts/lint/platform_build_check.py --platform macos` | All 11 unused iOS-only keys removed from `App/Info-macOS.plist`; `bundle_keys.py --platform macos` flags any re-introduction and passes with 0 findings on built `EhPanda.app` | verified |
| `MAC-01` (Native macOS multiplatform target) | `26-02`, `26-04`, `26-08` | 1, 2, 4 | `python3 Scripts/lint/platform_build_check.py --platform macos && python3 Scripts/lint/platform_build_check.py --platform visionos` | Built from shared `EhPanda` multiplatform target with `SUPPORTS_MACCATALYST = NO`, zero Catalyst/iPad compatibility fallback, zero `ShareExtension.appex` inside macOS bundle, zero UIKit/AppKit leaks in `public_api_check.py` | verified |
| `MAC-02` (Single main window & sidebar) | `26-04`, `26-05`, `26-08` | 2, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:AppFeatureTests -only-testing:HomeFeatureTests -only-testing:SearchFeatureTests -only-testing:FavoritesFeatureTests -only-testing:DownloadsFeatureTests && python3 Scripts/lint/platform_build_check.py --platform macos` | Single `Window("EhPanda", id: "main")` (`1280x800`) after `FirstLaunch` (`640x660`) handoff; `.tabViewStyle(.sidebarAdaptable)` with Home, Search, Browse section, Library section (no Settings); grid-only lists (`GalleryLayoutPicker` hidden) and toolbar search/category menus | verified |
| `MAC-03` (Pushed Gallery Detail & trailing inspector) | `26-01`, `26-04`, `26-06`, `26-08` | 1, 2, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:AppFeatureTests/MacRoutingReducerTests -only-testing:GalleryFeatureTests/GalleryInspectorTests && python3 Scripts/lint/platform_build_check.py --platform macos` | Every gallery list, deep link, and clipboard link pushes `GalleryView` onto active column stack (`GallerySheetReducer` never presented on macOS); 2-col -> 1-col reflow with `339 pt` `.inspector` (`GalleryInfo`, `Previews`, `Archives`, `Torrents`, `TagDetail`, `Comments`), anchored Download/Favorite menus, pushed `DetailSearch`, modal `ReportForm` | verified |
| `MAC-04` (`Settings` scene & standalone windows) | `26-04`, `26-07`, `26-08` | 2, 3, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:SettingFeatureTests/MacSettingsTests -only-testing:AppComponentsTests && python3 Scripts/lint/platform_build_check.py --platform macos` | `Settings` scene (`⌘,`, `800x720`) with `NavigationSplitView` sidebar + `.formStyle(.grouped)` detail column, excluded from main sidebar; standalone `Login` (`480x600`, symbol-only `globe`, no Cancel), `ErrorInfo` (`520x460`, `Device: Mac`, no Close button), and `NewDawn` (`480x540`, full-bleed sky) windows | verified |
| `MAC-05` (Sign-in, Challenge & Report WebViews) | `26-03`, `26-08` | 1, 4 | `python3 Scripts/lint/lint_check.py --swiftlint AppComponents SettingFeature && python3 Scripts/lint/platform_build_check.py --platform macos --module AppComponents && python3 Scripts/lint/platform_build_check.py --platform macos --module SettingFeature` | Spike recorded in `26-03-SPIKE.md`; `SessionWebView` seeds cookies before first load on `.nonPersistent()` store with zero writeback; `ChallengeWebView` captures `cf_clearance` + exact UA once on `.nonPersistent()` store; `WebView` copies login cookies on `code=01`; live signed-in check verified in `26-08` | verified |
| `MAC-10` (Sleep prevention & quit confirmation) | `26-02`, `26-04`, `26-08` | 1, 2, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:DownloadClientTests/DownloadSleepAssertionTests && python3 Scripts/lint/platform_build_check.py --platform macos` | `ProcessInfo` idle-sleep + sudden/automatic termination assertion acquired strictly while queue is active and released on drain; `applicationShouldTerminate` confirms `"Downloads in Progress"` (`Pause & Quit` / `Cancel`) and pauses cleanly; no continued-processing system card requested on macOS | verified |
| `MAC-12` (Finder reveals for Downloads & Logs) | `26-02`, `26-07`, `26-08` | 1, 3, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:SettingFeatureTests/MacSettingsTests && python3 Scripts/lint/platform_build_check.py --platform macos` | `"Show Downloads Folder in Finder"` in `DownloadSettingView` and `"Show Logs in Finder"` in `AppActivityLogsView` / `GeneralSettingView` ensure directory exists inside sandbox container and open it in Finder | verified |
| `MAC-13` (Hide alternate App Icon & iOS-only settings) | `26-07`, `26-08` | 3, 4 | `python3 Scripts/lint/lint_check.py --swiftlint SettingFeature ReadingSettingFeature && python3 Scripts/lint/platform_build_check.py --platform macos --module SettingFeature && python3 Scripts/lint/platform_build_check.py --platform macos --module ReadingSettingFeature` | Alternate `App Icon` hidden on macOS (`AppearanceSettingView`); `Privacy Mask`, `Allow Cellular Downloads`, and orientation-specific `Automatic Layout` also hidden on macOS while remaining intact on iOS/iPadOS | verified |
| `MAC-14` (`ehpanda://` & gallery link single-window routing) | `26-02`, `26-04`, `26-08` | 1, 2, 4 | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,name=EhPanda iPhone Air" -only-testing:AppFeatureTests/MacRoutingReducerTests && python3 Scripts/lint/platform_build_check.py --platform macos` | Opening `ehpanda://` or supported gallery links reuses single `main` window and pushes resolved gallery onto active column stack; macOS clipboard detection avoids spurious pasteboard prompts | verified |
| `MAC-15` (App Sandbox & container storage audit) | `26-02`, `26-08` | 1, 4 | `plutil -lint App/EhPanda-macOS.entitlements && python3 Scripts/lint/check_repo.py && python3 Scripts/lint/platform_build_check.py --platform macos` | `codesign -d --entitlements :-` confirms `app-sandbox`, `network.client`, and `files.user-selected.read-write` on macOS bundle; live audit confirms Downloads, Logs, and Caches reside solely inside `$HOME/Library/Containers/<bundleID>/Data/` | verified |

---

## Wave 0 / New Automated Test Suites

Created inside their owning plans (all parallel Swift Testing suites, never `.serialized`):

- [x] `AppPackage/Tests/DownloadClientTests/DownloadSleepAssertionTests.swift` (`26-02`)
- [x] `AppPackage/Tests/AppFeatureTests/MacRoutingReducerTests.swift` (`26-04`)
- [x] `AppPackage/Tests/GalleryFeatureTests/GalleryInspectorTests.swift` (`26-06`)
- [x] `AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift` (`26-07`)

---

## Manual / Live Verification Items (`26-08` Task 3)

| Behavior | Requirement | Why Manual / Live | Verification Steps |
|----------|-------------|-------------------|--------------------|
| Signed-in E-Hentai / ExHentai login, Cloudflare Turnstile challenge, and comment report form on macOS | `MAC-05` | Requires live site responses and interactive WebKit Turnstile / session cookies | Test Login window `WebView`, `ChallengeWebView`, and `SessionWebView` against live site and verify zero persistent cookies in WebKit disk store |
| Sandboxed runtime container path audit | `MAC-15` | Requires launching the signed/sandboxed macOS `EhPanda.app` and inspecting filesystem writes | Confirm Downloads, Logs, and Caches land under `$HOME/Library/Containers/<bundleID>/Data/` and nothing lands in `$HOME/Documents` or `$HOME/Library/Caches` |
| macOS shell interactive smoke check (`pmset`, Finder reveal, quit confirmation, `ehpanda://` open) | `MAC-02`, `MAC-03`, `MAC-04`, `MAC-10`, `MAC-12`, `MAC-14` | Desktop windowing, `pmset -g assertions`, Finder reveal, and URL scheme handoff require live macOS session | Execute the 6-step checklist in `26-08-PLAN.md` Task 3 |

---

## Validation Sign-Off

- [x] Every Phase 26 requirement (`MAC-01`..`MAC-05`, `MAC-10`, `MAC-12`..`MAC-15`, `IN-05`, `2026-12-28` updates) maps to explicit automated checks and owning plans
- [x] Wave 1 (`26-01`, `26-02`, `26-03`) and Wave 2 (`26-04`, `26-05`, `26-06`) have strictly disjoint `files_modified` sets
- [x] Advisory visual review (`Scripts/visual/snapshot_advisory.py`) included in `26-08`
- [x] `nyquist_compliant: true` set in frontmatter

**Status:** Verified 2026-12-28 (see `26-VERIFICATION.md` and `26-08-SUMMARY.md`).
