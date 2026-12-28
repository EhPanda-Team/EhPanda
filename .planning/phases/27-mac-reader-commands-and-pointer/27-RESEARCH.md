# Phase 27: macOS Reader, Commands & Pointer - Research

**Researched:** 2026-12-28
**Domain:** Native macOS reader (`MAC-06`, `MAC-07`), menu bar commands & shortcuts (`MAC-08`), mouse/pointer parity for swipe actions (`MAC-09`), macOS save panel (`MAC-11`), and macOS test plans (`MAC-16`, `IN-02` carryover)
**Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-28` in `../ehpanda-design/app/STATUS.md`)
**UI-SPEC Status:** **BLOCKED** (see `.planning/phases/27-mac-reader-commands-and-pointer/27-UI-SPEC.md` - 5 design/behavior gaps must be closed in `../ehpanda-design` before UI planning proceeds)

---

## Summary

Phase 26 (`26-VERIFICATION.md`) established the sandboxed macOS multiplatform app shell (`EhPanda` target with `App/EhPanda-macOS.entitlements`, single `1280x800` `main` window with `.sidebarAdaptable`, push-only `GalleryView` + `339 pt` trailing `.inspector`, standalone `Settings`/`Login`/`ErrorInfo`/`NewDawn` windows, Finder reveals, and `DownloadClient` sleep assertion + quit confirmation). Phase 27 completes the interactive macOS experience across the reader, menu bar commands, pointer parity, save panel, and macOS test infrastructure.

Code inspection uncovered **six critical technical facts and blockers** that shape the Phase 27 plan:

1. **Reader renders blank (`Color.clear`) on macOS today (`MAC-06`):** `ReadingView.updateReadingLayout()` gates `pagerSeed.measures()` on `guard let deviceState, PagerSeed.isReadingArea(size) else { return }`. On non-UIKit platforms, `WindowDeviceObservation` (`AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift`) is an `EmptyView()` no-op that never invokes its callback, so `deviceState` stays `nil` and pages never mount. In addition, `.platformFullScreenCover` (`AppPackage/Sources/AppTools/View+PlatformPresentation.swift`) falls back to `.sheet(...)` on macOS rather than a full-window resizable presentation.
2. **Stage 1 in-window overlay vs Stage 2 separate window (`MAC-06`):** `ReadingReducer.State` currently lives in four separate child destinations (`GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, `GalleryReadingReducer`). Routing macOS reader presentation through a single `AppReducer`-owned macOS reader state (or `IdentifiedArrayOf<ReadingReducer.State>`) supports **Stage 1** (in-window full overlay over `TabBarView` in `MacMainWindowRootView`, resizing with the main window and compatible with `Control-Command-F` full screen) while keeping **Stage 2** (`WindowGroup(for:)` one-window-per-gallery spike) cleanly additive without duplicating reader logic or breaking iOS/iPadOS.
3. **Reader keyboard & focus (`MAC-07`):** `ReadingView` currently has zero `.onKeyPress` or `.keyboardShortcut` handlers; `PageHandler.page(turningFrom:by:pageCount:setting:isLandscape:)` is direction-agnostic (`by: +1` is always forward in page index), so RTL arrow reversal (`isRTL ? 1 : -1` for Left, `isRTL ? -1 : 1` for Right) belongs in the key handler, mirroring `GestureHandler.onSingleTapGestureEnded`. Stage 1 in-window presentation must intercept `Command-W` and `Escape` before the window's default close responder closes the main window.
4. **Menu bar commands (`MAC-08`):** `App/EhPandaApp.swift` defines zero `.commands { ... }` blocks today; `HomeNavigationView`, `FrontPageView`, `PopularView`, `WatchedView`, `ToplistsView`, `SearchView`, and `FavoritesView` only attach local `.keyboardShortcut("r", modifiers: .command)` to their toolbar buttons (`HistoryView`, `DownloadsView`, and `GalleryView` lack `Command-R`). Publishing focused scene context (`@FocusedSceneValue`) from `TabBarView`, `GalleryView`, and `ReadingView` lets `Commands` target the active main window and disable gallery/reload items cleanly when `Settings` or `Login` is the key window.
5. **Swipe-action mouse audit (`MAC-09`):** Out of 9 `.swipeActions` occurrences across 8 files, 5 files already have `.contextMenu` equivalents (`DownloadGalleryItem`, `TorrentsView`, `MyTagsView`, `BlockedUsersView`, `FilterRulesView`), while **3 files have gaps**:
   - `CommentsView.swift`: own-comment `Edit` (`comment.editable`) exists only in `.swipeActions(edge: .trailing)` and is absent from `CommentModerationMenu`.
   - `FolderManagerView.swift`: `Delete` and `Rename Folder` exist only in `.swipeActions(edge: .trailing)` with zero `.contextMenu` or visible row buttons.
   - `QuickSearchView.swift`: `Delete` and `Edit Saved Search` exist only in `.swipeActions(edge: .trailing)`, while `editMode` is `#if !os(macOS)` (leaving the `pencil.circle` Edit toolbar button wired to a disabled `editMode` and no context menu or Delete-key shortcut).
6. **macOS test plans & CI gate constraint (`MAC-16`, `IN-02`):** `Scripts/lint/lint_check.py` builds every test plan listed in `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda.xcscheme` against `generic/platform=iOS Simulator`. Adding macOS-only test plans directly to `EhPanda.xcscheme` would break the iOS lint gate; macOS unit and UI test plans (`FeatureTests-macOS.xctestplan`, `UITests-macOS.xctestplan`) belong in a dedicated macOS scheme (e.g., `EhPanda-macOS.xcscheme`) wired into `Scripts/lint/platform_build_check.py` (and `EhPandaMacUITests` added to `lint_check.py`'s `MODULES` so SwiftLint checks it). Furthermore, `AppToolsTests`, `AppComponentsTests`, `QuickSearchFeatureTests`, and 17 other SPM test targets already have zero unguarded `UIKit` imports, while 9 SPM test targets only need `#if canImport(UIKit)` (or AppKit equivalents) on 1-7 helper/render files to join the macOS unit test plan.

---

## 1. Blocked Design Dependencies (`27-UI-SPEC.md`)

Per `AGENTS.local.md`, UI implementation cannot begin until a separate designer session in `../ehpanda-design` resolves the 5 gaps recorded in `.planning/phases/27-mac-reader-commands-and-pointer/27-UI-SPEC.md` (`Updated: 2026-12-28`):

1. **Gap 1 (`MAC-06`, `MAC-07`):** Document `Reader-InWindow-Mac` (already in `app/ehpanda-app.pen` and `STATUS.md`, currently failing `scripts/check-pen.py`) in `../ehpanda-design/app/behavior/17-reader.md`: overlay scope over main window vs content column, toolbar/traffic-light layout, `Escape`/`Command-W`/`Control-Command-F` behavior, and transition rules to `Reader-Mac` (`WindowGroup`).
2. **Gap 2 (`MAC-06`, `MAC-07`):** Complete `Reader-Mac` in `17-reader.md` and `kit-mapping.md` for trackpad pinch zoom (`Maximum Zoom`, double-click/double-tap zoom, pan while zoomed, zoom reset), single-page paged and vertical modes (scroll wheel, `Up`/`Down` arrows, `Shift+Space`, click zones, `Landscape Page Width` / `Page Spacing`), pointer-hover control auto-hide, Live Text hover/cursor, and macOS keyboard/VoiceOver/Voice Control/Reduce Motion/contrast lines.
3. **Gap 3 (`MAC-08`):** Specify menu bar structure, titles, shortcuts, and enablement rules (`Command-1`..`Command-4` mapping across the 9 sidebar items, `Reload` scope, current-gallery `Download` with multiple folders, `Favorite` add/remove/category choice, `Open in Browser`, `Copy Link`, and `Open Gallery From Clipboard` invalid/empty feedback). `Check for Updates` remains deferred to Phase 32 (`MACDIST-03`).
4. **Gap 4 (`MAC-09`):** Specify mouse/context-menu behavior for the 3 uncovered swipe-action sites (`Comments` own-comment `Edit`, `QuickSearch` `Edit Saved Search` + toolbar Edit removal, `FolderManager` `Rename`/`Delete` and where `Manage Folders` is entered on macOS).
5. **Gap 5 (`MAC-11`):** Specify the macOS reader page context menu (`Reload`, `Copy`, `Save`, `Save Original`, `Share`), `NSSavePanel` filename/extension and toast feedback (and confirm whether `Torrents-Mac` `Download` also uses a save panel or `ShareLink`).

Non-UI infrastructure work (unblocking `WindowDeviceObservation` / `PagerSeed`, `ImageClient` `NSSavePanel` seam, `MacTestPlan` / `EhPandaMacUITests` scaffolding, `IN-02` macOS unit test execution) can be planned and validated while the design gaps are closed, or sequenced cleanly as Wave 1 behind UI-SPEC unblocking.

---

## 2. Detailed Requirement Analysis

### 2.1 `MAC-06`: Resizable macOS Reader, Zoom, Modes & Windowing

#### Current Architecture & Gaps
- **Presentation entry points (4 sites, all using `.platformFullScreenCover`):**
  1. `AppPackage/Sources/GalleryFeature/GalleryView.swift:345` (`GalleryReducer.Destination.reading`)
  2. `AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift:77` (`PreviewsReducer.Destination.reading`)
  3. `AppPackage/Sources/DownloadsFeature/DownloadsView.swift:73` (`DownloadsReducer.Destination.reading`)
  4. `AppPackage/Sources/GalleryFeature/GalleryReading/View+GalleryReading.swift:20` (`GalleryReadingReducer.$reader`, shared by `GallerySearchView`, `FavoritesView`, `ToplistsView`, `PopularView`, `WatchedView`, `HistoryView`, `FrontPageView`, `SearchView`)
- **Current macOS presentation bug:** `AppTools/View+PlatformPresentation.swift` maps `.platformFullScreenCover` to `.sheet(...)` on macOS. Sheets on macOS do not fill the window, resist arbitrary resizing, and break `Control-Command-F` full-screen toggle on the reader.
- **Current blank-screen blocker on macOS:**
  - `ReadingView.swift:46` stores `@State private var deviceState: WindowDevice?` and renders `Color.clear` while `!pagerSeed.isMeasured` (`ReadingView.swift:192`).
  - `ReadingView.updateReadingLayout()` (`ReadingView.swift:318-325`) checks `guard let deviceState, PagerSeed.isReadingArea(size) else { return }` before calling `_ = pagerSeed.measures()`.
  - On macOS, `WindowDeviceObservation` (`AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift:87-93`) is an `EmptyView()` no-op and never invokes `changed`. Therefore `deviceState` remains `nil` forever and no page ever renders on macOS.
  - **Fix:** Either make `WindowDeviceObservation` emit `.other` once on macOS (inside `#if !canImport(UIKit)` via `.onChange(of: true, initial: true)` or non-UIKit initialization) OR allow `ReadingView` on `#if !os(iOS)` to default `deviceState` to `.other` (`supportsAutomaticLayout == false`), preserving the iOS guarantee that `UIHingeInteraction` / `traitCollection` resolves before `pagerSeed.measures()` runs.
- **UIKit / iOS-only modifiers already abstracted cleanly:**
  - `ReadingView.swift:79-85` uses `.platformNavigationBarVisibility`, `.platformStatusBarVisibility`, `.platformNavigationBarBackground`, `.platformNavigationBarMinimizationBehavior`, and `.platformScrollEdgeEffect`, all of which compile on macOS (`AppTools/View+PlatformToolbar.swift`).
  - `CloseSwipeGesture` (`AppPackage/Sources/ReadingFeature/Platform/CloseSwipeGesture.swift:283-293`) is already an inert no-op outside `#if os(iOS)`.
  - `VolumeButtonClient` (`ReadingReducer+VolumeButtons.swift`) is already disabled outside iOS.
  - `LiveTextHandler` (`Vision`) and `LiveTextView` (`Translation` guarded `#if !os(visionOS)`) already compile on macOS, though `LiveTextView` tap-vs-double-tap and hover styling require macOS runtime verification.
- **Paged, Dual-Page, and Vertical Modes on macOS:**
  - `ReadingSettingView.swift:56-85` already hides the iOS-only `Automatic Layout` section (`Match Screen Orientation`) on `#if !os(macOS)`, leaving `Direction` (`.vertical`, `.leftToRight`, `.rightToLeft`), `Always Read Webtoons Vertically`, `Preload Limit`, `Page Spacing`, `Landscape Page Width` (`40%...100%`), `Maximum Zoom`, and `Double-Tap Zoom`.
  - `ReadingView` computes `isLandscape` dynamically from `gestureHandler.containerSize.width > gestureHandler.containerSize.height` (`ReadingView.swift:62-64`), so resizing a macOS window automatically drives dual-page spread availability (`enableDualPageMode && isLandscape`) and `AdvancedList` width re-alignment (`onScrollGeometryChange(for: CGFloat.self, of: \.containerSize.width)` in `AdvancedList.swift:127`).
  - `ReadingToolbar` (`Support/ReadingToolbar.swift:66`) already exposes the Dual-Page Mode menu whenever `isLandscape` is true; `ControlPanel` uses `SpatialEventGesture` (thumb hold) and `usesHalfWidth` (`false` on `.other`). Note that `17-reader.md` (`Reader-Mac`) replaces the bottom slider with a floating thumbnail strip (`27-UI-SPEC.md` Gap 2).
- **Trackpad Pinch Zoom & Pan (`GestureHandler`):**
  - `ReadingView+Gestures.swift:32-48` uses pure SwiftUI `MagnifyGesture()` + `DragGesture(minimumDistance: .zero, coordinateSpace: .local)` + `PageTapGesture` (`SpatialTapGesture`).
  - **Edge case to verify/fix in `GestureHandler.swift:97-112`:** `onMagnifyGestureChanged` resets `baseScale = scale` only `if value == 1`. On macOS trackpad `MagnifyGesture`, the first `.onChanged` callback often reports `value.magnification != 1.0` (e.g., `1.015`); if an earlier gesture ended abruptly without `.onEnded`, `baseScale` could be stale, or `value.startAnchor` may behave differently from touch pinch. Resetting `baseScale` via a `@GestureState` or active-gesture latch (or verifying `onMagnifyGestureChanged` on first tick of a new gesture) is cleaner and immune to missed `.onEnded`.
  - Also check `.scrollDisabled(gestureHandler.scale != 1)` (`ReadingView.swift:355, 381`): while zoomed in, two-finger trackpad scroll will NOT pan unless either `ScrollView` zoom or wheel/scroll-pan handling is addressed (mouse drag with `DragGesture` still pans while `scale > 1`).

#### Stage 1 (In-Window Overlay) vs Stage 2 (Separate Window Spike)
- **Stage 1 (required baseline per `MAC-06`):** Present `ReadingView` over the main window (`MacMainWindowRootView` / `TabBarView`), resizing dynamically with the main window and compatible with `Control-Command-F` full-screen mode.
  - Recommended architecture: Lift macOS reader presentation to `AppReducer` (`var macReader: MacReaderSession?` or `var macReaders: IdentifiedArrayOf<ReadingReducer.State>` keyed by gallery ID, plus a `ReaderOrigin` for restoring focus / updating `GalleryReducer.readingProgress` on dismiss). The 4 reader openers (`GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, `GalleryReadingReducer`) emit a delegate or route through `AppReducer` when `usesMacWindowRouting` is true (mirroring `PresentationReducer` from Phase 26).
  - Why this is superior to modifying `.platformFullScreenCover`:
    1. A view-level `.overlay` or `.sheet` inside `GalleryView` / `DownloadsView` is trapped inside the detail column beside the sidebar, whereas `Reader-InWindow-Mac` sits over the entire main window (`TabBarView`) and can cleanly hide/cover the sidebar without fighting `NavigationSplitView`/`TabView` toolbar chrome.
    2. `AppReducer.readingFlushEffects(_:)` (`AppReducer.swift:790-845`) flushes reading progress on background/quit from one place.
    3. It makes the **Stage 2 spike (`WindowGroup(for:)` / `Window(id:for:)`)** trivial:
- **Stage 2 Spike (`MAC-06`):** "a separate reader window ships only if its spike (one app store, one window per gallery) passes."
  - In `App/EhPandaApp.swift`: add `WindowGroup(id: MacWindowSceneID.reader, for: String.self) { $gid in MacReaderWindowRootView(launch: appDelegate.launch, gid: gid) }` (Note: `String` is `Hashable` and `Codable`, avoiding the `ErrorInfo` non-Codable pitfall encountered in `26-04-SUMMARY.md`!).
  - In `AppReducer`: store `var macReaders = IdentifiedArrayOf<MacReaderSession>()` (where `MacReaderSession: Identifiable, Equatable` holds `let id: String` = `gallery.id`, `var reader: ReadingReducer.State`).
  - Spike verification criteria:
    1. Opening Read on gallery A and gallery B opens two independent resizable windows without state interference.
    2. Re-opening gallery A brings its existing window to front (`openWindow(id:value:)`) rather than duplicating or resetting `ReaderPosition`.
    3. Closing a reader window via traffic-light `x`, `Command-W`, or `Escape` calls `.onPerformDismiss`, flushes `galleryHistory` reading progress, updates the detail `Read` button ring (`readingProgress` refresh), and cleans up `macReaders[id: gid]`.
    4. `TabBarView` / `GalleryView` / `DownloadsView` / `Settings` windows remain unaffected; `Control-Command-F` full-screens only the active reader window.

---

### 2.2 `MAC-07`: Reader Keyboard Navigation & Full Screen

- **Required shortcuts (`MAC-07`):**
  - `Left Arrow` / `Right Arrow`: turn one page (or spread in Dual-Page mode), **reversed when `store.readingSetting.readingDirection == .rightToLeft`**:
    - `isRTL ? turnPage(by: 1) : turnPage(by: -1)` on `.leftArrow`
    - `isRTL ? turnPage(by: -1) : turnPage(by: 1)` on `.rightArrow`
    - Verify `PageHandler.page(turningFrom:by:pageCount:setting:isLandscape:)` (`PageHandler.swift:44-56`): confirmed `offset = +1` is always forward in page index and `-1` is backward, regardless of LTR/RTL/Dual-Page/Vertical.
  - `Space`: turn forward (`turnPage(by: 1)`).
  - `Escape`: close the reader (`store.send(.onPerformDismiss)`), unless a nested sheet (`ReadingSettingView`, share sheet) is open (sheets handle `Escape` first to close only the sheet).
  - `Command-W`: close the reader.
    - In **Stage 1** (in-window overlay): a hidden/menu-bar `Command-W` `.keyboardShortcut("w", modifiers: .command)` (or `Commands` Close override when reader is active) MUST intercept `Command-W` so it dismisses the reader instead of closing the main `Window("EhPanda", id: "main")`.
    - In **Stage 2** (separate `WindowGroup` reader window): AppKit/SwiftUI `Command-W` closes the key reader window natively; hooking window disappearance / `onDisappear` or `NSWindowDelegate.windowWillClose` (or `Commands` Close action) ensures `onPerformDismiss` flushes reading progress cleanly.
  - `Control-Command-F`: toggle full screen (`NSApp.keyWindow?.toggleFullScreen(nil)` / standard `View > Enter Full Screen`). Works out of the box on macOS `Window` / `WindowGroup` scenes as long as standard window/view menu commands are not removed.
- **Focus & Responder Chain Reliability (`swift-focusengine-pro`):**
  - On macOS, SwiftUI `.onKeyPress` only fires when the view (or a descendant) holds first responder / SwiftUI focus.
  - `ReadingView`'s scrollable `ScrollView` / `LazyHStack` / `Button` controls inside `ReadingToolbar` can steal or lose focus, especially when:
    1. The reader first opens (no text field exists, so nothing may have SwiftUI focus unless `.focusable()` + `@FocusState` + `.defaultFocus($readerFocused, true, priority: .userInitiated)` or `.onChange(of: pagerSeed.isMeasured)` sets focus).
    2. A toolbar button is clicked or `ReadingSettingView` sheet closes (focus should return to the reader surface).
    3. `ControlPanel` / bottom tray slider or Live Text overlay takes focus.
  - **Pattern:** Attach `.focusable()` + `.focusEffectDisabled()` + `.focused($isReaderFocused)` + `.defaultFocus($isReaderFocused, true)` + `.onKeyPress(...)` at the reader root container (disabled when `store.destination != nil` so `ReadingSettingView` or `Share` handles its own keys), AND restore `isReaderFocused = true` when `store.destination` returns to `nil`. Do NOT call `.focusable()` on `Button`s (`ReadingToolbar` buttons already participate when FKA is on).

---

### 2.3 `MAC-08`: Menu Bar Commands & Shortcuts

#### Current State
- `App/EhPandaApp.swift` has **no** `.commands` modifier on any scene.
- Local `.keyboardShortcut("r", modifiers: .command)` exists on toolbar buttons in 7 views (`HomeNavigationView.swift:150`, `FrontPageView.swift:97`, `PopularView.swift:75`, `WatchedView.swift:127`, `ToplistsView.swift:77`, `SearchView.swift:128`, `FavoritesView.swift:165`), which only work when those views are visible in the key window, and do **not** appear as top-level macOS menu bar items.
- `HistoryView.swift`, `DownloadsView.swift`, and `GalleryView.swift` currently have no `Command-R` refresh action.
- `PresentationReducer.swift:141-155` already implements `.detectClipboardURL`, and `AppReducer` already implements `.openURL(_:)` and `.presentation(.handleDeepLink(_:))` with `GalleryURLParser.parse(_:)`, loading toast, and unsupported-link `ErrorInfo` toast.

#### Wiring Architecture (`FocusedSceneValue` / `Commands`)
Per `swift-focusengine-pro` (`references/macos-focus.md`), macOS menu bar `Commands` must use `@FocusedSceneValue` (or `@FocusedValue`) so commands automatically track the **key window**:

- **Proposed `FocusedValues` / `FocusedSceneValue` contract (`AppPackage/Sources/AppFeature/View/Mac/MacFocusedValues.swift`):**
  1. `macWindowNavigation`: struct/actions published by `TabBarView` (main window only):
     - `selectTab(MacSidebarItem)` for `Command-1`..`Command-4` (blocked on `27-UI-SPEC.md` Gap 3 for which 4 sidebar items map to `1..4`). Note: disabled when an active in-window reader (Stage 1) covers the window, or `launch.isAgeAssuranceBlocked` / first launch is active.
     - `openGalleryFromClipboard: (() -> Void)?` (available when unlocked; also usable when main window is open, or globally via `launch.store` if main window should come forward). Note: reads `ClipboardClient.url()` **on explicit user command** (bypassing the `clipboardChangeCount` "already checked" gate so invoking `Open Gallery From Clipboard` repeatedly still opens the URL currently on the pasteboard!).
     - `reloadCurrentView: (() -> Void)?` (`Command-R`) + `canReload: Bool`. Published by the active list view (`Home`, `FrontPage`, `Popular`, `Watched`, `Toplists`, `Favorites`, `Downloads`, `SearchView`) OR top `GalleryView` (`GalleryReducer.Action.fetchGalleryDetail`).
  2. `macCurrentGallery`: struct published by `GalleryView` when on top of the active column stack (and optionally by `ReadingView` if gallery actions apply there):
     - `gallery: Gallery`, `galleryDetail: GalleryDetail?`, `galleryURL: URL?`
     - `canDownload: Bool`, `canFavorite: Bool`, `isFavorited: Bool`, `isLoading: Bool`
     - Actions: `downloadAction`, `favoriteAction`, `openInBrowserAction`, `copyLinkAction`
     - **Important nuance:** In `TabBarView`, each sidebar tab (`Home`, `Search`, `FrontPage`, ..., `Downloads`) owns its own `NavigationStack(path:)`, and SwiftUI `TabView(.sidebarAdaptable)` may keep inactive tabs mounted in memory. Therefore `.focusedSceneValue(\.macCurrentGallery, ...)` MUST only be set by the **currently visible** top `GalleryView` (or cleared when `path.isEmpty` / non-active tab), or read from `AppReducer`'s active sidebar column stack! Reading/deriving active context from `TabBarView` / active stack top or gating `.focusedSceneValue` on active `macSidebarItem` prevents an inactive tab's pushed `GalleryView` from hijacking menu bar commands.
  3. `macReaderCommands`: struct published by `ReadingView` when active/key:
     - `nextPage`, `previousPage`, `toggleDualPage`, `toggleLiveText`, `openSettings`, `closeReader`, `isRTL`, `isDualPage`, `isLiveTextEnabled`, `canToggleDualPage`.
- **Key-window isolation:** When `Settings` (`⌘,`), `Login`, `ErrorInfo`, or `NewDawn` is the key window, `macCurrentGallery` and `macWindowNavigation` are `nil`, so gallery-specific commands (`Download`, `Favorite`, `Open in Browser`, `Copy Link`, `Reload`) automatically disable.
- **`Open in Browser`:** `ApplicationClient` (`@Dependency(\.applicationClient)`) or SwiftUI `EnvironmentValues.openURL` opens `galleryURL` in the default macOS browser.
- **`Copy Link`:** Uses `ClipboardClient.saveText(galleryURL.absoluteString)` and triggers `.copiedToClipboardSucceeded` toast on `GalleryView` / `PresentationReducer`.
- **`Check for Updates`:** Explicitly deferred to Phase 32 (`MACDIST-03`) per `ROADMAP.md`.

---

### 2.4 `MAC-09`: Complete Swipe-Action Inventory & Mouse Equivalents

Audited every `.swipeActions` and `.onDelete`/`.onMove` call across `AppPackage/Sources/` and `App/`:

| # | File | Swipe Actions | Current Mouse/Context-Menu Status | Phase 27 Action Needed |
|---|---|---|---|---|
| 1 | `DownloadsFeature/DownloadGalleryItem.swift` (`L54, L61`) | Leading: Download Status, Move; Trailing: Update, Pause/Resume, Delete | **Covered:** macOS uses `.grid` layout, which exposes `.contextMenu { managementMenu }` containing `Download Status`, `Move to` (folder submenu), `Update`, `Pause`/`Resume`, queue ops, signed-in Favorites, and `Delete`. | Verify `managementMenu` order/items on macOS; no gap. |
| 2 | `GalleryFeature/Torrents/TorrentsView.swift` (`L45`) | Trailing: Download `.torrent` (`fetchTorrent`) | **Covered:** `#if os(macOS) .contextMenu` (`L52-63`) already exposes `Copy` (magnet) and `Download`. | Verify in inspector & confirm Save vs Share behavior (`27-UI-SPEC.md` Gap 5). |
| 3 | `SettingFeature/MyTags/MyTagsView.swift` (`L283`) | Trailing: Remove tag (`removeTapped`) | **Covered:** `.contextMenu` (`L292-317`) already exposes `Select`, `Edit`, `Show Galleries`, `Remove`. | Verify on macOS Settings > Account > My Tags. |
| 4 | `SettingFeature/BlockedUsers/BlockedUsersView.swift` (`L63`) | Trailing: Unblock (`unblockTapped`) | **Covered:** `.contextMenu` (`L70-76`) already exposes `Unblock <name>`. | Verify on macOS Settings > Account > Blocked Users. |
| 5 | `SettingFeature/FilterRules/FilterRulesView.swift` (`L161`) | Trailing: Delete (`deleteAction`) | **Covered:** `.contextMenu` (`L166-173`) already exposes `Edit` and `Delete`, plus `⌘⌫` shortcut. | Verify `.onDeleteCommand` / `⌘⌫` on macOS Settings > Account > Filter Rules. |
| 6 | `GalleryFeature/Comments/CommentsView.swift` (`L163, L166`) | Leading: Vote Down; Trailing: **Edit** (`if comment.editable`), Vote Up | **GAP (own-comment Edit):** Vote Up/Down, Report, Block, Unblock, Hide are in `.moderationContextMenu(actions)` & `…` `Menu`, **but `Edit` (`editTapped`) is ONLY in `.swipeActions`!** Own comments hide `…` and show disabled vote buttons in `.contextMenu`. | Add `Edit` (`squareAndPencil`) to own-comment `.contextMenu` (and/or visible hover/inline Edit button per `27-UI-SPEC.md` Gap 4). |
| 7 | `GalleryFeature/FolderManager/FolderManagerView.swift` (`L37`) | Trailing: **Delete**, **Rename Folder** | **GAP:** Zero `.contextMenu` and zero visible row buttons. Reachable on macOS from `GalleryView` Download menu (`New Folder…` calls `manageFoldersAction`). | Add `.contextMenu` with `Rename Folder` and `Delete` (and/or visible row buttons + `.onDeleteCommand` per `27-UI-SPEC.md` Gap 4). |
| 8 | `QuickSearchFeature/QuickSearchView.swift` (`L101`) | Trailing: **Delete Saved Search**, **Edit Saved Search** (also `.onDelete` / `.onMove` at `L125, L128`) | **GAP:** Zero `.contextMenu`, `editMode` is `#if !os(macOS)` (`L135`), while `pencil.circle` Edit toolbar button is still visible on macOS and has no effect; no Delete key handler (`QuickSearch-Mac` in `12-quick-search.md` asks for context menu + Delete key + drag reorder, no Edit mode). | Add `.contextMenu` (`Edit`, `Delete`), hide `Edit` toolbar button on macOS (or follow `27-UI-SPEC.md` Gap 4), and add Delete/Backspace handling. |

Also note one subtle `FolderManagerView` / `TorrentsView` detail:
- In `DownloadsView.swift:59-68`, `showsFolderManagement` is `false` on macOS (`TabBarView.swift:179` initializes `DownloadsView(store:)` with default `showsFolderManagement: false`), so `FolderManagerView` is currently only opened on macOS from `GalleryView` (`New Folder…` in Download menu -> `manageFoldersAction`). Adding `.contextMenu` (Rename, Delete) to `FolderManagerView` guarantees mouse parity whenever that sheet opens.

---

### 2.5 `MAC-11`: Save Page Image via `NSSavePanel` (Zero Photos Entitlement)

#### Current State
- `App/EhPanda-macOS.entitlements` already contains:
  - `com.apple.security.app-sandbox = true`
  - `com.apple.security.files.user-selected.read-write = true`
  - `com.apple.security.network.client = true`
  - Zero Photos entitlements; `App/Info-macOS.plist` has no `NSPhotoLibraryAddUsageDescription`.
- `AppPackage/Sources/ImageClient/ImageClient.swift:62-75`:
  - `saveImageDataToPhotoLibrary(_ data: Data, bundle: Bundle = .main)` imports `Photos` unconditionally (`public import Photos`) and returns `false` when `NSPhotoLibraryAddUsageDescription` is absent (which is always true on macOS!).
- `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift:234-265`:
  - `.saveImage(imageURL)` -> `.fetchImage(action: .save, url: imageURL)` -> `.fetchImageDone` calls `imageClient.saveImageDataToPhotoLibrary(asset.data)` -> sends `.saveImageDone(success)` -> sets `state.toast = isSucceeded ? .savedToPhotoLibrary : .error()`.

#### Required Design & Implementation Seam
1. **Separate `ImageSaveResult` instead of `Bool`:**
   - Cancelling `NSSavePanel` (`NSApplication.ModalResponse.cancel`) MUST NOT show an error toast (`.error()`). Returning a 3-case enum (`enum ImageSaveResult: Equatable, Sendable { case saved, cancelled, failed }`) or throwing `CancellationError` lets `ReadingReducer` stay silent on cancel, show success toast on `.saved`, and show `.error()` only on real write failures.
2. **Respect `uikit_boundary` (`Platform/` directory):**
   - `NSSavePanel` (`AppKit`) and `PHPhotoLibrary` (`Photos`) belong behind `ImageClient`'s `Platform/` directory (e.g., `ImageClient/Platform/ImageSaver+UIKit.swift` and `ImageClient/Platform/ImageSaver+AppKit.swift`).
   - Removing `public import Photos` from `ImageClient.swift` (moving `import Photos` into `#if !os(macOS)` inside `Platform/`) ensures macOS builds never link or touch PhotoKit.
3. **Default filename, UTType, and image format detection:**
   - `CGImageSourceCreateWithData(data as CFData, nil)` -> `CGImageSourceGetType(source)` -> `UTType(typeString as String)` gives the exact `UTType` (`public.jpeg`, `public.png`, `com.compuserve.gif`, `org.webmproject.webp`, etc.) and `preferredFilenameExtension`.
   - `NSSavePanel`:
     - `allowedContentTypes`: `[detectedType]` (with `allowsOtherFileTypes = false` or image fallback)
     - `nameFieldStringValue`: suggested filename (e.g. `<gid>-<page>.<ext>` or `<page>.<ext>` if passed, sanitized; fallback `image.<ext>`)
     - Run asynchronously via `await panel.beginSheetModal(for: keyWindow)` or `await panel.begin()` on `@MainActor`, then write `data` atomically (`try data.write(to: url, options: .atomic)`).
4. **Toast copy:** `.savedToPhotoLibrary` ("Saved to Photo Library") is inaccurate for a macOS file save panel; `27-UI-SPEC.md` Gap 5 confirms whether macOS uses a generic "Saved" toast or silent completion (added in 6 locales if a new string key is introduced).
5. **Secondary finding - Reader `Share` on macOS:**
   - `ReadingViewComponents.swift:217-222` offers `Share` in the page context menu; `ReadingReducer+Body.swift:266-270` wraps `Data` or `PlatformImage` in `ShareItem` and presents `ActivityView(activityItems: [shareItemBox.wrappedValue.associatedValue])`.
   - Currently `ActivityView` (`AppComponents/Platform/ActivityView.swift:29-46`) only renders `ShareLink(items: urls)` for `[URL]` and returns `EmptyView()` for `Data`/`NSImage`! Worth fixing in `27-UI-SPEC.md` Gap 5 (e.g., `Transferable` wrapper or temp file URL for `ShareLink` / `NSSharingServicePicker` on macOS).

---

### 2.6 `MAC-16`: macOS Test Plans, Schemes, CI & Phase 21 `IN-02` Carryover

#### Current State & `lint_check.py` Constraint
- Existing `.xctestplan` files:
  - Root: `UITests.xctestplan`, `UITests-iPad.xctestplan`, `AppshotCapture.xctestplan`
  - Package: `AppPackage/Tests/FeatureTests.xctestplan` (31 SPM targets + `VisualSnapshotTests` + `HostedViewTests`), `VisualTests.xctestplan`, `SnapshotMatrix.xctestplan`, `LiveCheck.xctestplan`
- **Hard invariant (`Scripts/lint/check_repo.py`):** Every `.xctestplan` matching `*.xctestplan` or `AppPackage/Tests/*.xctestplan` MUST set `"parallelizable": true` on every target in `testTargets`, and must NOT set `parallelizable: false` in `defaultOptions` or `configurations`. SwiftLint `no_serialized_test` bans `.serialized` in code.
- **Hard invariant (`Scripts/lint/lint_check.py:489-493`):**
  - `lint_check.py` reads EVERY `<TestPlanReference>` in `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda.xcscheme` and builds each one with `-destination 'generic/platform=iOS Simulator'`.
  - **Consequence:** Adding a macOS-only test plan (or a macOS-only UI test target) to `EhPanda.xcscheme` will break `lint_check.py` and `.github/workflows/lint.yml`!
  - **Solution:** Create a dedicated `EhPanda.xcodeproj/xcshareddata/xcschemes/EhPanda-macOS.xcscheme` (or add platform filtering to `lint_check.py` / `platform_build_check.py`) that references `FeatureTests-macOS.xctestplan` and `UITests-macOS.xctestplan`, and run those plans via `platform_build_check.py` / macOS CI!

#### macOS Unit Test Plan (`FeatureTests-macOS.xctestplan`) & `IN-02` Audit
All 33 targets in `FeatureTests.xctestplan` audited for `import UIKit` / iOS-only dependencies:

- **Group A - Already compile cleanly on macOS (20 SPM targets, zero unguarded `UIKit`):**
  - `AppToolsTests` (includes `PlatformImageTests` dual UIKit/AppKit and `PlatformColorTests` `#if canImport(UIKit)`) -> **`IN-02` required**
  - `AppComponentsTests` (includes `FirstLineCapMetricsTests` using SwiftUI `SymbolInk`) -> **`IN-02` required**
  - `QuickSearchFeatureTests` (includes `QuickSearchListEditingTests` with `#if !os(macOS)`/`#else` macOS leg) -> **`IN-02` required**
  - `ReadingFeatureTests` (all 29 test files: `GestureHandlerTests`, `PageHandlerTests`, `PagerSeedTests`, `ReaderPositionTests`, `ContainerDataSourceTests`, `ReadingOrientationTests`, `WebtoonReadingTests`, etc. - zero `UIKit`!)
  - `FavoritesFeatureTests`, `SearchFeatureTests`, `ParserFeatureTests`, `NetworkingFeatureTests`, `FileClientTests`, `SystemNotificationTests`, `TagTranslationFeatureTests`, `LibraryClientTests`, `CookieClientTests`, `AnalyticsClientTests`, `AgeAssuranceClientTests`, `FeedbackFeatureTests`, `CrashReportingTests`, `VolumeButtonClientTests`, `FavoritesClientTests`, `MarkdownExtTests`

- **Group B - SPM test targets with 1-7 UIKit-dependent files (9 targets, small `#if canImport(UIKit)` / AppKit porting unlocks all reducer tests on macOS):**
  - `AppModelsTests` (1 file: `UserRatingTintColorTests.swift` - can add `#elseif canImport(AppKit)` `NSColor` resolution!)
  - `AppFeatureTests` (2 files: `FirstLaunchGateTests.swift`, `CaptureScreenDiagnosticsTests.swift` - `MacRoutingReducerTests.swift` is already `#if os(macOS)`-aware!)
  - `GalleryFeatureTests` (3 files: `BlockedCommentCardPillColorTests.swift`, `RevealedCommentCellLayoutTests.swift`, `CommentCardLayoutTests.swift` - `GalleryInspectorTests` compiles on macOS!)
  - `SettingFeatureTests` (1 file: `WaveFormReduceMotionTests.swift` - `MacSettingsTests` compiles on macOS!)
  - `HomeFeatureTests` (2 files: `CardColorTestSupport.swift`, `GalleryCoverLayoutTests.swift`)
  - `DownloadsFeatureTests` (7 files: `DownloadFeatureTestHelpers.swift` etc. - `DownloadSleepAssertionTests` compiles on macOS!)
  - `ImageClientTests` (2 files: `ImageClientTests.swift`, `ImageClientTestHelpers.swift`)
  - `ImageColorsTests` (1 file: `ImageColorsParityTests.swift`)
  - `AirFeedbackTests` (1 file: `Support/SenderProbe.swift`)

- **Group C - Strictly iOS/iPadOS only (4 targets, excluded from `FeatureTests-macOS.xctestplan`):**
  - `VisualSnapshotTests` (Xcode iOS target, `VisualSnapshotSupport`, pixel baseline stays iOS/iPadOS only per `MAC-16`)
  - `HostedViewTests` (Xcode iOS target, `UIWindow(windowScene:)` + `UIFocusSystem` + `UIHostingController`)
  - `CatalogTextTests` (depends on `CatalogTextSupport`, UIKit `UIFontMetrics`/`CTLine` iOS-only measurement)
  - `LiveCheckTests` (skipped in `FeatureTests`, `LiveCheckRunner.swift` imports `UIKit`)

- **`IN-02` Verification Requirement (`ROADMAP.md` Phase 27 Notes):**
  - Run `AppToolsTests` (incl. `PlatformImageTests`) and `AppComponentsTests` (incl. `FirstLineCapMetricsTests`) and `QuickSearchFeatureTests` (incl. macOS leg of `QuickSearchListEditingTests`) in `Build macOS` / `FeatureTests-macOS` and record their macOS execution counts in Phase 27 verification (replacing the one-time local Phase 21 runs).
  - Note: in `PlatformColorTests`, verify whether macOS `SystemColor` tests can also run on macOS (`#elseif canImport(AppKit)`) or remain iOS-only while `PlatformImageTests` runs on both.

#### macOS UI Test Target & Test Plan (`EhPandaMacUITests` + `UITests-macOS.xctestplan`)
- **Why a separate target (`EhPandaMacUITests`) instead of reusing `EhPandaUITests`:**
  - `EhPandaUITests` in `EhPanda.xcodeproj/project.pbxproj` targets `IPHONEOS_DEPLOYMENT_TARGET = 27.0`, `TARGETED_DEVICE_FAMILY = "1,2"`, and 16 test files + `Support/` (`CaptureLauncher.swift`, `LiveTextSize.swift`, `ReaderPageProbe.swift`) import `UIKit` and call `XCUIDevice.shared.orientation`.
  - Creating a dedicated macOS UI test bundle `EhPandaMacUITests` (`SUPPORTED_PLATFORMS = macosx`, `MACOSX_DEPLOYMENT_TARGET = 27.0`, `TEST_TARGET_NAME = EhPanda`, linking `AutomationIdentifiers` + `SwiftLintBuildToolPlugin`, with `EhPandaMacUITests/.swiftlint.yml` -> `parent_config: ../.swiftlint.yml` and adding `'EhPandaMacUITests'` to `lint_check.py`'s `MODULES` and `check_repo.py` if applicable) keeps `EhPandaUITests` and iOS/iPadOS pixel/UI baselines completely untouched.
- **Required test coverage (`MAC-16`):**
  1. **Window (`window`):** Single main window launches cleanly (`1280x800` default / resizable), `Settings` opens via `⌘,` as a separate window without duplicating the main window.
  2. **Sidebar (`sidebar`):** Sidebar lists `Home`, `Search`, `Browse` (`Front Page`, `Popular`, `Watched`, `Toplists`, `History`), and `Library` (`Favorites`, `Downloads`), no `Settings` row; switching items updates content; `Command-1..4` switches targets.
  3. **Reader keyboard (`reader keyboard`):** Opening reader from stubbed gallery (`EHPANDA_UITEST_STUB_NETWORK = 1`), verifying `Right Arrow` / `Left Arrow` (and RTL reversal), `Space` forward, `Control-Command-F` full-screen toggle (or toolbar/menu state), and `Escape` / `Command-W` dismisses the reader without closing the main window.
- **Runtime & Environment Safety Constraints (critical for local execution & verification):**
  1. **Keychain:** Confirmed zero `SecItem` / `kSec` calls exist anywhere in `AppPackage/`, `App/`, or `EhPandaUITests/`. Cookies use `HTTPCookieStorage` (and `UITestAutomation` uses in-memory/stubbed stores). macOS tests must never access the login Keychain.
  2. **Screen/Focus Safety (`agent-rules.md`):** Running `EhPandaMacUITests` locally spawns a foreground macOS window and synthesizes keyboard/pointer events on the host desktop. Local runs of `EhPandaMacUITests` MUST NOT run unattended while the desktop is in active use without explicit permission; CI (`xcode-27` runner) or an approved desktop verification window runs the UI test plan safely.

---

## 3. Risks & Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| **`27-UI-SPEC.md` is currently `BLOCKED`** | UI plans (`MAC-06`..`MAC-09`, `MAC-11`) cannot lock exact menu titles, `⌘1`–`⌘4` mapping, in-window reader chrome, or save-panel copy until `../ehpanda-design` is updated. | Gate UI implementation waves on `27-UI-SPEC.md` unblocking; start with Wave 1 infrastructure (`WindowDeviceObservation`/`PagerSeed` fix, `FeatureTests-macOS.xctestplan`, `IN-02`, `ImageClient` `NSSavePanel` seam). |
| **Putting macOS test plans in `EhPanda.xcscheme` breaks `lint_check.py`** | `.github/workflows/lint.yml` builds every plan in `EhPanda.xcscheme` for `iOS Simulator` and would fail on `EhPandaMacUITests` / macOS targets. | Keep iOS plans in `EhPanda.xcscheme`; add `EhPanda-macOS.xcscheme` for `FeatureTests-macOS.xctestplan` + `UITests-macOS.xctestplan`, and run macOS builds/unit tests in `platform_build_check.py` / `platforms.yml`. |
| **`Command-W` in Stage 1 reader closes the main window** | User loses their main library window when pressing `Command-W` to exit the in-window reader overlay. | Intercept `Command-W` in `AppCommands` / reader overlay while a Stage 1 in-window reader is active so it dispatches `.onPerformDismiss` instead of closing the `NSWindow`. |
| **Inactive `TabView` tabs leak `@FocusedSceneValue`** | Pushing a gallery in `Favorites`, switching to `Home`, and pressing `Download`/`Copy Link` could act on the hidden `Favorites` gallery. | Scope `.focusedSceneValue` to the active `macSidebarItem` / top of the active column path (or derive active gallery context centrally from `AppReducer` for the focused main window). |
| **`AppStorage` / `HTTPCookieStorage` cross-test contamination in parallel macOS unit tests** | macOS unit tests run in the host process (not an isolated simulator container) and share process defaults if tests bypass `.isolatedAppStorage`. | `Scripts/lint/app_storage_isolation.py` already enforces `.isolatedAppStorage` on every suite touching storage; ensure `FeatureTests-macOS` sets `parallelizable: true` and uses isolated `CookieStore` / temp directories in all new tests. |
| **Desktop window & keyboard interference during `EhPandaMacUITests`** | `XCUITest` on macOS activates `EhPanda.app` and sends real keystrokes on the host desktop. | Do not run `EhPandaMacUITests` unattended on the host screen without owner go-ahead; verify via CI `xcode-27` runner and/or an explicit owner-approved desktop verification step. |

---

## 4. Recommended Wave Breakdown

> Note: Waves 2-4 depend on `27-UI-SPEC.md` being unblocked by a designer session in `../ehpanda-design`. Wave 1 can proceed immediately or run first once the phase opens.

### Wave 1: macOS Test Plans, `IN-02` Parity & Reader/Save Infrastructure *(Unblocked)*
- **`27-01`: macOS Unit Test Plan & `IN-02` Carryover (`MAC-16`, `IN-02`)**
  - Create `AppPackage/Tests/FeatureTests-macOS.xctestplan` (`parallelizable: true` on all targets) and `EhPanda-macOS.xcscheme`.
  - Gate the 9 UIKit-helper test files in `AppModelsTests`, `AppFeatureTests`, `GalleryFeatureTests`, `SettingFeatureTests`, `HomeFeatureTests`, `DownloadsFeatureTests`, `ImageClientTests`, `ImageColorsTests`, and `AirFeedbackTests` with `#if canImport(UIKit)` (or AppKit equivalents where appropriate, e.g., `UserRatingTintColorTests`).
  - Run `FeatureTests-macOS` (explicitly verifying `AppToolsTests`/`PlatformImageTests`, `AppComponentsTests`/`FirstLineCapMetricsTests`, `QuickSearchFeatureTests`/`QuickSearchListEditingTests`, `ReadingFeatureTests`, `MacRoutingReducerTests`, `MacSettingsTests`, `GalleryInspectorTests`, `DownloadSleepAssertionTests`) via `xcodebuild test -destination 'platform=macOS'` and wire `Build macOS` / `platforms.yml` to run the macOS unit plan.
- **`27-02`: Unblock `ReadingView` on macOS & `ImageClient` Save Panel Seam (`MAC-06`, `MAC-11`)**
  - Fix `WindowDeviceObservation` / `ReadingView.updateReadingLayout()` so `pagerSeed.measures()` fires on macOS (`WindowDevice.other`) and pages render in vertical, LTR, RTL, and dual-page modes.
  - Refactor `ImageClient` to move `import Photos` / `PHPhotoLibrary` into `Platform/ImageSaver+UIKit.swift` and implement `Platform/ImageSaver+AppKit.swift` (`NSSavePanel` with detected `UTType` & suggested filename, returning `.saved` / `.cancelled` / `.failed` with zero Photos entitlement). Add unit tests for `ImageSaveResult` and `UTType` extension detection.

### Wave 2: Mouse Parity (`MAC-09`) & Menu Bar Commands (`MAC-08`) *(Blocked on `27-UI-SPEC.md` Gaps 3-4)*
- **`27-03`: Mouse Equivalents for All Remaining Swipe Actions (`MAC-09`)**
  - `CommentsView`: expose own-comment `Edit` (`squareAndPencil`) in context menu / visible affordance per updated `15-comments.md`.
  - `FolderManagerView`: add `.contextMenu` (`Rename Folder`, `Delete`) and visible/hover actions per updated `14-gallery-pages.md`.
  - `QuickSearchView`: add `.contextMenu` (`Edit`, `Delete`), Delete/Backspace handling, and align Edit mode toolbar control on macOS per updated `12-quick-search.md`.
- **`27-04`: Menu Bar `Commands` & `FocusedSceneValue` Wiring (`MAC-08`)**
  - Add `MacFocusedValues.swift` and `MacCommands.swift` in `AppFeature`, attached to `EhPandaApp`.
  - Wire `Command-1..4` sidebar switching, `Reload` (`⌘R`) across all sidebar roots and `GalleryView`, current-gallery `Download` / `Favorite` / `Open in Browser` / `Copy Link`, and `Open Gallery From Clipboard`.
  - Add TCA unit tests in `AppFeatureTests` for command routing, enablement across active/inactive gallery states, and clipboard gallery trigger.

### Wave 3: Mac Reader Presentation, Zoom, Keyboard & Window Spike (`MAC-06`, `MAC-07`, `MAC-11`) *(Blocked on `27-UI-SPEC.md` Gaps 1, 2, 5)*
- **`27-05`: Stage 1 In-Window Reader (`Reader-InWindow-Mac`), Keyboard & Save Panel UI (`MAC-06`, `MAC-07`, `MAC-11`)**
  - Route macOS reader openings (`GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, `GalleryReadingReducer`) to `AppReducer`-owned macOS reader presentation over `TabBarView` in `MacMainWindowRootView`.
  - Implement designed macOS reader chrome (`Reader-InWindow-Mac` / `Reader-Mac` toolbar & floating thumbnail strip), `GestureHandler` trackpad pinch zoom hardening, `←`/`→` (RTL-reversed), `Space`, `Escape`, `Command-W` (closing reader without closing main window), `Control-Command-F` full screen, `@FocusState` focus management, and reader context-menu `Save` / `Save Original` / `Share`.
  - Add `ReadingFeatureTests` for RTL/LTR/vertical arrow key mapping, `Space` paging, `Command-W` / `Escape` dismissal, and `ImageSaveResult.cancelled` toast suppression.
- **`27-06`: Stage 2 Separate Reader Window Spike (`MAC-06`)**
  - Run bounded spike for `WindowGroup(id: MacWindowSceneID.reader, for: String.self)` backed by `AppReducer.macReaders`: verify multi-gallery independent windows, `openWindow` deduplication, `Command-W` / `Escape` / `Control-Command-F`, and reading progress sync back to `GalleryView`.
  - Ship Stage 2 if spike passes all checks; otherwise retain Stage 1 per `MAC-06`.

### Wave 4: macOS UI Test Plan & Phase Verification Gate (`MAC-16`)
- **`27-07`: `EhPandaMacUITests` & `UITests-macOS.xctestplan` (`MAC-16`)**
  - Add `EhPandaMacUITests` target to `EhPanda.xcodeproj`, `EhPandaMacUITests/.swiftlint.yml`, `UITests-macOS.xctestplan` (`parallelizable: true`), and register `EhPandaMacUITests` in `Scripts/lint/lint_check.py`.
  - Write stubbed UI tests covering single main window + `Settings` (`⌘,`), sidebar navigation + `⌘1..4`, and reader keyboard paging (`←`/`→`/`Space`/`Escape`/`⌘W`/`⌃⌘F`).
  - Run full verification gate: `fast_check.sh`, `lint_check.py`, `platform_build_check.py --platform macos` & `visionos`, iOS/iPadOS `FeatureTests` regression, `FeatureTests-macOS`, and `EhPandaMacUITests` (under owner-approved desktop run or CI runner).
