# Phase 26: Mac App Shell - Research

**Researched:** 2026-12-28
**Phase Goal:** Native macOS app shell (`MAC-01`..`MAC-05`, `MAC-10`, `MAC-12`..`MAC-15`), `App/Info-macOS.plist` cleanup (Phase 21 `IN-05`), and the `2026-12-28` cross-platform UI updates (`History`, `Favorites`, `Comments` + `Gallery Detail`).
**Boundary:** Phase 27 (`MAC-06`..`MAC-09`, `MAC-11`, `MAC-16`, Phase 21 `IN-02`) owns the macOS reader window, keyboard page navigation, menu-bar shortcuts (`⌘1`..`⌘4`, gallery commands), secondary-click parity for swipe actions, Save Panel (`NSSavePanel`), and the macOS unit/UI test plans.
**Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-28`) and `../ehpanda-design/app/STATUS.md` (`Updated: 2026-12-28`).
**Design-Review Checkpoint Status:** Cleared. The `2026-12-28` design pass resolved the `MAC-03` push-vs-sheet contradiction (`GalleryDetail-Mac` now pushes in the content column and hosts sub-pages in a `339 pt` trailing `.inspector`) and approved the `2026-12-28` cross-platform updates.

---

## 1. Requirements & Scope Inventory

### Phase 26 Requirements (`MAC-*`, `IN-05`)

| ID | Summary | Current Codebase State | Phase 26 Implementation Target |
|----|---------|------------------------|-------------------------------|
| `MAC-01` | Native macOS multiplatform target (no Mac Catalyst, no iOS Share Extension on macOS) | `EhPanda` target already includes `macosx` (`MACOSX_DEPLOYMENT_TARGET = 27.0`, `SUPPORTS_MACCATALYST = NO`, `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`); builds with stubs | Complete native shell behaviors in `App/`, `AppFeature/`, and feature modules without Catalyst |
| `MAC-02` | Single main window with sidebar (`Home`, `Search`, Browse section, `Library` section); deep links reuse existing window | `EhPandaApp` uses generic `WindowGroup { RootView(...) }`; `TabBarView` renders flat `TabView` without macOS sidebar sections | Single-instance main window (`Window("EhPanda", id: "main")` or `.handlesExternalEvents` single `WindowGroup`), `.tabViewStyle(.sidebarAdaptable)` sidebar matching `Home-Mac` |
| `MAC-03` | Pushed Gallery Detail from every list, deep link, and clipboard link (never modal sheet) | `WindowSizeClasses.presentsModally` and `AppReducer.opensSettingAsSheet` / `openGalleryDetail` key off `regular x regular`; `PresentationReducer` opens `GallerySheetReducer` for links | Force push on `#if os(macOS)` across all list delegates, deep links, and clipboard gallery links; two-column detail reflowing to 1-column with `339 pt` trailing `.inspector` + anchored Favorite/Download menus |
| `MAC-04` | `Settings` scene (`⌘,`), excluded from sidebar; standalone windows for `Login`, `Error Info`, `New Dawn` | `TabBarItemType.allCases` includes `.setting`; `SettingView` renders iOS flat rows in a sheet | `Settings` scene in `EhPandaApp`; omit Settings from macOS sidebar; macOS `NavigationSplitView` sidebar (`MacSidebar`) + `.formStyle(.grouped)`; standalone `Window` scenes for `Login` (`480x600`), `ErrorInfo` (`520x460`), `NewDawn` (`480x540`) |
| `MAC-05` | Sign in (`WebView`), Cloudflare challenge (`ChallengeWebView`), comment report (`SessionWebView`) | All three `#if canImport(UIKit)` views have `#else EmptyView()` stubs on macOS | Implement macOS views starting with SwiftUI `WebView` + `WebPage` (`WebKit`), with `NSViewRepresentable` + `WKWebView` as explicit fallback |
| `MAC-10` | Active downloads keep macOS awake, confirm quit while active, no system progress card | `ContinuedTaskScheduling+BackgroundTasks.swift` already returns `false` on `#else`; `AppDelegate` has no termination hook and no sleep assertion | Add `ProcessInfo.processInfo.beginActivity` macOS sleep/sudden-termination assertion while queue runs; implement `NSApplicationDelegate.applicationShouldTerminate(_:)` quit confirmation alert |
| `MAC-12` | Reveal Downloads folder and Logs folder in Finder from Settings | `ApplicationClient.openLogDirectory()` calls `openURL(FileUtil.logsDirectoryURL)` which opens via `NSWorkspace.shared.open`; `DownloadSettingView` has no Finder action | Ensure directories exist and reveal in Finder via `NSWorkspace.shared.activateFileViewerSelecting` (or `.open` directory fallback); add Downloads folder reveal button to `DownloadSettingView` and wire `AppActivityLogsView` button to "Show in Finder" |
| `MAC-13` | Hide alternate App Icon setting on macOS | `AppearanceSettingView` always shows the App Icon navigation button | Hide App Icon row under `#if !os(macOS)` |
| `MAC-14` | `ehpanda://` and supported gallery links route into the existing main window (pushed) | `TabBarView` `.onOpenURL` sends `.presentation(.handleDeepLink($0))` which presents `GallerySheetReducer`; `Pasteboard+AppKit` warns about prompt policy | Configure `.handlesExternalEvents` for single-window reuse, activate main window, and push resolved deep-link / clipboard gallery onto active content column's `NavigationStack` |
| `MAC-15` | App Sandbox enabled so Downloads, Logs, Caches stay inside sandbox container | `App/EhPanda.entitlements` is empty `<dict/>`; no `com.apple.security.app-sandbox` enabled | Add `App/EhPanda-macOS.entitlements` (`CODE_SIGN_ENTITLEMENTS[sdk=macosx*]`) with `com.apple.security.app-sandbox`, `com.apple.security.network.client`, `com.apple.security.files.user-selected.read-write` |
| `IN-05` | Trim unused iOS keys from `App/Info-macOS.plist` | Contains 11 iOS-only keys (`BGTaskSchedulerPermittedIdentifiers`, `LSRequiresIPhoneOS`, `UIApplicationSceneManifest`, `CFBundleIcons`, etc.) | Remove all 11 iOS-only keys and keep `bundle_keys.py` green |

### Cross-Platform `2026-12-28` Design Updates (All Platforms)

| Area | Current Codebase | Required Change (`2026-12-28` Design) | Affected Files |
|------|------------------|--------------------------------------|----------------|
| History toolbar Clear icon | `HistoryView.swift:64` uses `Label(.RLocalizable.clear, systemSymbol: .trashCircle)` | Replace `.trashCircle` with plain `.trash` (`07-history.md`) | `AppPackage/Sources/HomeFeature/History/HistoryView.swift` |
| Favorites toolbar Sort icon | `FavoritesView.swift:166` uses `Label(.sortOrder, systemSymbol: .arrowUpArrowDownCircle)` | Replace `.arrowUpArrowDownCircle` with plain `.arrowUpArrowDown` (`08-library.md`, `09-favorites.md`) | `AppPackage/Sources/FavoritesFeature/FavoritesView.swift` |
| Comments composer & Gallery Detail button | `GalleryView+Subviews.swift` has `CommentButton` ("Post Comment"); `CommentsView.swift` has `.squareAndPencil` toolbar item + `.sheet(item: $store.destination.postComment)` presenting `PostCommentView`; `GalleryView.swift` also sheets `PostCommentView`; `CommentsView.swift` has `.platformScrollEdgeEffect(.soft, for: .top)` only | Remove `CommentButton` from `CommentsSection` on Gallery Detail; remove `PostCommentView.swift`, `.postComment` sheet destination, and `.squareAndPencil` toolbar button. Add bottom floating text-only Liquid Glass `CommentComposer` (`"Add a comment..."` auto-growing text input + trailing circular accent `arrow.up` send button, no `+` or mic buttons; inline edit banner/cancel when editing own comment) pinned at bottom of `CommentsView` and Comments macOS inspector. Apply `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])` on `CommentsView`. Preserve `CommentFilter` warning alert and keep draft on Edit. | `GalleryFeature/Components/PostCommentView.swift`, `CommentComposer.swift` (new), `Comments/CommentsView.swift`, `CommentsReducer.swift`, `GalleryView.swift`, `GalleryView+Subviews.swift`, `GalleryView+CommentCells.swift`, `GalleryReducer.swift`, `GalleryReducer+Actions.swift`, `GalleryReducer+Fetch.swift`, `GalleryFeature/Resources/Localizable.xcstrings`, `CommentsReducerTests.swift`, `CommentModerationReducerTests.swift`, `GalleryScenarios.swift`, `ScenarioCatalog.swift`, `PostCommentViewSnapshot.swift`, `EhPandaUITests/CommentModerationUITests.swift` |

---

## 2. Current Codebase & Platform Boundaries

### Existing Multiplatform Seams & Lint Gates
- **Public API Boundary (`Scripts/lint/platform_build_check.py` + `public_api_check.py`)**: All shared modules must pass `platform_build_check.py --platform macos` and `--platform visionos` with zero warnings and zero `AppKit` or `UIKit` types exposed in any `public` declaration of any package module. Platform-specific types stay `internal`/`private` inside each module's `Platform/` directory behind neutral `AppTools` / client APIs.
- **Bundle Key Guard (`Scripts/lint/bundle_keys.py`)**: Enforces that `App/Info-macOS.plist` never defines `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes`, or `NSPhotoLibraryAddUsageDescription`, and that `Info-macOS.plist` is never copied into any built app bundle resources.
- **Existing `#else EmptyView()` / Stubs Owned by Phase 26**:
  - `SettingFeature/Platform/WebView.swift` (stub)
  - `SettingFeature/Platform/ChallengeWebView.swift` (stub)
  - `AppComponents/Platform/SessionWebViewController.swift` (stub)
  - `App/AppDelegate.swift` (macOS branch only calls `launch.finishLaunching()`)
  - `ApplicationClient/Platform/ApplicationClient+AppKit.swift` (`settingsURL = nil`, `hideKeyboard` no-op, `openURL` uses `NSWorkspace.shared.open`)
  - `ClipboardClient/Platform/Pasteboard+AppKit.swift` (comment flags Phase 26 decision on macOS programmatic pasteboard reads prompting user).

### Verified `App/Info-macOS.plist` Cleanup (Phase 21 `IN-05`)
`App/Info-macOS.plist` currently mirrors `App/Info.plist` plus iOS keys that have no meaning on macOS. Remove these 11 keys while keeping `App/Info-macOS.plist` listed only under `"INFOPLIST_FILE[sdk=macosx*]"` (never in Copy Bundle Resources):
1. `BGTaskSchedulerPermittedIdentifiers`
2. `CADisableMinimumFrameDurationOnPhone`
3. `CFBundleIcons`
4. `CFBundleIcons~ipad`
5. `LSRequiresIPhoneOS`
6. `UIApplicationSceneManifest`
7. `UIApplicationSupportsIndirectInputEvents`
8. `UILaunchScreen`
9. `UIRequiredDeviceCapabilities`
10. `UISupportedInterfaceOrientations`
11. `UISupportedInterfaceOrientations~ipad`

Retain `CFBundleURLTypes` (`ehpanda`), `ITSAppUsesNonExemptEncryption`, `AirFeedbackAppKey`, `EhPandaDistributionChannel`, `MKSellsDigitalGoods`, `SentryDSN`, `TelemetryDeck*`, and verify standard macOS keys (`CFBundleDisplayName`, `CFBundleExecutable`, `CFBundleIdentifier`, `CFBundleInfoDictionaryVersion`, `CFBundleName`, `CFBundlePackageType`, `CFBundleShortVersionString`, `CFBundleVersion`, `LSMinimumSystemVersion` inherited from `MACOSX_DEPLOYMENT_TARGET = 27.0`). Also verify whether `LSApplicationCategoryType` (e.g., `public.app-category.entertainment` or omitted) is needed - optional outside Mac App Store (`MACDIST` uses Developer ID).

---

## 3. Architecture Deep Dives

### 3.1 Main Window, Sidebar Navigation & First-Launch Gate (`MAC-02`, `MAC-04`, `MAC-14`)

- **Main Window Scene (`App/EhPandaApp.swift`)**:
  - Replace bare `WindowGroup` on `#if os(macOS)` with a single-instance main window: `Window("EhPanda", id: "main")` (SwiftUI macOS `Window` guarantees a single window instance by definition and never spawns duplicate empty windows on launch or URL open), or `WindowGroup(id: "main")` with `.handlesExternalEvents(matching: ["*"])` if external event filtering is needed.
  - Because `Window("EhPanda", id: "main")` enforces single-instance natively in SwiftUI on macOS and `.onOpenURL` attached to its root view receives `ehpanda://` events without spawning extra windows, `Window("EhPanda", id: "main")` is the cleanest `MAC-02`/`MAC-14` primitive. Verify `.defaultSize(width: 1280, height: 800)` matching `Home-Mac`.
  - First Launch (`AgeWall-Mac`, `AnalyticsChoice-Mac`): Design specifies a `640x660` non-resizable window before the main window opens. In `App/EhPandaApp.swift` or `RootView`, when onboarding is incomplete (`!hasPassedAgeWall` or analytics choice unset), either present a dedicated non-resizable `Window` (`id: "first-launch"`, `640x660`, `.windowResizability(.contentSize)`) or suppress the main window until onboarding finishes; on completion, transition directly to the main window (`openWindow(id: "main")` + `dismissWindow(id: "first-launch")`). If both cannot share the `main` window cleanly with changing sizes (`640x660` non-resizable vs `1280x800` resizable), two mutually exclusive `Window` scenes or a `RootView`-driven `.windowResizability` rule with explicit sizing works cleanly without flashing a `1280x800` frame first.

- **Sidebar Hierarchy (`TabView` with `.tabViewStyle(.sidebarAdaptable)`)**:
  - Per `Home-Mac` (`02-home.md`), macOS renders a `240 pt` sidebar (`sidebar.left` toggle, `⌃⌘S`) whose selection replaces the content column (`Stack` resets/switches per item):
    - Top-level: **Home**, **Search** (`Tab(role: .search)`)
    - `TabSection("Browse")`: **Front Page**, **Popular**, **Watched**, **Toplists**, **History**
    - `TabSection("Library")`: **Favorites**, **Downloads**
  - **Settings is NOT in the sidebar** (`MAC-04`). On `#if os(macOS)`, omit `.setting` from the sidebar `TabView`.
  - **Home content on macOS**: Omit `MiscGridSection` (Popular, Watched, History cards) because Browse items live directly in the sidebar (`02-home.md`). Keep Popular carousel (with `HomeSlideshowTags` below Pages & Category), Front Page row (`7`-column ~`133 pt` `GalleryThumbnailCell` density instead of `141 pt` `HomeFrontPageCell`), and Toplists ranks `1-3`.
  - **Grid-only Gallery Lists on macOS**: Every gallery list (`FrontPage`, `Popular`, `Watched`, `Toplists`, `History`, `Search`, `DetailSearch`, `Favorites`, `Downloads`) uses grid layout only (~`133 pt` columns, `12 pt` horizontal / `16 pt` vertical spacing, `16/20` padding, 7 columns in a `1040 pt` column). Hide `GalleryLayoutPicker` under `#if !os(macOS)` and ignore `.row` in `Setting.galleryListPresentation` on macOS without mutating iOS-synced/shared defaults if exported.
  - **Toolbar Search Placement (`AppTools/View+PlatformToolbar.swift` / feature views)**: Replace `.searchable(..., placement: .navigationBarDrawer)` with `.searchable(..., placement: .toolbar)` (`~200 pt` field on macOS) via `.platformDrawer` -> `.toolbar` on `#if os(macOS)`.

### 3.2 Pushed Gallery Detail & Shared Trailing Inspector (`MAC-03`)

- **Routing Cutover (No Modal Sheet on macOS)**:
  - `WindowSizeClasses.presentsModally` currently returns `horizontal == .regular && vertical == .regular`. On macOS a desktop window matches this or `nil` size classes depending on SwiftUI environment, which would route `openGalleryDetail` into `PresentationReducer.presentGalleryDetail` (`GallerySheetReducer`) if left unguarded.
  - Change `AppReducer.openGalleryDetail(_:downloaded:push:state:)` and `AppReducer.opensSettingAsSheet(_:)` to return `push` / `false` unconditionally under `#if os(macOS)` (or add a `#if os(macOS)` guard in `WindowSizeClasses.presentsModally` returning `false`).
  - **Deep Links & Clipboard Gallery Links (`PresentationReducer`)**: Today `handleGalleryLink(url:gallery:)` always writes `state.gallery = .init(gallery: .init(gallery: gallery, pendingDeepLink: deepLink))`. On macOS (`#if os(macOS)`), `PresentationReducer` must NEVER populate `state.gallery` (`GallerySheetReducer`); instead emit a delegate action (e.g. `.delegate(.pushDeepLinkGallery(gallery: gallery, deepLink: deepLink))`) observed by `AppReducer`, which selects/pushes onto the active content column's `NavigationStack` (matching the currently selected macOS sidebar tab: `Home`, `Search`, `FrontPage`/`Popular`/`Watched`/`Toplists`/`History`, `Favorites`, or `Downloads`), so every deep link and clipboard link opens as a pushed page inside the existing main window (`MAC-02`, `MAC-03`, `MAC-14`).
  - **macOS Clipboard Read Policy (`Pasteboard+AppKit.swift`)**: On macOS 16+, reading `NSPasteboard.general` programmatically triggers a user privacy prompt unless using `NSPasteboard.general.accessBehavior` / detection patterns or triggered intentionally. Verify macOS 27 `detectClipboardURL`: on macOS, reading `NSPasteboard.general.changeCount` does not expose content, while `.url()` reads strings/URLs; ensure `detectClipboardURL` only runs when `setting.detectLinksFromClipboard` is enabled (and check in Wave 1/2 whether `NSPasteboard.general.detectPatterns(for: [.probableWebURL])` avoids unwarranted prompts on activation, falling back cleanly to `url()` when the pattern matches `e-hentai.org`/`exhentai.org`/`ehpanda://`). Phase 27 (`MAC-08`) adds explicit `Open Gallery From Clipboard` menu command.

- **Two-Column Gallery Detail + Trailing `.inspector` (`339 pt`)**:
  - When `GalleryView` runs on `#if os(macOS)`:
    - **Closed inspector**: Two-column split inside `GalleryView`'s `ScrollView` - left column (`HeaderSection`, `DescriptionSection`, `ActionSection`, `TagsSection`, `CommentsSection` without `CommentButton`); right column (`Previews` grid under `"Previews"` header + `"Show All"`).
    - **Open inspector**: Present SwiftUI `.inspector(isPresented: $isInspectorPresented) { ... }.inspectorColumnWidth(339)` hosting one typed inspector enum (`GalleryInspectorRoute`: `.galleryInfo`, `.previews`, `.archives`, `.torrents`, `.tagDetail`, `.comments`). When `isInspectorPresented` is `true`, reflow the main `GalleryView` body cleanly to a single column (`13-gallery-detail.md`).
    - **Toolbar**: Native back button, truncated gallery title (`.navigationTitle`), `ShareLink` (`square.and.arrow.up`), `More` menu (`ellipsis`: Archives, Torrents), and trailing inspector toggle (`sidebar.trailing`, bound to `isInspectorPresented`).
    - **Anchored Menus (`FolderManager-Mac`, `GalleryDetail-FavoriteMenu-Mac`)**: On macOS, tapping Download folder selection opens an anchored `Menu` beneath the Download button (`folder` items + divider + `New Folder...` `folder.badge.plus` inline sheet/popover if creating); primary click on filled heart removes favorite, while secondary click / Control-click / click-and-hold opens the 10-category `Menu` beneath the Favorite button.
    - **`DetailSearch` & `ReportForm`**: Clicking a tag, uploader, or Find Similar pushes `DetailSearch` (`GallerySearchView`) onto the active column's `NavigationStack` (NOT into the inspector); clicking `Report` on a comment inside the `Comments` inspector presents `ReportFormView` as a modal `.sheet` over `GalleryView` / inspector (`16-report-form.md`).

### 3.3 Settings Scene, Finder Reveal & Standalone Windows (`MAC-04`, `MAC-12`, `MAC-13`)

- **`Settings` Scene (`EhPandaApp.swift` + `SettingFeature`)**:
  - Declare SwiftUI `Settings { MacSettingsView(store: appDelegate.launch.store.scope(...)) }` in `EhPandaApp.body`. SwiftUI automatically wires `EhPanda > Settings...` and `⌘,`.
  - Inside `MacSettingsView`: `NavigationSplitView` (fixed `240 pt` sidebar listing `Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About` - matching `SettingReducer.RootScreen` in order and symbols) + detail column wrapped in `NavigationStack` rendering each detail screen with `.formStyle(.grouped)`.
  - Selecting **Account** pushes sub-pages (`MyTags`, `EhSetting`, `BlockedUsers`, `FilterRules`) onto the detail `NavigationStack` with a back button while **Account** remains highlighted in the sidebar.
  - Selecting **General** pushes `AppActivityLogsView` onto the detail `NavigationStack` with a back button; Language row opens System Settings (`NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Localization-Settings.extension")!)` or Settings URL via `ApplicationClient.openSettings()` on AppKit).
  - **`MAC-13` (Hide Alternate App Icon)**: Wrap the `App Icon` navigation row in `AppearanceSettingView` with `#if !os(macOS)` (leaving `AppIconReducer`/`AppIconView` compiled or `#if !os(macOS)` excluded from Settings UI).
  - **`MAC-12` (Show Downloads & Logs in Finder)**:
    - Add `openDownloadsDirectory()` alongside `openLogDirectory()` on `ApplicationClient`, ensuring the target directory exists (`FileManager.default.createDirectory(..., withIntermediateDirectories: true)`) before calling `NSWorkspace.shared.activateFileViewerSelecting([dirURL])` (or `NSWorkspace.shared.open(dirURL)` so Finder opens directly on the folder). Wait: `activateFileViewerSelecting([dirURL])` selects the folder inside its parent inside Finder, whereas `NSWorkspace.shared.open(dirURL)` opens the folder itself in Finder. `MAC-12` says "show the downloads folder and the logs in Finder from Settings" and `ActivityLogs-Mac` says "Open in Files (`folder.badge.gearshape`; on the Mac it shows the folder in the Finder)". `NSWorkspace.shared.open(dirURL)` opens the Logs/Downloads folder window directly in Finder; `activateFileViewerSelecting([dirURL])` highlights the folder in Finder. Using `NSWorkspace.shared.activateFileViewerSelecting([dirURL])` if parent is inspectable OR `NSWorkspace.shared.open(dirURL)` - verify inside sandboxed container (`~/Library/Containers/<bundleID>/Data/...`): both `NSWorkspace.shared.open(dirURL)` and `activateFileViewerSelecting([dirURL])` work inside a sandboxed app's own `NSHomeDirectory` container without needing user-selected file entitlements! Test `activateFileViewerSelecting([dirURL])` vs `open(dirURL)` on sandboxed debug build in Wave 1/Wave 3 (`open(dirURL)` opens the folder contents directly so log files inside are immediately visible; `activateFileViewerSelecting` highlights the folder icon itself - for `Downloads` and `Logs` opening or revealing with `activateFileViewerSelecting` / `open`, document the tested choice cleanly).
    - Wire `AppActivityLogsView` toolbar button (`folder.badge.gearshape`) -> `openLogDirectory()`, and add a `"Show Downloads Folder in Finder"` button row in `DownloadSettingView` under `#if os(macOS)` -> `openDownloadsDirectory()` (since `DownloadSettingView` currently has no Finder link).

- **Standalone `Window` Scenes (`Login-Mac`, `ErrorInfo-Mac`, `NewDawn-Mac`)**:
  - Per `2026-12-28` design updates (`18-settings.md`, `20-app-wide.md`):
    - **Login (`480x600`)**: `Window("Log In", id: "login")` (`LoginView` full bleed with waves to the bottom edge, single trailing `globe` Website toolbar button disabled when Bypass SNI Filtering is on, Return submits, native close button/`⌘W` closes; success dismisses the window cleanly; failure shows error toast over the Login window; Challenge & Website sheets stay inside this window).
    - **Error Info (`520x460`)**: `Window("Error", id: "error-info", for: ErrorInfo.self)` (`ErrorInfoView`, hide sheet-only Close toolbar button under `#if !os(macOS)`, displays `Device: Mac`, `⌘W` / `Esc` closes via `.keyboardShortcut(.cancelAction)` or `dismissWindow`).
    - **New Dawn (`480x540`)**: `Window("New Dawn", id: "new-dawn", for: Greeting.self)` (full-bleed sky gradient + sun behind traffic lights, `.windowStyle(.hiddenTitleBar)` / unified transparent titlebar if full-bleed sky over traffic lights, `⌘W` / `Esc` closes).
  - Note: For `AppReducer`/`PresentationReducer` + `AccountSettingReducer`, tapping `Log In` on macOS triggers opening the `login` window (or shared reducer state bridge / `@Environment(\.openWindow)` in the macOS view layer) rather than pushing `SettingPath.login` or presenting `.sheet`! Similarly, tapping any error toast triggers `openWindow(id: "error-info", value: errorInfo)` and receiving New Dawn triggers `openWindow(id: "new-dawn", value: greeting)`. Ensure `Toast` in `ErrorInfo` or `Login` still works cleanly inside its own window.

### 3.4 `MAC-05` WebViews Spike & Fallback Design

Inspection of Xcode 27.3 `MacOSX27.3.sdk` `WebKit.swiftmodule` (`arm64e-apple-macos.swiftinterface`) confirms:
- SwiftUI native `WebView` (`import SwiftUI`, `import WebKit`) wraps an `@MainActor @Observable final class WebPage`.
- `WebPage.Configuration` exposes `var websiteDataStore: WKWebsiteDataStore`, supporting `.nonPersistent()` and `.default()`.
- `configuration.websiteDataStore.httpCookieStore` exposes `WKHTTPCookieStore` (`setCookie`, `allCookies`) for pre-load cookie seeding and `cf_clearance` detection.
- `WebPage` exposes `var url: URL?` (`@Observable`), `var navigations: some AsyncSequence<WebPage.NavigationEvent, any Error>`, `func load(_ request: URLRequest) -> some AsyncSequence<...>` (cancels naturally via task cancellation), and `func callJavaScript(_ functionBody: String, arguments:in:contentWorld:) async throws -> sending Any?`.

**Crucial API Difference Found in SDK:**
`WKWebView.evaluateJavaScript("navigator.userAgent")` evaluates a single expression, whereas `WebPage.callJavaScript(_:)` compiles a JavaScript function body (`"return navigator.userAgent"` is required; passing `"navigator.userAgent"` without `return` returns `nil`/`undefined`).

**Spike Plan (`26-03`):**
1. Implement all three macOS web views first using SwiftUI `WebView` + `WebPage` (or share one macOS `WKWebView` helper if the spike uncovers a blocker):
   - **`SessionWebView` (`AppComponents`)**: Creates `WebPage(configuration: config)` with `config.websiteDataStore = .nonPersistent()`, awaits seeding every `HTTPCookie` into `config.websiteDataStore.httpCookieStore` *before* calling `page.load(URLRequest(url: url))` (honoring `loadsPage: Bool` for UI-test stubs), zero writeback to `HTTPCookieStorage.shared`. Expose accessibility identifier `AccessibilityIdentifiers.sessionWebView` and value `url.absoluteString`.
   - **`WebView` (`SettingFeature`)**: Uses `WebPage` on `.default()` store, observes `page.navigations` / `page.url` for `loginURL` + `code=01`, reads `page.configuration.websiteDataStore.httpCookieStore.allCookies()`, copies cookies to `HTTPCookieStorage.shared`, and calls `loginDoneAction` after the 3-second delay (matching iOS).
   - **`ChallengeWebView` (`SettingFeature`)**: Uses `WebPage` on `.nonPersistent()` store, loads challenge URL, polls + observes `WKHTTPCookieStoreObserver` + `navigations` finish for `cf_clearance`, reads UA via `try await page.callJavaScript("return navigator.userAgent")`, and invokes `onClearance` exactly once via `hasReportedClearance` latch.
2. **Explicit Fallback Trigger to `NSViewRepresentable` (`WKWebView`)**:
   Switch cleanly to a private `NSViewRepresentable` wrapping `WKWebView` inside the exact same `Platform/*.swift` files (zero API changes outside `Platform/`) if the live spike hits ANY of:
   - Turnstile / Cloudflare checkbox interaction or iframe focus broken inside SwiftUI `WebView` on macOS 27;
   - `WKHTTPCookieStore` observer not firing reliably for `WebPage`'s `httpCookieStore` or `callJavaScript("return navigator.userAgent")` mismatching live `WKWebView` UA;
   - `accessibilityIdentifier` / `accessibilityValue` on `WebView(page)` failing to attach to the underlying `WKWebView` for UI tests.

### 3.5 Downloads, Sleep Prevention & Quit Confirmation (`MAC-10`)

- **Foreground-Only Queue & No System Card**: `ContinuedTaskScheduling+BackgroundTasks.swift` already returns `false` on `#else` (`!canImport(UIKit)` / macOS), so no background continued-processing task or system progress card is requested.
- **Sleep & Sudden-Termination Prevention while Queue Runs**:
  - Add a macOS platform helper in `DownloadClient/Platform/` (e.g., `DownloadActivityAssertion+AppKit.swift` behind neutral protocol/closure inside `DownloadClient`) using `ProcessInfo.processInfo`:
    `beginActivity(options: [.idleSystemSleepDisabled, .suddenTerminationDisabled, .automaticTerminationDisabled], reason: "Active gallery downloads")` when schedulable/active downloads > `0`, and `endActivity(_:)` as soon as active + queued downloads reach `0` (completed, paused, failed, or deleted).
  - Keep `ProcessInfo.NSObjectProtocol` token stored inside a main-actor/isolated coordinator state so repeated starts do not leak duplicate tokens.
- **Quit Confirmation (`Downloads-QuitConfirmation-Mac`)**:
  - Wire `AppDelegate` (`App/AppDelegate.swift` `#if os(macOS)`) to implement `applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply`:
    - Synchronously check cached `hasActiveDownloads` state (updated whenever `DownloadCoordinator` / `DownloadsReducer` queue state changes, or read synchronously without deadlocking the main actor).
    - If `false`: return `.terminateNow` immediately.
    - If `true`: return `.terminateLater`, display a native `NSAlert` (`"Downloads in Progress"`, informative text explaining active downloads will be paused, primary button `"Pause & Quit"` / secondary `"Cancel"` matching `Downloads-QuitConfirmation-Mac`).
    - On `"Pause & Quit"`: flush/pause active downloads cleanly via `DownloadClient` / `AppLaunch`, then call `sender.reply(toApplicationShouldTerminate: true)`. On `"Cancel"`: call `sender.reply(toApplicationShouldTerminate: false)`.

### 3.6 App Sandbox & Container Storage Audit (`MAC-15`)

- **Entitlements Gap Found**: `App/EhPanda.entitlements` is currently `<dict/>`. To satisfy `MAC-15` without mutating iOS entitlements:
  - Create `App/EhPanda-macOS.entitlements` with:
    - `com.apple.security.app-sandbox` = `true`
    - `com.apple.security.network.client` = `true` (required for `URLSession`, Kingfisher, SDWebImage, WebKit, Sentry/TelemetryDeck/AirFeedback)
    - `com.apple.security.files.user-selected.read-write` = `true` (required for `.fileImporter` custom tag translations in `GeneralSettingView` and prepares Phase 27 `NSSavePanel`)
  - Set `"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]" = "App/EhPanda-macOS.entitlements";` in `EhPanda.xcodeproj/project.pbxproj` (Debug & Release configurations of the `EhPanda` app target), leaving iOS/visionOS `CODE_SIGN_ENTITLEMENTS = App/EhPanda.entitlements`.
- **Storage Paths Inside Container (`~/Library/Containers/<bundleID>/Data/...`)**:
  Verified in current codebase:
  - `FileUtil.downloadsDirectoryURL` -> `URL.documentsDirectory.appending(path: Defaults.FilePath.downloads)` -> inside container `Data/Documents/Downloads` when sandboxed.
  - `FileUtil.logsDirectoryURL` -> `URL.documentsDirectory.appending(path: Defaults.FilePath.logs)` -> inside container `Data/Documents/Logs` when sandboxed.
  - `DataCache` -> `URL.cachesDirectory` -> inside container `Data/Library/Caches/` when sandboxed.
  - `FileClient` -> `URL.applicationSupportDirectory` + `URL.cachesDirectory` -> inside container `Data/Library/Application Support/` and `Data/Library/Caches/`.
  - `KingfisherManager.shared.cache` & `SDImageCache.shared` -> default `.cachesDirectory` -> inside container `Data/Library/Caches/` when sandboxed (note: must verify on a sandboxed macOS launch that `Kingfisher` / `SDWebImage` + `AirCrashReportSettings` writing to `.applicationSupportDirectory` all land inside `~/Library/Containers/<bundleID>/Data/` and NEVER write to `~/Documents` or `~/Library/Caches` directly!).
  - `UserDefaults.standard` / `swift-sharing` `@Shared(.appStorage)` -> sandboxed `Data/Library/Preferences/<bundleID>.plist`.
  - **Phase 32 Boundary**: `MAC-15` notes an explicit fallback only if the Phase 32 Sparkle sandbox spike fails; Phase 26 ships sandboxed cleanly.

### 3.7 Cross-Platform `CommentComposer` Architecture (`2026-12-28`)

- **Removal Inventory**:
  - Delete `AppPackage/Sources/GalleryFeature/Components/PostCommentView.swift` (or replace cleanly with `CommentComposer.swift`).
  - Delete `AppPackage/Tests/VisualSnapshotTests/Snapshots/PostCommentViewSnapshot.swift` (replace with `CommentComposer` / updated `CommentsViewSnapshot` states and update `ScenarioCatalog.swift` + `scenarios.json`).
  - Remove `CommentButton` (`GalleryView+Subviews.swift:857`), `navigatePostCommentAction`, and `PostComment` modal sheet (`GalleryView.swift:254`, `GalleryReducer.swift:66,84,203,214,257`, `GalleryReducer+Actions.swift`, `GalleryReducer+Fetch.swift`).
  - Remove `.squareAndPencil` toolbar button (`CommentsView.swift:229`) and `.sheet(item: $store.destination.postComment)` (`CommentsView.swift:79`).
- **Bottom Floating Liquid Glass `CommentComposer`**:
  - Component (`GalleryFeature/Components/CommentComposer.swift`): Text-only floating Liquid Glass capsule pinned at bottom of `CommentsView` (above tab bar/safe area on iPhone via `.safeAreaBar(edge: .bottom)` or bottom safe-area inset + `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`, bottom of the `580x660` sheet on iPad, bottom of the `339 pt` trailing inspector on macOS).
  - Visual & interaction rules (`15-comments.md`):
    - Multi-line auto-growing `TextField(..., axis: .vertical)` with placeholder `"Add a comment..."` (line limit `1...5`), NO attachment `+` button, NO microphone button.
    - Trailing circular prominent accent `arrow.up` send button (disabled while trimmed text is empty or request in flight; shows spinner while posting).
    - **Signed-out state**: Hide or disable composer consistently with existing `!didLogin` guard (`!didLogin` disables or omits composer cleanly; verify `Comments-iPhone` fixture behavior - `didLogin` gates posting on comments).
    - **Editing own comment**: Tapping/swiping `Edit` fetches BBCode source (`fetchEditableCommentDone`) and populates the floating composer inline (`editingCommentID: String?`), showing a compact inline edit bar above the input (`Editing comment` + `Cancel` button that clears draft & exits edit mode), focusing the composer (`postCommentFocused = true`).
    - **Moderation (`CommentFilter`)**: Tapping send sends `.postTapped` -> runs `CommentModerationReducer` check. On filter match, composer keeps the draft intact and presents the alert `"Post this comment?"` (`Edit` refocuses the inline composer; `Post Anyway` sends comment and clears draft + `editingCommentID` on submission/completion).
  - **Soft Bottom Scroll Edge**: `CommentsView.swift` currently applies `.platformScrollEdgeEffect(.soft, for: .top)`. Update `View+PlatformScrollEdge.swift` (if needed to support edge sets / `.all` or `[.top, .bottom]`) and apply `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])` on `CommentsView` so comments fade smoothly beneath the floating composer capsule (and beneath iPhone's floating tab bar).

---

## 4. Complete Exact File Inventory

### `App/`, `Config/`, and Project Configuration
- `App/EhPandaApp.swift` - macOS `Window("EhPanda", id: "main")`, `Settings` scene, `Login` (`480x600`), `ErrorInfo` (`520x460`), `NewDawn` (`480x540`), optional `FirstLaunch` (`640x660`) gate scene
- `App/AppDelegate.swift` - macOS `applicationShouldTerminate(_:)` quit confirmation while downloads are active
- `App/Info-macOS.plist` - Strip 11 iOS-only keys (Phase 21 `IN-05`)
- `App/EhPanda-macOS.entitlements` (new) - App Sandbox, network client, user-selected read-write files (`MAC-15`)
- `EhPanda.xcodeproj/project.pbxproj` - Add `App/EhPanda-macOS.entitlements` to `EhPanda` target `"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]"` (Debug & Release)

### `AppPackage/Sources/`
- `AppTools/View+PlatformScrollEdge.swift` - Support soft bottom scroll edge cleanly on `CommentsView`
- `AppTools/View+PlatformToolbar.swift` - Verify `.platformDrawer` -> `.toolbar` on macOS
- `ApplicationClient/ApplicationClient.swift` & `Platform/ApplicationClient+AppKit.swift` & `Platform/ApplicationClient+UIKit.swift` - `openDownloadsDirectory()`, `openLogDirectory()` Finder reveal (`MAC-12`), `openSettings()` AppKit System Settings support
- `ClipboardClient/ClipboardClient.swift` & `Platform/Pasteboard+AppKit.swift` - Privacy-safe macOS clipboard detection policy (`MAC-03`, `MAC-14`)
- `DownloadClient/DownloadClient.swift`, `DownloadClient+ContinuedSession.swift`, `Platform/SleepPrevention+AppKit.swift` (new) - Sleep & sudden-termination assertion while queue runs + `hasActiveDownloads` synchronous query for quit confirmation (`MAC-10`)
- `AppComponents/Platform/SessionWebViewController.swift` - macOS SwiftUI `WebView`/`WebPage` (fallback `NSViewRepresentable` `WKWebView`) implementation on `.nonPersistent()` store (`MAC-05`)
- `AppComponents/ErrorInfoView.swift`, `AppComponents/NewDawnView.swift` - macOS standalone window chrome (omit sheet Close button on macOS `ErrorInfoView`; full-bleed `NewDawnView`)
- `AppFeature/RootView.swift`, `DataFlow/WindowSizeClasses.swift`, `DataFlow/AppReducer.swift`, `DataFlow/PresentationReducer.swift`, `View/TabBar/TabBarView.swift`, `View/TabBar/TabBarReducer.swift` - macOS `.sidebarAdaptable` `TabView` (Home, Search, Browse section, Library section; no Settings), forced push routing (no `GallerySheetReducer` / `Setting` sheet on macOS), deep-link & clipboard gallery push into active column stack, macOS window launch bridge for `Login`/`ErrorInfo`/`NewDawn`
- `GalleryListComponents/GalleryLayoutPicker.swift` & `GalleryList.swift` - Hide layout picker on macOS, enforce 7-col ~`133 pt` grid density on macOS
- `HomeFeature/HomeView.swift`, `HomeView+Sections.swift`, `HomeNavigationView.swift`, `FrontPage/FrontPageView.swift`, `Popular/PopularView.swift`, `Watched/WatchedView.swift`, `Toplists/ToplistsView.swift`, `History/HistoryView.swift` - Cross-platform `.trash` in `HistoryView`; omit `MiscGridSection` on macOS Home; 7-col `GalleryThumbnailCell` Front Page row; `.toolbar` search on macOS
- `SearchFeature/SearchRootView.swift`, `SearchView.swift` - `.toolbar` search + macOS suggestions row sizing
- `FavoritesFeature/FavoritesView.swift` - Cross-platform `.arrowUpArrowDown`; macOS grid-only + toolbar search
- `DownloadsFeature/DownloadsView.swift` - macOS grid-only + toolbar search
- `GalleryFeature/Components/PostCommentView.swift` -> replace with `CommentComposer.swift` - Bottom floating text-only Liquid Glass composer (`2026-12-28`)
- `GalleryFeature/Comments/CommentsView.swift`, `CommentsReducer.swift` - Remove `.postComment` sheet + `.squareAndPencil` toolbar item; inline composer + edit mode + soft top & bottom scroll edge effect (`2026-12-28`)
- `GalleryFeature/GalleryView.swift`, `GalleryView+Navigation.swift`, `GalleryView+HeaderSection.swift`, `GalleryView+Subviews.swift`, `GalleryView+CommentCells.swift`, `GalleryReducer.swift`, `GalleryReducer+Actions.swift`, `GalleryReducer+Fetch.swift` - Remove `CommentButton` & `.postComment` modal (`2026-12-28`); macOS 2-column -> 1-column reflow + `339 pt` trailing `.inspector` (`GalleryInfo`, `Previews`, `Archives`, `Torrents`, `TagDetail`, `Comments`) + anchored menus (`FolderManager-Mac`, `GalleryDetail-FavoriteMenu-Mac`)
- `GalleryFeature/GalleryInfo/GalleryInfoView.swift`, `Previews/PreviewsView.swift`, `Archives/ArchivesView.swift`, `Torrents/TorrentsView.swift`, `Components/TagDetailView.swift`, `GallerySearch/GallerySearchView.swift` - Inspector sizing/layout adaptation & `DetailSearch` grid/toolbar polish
- `GalleryFeature/Resources/Localizable.xcstrings` - New `CommentComposer` placeholder/edit/accessibility copy
- `SettingFeature/SettingView.swift`, `SettingReducer.swift`, `SettingReducer+Body.swift`, `SettingPath.swift` - macOS `NavigationSplitView` sidebar (`MacSidebar`) + `.formStyle(.grouped)` detail column, standalone `Login` window opener
- `SettingFeature/AccountSetting/AccountSettingView.swift` - macOS menu Website picker & standalone `Login` window trigger
- `SettingFeature/AppearanceSetting/AppearanceSettingView.swift` - Hide alternate App Icon row on macOS (`MAC-13`)
- `SettingFeature/Components/DownloadSettingView.swift` & `AppActivityLogs/AppActivityLogsView.swift` & `GeneralSetting/GeneralSettingView.swift` & `Components/AboutView.swift` - `MAC-12` Finder reveal buttons + macOS About subtitle / System Settings Language hook
- `SettingFeature/Login/LoginView.swift`, `SettingFeature/Platform/WebView.swift`, `SettingFeature/Platform/ChallengeWebView.swift` - `Login-Mac` full-bleed window polish + `MAC-05` macOS WebView & ChallengeWebView implementations

### `AppPackage/Tests/` & `EhPandaUITests/`
- `AppPackage/Tests/GalleryFeatureTests/CommentsReducerTests.swift` - Update for inline `CommentComposer` state & edit flow (replacing `postComment` sheet tests)
- `AppPackage/Tests/GalleryFeatureTests/CommentModerationReducerTests.swift` - Update for inline `CommentComposer` draft preservation & focus resume
- `AppPackage/Tests/VisualSnapshotTests/Matrix/GalleryScenarios.swift`, `ScenarioCatalog.swift`, `Snapshots/PostCommentViewSnapshot.swift` (update/replace), `Snapshots/CommentsViewSnapshot.swift`, `scenarios.json` - Replace removed `PostCommentViewSnapshot` with updated `CommentsView` composer states
- `EhPandaUITests/CommentModerationUITests.swift` - Update Comment posting/editing UI test selectors from modal sheet (`Copy.postComment`) to bottom `CommentComposer`.

---

## 5. Proposed Wave Decomposition (Disjoint Parallel Plans)

Every plan inside the same wave touches a strictly disjoint set of files so parallel execution produces zero merge conflicts.

### Wave 1: Cross-Platform Updates, Sandbox/Plist & Platform Clients (3 parallel plans)
- **Plan 26-01 (`2026-12-28` Cross-Platform Updates: History, Favorites, Comments Composer)**
  - Files: `HistoryView.swift`, `FavoritesView.swift`, `GalleryFeature/` (`CommentComposer.swift`, `PostCommentView.swift` removal, `Comments/*`, `GalleryView.swift`, `GalleryView+Subviews.swift`, `GalleryView+CommentCells.swift`, `GalleryReducer*.swift`, `GalleryFeature/Resources/Localizable.xcstrings`), `GalleryFeatureTests/*`, `VisualSnapshotTests/*`, `EhPandaUITests/CommentModerationUITests.swift`.
  - Verifies: `GalleryFeatureTests`, `HomeFeatureTests`, `FavoritesFeatureTests`, iOS `CommentModerationUITests`, iOS visual snapshots updated for `Comments` + `History` + `Favorites`.
- **Plan 26-02 (Sandbox Entitlements, `Info-macOS.plist` `IN-05` & macOS AppKit Clients)**
  - Files: `App/EhPanda-macOS.entitlements`, `App/Info-macOS.plist`, `EhPanda.xcodeproj/project.pbxproj`, `AppTools/` (`View+PlatformScrollEdge.swift`, `View+PlatformToolbar.swift`), `ApplicationClient/*`, `ClipboardClient/*`, `DownloadClient/*`.
  - Verifies: `Scripts/lint/bundle_keys.py`, `Scripts/lint/platform_build_check.py --platform macos`, `AppToolsTests`, `DownloadClientTests`.
- **Plan 26-03 (`MAC-05` WebViews Spike & macOS Implementations)**
  - Files: `SettingFeature/Platform/WebView.swift`, `SettingFeature/Platform/ChallengeWebView.swift`, `AppComponents/Platform/SessionWebViewController.swift`.
  - Verifies: Spike report (`WebPage` vs `NSViewRepresentable` fallback), `SettingFeature` & `AppComponents` compile cleanly on macOS & iOS, `public_api_check.py`.

### Wave 2: macOS Main Shell, List Grids & Pushed Gallery Detail + Inspector (3 parallel plans, blocked on Wave 1)
- **Plan 26-04 (Main Window, Sidebar Shell, Deep-Link/Clipboard Push & AppDelegate Quit Hook - `MAC-02`, `MAC-03`, `MAC-10`, `MAC-14`)**
  - Files: `App/EhPandaApp.swift`, `App/AppDelegate.swift`, `AppFeature/` (`RootView.swift`, `WindowSizeClasses.swift`, `AppReducer.swift`, `PresentationReducer.swift`, `TabBarView.swift`, `TabBarReducer.swift`), `AppModels/Support/TabBarItemType.swift` (if extended).
  - Note: Owns main `Window`, `Settings`, `Login`/`ErrorInfo`/`NewDawn` scene declarations and push-routing wiring; delegates internal macOS Settings UI to Plan 26-07 in Wave 3.
- **Plan 26-05 (macOS Grid-Only Gallery Lists, Home/Search/Library Toolbars - `MAC-02`, `MAC-03`)**
  - Files: `GalleryListComponents/*`, `HomeFeature/*`, `SearchFeature/*`, `FavoritesFeature/*`, `DownloadsFeature/*`.
  - Zero overlap with `AppFeature/` (26-04) or `GalleryFeature/` (26-06).
- **Plan 26-06 (macOS Pushed Gallery Detail, 2-Col Reflow, Trailing `.inspector` & Anchored Menus - `MAC-03`)**
  - Files: `GalleryFeature/*` (runs after Wave 1 `26-01` finished modifying `GalleryFeature/`).

### Wave 3: macOS Settings Scene & Standalone Windows (1 plan, blocked on Wave 2)
- **Plan 26-07 (`MAC-04`, `MAC-12`, `MAC-13`: macOS Settings Sidebar, Finder Reveal, Hidden App Icon & Standalone Window Chrome)**
  - Files: `SettingFeature/*` (excluding `Platform/WebView.swift` & `ChallengeWebView.swift` already done in 26-03), `AppComponents/ErrorInfoView.swift`, `AppComponents/NewDawnView.swift`.
  - Note: Connects cleanly to the `Settings` and `Window` scenes declared in 26-04.

### Wave 4: Phase 26 Verification Gate (1 plan, blocked on Wave 3)
- **Plan 26-08 (Full Lint, Multiplatform Build, Sandbox Audit & Manual Signed-In Check)**
  - Runs `Scripts/lint/lint_check.py`, `platform_build_check.py --platform macos`, `platform_build_check.py --platform visionos`, `check_repo.py`, `bundle_keys.py`, iOS unit + UI + visual-snapshot tests, and verifies macOS sandbox container paths (`~/Library/Containers/<bundleID>/Data/`), quit confirmation, Finder reveal (`MAC-12`), and live signed-in `MAC-05` (`WebView`, `ChallengeWebView`, `SessionWebView`).

---

## 6. Open Gaps & Non-Blocking Plan-Time Choices

The blocking Phase 26 design-review checkpoint (`MAC-03` push vs sheet) is **resolved** in the `2026-12-28` design update. No blocking architectural gaps remain.

The following minor `*Open:*` items exist in `../ehpanda-design/app/behavior/` and can be finalized with the owner at plan/implementation time (each has a low-risk default):

1. **Favorites Category Selector on macOS (`08-library.md` -> `Library-Mac`)**: `08-library.md` marks whether Favorites categories (`All`, `Favorites 0-9`) appear as expandable sub-rows under `Favorites` in the sidebar (matching `Library-iPad`) or as a toolbar pull-down menu (matching `Favorites-CategoryMenu-iPhone`) as `*Open:*` (the `Library-Mac` board currently draws `All` without a control).
   - *Recommended default:* Toolbar pull-down `Menu` (matching `Downloads-Mac` folder filter placement in the toolbar, keeping the `Home-Mac` sidebar clean with one `Favorites` row and one `Downloads` row).
2. **iOS-Specific Settings Copy & Visibility on macOS (`19-settings-pages.md`)**:
   - `Settings-Appearance-Mac`: `Privacy Mask` footer still reads iOS wording (`"Blurs the app in the App Switcher..."`).
   - `Settings-Downloads-Mac`: `"Allow Cellular Downloads"` has no effect on macOS (`"whether the Network section stays is the owner's call; the board keeps the app's copy"`).
   - `Settings-Reading-Mac`: `"Automatic Layout"` (`Match Screen Orientation` / `Landscape`/`Portrait`) has no device orientation on macOS (`"whether it stays is open"`).
   - *Recommended default:* Keep existing cross-platform localized copy untouched in Wave 3 unless the owner requests dedicated macOS copy overrides (`Privacy Mask` applies on `NSApplication.willResignActiveNotification`, while `Allow Cellular Downloads` / `Automatic Layout` can match the current `19-settings-pages.md` boards or hide under `#if !os(macOS)` if preferred).
3. **`MAC-12` Downloads Folder Finder Reveal UI Placement**: `Downloads-Mac` and `Settings-Downloads-Mac` do not draw a Finder button yet, while `ActivityLogs-Mac` already draws `folder.badge.gearshape` ("Open in Files" / Finder).
   - *Recommended default:* Add a `"Show Downloads Folder in Finder"` button row at the bottom of `DownloadSettingView` under `#if os(macOS)` (leaving `ActivityLogs-Mac` toolbar reveal for Logs).
4. **First-Launch Gate Window Transition (`01-first-launch.md`)**: Whether the `640x660` non-resizable `AgeWall-Mac` / `AnalyticsChoice-Mac` window closes and opens the `1280x800` main window or resizes on completion. Either is straightforward with two SwiftUI `Window` scenes in `EhPandaApp`.
