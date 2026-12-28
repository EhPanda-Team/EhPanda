# Phase 26 Plan 03 Summary: macOS WebViews Spike & Implementations (`MAC-05`)

**Status:** Complete
**Branch:** `feat/26-03`
**Requirement:** `MAC-05`

## What Was Built

### 1. Bounded SwiftUI `WebView` + `WebPage` Spike (`.planning/phases/26-mac-app-shell/26-03-SPIKE.md`)
- Evaluated SwiftUI `WebView` + `WebPage` on `MacOSX27.3.sdk` (Swift 6.4.4) against all five `MAC-05` criteria and repository lint rules.
- Observed that while `WebPage` supports `WKWebsiteDataStore.nonPersistent()`, `WKHTTPCookieStore` seeding/observation, and `callJavaScript("return navigator.userAgent")` (whereas expression `"navigator.userAgent"` returns `nil`), four blockers trigger the planned fallback to private `NSViewControllerRepresentable` + `WKWebView` inside the existing `Platform/` files:
  1. `.swiftlint.yml` (`lifecycle_modifiers`) bans `.task`, `.onAppear`, and `.onDisappear` on SwiftUI views, leaving `WebView(page)` with no deterministic `update` or `dismantle` lifecycle hooks to cancel seeding/polling and remove `WKHTTPCookieStoreObserver` on dismissal.
  2. `SettingFeature`'s existing `WebView` struct name shadows `_WebKit_SwiftUI.WebView` when `WebKit` + `SwiftUI` are imported together.
  3. Inspecting an offscreen `NSHostingView` hosting `_WebKit_SwiftUI.WebView(page)` inside an offscreen `NSWindow` confirmed `.accessibilityIdentifier` and `.accessibilityValue` remain empty on `CocoaWebViewAdapter` and `WebPageWebView` in the `NSView` hierarchy, whereas setting them on `WKWebView` directly attaches both attributes (`setAccessibilityIdentifier` / `setAccessibilityValue`).
  4. `NSViewControllerRepresentable` + `WKWebView` directly reuses `WebKitSessionTarget`, `SessionWebViewSeeding.seedThenLoad`, and `SessionWebViewController.makeConfiguration()`.

### 2. macOS `SessionWebView` (`AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift`)
- Replaced the `#else EmptyView()` stub with an `#elseif os(macOS)` `NSViewControllerRepresentable` + `SessionWebViewController` (`NSViewController` + `WKWebView`).
- Configures `WKWebsiteDataStore.nonPersistent()`, awaits `SessionWebViewSeeding.seedThenLoad(cookies:url:loadsPage:into:)` before loading `url`, honors `loadsPage == false`, never touches `HTTPCookieStorage.shared`, attaches `AccessibilityIdentifiers.sessionWebView` and `url.absoluteString` directly to `WKWebView`, and cancels `seedTask` in `dismantleNSViewController`.
- Public `AppComponents` API remains completely platform-neutral.

### 3. macOS `WebView` & `ChallengeWebView` (`AppPackage/Sources/SettingFeature/Platform/WebView.swift`, `ChallengeWebView.swift`)
- **`WebView`:** Replaced the `#else EmptyView()` stub with an `#elseif os(macOS)` `NSViewControllerRepresentable` + `EmbeddedWebViewController` using `WKWebsiteDataStore.default()`, watching `Defaults.URL.webLogin` navigation completion (`code=01`), copying `httpCookieStore.allCookies()` into `HTTPCookieStorage.shared`, invoking `loginDoneAction` after the 3-second settle delay, cancelling the completion task on dismantle, and logging navigation/provisional navigation errors.
- **`ChallengeWebView`:** Replaced the `#else EmptyView()` stub with an `#elseif os(macOS)` `NSViewControllerRepresentable` + `ChallengeWebViewController` using `WKWebsiteDataStore.nonPersistent()`, holding a direct `cookieStore` reference, combining `WKHTTPCookieStoreObserver`, `didFinish`, and 500 ms polling (max 600 polls) to capture `cf_clearance` + live `evaluateJavaScript("navigator.userAgent")` behind a post-suspension `hasReportedClearance` latch, never writing to `HTTPCookieStorage.shared`, and cancelling the poll task and removing the observer on dismantle.

## Verification

- **Fast Lint (`Scripts/lint/fast_check.sh`):** Passed (43 + 200 + 52 + 115 + 483 + 608 = 1,501 script/catalog/cookie tests, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
- **Platform Build & Public API & Bundle Keys (`Scripts/lint/platform_build_check.py`):**
  - macOS (`AppFeature` + `EhPanda` schemes): Passed, 0 compiler warnings/errors, 0 AppKit public API findings, bundle keys clean.
  - visionOS (`AppFeature` + `EhPanda` schemes): Passed, 0 compiler warnings/errors, 0 UIKit public API findings, bundle keys clean.
- **SwiftLint & Repo Hygiene:** SwiftLint 0.65.1 across all modules: 0 findings; `app_storage_findings`: 0; `home_path_findings`: 0.
- **Unit Tests (`xcodebuild test`, `FeatureTests`, temporary simulator `EhPanda iPhone Air 26-03` iOS 27.3):**
  - Targets: `AppComponentsTests`, `SettingFeatureTests`, `GalleryFeatureTests/BlockedCommentPresentationTests`
  - Result: Passed (`totalTestCount: 284`, `passedTests: 283` across 358 parameterized/regular runs, `expectedFailures: 1` in `SettingPresentationTests/pushingAccountLoadsCookies()`, `failedTests: 0`, `skippedTests: 0`).
- **Live Signed-In Check:** Deferred to Wave 4 (`26-08`) once the macOS main window and Login window are wired.
