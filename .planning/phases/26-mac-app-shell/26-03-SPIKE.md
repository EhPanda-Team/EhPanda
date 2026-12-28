# macOS WebViews Spike (`26-03`)

**Date:** 2026-12-28
**SDK:** `MacOSX27.3.sdk` (Swift 6.4.4, Xcode 27.3)
**Scope:** Evaluate SwiftUI `WebView` + `WebPage` (`_WebKit_SwiftUI` / `WebKit`) against all `MAC-05` criteria and repository lint rules for `SessionWebView`, `WebView`, and `ChallengeWebView`, and decide between `WebView` + `WebPage` vs private `NSViewControllerRepresentable` + `WKWebView` inside the existing `Platform/` files.

## Verdict

**Fallback to private `NSViewControllerRepresentable` + `WKWebView` inside the existing `Platform/` files.**

`WebPage` in `MacOSX27.3.sdk` supports non-persistent stores, `WKHTTPCookieStore` seeding/observation, and `callJavaScript("return navigator.userAgent")`, but SwiftUI `WebView(page)` fails four concrete engineering criteria under this repository's build and lint rules:

1. Deterministic lifecycle teardown without SwiftLint-banned view lifecycle modifiers (`lifecycle_modifiers`).
2. Module symbol collision in `SettingFeature` between `SettingFeature.WebView` and `_WebKit_SwiftUI.WebView`.
3. `AccessibilityIdentifiers.sessionWebView` and `accessibilityValue` propagation onto the underlying `WKWebView` in the macOS `NSView` accessibility hierarchy.
4. Direct reuse of `SessionWebViewSeeding` / `WebKitSessionTarget` and `WKNavigationDelegate` error handling parity with iOS.

## Evidence by Criterion

### 1. Lifecycle Compliance Under `.swiftlint.yml` (`lifecycle_modifiers`)

- `.swiftlint.yml` enforces `lifecycle_modifiers` at `error` severity, banning `.onAppear`, `.onDisappear`, and `.task` on SwiftUI `View` types, and `AGENTS.md` forbids `// swiftlint:disable`.
- SwiftUI's `WebView(_ page: WebPage)` offers no `update` or `dismantle` hooks on a plain `View` without `.task` or `.onDisappear`.
  - `SessionWebView` must start `SessionWebViewSeeding.seedThenLoad(...)` on entry and cancel `seedTask` deterministically on dismissal.
  - `ChallengeWebView` must accept updated `onClearance` closures on SwiftUI re-renders and immediately cancel its 500 ms poll `Task` and remove its `WKHTTPCookieStoreObserver` on dismissal.
  - `WebView` must cancel its 3-second settle delay task on dismissal and keep `loginDoneAction` current.
- Relying on `View.init` re-runs on parent updates, and relying on `@State` reference-type `deinit` is non-deterministic when SwiftUI retains state storage across sheet/window dismissal.
- `NSViewControllerRepresentable` provides `viewDidLoad()`, `updateNSViewController(_:context:)`, and `static func dismantleNSViewController(_:coordinator:)` with zero `.onAppear`/`.onDisappear`/`.task` modifiers.

### 2. Non-Persistent Store Ownership & `SessionWebViewSeeding` Compatibility

- Spike execution against `MacOSX27.3.sdk` confirmed `WebPage.Configuration.websiteDataStore = .nonPersistent()` creates a non-persistent `WKWebsiteDataStore` (`isPersistent == false`), seeds `HTTPCookie` entries via `httpCookieStore.setCookie(_:)` without writing to `HTTPCookieStorage.shared` (`sharedCount == 0`), and fires `WKHTTPCookieStoreObserver.cookiesDidChange(in:)` (`observerCalls=1` on seed, `2` after `document.cookie`).
- However, `AppPackage/Sources/AppComponents/SessionWebView.swift` defines `WebKitSessionTarget` directly on `WKWebView` + `WKHTTPCookieStore` (owned outside this plan's file scope), and `BlockedCommentPresentationTests` verifies `SessionWebViewController.makeConfiguration()` produces a non-persistent store distinct from `.default()`.
- Implementing `SessionWebViewController` as an `NSViewController` owning `WKWebView` reuses `WebKitSessionTarget`, `SessionWebViewSeeding.seedThenLoad`, and `SessionWebViewController.makeConfiguration()` identically to iOS.

### 3. `WKHTTPCookieStoreObserver`, `navigator.userAgent`, Navigation Completion & Symbol Resolution

- Spike execution against `MacOSX27.3.sdk` confirmed:
  - `WebPage.callJavaScript("navigator.userAgent")` (expression form) returns `nil` because `callJavaScript` compiles a function body, whereas `WebPage.callJavaScript("return navigator.userAgent")` returns the UA string (`Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko)`), matching `WKWebView.evaluateJavaScript("navigator.userAgent")`.
  - `WebPage.load(...)` and `page.navigations` emit `.startedProvisionalNavigation`, `.committed`, and `.finished`, whereas `SettingFeature.WebView` already shares the name `WebView` in `SettingFeature/Platform/WebView.swift`. Importing `WebKit` + `SwiftUI` cross-imports `_WebKit_SwiftUI.WebView`, which is shadowed by `SettingFeature.WebView` unless explicitly qualified through the underscored `_WebKit_SwiftUI` module.
- `WKWebView` with `WKNavigationDelegate` + `WKUIDelegate` avoids `_WebKit_SwiftUI` shadowing, separates `didFinish` from `didFail` / `didFailProvisionalNavigation` error logging without terminating an observation stream, and matches iOS `ChallengeWebView` and `WebView` behavior directly.

### 4. Accessibility Identifiers & Interactive Focus on macOS

- Inspecting an offscreen `NSHostingView` hosting `_WebKit_SwiftUI.WebView(page).accessibilityIdentifier("ehpanda.session.webView").accessibilityValue("https://e-hentai.org/test")` inside an offscreen `NSWindow` (without ordering front or activating) showed that SwiftUI wraps `WebViewRepresentable` -> `AppKitPlatformViewHost` -> `_WebKit_SwiftUI.CocoaWebViewAdapter` -> `WebKit.WebPageWebView`, leaving `accessibilityIdentifier() == ""` and `accessibilityValue() == nil` on `CocoaWebViewAdapter` and `WebPageWebView`.
- Calling `setAccessibilityIdentifier(_:)` and `setAccessibilityValue(_:)` directly on `WKWebView` inside `NSViewControllerRepresentable` attaches both attributes directly to the `WKWebView` `NSView`, matching iOS `UIViewControllerRepresentable`.
- `WKWebView` directly inside `NSViewController` participates natively in AppKit's responder chain (`acceptsFirstResponder`), pointer hit-testing, and hover updates for interactive Turnstile/Cloudflare challenges.

### 5. Public API Boundary

- Public symbols in `AppComponents` (`SessionWebView`) expose only `Foundation` (`URL`, `HTTPCookie`), `Swift.Bool`, and `SwiftUI.View` / `some View`.
- `NSViewControllerRepresentable`, `NSViewController`, `AppKit`, and `WebKit` symbols remain `private` or `internal` inside the `Platform/` directories, satisfying `uikit_boundary` and `public_api_check.py`.
