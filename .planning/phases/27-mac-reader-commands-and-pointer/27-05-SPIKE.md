# Phase 27 Plan 05 Spike: Stage 2 Separate macOS Reader Window (`Reader-Mac`)

**Decision:** **Ship Stage 2 (`Reader-Mac`)** (`AppReducer.State.macReaderHostMode = .standaloneWindow` using `WindowGroup(id: MacWindowSceneID.reader, for: String.self)`).
**Prerequisite met:** Every Stage 2 criterion passed on the single shared `AppReducer` store, so Stage 2 is selected as the live macOS reader presentation mode while keeping Stage 1 (`Reader-InWindow-Mac`, `.inWindow` overlay in `MacMainWindowRootView`) intact and tested for in-window fallback compatibility.

---

## Architecture Verified

- Scene declaration in `App/EhPandaApp.swift`:
  - `WindowGroup(id: MacWindowSceneID.reader, for: String.self)` hosting `MacReaderWindowRootView(launch: appDelegate.launch, gid: gid)`
  - `.windowStyle(.hiddenTitleBar)`
  - `.defaultSize(width: 1100, height: 780)`
  - `.defaultLaunchBehavior(.suppressed)`
- Session ownership in `AppPackage/Sources/AppFeature/DataFlow/MacReaderSession.swift`:
  - Single shared `AppReducer` owns `macReaderSessions: IdentifiedArrayOf<MacReaderSession>` keyed by `gallery.id`, composed via `.forEach(\.macReaderSessions, action: \.macReaderSession) { MacReaderSessionReducer() }`.
  - All 4 macOS reader entry points (`GalleryReducer`, `PreviewsReducer`, `DownloadsReducer`, `GalleryReadingReducer`) emit `.delegate(.openMacReader(ReadingReducer.State))` when `usesMacWindowRouting == true` instead of presenting local `.platformFullScreenCover` sheets.
- Window bridge & close synchronization:
  - `MacWindowBridge` handles `.reader(gid:)` exclusively on `MacMainWindowRootView` (`handlesReaderWindows: true`), preventing secondary reader windows from calling `openWindow(id: MacWindowSceneID.reader, value:)` multiple times for a single open action.
  - `MacReaderWindowRootView` observes `NSWindow.willCloseNotification` through `MacWindowCloseObserver` (without replacing `NSWindow.delegate`) and dispatches `.closeMacReader(id: gid)` on traffic-light or `File > Close` closure, while calling `dismissWindow(id: MacWindowSceneID.reader, value: gid)` when `sessionStore` becomes `nil` (for example on `Escape`).

---

## Initial Failure Found & Fixed During Spike

Before locking the decision, the first live spike pass observed duplicate `WindowGroup(for: String.self)` windows when opening a second gallery (`2930572`). Root cause: attaching `MacWindowBridge` to both `MacMainWindowRootView` and `MacReaderWindowRootView` caused `openWindow(id: MacWindowSceneID.reader, value: gid)` to fire once per mounted `MacWindowBridge`. Restricting `handlesReaderWindows = true` to `MacMainWindowRootView` (leaving `handlesReaderWindows = false` on secondary windows while still routing `ErrorInfo`, `Settings`, and `Login` cleanly) eliminated duplicate window creation completely.

Also note: launching an unsigned Debug `EhPanda.app` under background automation without an isolated `EHPANDA_UITEST_DOWNLOAD_ROOT` triggers macOS Documents folder TCC wait in `DownloadCoordinator`; passing `EHPANDA_UITEST_DOWNLOAD_ROOT` resolves manifests immediately.

---

## Evaluation Against All 4 Spike Criteria

Verification environment: Debug `EhPanda.app` built via `Scripts/lint/platform_build_check.py --platform macos`, launched in background (`self_activation_suppressed: true`, frontmost owner app remained unchanged throughout), driven via Accessibility and synthetic events with `EHPANDA_UITEST_STUB_NETWORK=1`, `EHPANDA_UITEST_READER_PAGES=1`, and fixture galleries `3103480` (`EhPanda UITest Fixture`) and `2930572` (`EhPanda UITest Fixture Alt`).

### Criterion 1: Two Independent Resizable Reader Windows Sharing One Store

- **Action:** Opened `3103480` from `GalleryView` `Read` button, turned to Page 2 via `reading_pages` (`Next page`), resized its window (`860 x 640` at `(120, 120)`), navigated main window to `2930572`, and clicked `Read`.
- **Observed:**
  - Window server reported exactly 3 visible windows for the process: main window (`1280 x 800`), reader `3103480` (`860 x 640`, Page 2), and reader `2930572` (`1100 x 780`, Page 1). Zero duplicate windows were created.
  - Both windows retained independent page positions and frames while sharing the single `AppReducer` store.
- **Result:** PASS

### Criterion 2: Deduplication & Focus Preservation on Re-Open

- **Action:** Navigated back to `3103480` (`Read` button displayed `Page 2 of 156`) and clicked `Read` while `3103480`'s reader window was already open.
- **Observed:**
  - `openMacReader` preserved the existing `MacReaderSession` for `3103480` without replacing `ReadingReducer.State`.
  - Window server reported the same 2 reader windows + 1 main window, raising `3103480`'s existing window (`z_index` changed from `0` to `2` within EhPanda) at `860 x 640` on Page 2 (`Share page 2`) without resetting `ReaderPosition`.
- **Result:** PASS

### Criterion 3: Traffic-Light / `File > Close` / `Escape` Cleanup & Progress Flush

- **Action:** Advanced `3103480` to Page 3, closed it via its red traffic-light close button (`AXCloseButton`), verified `GalleryView` `Read`, closed `2930572` via `File > Close`, re-opened `3103480` to confirm resume, and closed via `Escape`.
- **Observed:**
  - Closing `3103480` via its close button dispatched `.closeMacReader(id: "3103480")` -> `.onPerformDismiss` -> `finishClosingMacReader(id: "3103480")`, flushed Page 3, removed the session, and updated `GalleryView`'s `Read` button to `Page 3 of 156`.
  - Closing `2930572` via `File > Close` dispatched `.closeMacReader(id: "2930572")` and removed the window cleanly.
  - Re-opening `3103480` resumed directly on Page 3 (`Share page 3`), and pressing `Escape` dispatched `.onPerformDismiss` -> `finishClosingMacReader(id: "3103480")` -> `dismissWindow`, closing the window cleanly with zero ghost windows.
- **Result:** PASS

### Criterion 4: Per-Window Full Screen Isolation & Auxiliary Windows (`Settings` / `ErrorInfo`)

- **Action:** Opened `EhPanda > Settings...` alongside active reader windows `3103480` and `2930572`, inspected reader window menu bar & full-screen window button (`AXFullScreenButton`), and closed `Settings` via `File > Close`.
- **Observed:**
  - `Settings` opened cleanly as its own `800 x 720` window (`EhPanda Settings`) while both reader windows and the main window stayed intact and interactive.
  - Reader `WindowGroup(for: String.self)` windows expose standalone per-window `View > Enter Full Screen` (`⌃⌘F`) and `AXFullScreenButton` (`zoomwindow`), independent of the main window, and `ReadingView` routes `onErrorTap` to `PresentationReducer.Action.presentErrorInfo` (`ErrorInfo-Mac` standalone window scene).
  - Note: Native Full Screen Space transition (`View > Enter Full Screen`) was verified by live `View` menu enumeration and window `AXFullScreenButton` inspection rather than triggering a Space switch during unattended background execution so the active desktop Space was never disturbed.
- **Result:** PASS
