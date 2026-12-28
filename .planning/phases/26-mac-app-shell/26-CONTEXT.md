# Phase 26: macOS App Shell - Context

**Gathered:** 2026-12-28
**Status:** Ready for planning and execution
**Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-28`) and `../ehpanda-design/app/STATUS.md` (`Updated: 2026-12-28`)

<domain>
## Phase Boundary

Deliver the native macOS app shell (`MAC-01` through `MAC-05`, `MAC-10`, `MAC-12` through `MAC-15`), clean up unused iOS-only keys in `App/Info-macOS.plist` (`IN-05`), and land the `2026-12-28` cross-platform UI updates (`History`, `Favorites`, `Comments` and `Gallery Detail`).

Out of scope here (owned by Phase 27): the macOS reader window and pinch-zoom reader polish (`MAC-06`), reader keyboard navigation (`MAC-07`), menu-bar shortcuts (`MAC-08`), secondary-click parity for every swipe action (`MAC-09`), `NSSavePanel` image export (`MAC-11`), and the macOS unit/UI test plans (`MAC-16`, `IN-02`). Multi-selection (`Downloads-Selection-Mac`) belongs to Phase 28. Developer ID notarization and Sparkle distribution belong to Phase 32.
</domain>

<decisions>
## Implementation Decisions

### 1. Single Main Window, Sidebar Shell & First-Launch Handoff (`MAC-01`, `MAC-02`, `MAC-14`)
- **D-01 (Main window primitive):** Use SwiftUI's single-instance `Window("EhPanda", id: "main")` on macOS with `.defaultSize(width: 1280, height: 800)` and `.tabViewStyle(.sidebarAdaptable)` so opening `ehpanda://` links or supported gallery links reuses the single main window without spawning duplicate empty windows.
- **D-02 (Sidebar structure):** Match `Home-Mac`: top-level `Home` and `Search` (`Tab(role: .search)`), `TabSection("Browse")` (`Front Page`, `Popular`, `Watched`, `Toplists`, `History`), and `TabSection("Library")` (`Favorites`, `Downloads`). Omit `Settings` from the macOS sidebar (`MAC-04`).
- **D-03 (First-launch handoff):** Present `AgeWall-Mac` and `AnalyticsChoice-Mac` in a dedicated non-resizable `640x660` first-launch gate (`Window("EhPanda", id: "first-launch")` with `.windowResizability(.contentSize)` or gated window swap before the main window opens). On completion, open `main` (`openWindow(id: "main")`) and dismiss `first-launch` (`dismissWindow(id: "first-launch")`), never flashing a `1280x800` frame behind the gate. Pending deep links opened during first launch remain queued in `AppReducer` until unlocked and then route into `main`.

### 2. Pushed Gallery Detail & Trailing Inspector (`MAC-03`, `MAC-14`)
- **D-04 (Always push on macOS):** Every gallery entry on macOS (Home, Search, Browse lists, Favorites, Downloads, History, `ehpanda://` deep links, supported gallery URLs, and clipboard gallery links) pushes `GalleryView` onto the active content column's `NavigationStack`. `GallerySheetReducer` is never presented on macOS.
- **D-05 (Two-column detail & `339 pt` inspector):** On macOS, `GalleryView` renders a two-column body when its inspector is closed (left: metadata, actions, tags, comments preview without `CommentButton`; right: previews grid) and reflows to a single column when its `339 pt` trailing `.inspector` is open. One typed inspector enum hosts `GalleryInfo`, `Previews`, `Archives`, `Torrents`, `TagDetail`, and `Comments` (with the floating `CommentComposer`). `DetailSearch` pushes onto the content column's `NavigationStack` (never into the inspector); `ReportForm` presents as a modal `.sheet`.
- **D-06 (Anchored menus):** On macOS, Download folder selection opens an anchored `Menu` beneath the Download button (`FolderManager-Mac`), and Favorite category management opens an anchored 10-category `Menu` on secondary click / Control-click / click-and-hold while primary click on a filled heart removes the favorite (`GalleryDetail-FavoriteMenu-Mac`).

### 3. Library & Gallery Lists on macOS (`MAC-02`, `MAC-03`)
- **D-07 (Grid-only lists):** Hide `GalleryLayoutPicker` under `#if !os(macOS)` and render every macOS gallery list in grid layout (~`133 pt` columns, 7 columns in a `1040 pt` column) without mutating persisted iOS `Setting.galleryListPresentation` defaults.
- **D-08 (Favorites category selector in `Library-Mac`):** Place the Favorites category selector (`All`, `Favorites 0-9`) as a toolbar pull-down `Menu` matching `Downloads-Mac` folder filter placement in the toolbar, keeping the `Home-Mac` sidebar clean with one `Favorites` row and one `Downloads` row.
- **D-09 (Toolbar search placement):** Map `.platformDrawer` and `.platformDrawerAlwaysVisible` to `.toolbar` on macOS so every searchable list uses the native macOS toolbar search field.

### 4. Settings Scene, macOS Visibility & Finder Reveals (`MAC-04`, `MAC-12`, `MAC-13`)
- **D-10 (`Settings` scene and standalone windows):** Declare a SwiftUI `Settings` scene (`⌘,`, `800x720`) hosting a `NavigationSplitView` sidebar (`Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`) and `.formStyle(.grouped)` detail column with nested pushes under `Account` and `General`. Declare standalone `Window` scenes for `Login` (`480x600`, full-bleed waves, symbol-only trailing `globe` Website button, no Cancel button), `ErrorInfo` (`520x460`, no sheet Close toolbar button, `Device: Mac`), and `NewDawn` (`480x540`, full-bleed sky gradient under traffic lights).
- **D-11 (Hide iOS-only settings on macOS):**
  - Hide alternate `App Icon` in `AppearanceSettingView` under `#if !os(macOS)` (`MAC-13`).
  - Hide `Allow Cellular Downloads` (and its Network section) in `DownloadSettingView` under `#if !os(macOS)` because cellular network gating has no effect on macOS.
  - Hide `Privacy Mask` (and its App Switcher footer) in `AppearanceSettingView` under `#if !os(macOS)` because macOS has no iOS App Switcher blur surface.
  - Hide the orientation-specific `Automatic Layout` section (`Match Screen Orientation` / `Landscape` / `Portrait`) in `ReadingSettingView` under `#if !os(macOS)` because desktop displays have no device orientation flip.
- **D-12 (Finder reveals - `MAC-12`):** Add `openDownloadsDirectory()` and `openLogDirectory()` on `ApplicationClient`. On macOS, ensure the directory exists inside the sandbox container and open/reveal it in Finder (`NSWorkspace.shared.open(dirURL)` so the folder opens directly in Finder, verified inside sandbox). Expose `"Show Downloads Folder in Finder"` in `DownloadSettingView` under `#if os(macOS)` and `"Show Logs in Finder"` in `AppActivityLogsView` (toolbar action) and `GeneralSettingView` (macOS Logs row/action) so both folders are one click away from Settings.

### 5. WebViews, Downloads, Sandbox & `Info-macOS.plist` (`MAC-05`, `MAC-10`, `MAC-15`, `IN-05`)
- **D-13 (`MAC-05` spike-first):** Implement macOS `WebView`, `ChallengeWebView`, and `SessionWebView` inside their existing `Platform/` files starting with SwiftUI `WebView` + `WebPage` (`WebKit`), noting that `WebPage.callJavaScript(_:)` requires a function body (`"return navigator.userAgent"`). Keep an explicit private `NSViewRepresentable` + `WKWebView` fallback inside the same `Platform/` files if Turnstile interaction, `WKHTTPCookieStore` observation, UA fidelity, or accessibility identifiers fail during the spike. Preserve `.nonPersistent()` data stores on `ChallengeWebView` and `SessionWebView` and pre-load cookie seeding on `SessionWebView`.
- **D-14 (Sleep prevention & quit confirmation - `MAC-10`):** Hold `ProcessInfo.processInfo.beginActivity(options: [.idleSystemSleepDisabled, .suddenTerminationDisabled, .automaticTerminationDisabled], reason: ...)` strictly while active or queued downloads exist; release immediately when the queue drains. Implement `NSApplicationDelegate.applicationShouldTerminate(_:)` to return `.terminateNow` when idle, and `.terminateLater` with a native `"Downloads in Progress"` `NSAlert` (`"Pause & Quit"` / `"Cancel"`) when active downloads exist. Never request background continued-processing cards on macOS.
- **D-15 (App Sandbox & plist cleanup - `MAC-15`, `IN-05`):** Add `App/EhPanda-macOS.entitlements` (`CODE_SIGN_ENTITLEMENTS[sdk=macosx*]`) enabling `com.apple.security.app-sandbox`, `com.apple.security.network.client`, and `com.apple.security.files.user-selected.read-write`, leaving iOS/visionOS `App/EhPanda.entitlements` unchanged. Remove the 11 unused iOS-only keys from `App/Info-macOS.plist`.

### 6. `2026-12-28` Cross-Platform Updates (All Platforms)
- **D-16 (Toolbar icons):** Replace `HistoryView` Clear icon `.trashCircle` with plain `.trash`; replace `FavoritesView` Sort Order icon `.arrowUpArrowDownCircle` with plain `.arrowUpArrowDown` (dropping `.symbolRenderingMode(.hierarchical)`).
- **D-17 (Inline `CommentComposer`):** Remove `CommentButton` from Gallery Detail, remove `PostCommentView`, `.postComment` sheet destinations, and `CommentsView`'s `.squareAndPencil` toolbar button. Pin a bottom floating text-only Liquid Glass `CommentComposer` (`"Add a comment..."` auto-growing field, trailing circular accent `arrow.up` button, no `+` or mic buttons, inline editing banner + Cancel when editing own comment) over `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])` on `CommentsView` across iPhone, iPad, and macOS inspector. Keep `CommentFilter` warning alert preserving draft text on Edit.
</decisions>

<specifics>
## Repository Guardrails

- **No GSD labels outside `.planning/`:** Source files, comments, localized strings, and git commit messages must never reference GSD phase numbers, wave numbers, plan IDs, or `D-xx` labels.
- **Platform boundary:** No `AppKit` or `UIKit` imports or symbols in shared modules; platform code stays inside module `Platform/` folders behind neutral `AppTools` / client APIs. Zero `AppKit` or `UIKit` types in any `public` API (`public_api_check.py`).
- **SwiftLint & catalogs:** Zero violations under `Scripts/lint/lint_check.py`, `Scripts/lint/fast_check.sh`, `Scripts/lint/bundle_keys.py`, and `Scripts/catalog/check_catalogs.py`. Any new localized keys ship in all six locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
- **Keychain safety on macOS:** Automated macOS tests must never read or write the host login Keychain.
- **Commit hygiene:** Commit locally with `TZ=Asia/Shanghai git commit -S`, verify signature `G` and `+08:00` offsets, and never push.
</specifics>

<deferred>
## Deferred to Later Phases

- **Phase 27:** macOS reader window/pinch zoom (`MAC-06`), keyboard page navigation (`MAC-07`), menu-bar commands (`MAC-08`), secondary-click parity for all swipe actions (`MAC-09`), `NSSavePanel` save flow (`MAC-11`), macOS unit/UI test plans (`MAC-16`, `IN-02`).
- **Phase 28:** Multi-select mode in Favorites and Downloads (`Downloads-Selection-Mac`).
- **Phase 32:** Developer ID notarized DMG, Sparkle sandbox spike and appcast updates.
</deferred>

---

*Phase: 26-mac-app-shell*
*Context gathered: 2026-12-28*
