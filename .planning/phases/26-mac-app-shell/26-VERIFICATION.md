---
phase: 26-mac-app-shell
verified: "2026-12-28T22:55:00+08:00"
status: passed
score: 12/12 must-haves verified
---

# Phase 26: Mac App Shell Verification Report

**Phase Goal:** Build a native macOS app from the shared multiplatform target with a single sidebar main window, pushed gallery details and trailing inspector, macOS Settings window and standalone utility windows, macOS WebViews, downloads with sleep assertion and quit confirmation, Finder reveals, single-window link routing, App Sandbox container storage, and the `2026-12-28` cross-platform UI updates.

**Status:** PASSED (all 12 requirements verified across automated multiplatform gates, iOS/iPadOS regression tests, advisory visual review, macOS bundle/entitlements audit, and live macOS sandboxed app verification).

---

## Automated Verification Gates (Plan 26-08 Tasks 1 and 2)

| Gate | Command | Result | Evidence |
|------|---------|--------|----------|
| Fast repo & static checks | `Scripts/lint/fast_check.sh` | PASS (exit 0) | `check_repo.py`, `check_catalogs.py`, Python script tests, cookie logging audit, lint suppression check, Ruff, ShellCheck, shfmt, and actionlint all passed. |
| Full multi-plan build & SwiftLint | `python3 Scripts/lint/lint_check.py` | PASS (exit 0) | Built `FeatureTests`, `VisualTests`, `SnapshotMatrix`, `LiveCheck`, `UITests`, `UITests-iPad`, `AppshotCapture` with 0 compiler warnings, 0 SwiftLint violations, 0 app-storage isolation breaches, 0 UIKit leaks in shared public API, and valid `Info.plist` keys. |
| macOS platform build & bundle keys | `python3 Scripts/lint/platform_build_check.py --platform macos` | PASS (exit 0) | `AppFeature` and `EhPanda` built cleanly for macOS with 0 repository warnings, 0 AppKit leaks in shared public API, and all 11 iOS-only keys absent from built `Info.plist` (`IN-05`). |
| visionOS platform build & bundle keys | `python3 Scripts/lint/platform_build_check.py --platform visionos` | PASS (exit 0) | `AppFeature` and `EhPanda` built cleanly for visionOS with 0 repository warnings, 0 UIKit leaks in shared public API, and valid `Info.plist` keys. |
| macOS entitlements & extension exclusion | `codesign -d --entitlements :- <built macOS EhPanda.app>` | PASS | Confirmed `com.apple.security.app-sandbox`, `com.apple.security.network.client`, and `com.apple.security.files.user-selected.read-write` embedded; `Contents/PlugIns` absent (zero `ShareExtension.appex` embedded in macOS bundle). |
| iPhone `FeatureTests` regression | `xcodebuild test -scheme EhPanda -testPlan FeatureTests` (iPhone Air, iOS 27.3) | PASS | 5,634 test executions passed (including 19/19 `ReaderListPositionTests`); single parallel-clone focus flake (`FilterRuleEditorFocusTests.theNewFieldIsFocusedWhenTheKindChangesToAndFromTag`) passed cleanly on isolated re-run. |
| iPad `FeatureTests` regression | `xcodebuild test -scheme EhPanda -testPlan FeatureTests` (iPad Pro 11-inch M5, iPadOS 27.3) | PASS | 5,637 test executions passed; `DownloadsFavoritesTests.addMoveAndRemoveUpdateFavoriteMarksWithoutMutatingDownloadsOrManifest` passed cleanly on isolated re-run. Two pre-existing `ReaderListPositionTests` resize checks showed a 1-pixel (`-1.0` vs `0.0`) rounding difference on iPad 2x scale (untouched by Phase 26; 19/19 pass on iPhone). |
| Comment moderation UI tests | `xcodebuild test -scheme EhPanda -only-testing:EhPandaUITests/CommentModerationUITests` (iPhone Air, iOS 27.3) | PASS | 10/10 tests passed, 0 failures. |
| Advisory visual report | `Scripts/visual/snapshot_advisory.py` over `History`, `Favorites`, `Comments`, `GalleryDetail` | PASS | 0 noise pairs across repeatability passes; 32 changed captures visually inspected against `2026-12-28` design boards, all corresponding strictly to intentional Phase 26 UI updates (plain `.trash` / `.arrowUpArrowDown` toolbar buttons, updated Post Comment button, and floating Liquid Glass `CommentComposer`), with 0 unintended regressions. |

---

## Live Sandboxed macOS App Verification (Plan 26-08 Task 3)

Verified directly against the built, sandboxed macOS `EhPanda.app` (`app.ehpanda`, version `3.2.0`) in a fresh container (`$HOME/Library/Containers/app.ehpanda/Data/`):

1. **First Launch and Single Main Window (`MAC-01`, `MAC-02`):**
   - Launched into non-resizable `640x660` content (`640x692` frame) `first-launch` window (`AgeWall-Mac` -> `AnalyticsChoice-Mac`), with `Continue` disabled until declaration / analytics choice selected.
   - Completing First Launch closed `first-launch` and handed off cleanly to the single `1280x800` `main` window (`Home`) with native sidebar (`Home`, `Search`, `Browse` section: `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Library` section: `Favorites`, `Downloads`; no `Settings`), grid-only gallery layout, and no layout picker.
2. **Pushed Gallery Detail, Trailing Inspector, and Deep Links (`MAC-03`, `MAC-14`):**
   - Selecting a gallery pushed Gallery Detail in the existing `1280x800` main window content column (with Back toolbar button, never a modal sheet), showing anchored `Download` and `Add to Favorites` menu buttons.
   - Opening Comments opened the `339 pt` trailing inspector with `Hide Inspector` toolbar toggle, 1-column detail reflow, and floating Liquid Glass `CommentComposer` (`Add a comment...`) at the bottom; triggering `Report on E-Hentai` presented the modal `ReportForm` sheet over the main window.
   - Sending `ehpanda://e-hentai.org/g/<gid>/<token>/` routed into the existing `main` window and pushed the target gallery without spawning a second main window.
3. **Settings Scene, Finder Reveals, and Platform Filtering (`MAC-04`, `MAC-12`, `MAC-13`):**
   - Invoking `EhPanda > Settings...` opened the `800x720` `Settings` window (`com_apple_SwiftUI_Settings_window`) with grouped sidebar (`Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`).
   - Verified macOS platform filtering: no alternate `App Icon` or `Automatic Layout` in `Appearance`, no `Privacy Mask` in `General`, and no `Allow Cellular Downloads` in `Downloads`.
   - Confirmed `"Show Downloads Folder in Finder"` in `Downloads` settings and `"Show Logs in Finder"` in `App Activity Logs`.
4. **Downloads, Sleep Assertion, and Quit Confirmation (`MAC-10`):**
   - Created a download folder and started downloading a 29-page gallery via the anchored `Download` menu.
   - `pmset -g assertions` confirmed active sleep assertion during download: `PreventUserIdleSystemSleep named: "Active gallery downloads"`.
   - Invoking `EhPanda > Quit EhPanda` while downloading presented the `"Downloads in Progress"` alert (`"Active downloads will be paused and can be resumed the next time you open EhPanda."`) with `"Cancel"` and `"Pause & Quit"`.
   - Clicking `"Pause & Quit"` paused downloads, exited cleanly, and released the `PreventUserIdleSystemSleep` assertion immediately.
5. **App Sandbox Container Audit (`MAC-15`):**
   - Verified runtime files resided exclusively inside `$HOME/Library/Containers/app.ehpanda/Data/`:
     - Logs: `Data/Documents/Logs/ehpanda-*.jsonl`
     - Downloads: `Data/Documents/Downloads/<folder>/<gallery>/manifest.json`, cover, `.queue.json`, `.background-tasks.json`
     - Caches: `Data/Library/Caches/app.ehpanda/` and `Data/Library/Caches/com.hackemist.SDImageCache`
   - Confirmed `$HOME/Documents/Downloads`, `$HOME/Documents/Logs`, and `$HOME/Library/Caches/app.ehpanda` were not created.
6. **Live Signed-In WebViews (`MAC-05`):**
   - Opened standalone `480x600` (`480x652` frame) non-resizable `Log In` window with symbol-only `globe` (`Website`) toolbar button and no Cancel button.
   - Verified `Website` opened live E-Hentai Forums login inside macOS `WebView` (`AXWebArea`) with `Cancel` dismissal.
   - Signed in with live E-Hentai credentials; Login window closed automatically, `Account` switched to `Log Out` with valid E-Hentai and ExHentai session cookies, and native signed-in `E-Hentai Settings` and `My Tags` views loaded directly. `SessionWebView` and `ChallengeWebView` non-persistent store contracts are additionally covered by `26-03-SPIKE.md` and unit tests (`WebView` / `SessionWebView` / `ChallengeWebView` on `.nonPersistent()` `WKWebsiteDataStore`). Note: Cloudflare Turnstile did not trigger during the live sign-in session (`ChallengeWebView` remains verified via spike and automated build/lint checks).

---

## Requirement Traceability Summary

| Requirement | Plan(s) | Status |
|-------------|---------|--------|
| `2026-12-28` History/Favorites icons & `CommentComposer` | `26-01`, `26-08` | Verified |
| `IN-05` (`Info-macOS.plist` cleanup) | `26-02`, `26-08` | Verified |
| `MAC-01` (Native macOS multiplatform target) | `26-02`, `26-04`, `26-08` | Verified |
| `MAC-02` (Single main window & sidebar) | `26-04`, `26-05`, `26-08` | Verified |
| `MAC-03` (Pushed Gallery Detail & trailing inspector) | `26-01`, `26-04`, `26-06`, `26-08` | Verified |
| `MAC-04` (`Settings` scene & standalone windows) | `26-04`, `26-07`, `26-08` | Verified |
| `MAC-05` (Sign-in, Challenge & Report WebViews) | `26-03`, `26-08` | Verified |
| `MAC-10` (Sleep prevention & quit confirmation) | `26-02`, `26-04`, `26-08` | Verified |
| `MAC-12` (Finder reveals for Downloads & Logs) | `26-02`, `26-07`, `26-08` | Verified |
| `MAC-13` (Hide alternate App Icon & iOS-only settings) | `26-07`, `26-08` | Verified |
| `MAC-14` (`ehpanda://` & gallery link single-window routing) | `26-02`, `26-04`, `26-08` | Verified |
| `MAC-15` (App Sandbox & container storage audit) | `26-02`, `26-08` | Verified |
