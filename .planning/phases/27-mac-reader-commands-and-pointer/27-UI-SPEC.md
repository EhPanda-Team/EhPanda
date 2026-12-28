---
phase: "27"
slug: mac-reader-commands-and-pointer
title: "macOS Reader, Commands & Pointer"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2026-12-29"
design_coverage: complete
platforms: "macOS"
created: "2026-12-28"
updated: "2026-12-29"
---

# Phase 27 - UI Design Contract

> **Single source of truth:** All visual geometry, Liquid Glass materials, colors, typography, and Light/Dark component states live in `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-29` in `../ehpanda-design/app/STATUS.md`). This document indexes the approved boards, behavior specs, and interaction contracts without copying design token values. All five Phase 27 design gaps recorded at `2026-12-28` are resolved in the `2026-12-29` design update.

---

## 1. Design Coverage & Behavior Index (`Updated: 2026-12-29`)

| Requirement | Boards (`../ehpanda-design/app/ehpanda-app.pen`) | Behavior & Mapping Docs (`../ehpanda-design/app/`) | Coverage Status |
|---|---|---|---|
| `MAC-06` (Resizable macOS reader, pinch zoom, paged/dual/vertical modes, Stage 1 in-window vs Stage 2 separate window) | `Reader-Mac`, `Reader-InWindow-Mac` (Light & Dark, with restored macOS 27 scrubber slider thumb) | `behavior/17-reader.md` (`Reader-Mac`, `Reader-InWindow-Mac`), `kit-mapping.md` (`macOS`) | **Ready** |
| `MAC-07` (Keyboard paging `←`/`→`/`Space`, `Shift+Space`, `↑`/`↓`, `Esc`/`⌘W` close, `⌃⌘F` full screen) | `Reader-Mac`, `Reader-InWindow-Mac` | `behavior/17-reader.md` (`Reader-Mac`, `Reader-InWindow-Mac`), `behavior/20-app-wide.md` | **Ready** |
| `MAC-08` (Menu bar commands & shortcuts: `⌘1`–`⌘4`, Reload, Download/Favorite/Open in Browser/Copy Link, Open Gallery From Clipboard; Check for Updates deferred to Phase 32) | `Home-Mac`, `Search-Mac`, `Library-Mac`, `Downloads-Mac`, `Downloads-QuitConfirmation-Mac`, `GalleryDetail-Mac`, `GalleryDetail-FavoriteMenu-Mac`, `FolderManager-Mac`, `Reader-Mac`, `Reader-InWindow-Mac`, `ErrorInfo-Mac` | `behavior/20-app-wide.md` (`macOS Menu Bar Commands`), `behavior/02-home.md`, `behavior/11-search.md`, `behavior/13-gallery-detail.md`, `behavior/14-gallery-pages.md`, `behavior/17-reader.md`, `behavior/18-settings.md` | **Ready** |
| `MAC-09` (Mouse equivalents of every iOS swipe action via secondary-click menu or visible button) | `Downloads-Mac`, `Torrents-Mac`, `BlockedUsers-Mac`, `FilterRules-Mac`, `MyTags-Mac`, `Comments-Mac`, `QuickSearch-Mac`, `FolderManager-Mac` | `behavior/10-downloads.md`, `behavior/12-quick-search.md`, `behavior/14-gallery-pages.md`, `behavior/15-comments.md`, `behavior/19-settings-pages.md`, `behavior/21-my-tags.md` | **Ready** |
| `MAC-11` (Save page image and torrent files via native macOS save panel, no Photos entitlement) | `Reader-Mac`, `Reader-InWindow-Mac`, `Torrents-Mac`, `ErrorInfo-Mac` | `behavior/17-reader.md` (`Reader-Mac`, `Reader-InWindow-Mac`), `behavior/14-gallery-pages.md` (`Torrents-Mac`), `behavior/20-app-wide.md` | **Ready** |
| `MAC-16` (macOS unit & UI test plans; `IN-02` test carryover; pixel baseline remains iOS/iPadOS only) | N/A (non-visual infrastructure) | N/A | **Ready** |

---

## 2. macOS Reader & Scrubber Contract (`MAC-06`, `MAC-07`)

Indexed from `../ehpanda-design/app/behavior/17-reader.md` (`Reader-Mac`, `Reader-InWindow-Mac`) and `../ehpanda-design/app/kit-mapping.md`.

### A. Stage 1 In-Window Overlay (`Reader-InWindow-Mac`) vs Stage 2 Separate Window (`Reader-Mac`)
- **Stage 1 (`Reader-InWindow-Mac`, `1280 x 800` main window):** Covers the entire main window above the sidebar, content column, and main toolbar (hiding sidebar chrome while active) over the reader background, matching the full-bleed Liquid Glass manga canvas, soft top scroll-edge blur, floating Liquid Glass title capsule, four trailing circular toolbar buttons (`square.grid.2x2`, `book`, `text.viewfinder`, `gearshape`), and floating bottom thumbnail strip with scrubber slider of `Reader-Mac`.
- **Leading Close control (Stage 1 only):** Because clicking the main window's red traffic light closes the main window, `Reader-InWindow-Mac` adds a `36 x 36` circular Liquid Glass Close button (`xmark`, monochrome vibrant primary glyph) immediately right of the traffic lights and shifts the floating Liquid Glass title capsule right beside it.
- **Stage 2 (`Reader-Mac`, `WindowGroup(for:)`):** Dedicated resizable window per gallery with no sidebar, opened via `openWindow` from Read or Previews when the separate-window spike passes. Native window controls sit on the leading edge followed directly by the floating Liquid Glass title capsule (the extra leading `xmark` button is omitted).
- **Close & Full Screen scoping:**
  - In `Reader-InWindow-Mac`, clicking the leading `xmark` button, pressing `Escape`, or pressing `⌘W` dismisses the in-window reader overlay and restores the underlying main window navigation state without closing the main window.
  - In `Reader-Mac`, the window close button, `⌘W`, and `Escape` close the reader window.
  - In both stages, pressing `Escape` while `ReadingSettingView` or a context menu is open dismisses only that sheet or menu first.
  - `View > Enter Full Screen` (`⌃⌘F`) toggles full screen for the active window (main window with active overlay in Stage 1; reader window in Stage 2) and auto-hides floating controls until the pointer reaches the top edge.

### B. Reading Modes, Trackpad Zoom & Bottom Scrubber
- **Title capsule:** Displays the truncated gallery title and page-range subtitle (`"Pages X-Y of N"` in dual-page spread mode; `"Page X of N"` in single-page and vertical modes).
- **Dual-Page Mode (`book`, filled when active):** Two pages side by side (`HorizontalImageStack`) in wide/landscape windows, honoring `Show Cover Alone`. `←` / `→` turn one spread (reversed in RTL); `Space` advances one spread; `Shift+Space` steps back one spread.
- **Single-Page Paged Mode (`Dual-Page Mode` off, LTR or RTL):** One full-height aspect-fit page centered on the reader background. `←` / `→` turn one page (reversed in RTL); `Space` advances forward; `Shift+Space` steps backward. Horizontal two-finger trackpad swipes turn pages at `1.0x` zoom.
- **Vertical Mode (`Direction = Vertical`, or webtoon forced vertical when `Always Read Webtoons Vertically` is on):** Continuous vertically scrolling column on the reader background. Scroll wheel and two-finger trackpad scroll move continuously; `↑` / `↓` and `Page Up` / `Page Down` scroll by step; `Space` scrolls one viewport down and `Shift+Space` scrolls one viewport up. `Page Spacing` (`0` to `20 pt`) and `Landscape Page Width` (`40%` to `100%`, applied when window width exceeds height) apply on macOS; `Turn Pages with Volume Buttons` and the `Automatic Layout` device-orientation section remain hidden on macOS (`19-settings-pages.md#settings-reading-mac`).
- **Click zones (paged modes only):** Clicking the outer left or right `20%` of the canvas at `1.0x` zoom (outside Live Text selection) turns pages in the same direction as `←` / `→`; clicking the center `60%` toggles control visibility.
- **Trackpad pinch zoom & pan:**
  - Trackpad pinch (`MagnifyGesture`) zooms smoothly between `1.0x` and `Maximum Zoom` (`1.5x` to `10.0x`, default `3.0x`), clamped cleanly at bounds.
  - Double-clicking (or trackpad two-finger smart zoom) toggles between `1.0x` and `Double-Tap Zoom` (`1.5x` to `5.0x`, default `2.0x`), anchored on the pointer position.
  - While zoomed above `1.0x`, pointer drag or two-finger trackpad pan moves across the zoomed page or spread; in vertical mode, pinch scales the column in place while preserving scroll position. Turning a page/spread, changing reading direction, or resizing the window resets zoom smoothly to `1.0x`.
- **Bottom floating thumbnail strip & macOS 27 scrubber slider (`Reader-Mac`, `Reader-InWindow-Mac`):**
  - Inset floating Liquid Glass bottom tray displaying spread-grouped (`1`, `2-3`, `4-5`, `6-7`, ...) or single-page (`1`, `2`, `3`, ...) thumbnails above a native macOS 27 scrubber slider with a visible thumb (Light and Dark modes) and right-aligned page readout.
  - Thumbnails stay visible whenever the control panel is shown (not only while dragging); clicking any tile jumps directly to that page or spread; dragging the slider thumb scrubs smoothly while keeping the strip centered on the current position; horizontal scroll wheel or trackpad scroll pans the strip.
- **Controls visibility & auto-hide:** Top toolbar and bottom tray appear on open, when the pointer enters the top toolbar or bottom strip zones, or when toggled via the center click zone. The Thumbnail Strip button (`square.grid.2x2`, tinted when active) pins or hides the bottom strip while the top toolbar follows control visibility. Controls fade out after 3 seconds of pointer idle outside controls or after keyboard page turns, and stay visible while hovering toolbar/strip, while `ReadingSettingView` or a context menu is open, or while keyboard focus rests inside controls.
- **Live Text (`text.viewfinder`):** Hovering recognized text blocks highlights them with `.rect(cornerRadius: 8, style: .continuous)`, switches to the I-beam cursor for drag-to-select and `⌘C` copy, and suppresses center-click control toggling on text clicks.

---

## 3. Menu Bar Commands & Shortcuts (`MAC-08`)

Indexed from `../ehpanda-design/app/behavior/20-app-wide.md` (`macOS Menu Bar Commands`). Unavailable commands remain visible and disabled (greyed out), never hidden. Commands target the key window and active sidebar destination only (never a gallery hidden inside an inactive sidebar tab).

| Menu | Command | Shortcut | Enablement & Behavior |
|---|---|---|---|
| **EhPanda** | `About EhPanda` | - | Opens standard About panel. |
| **EhPanda** | `Check for Updates…` | - | Deferred to Phase 32 (`MACDIST-03`, Sparkle). |
| **EhPanda** | `Settings…` | `⌘,` | Opens or focuses the standalone `Settings-Mac` window (`800 x 720`). |
| **EhPanda** | `Quit EhPanda` | `⌘Q` | Presents `Downloads-QuitConfirmation-Mac` when downloads are active (`10-downloads.md`). |
| **File** | `Open Gallery From Clipboard` | `⇧⌘O` | Reads pasteboard for a supported gallery URL; if valid, brings main window forward (dismissing any in-window reader overlay if needed) and pushes `GalleryDetail-Mac`. If empty or unrecognized, shows toast `"EhPanda can only open gallery links."`. |
| **File** | `Save Page…` | `⌘S` | Enabled only when a reader (`Reader-InWindow-Mac` or `Reader-Mac`) is focused and the current page image is loaded; opens `NSSavePanel` (`17-reader.md#reader-mac`). |
| **File** | `Close Reader` / `Close Window` | `⌘W` | While `Reader-InWindow-Mac` is active in main window, closes the in-window reader overlay without closing main window; otherwise closes key window. |
| **Edit** | `Undo`, `Redo`, `Cut`, `Copy`, `Paste`, `Select All` | Standard | Standard system text editing commands. |
| **Edit** | `Find…` | `⌘F` | Focuses active toolbar search/filter field on `Search`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads`, or `Detail Search`; disabled without a search field or while a reader is focused. |
| **View** | `Home` | `⌘1` | Switches main window sidebar selection to `Home`; disabled during first-launch gate or blocking modal sheet. |
| **View** | `Search` | `⌘2` | Switches main window sidebar selection to `Search`; disabled during first-launch gate or blocking modal sheet. |
| **View** | `Favorites` | `⌘3` | Switches main window sidebar selection to `Favorites`; disabled during first-launch gate or blocking modal sheet. |
| **View** | `Downloads` | `⌘4` | Switches main window sidebar selection to `Downloads`; disabled during first-launch gate or blocking modal sheet. |
| **View** | `Reload` | `⌘R` | Enabled on `Home`, `Front Page`, `Popular`, `Watched`, `Toplists`, `Favorites`, `Search Results`, `Detail Search`, `Gallery Detail`, `Downloads` (library rescan), and active reader (reloads current page). Disabled on `Search` root, `History`, `Settings`, `ErrorInfo-Mac`, `NewDawn-Mac`, and while a load is in flight. |
| **View** | `Show Sidebar` / `Hide Sidebar` | `⌃⌘S` | Toggles main window sidebar. |
| **View** | `Enter Full Screen` / `Exit Full Screen` | `⌃⌘F` | Toggles full screen on key window. |
| **Gallery** | `Read` | `⌘↩` | Enabled when `GalleryDetail-Mac` (initial load complete) is active; opens gallery in reader; disabled while already inside a reader or when no gallery is active / initial load is running. |
| **Gallery** | `Download` | `⌘D` | Enabled when active `GalleryDetail-Mac` or reader is loaded. If not downloaded and a single/default folder applies, starts download immediately; if multiple folders exist on `GalleryDetail-Mac`, opens the anchored Download folder menu (from separate reader window, uses default folder); if active/queued/paused, toggles pause/resume; disabled when already downloaded. |
| **Gallery** | `Add to Favorites` / `Remove from Favorites` | `⇧⌘L` | Disabled when signed out or no gallery active. Signed in & not favorited: opens anchored 10-category Favorites menu on `GalleryDetail-Mac` (or adds to default `Favorites 0` from separate reader window). Already favorited: removes immediately (matching filled heart primary click) and shows persistent diagnostic error toast on failure. |
| **Gallery** | `Open in Browser` | `⇧⌘B` | Opens active gallery URL in default macOS browser; disabled when no gallery active. |
| **Gallery** | `Copy Link` | `⇧⌘C` | Copies active gallery URL to pasteboard and shows `"Copied to Clipboard"` toast; disabled when no gallery active. |
| **Window & Help** | Standard items | Standard | Standard macOS Window management and Help commands. |

---

## 4. Mouse Equivalents for Every iOS Swipe Action (`MAC-09`)

Audit of all 9 `.swipeActions` call sites across 8 views against `../ehpanda-design/app/behavior/`:

| Feature / View | iOS Swipe Actions | macOS Mouse / Keyboard Equivalent (`../ehpanda-design/app/behavior/`) |
|---|---|---|
| **Downloads** (`Downloads-Mac`) | Trailing/Leading queue, folder move, favorites, delete | Secondary-click / Control-click context menu (`Download Status`, `Move to` folder submenu, queue actions, signed-in Favorites actions, `Delete`); submenus expand on hover (`10-downloads.md`). |
| **Torrents** (`Torrents-Mac`) | Trailing `Download` | Secondary-click / Control-click row context menu holds `Download` (opens `NSSavePanel`); primary click copies magnet link (`14-gallery-pages.md`). |
| **Blocked Users** (`BlockedUsers-Mac`) | Trailing `Unblock` | Secondary-click context menu holds `"Unblock <name>"` (immediate, no confirmation) (`19-settings-pages.md`). |
| **Filter Rules** (`FilterRules-Mac`) | Trailing `Edit`, `Delete` | Secondary-click context menu holds `"Edit"` and `"Delete"`, plus `Delete` / `Backspace` / `⌘⌫` on focused rule row (`19-settings-pages.md`). |
| **My Tags** (`MyTags-Mac`) | Trailing `Remove` | Secondary-click context menu holds `Remove`; primary click opens Edit Tag sheet (`21-my-tags.md`). |
| **Comments** (`Comments-Mac`) | Leading `Vote Down`; trailing `Vote Up` & own-comment `Edit` | Other comments: `…` menu & secondary-click context menu hold votes, `Report`, `Block`. Own editable comments: secondary-click context menu holds enabled `Edit` (`square.and.pencil`) alongside the disabled vote row, plus a visible plain-symbol `Edit` button (`square.and.pencil`) in the trailing header slot where other comments show `…`; both populate the bottom floating `CommentComposer` inline with a cancel affordance (`15-comments.md`). |
| **Quick Search** (`QuickSearch-Mac`) | Trailing `Edit Saved Search`, `Delete` | Hides iOS `pencil.circle` Edit toolbar button. Secondary-click / Control-click on any saved search row opens context menu with `Edit` (`square.and.pencil`, pushes `EditSavedSearchView` inside the `520 pt` `MacSheet`) and `Delete` (`trash`, destructive, opens delete confirmation). `Delete` / `Backspace` on focused row triggers delete confirmation; drag reorders (`12-quick-search.md`). |
| **Folder Manager** (`FolderManager-Mac`) | Trailing `Rename Folder`, `Delete` | `Manage Folders…` sits at the bottom of `Downloads-Mac`'s Filters menu (`dial.low`, after a divider) and in `GalleryDetail-Mac`'s Download folder menu, opening `FolderManagerView` in a `480 pt` `MacSheet` (`"Manage Folders"`, `New Folder`, `Done`). Inside `FolderManagerView`, secondary-click / Control-click on any folder row opens context menu with `Rename Folder` (`square.and.pencil`, opens rename alert) and `Delete` (`trash`, destructive, opens delete confirmation alert); `Delete` / `Backspace` on focused row triggers delete confirmation (`10-downloads.md`, `14-gallery-pages.md`). |

---

## 5. Native macOS Save Panel & Context Menu (`MAC-11`)

Indexed from `../ehpanda-design/app/behavior/17-reader.md` (`Reader-Mac`, `Reader-InWindow-Mac`), `../ehpanda-design/app/behavior/14-gallery-pages.md` (`Torrents-Mac`), and `../ehpanda-design/app/behavior/20-app-wide.md`:

- **Entitlement boundary:** Uses existing user-selected file read-write sandbox access (`NSSavePanel`); requests no Photos library entitlement.
- **Reader page secondary-click context menu (fixed order):**
  1. `Reload` (`arrow.clockwise`)
  2. Divider
  3. `Copy` (`document.on.document`)
  4. `Save` (`square.and.arrow.down`)
  5. `Save Original` (`arrow.down.doc`, present only when an original image URL exists)
  6. `Share` (`square.and.arrow.up`)
  - While a page is loading or failed, `Reload` remains enabled and `Copy`, `Save`, `Save Original`, and `Share` remain visible and disabled (greyed out).
- **Reader `Save` / `Save Original` / `File > Save Page…` (`⌘S`) flow:**
  - Opens native `NSSavePanel` with suggested filename `<gid>-<page>.<ext>` (e.g., `4217037-006.webp`), detecting the actual image extension and `UTType` from the image data (`Save Original` fetches the original image if not yet cached and uses its detected extension).
  - Cancel: dismisses silently with no toast.
  - Success: shows 3 s success toast (`"Saved"`, never `"Saved to Photo Library"`).
  - Failure: shows persistent diagnostic error toast (tapping opens `ErrorInfo-Mac`).
- **Reader `Share`:** Presents `NSSharingServicePicker` / `ShareLink` anchored at the pointer with the page image.
- **Torrents `Download` (`Torrents-Mac`):** Secondary-clicking a torrent row and choosing `Download` fetches the `.torrent` file and opens a native `NSSavePanel` prefilled with the torrent's filename and `.torrent` extension (not a share picker), following the same silent cancel, 3 s `"Saved"` toast, and persistent `ErrorInfo-Mac` error toast rules.

---

## 6. Per-Platform Pointer, Keyboard & Accessibility Contract

### macOS (`MAC-06`..`MAC-11`)
- **Pointer & Hover:**
  - Toolbar buttons and thumbnail strip tiles apply standard macOS hover highlight.
  - Live Text blocks highlight with `.rect(cornerRadius: 8, style: .continuous)` and switch to I-beam cursor on hover.
  - Secondary click / Control-click opens context menus at the pointer on reader pages, saved search rows, folder rows, comments, torrents, downloads, filter rules, blocked users, and My Tags; hovering submenus expands them (`Downloads-Mac` `Move to`, `GalleryDetail-Mac` tag `Copy`).
  - Indirect trackpad two-finger swipes (single-page horizontal mode at `1.0x`), pinch-to-zoom (`MagnifyGesture`), two-finger pan when zoomed, horizontal thumbnail-strip scroll, and double-click / smart-zoom work natively; iOS touch swipe-to-close is never active on macOS.
- **Keyboard & Focus:**
  - Reader canvas holds focus when open (restoring focus after `ReadingSettingView` or context menu dismissal, and restoring focus to the triggering Read button or preview tile when `Reader-InWindow-Mac` closes).
  - Reader shortcuts: `←` / `→` (RTL-aware), `Space` / `Shift+Space`, `↑` / `↓` & `Page Up` / `Page Down` (vertical), `⌘S` (`Save Page…`), `⌘R` (`Reload` current page), `Escape` / `⌘W` (close overlay or window; nested sheet/menu first), `⌃⌘F` (full screen), `⌘C` (selected Live Text).
  - Full Keyboard Access Tab order in reader: leading `Close` (`Reader-InWindow-Mac` only) -> trailing toolbar buttons (`Thumbnails`, `Dual-Page Mode`, `Live Text`, `Reading Settings`) -> bottom thumbnail strip (`←` / `→` move, `Return` / `Space` jump) -> page canvas.
  - Sheet & list parity: `Delete` / `Backspace` deletes focused row in `QuickSearch-Mac` and `FolderManager-Mac` (with confirmation) and `FilterRules-Mac` (immediate, plus `⌘⌫`); `⌘N` adds rule in `FilterRules-Mac`; `⌘,` opens Settings; `⌘1`–`⌘4`, `⌘F`, `⌘R`, `⌃⌘S`, `⇧⌘O`, `⌘↩`, `⌘D`, `⇧⌘L`, `⇧⌘B`, `⇧⌘C` per Section 3.
- **VoiceOver, Voice Control, Motion & Contrast:**
  - VoiceOver: Reader window title reads gallery title; pages read `"Page X of N"`; toolbar buttons read `"Close"` (`Reader-InWindow-Mac`), `"Thumbnails"` (with selected state), `"Dual-Page Mode"` (on/off), `"Live Text"` (on/off), and `"Reading Settings"`; thumbnail tiles read `"Page 1"` or `"Pages 6 to 7"` plus `"selected"` when active.
  - Voice Control: Toolbar buttons respond to `"Close"` (`Reader-InWindow-Mac`), `"Thumbnails"`, `"Dual-Page Mode"`, `"Live Text"`, and `"Reading Settings"`.
  - Reduce Motion: Reader controls show/hide with a `0.15 s` opacity cross-fade instead of sliding; double-click zoom and page-turn zoom reset snap without spring motion.
  - Increase Contrast / Reduce Transparency: Floating Liquid Glass capsules, toolbar buttons, and the bottom thumbnail strip switch to opaque high-contrast window surface fills with `1 pt` hairline borders so glyphs, accent selection borders, and page readouts stay legible over light/dark pages and the reader background.

### iOS & iPadOS (Non-Regression Boundary)
- Touch swipe-to-close bubble (`Reader-SwipeClose-States`) and `Turn Pages with Volume Buttons` (`ReadingSettingView`) remain iOS/iPadOS only and unchanged.
- `ControlPanel` slider & touch-hold preview tray (`Reader-SliderScrub-*`), `EditMode` / `.swipeActions` on `QuickSearchView`, `FolderManagerView`, `CommentsView`, `BlockedUsersView`, `FilterRulesView`, `MyTagsView`, `TorrentsView`, and `DownloadGalleryItem`, plus `GallerySheetView` (`iPad`) and Photos library saving on iOS/iPadOS remain completely unchanged.

---

## 7. Verification & Test Plan Index (`MAC-16`, `IN-02` Carryover)

- **macOS Unit Test Plan (`FeatureTests-macOS`):** Runs shared SPM package unit tests on macOS (carrying over `AppToolsTests`, `AppComponentsTests`, `FirstLineCapMetricsTests`, `PlatformImageTests`, and macOS `QuickSearchListEditingTests` per `IN-02`, plus Phase 27 reader keyboard/zoom/save-panel/commands/pointer unit tests).
- **macOS UI Test Plan (`UITests-macOS`):** Covers macOS main window launch, sidebar navigation (`Home`, `Search`, `Favorites`, `Downloads`, `⌘1`–`⌘4`), reader presentation and keyboard paging/close (`←`, `→`, `Space`, `Esc`, `⌘W`), and mouse context-menu parity without stealing owner focus or running visual pixel assertions.
- **Pixel baseline:** Visual snapshot baseline remains iOS and iPadOS only for this milestone.
