---
phase: 26-mac-app-shell
title: Mac App Shell and 2026-12-28 Cross-Platform Updates
status: approved
updated: 2026-12-28
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
---

# Phase 26 UI Specification Index

> **Single source of truth:** All visual geometry, Liquid Glass materials, colors, typography, and component states live in `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-28`). This document indexes the approved boards, behavior specs, and interaction contracts without duplicating design token values.

---

## 1. Design Sections & Board Index

### A. System Components (`Components` Section)

- **macOS Kit Components:** `WindowControls`, `MacToolbarItem`, `MacToolbarItemGroup`, `MacSearchField`, `MacSidebarItem`, `MacSidebarSectionHeader`, `MacSidebar`, `MacToolbar`, `MacFormRow`, `MacForm`, `MacButton`, `MacSheet` (documented in `../ehpanda-design/app/kit-mapping.md`).
- **Cross-Platform Shared Components:** `GalleryThumbnailCell`, `GalleryDetailCell`, `DownloadBadgeLabel`, `GalleryFavoriteHeart`, `CommentCell`, `BlockedCommentRow`, `RevealedCommentLine`, `CommentComposer` (replaces removed `PostCommentView`), `LaboratoryCell`, `CookieRow`.

### B. `2026-12-28` Cross-Platform Updates (`Screens` & `macOS` Sections)

| Surface | Boards (`ehpanda-app.pen`) | Behavior Doc | Contract Summary |
|---------|----------------------------|--------------|------------------|
| History Clear Icon | `History-iPhone`, `History-Grid-iPhone`, `History-iPad`, `History-Grid-iPad`, `History-Mac` | `../ehpanda-design/app/behavior/07-history.md` | Toolbar Clear uses plain `trash` instead of `trash.circle` across all platforms; confirmation dialog remains anchored to the Clear button. |
| Favorites Sort Icon | `Favorites-iPhone`, `Favorites-Grid-iPhone`, `Favorites-iPad`, `Favorites-Grid-iPad`, `Library-Mac` | `../ehpanda-design/app/behavior/08-library.md`, `../ehpanda-design/app/behavior/09-favorites.md` | Toolbar Sort Order menu uses plain `arrow.up.arrow.down` instead of `arrow.up.arrow.down.circle` across all platforms. |
| Comments & Gallery Detail Composer | `Comments-iPhone`, `Comments-iPad`, `Comments-Mac`, `GalleryDetail-iPhone`, `GalleryDetail-iPad`, `GalleryDetail-Mac` (`PostComment-*` removed) | `../ehpanda-design/app/behavior/13-gallery-detail.md`, `../ehpanda-design/app/behavior/15-comments.md` | Remove `Post Comment` button on Gallery Detail, toolbar `square.and.pencil`, and separate `Post Comment` modal sheet. Comments hosts a bottom floating text-only Liquid Glass `CommentComposer` (`"Add a comment..."` auto-growing field + circular prominent `arrow.up` button, no attachment/`+`/mic buttons) over soft top & bottom scroll edges; editing own comment populates the inline composer with edit/cancel controls; `CommentFilter` warning preserves the draft on Edit. |

### C. macOS App Shell (`macOS` Section)

| Phase 26 Area | Boards (`ehpanda-app.pen`) | Behavior Doc | Scope Notes |
|---------------|----------------------------|--------------|-------------|
| First Launch | `AgeWall-Mac`, `AnalyticsChoice-Mac` | `../ehpanda-design/app/behavior/01-first-launch.md` | `640x660` non-resizable onboarding gate before main window opens. |
| Main Window & Home | `Home-Mac` | `../ehpanda-design/app/behavior/02-home.md` | Single main window (`1280x800`), `.sidebarAdaptable` sidebar (`Home`, `Search`, `Browse` section, `Library` section; no `Settings`), omits More cards, `FrontPage` 7-column thumbnail row, Popular carousel with `HomeSlideshowTags`. |
| Browse Lists | `FrontPage-Mac`, `Popular-Mac`, `Watched-Mac`, `Toplists-Mac`, `History-Mac` | `../ehpanda-design/app/behavior/03-front-page.md`, `04-popular.md`, `05-watched.md`, `06-toplists.md`, `07-history.md` | Grid-only layout (no layout picker), 7-column `GalleryThumbnailCell` sizing (`1040 pt` content column), `.toolbar` search/filter field (`200 pt`). |
| Library (Favorites & Downloads) | `Library-Mac`, `Downloads-Mac`, `Downloads-QuitConfirmation-Mac` | `../ehpanda-design/app/behavior/08-library.md`, `09-favorites.md`, `10-downloads.md` | Grid-only layout (`GalleryThumbnailCell` + `DownloadBadgeLabel`), toolbar Sort/Filters & `.toolbar` Search, quit confirmation modal when downloads are active. (`Downloads-Selection-Mac` belongs to Phase 28.) |
| Search, Quick Search & Filters | `Search-Mac`, `SearchResults-Mac`, `QuickSearch-Mac`, `Filters-Mac` | `../ehpanda-design/app/behavior/11-search.md`, `12-quick-search.md` | `Tab(role: .search)`, toolbar search field, suggestions panel on root, pushed results grid, `MacSheet` modals for Quick Search (`520 pt`) and Filters (`560x700`). |
| Pushed Gallery Detail & Trailing Inspector | `GalleryDetail-Mac`, `GalleryDetail-FavoriteMenu-Mac`, `GalleryInfo-Mac`, `Previews-Mac`, `DetailSearch-Mac`, `Archives-Mac`, `Torrents-Mac`, `TagDetail-Mac`, `FolderManager-Mac`, `Comments-Mac`, `ReportForm-Mac` | `../ehpanda-design/app/behavior/13-gallery-detail.md`, `14-gallery-pages.md`, `15-comments.md`, `16-report-form.md` | Pushed detail in content column (no modal gallery sheet); 2-column detail when inspector closed reflowing to 1-column when `339 pt` trailing `.inspector` is open (`GalleryInfo`, `Previews`, `Archives`, `Torrents`, `TagDetail`, `Comments` with floating `CommentComposer`); anchored menus for Download folders and Favorite categories; `DetailSearch` pushed in stack; `ReportForm-Mac` modal sheet over Comments. |
| Settings Scene & Pages | `Settings-Mac`, `Settings-Account-Mac`, `Settings-Appearance-Mac`, `Settings-Downloads-Mac`, `Settings-Reading-Mac`, `Settings-Laboratory-Mac`, `Settings-About-Mac`, `ActivityLogs-Mac`, `BlockedUsers-Mac`, `FilterRules-Mac`, `SiteSettings-Mac`, `EhSettings-Mac`, `MyTags-Mac` | `../ehpanda-design/app/behavior/18-settings.md`, `19-settings-pages.md`, `21-my-tags.md` | `Settings` scene (`⌘,`, `800x720`), `MacSidebar` + `.formStyle(.grouped)`, alternate App Icon row hidden (`MAC-13`), Finder reveal for Downloads & Logs (`MAC-12`), nested stack pushes under `Account` and `General`, `Edit`/`Delete` context menus + Delete/Backspace shortcuts in `FilterRules-Mac` & `BlockedUsers-Mac`. |
| Standalone Windows | `Login-Mac`, `ErrorInfo-Mac`, `NewDawn-Mac` | `../ehpanda-design/app/behavior/18-settings.md`, `20-app-wide.md` | Standalone windows instead of sheets: `Login-Mac` (`480x600`, full-bleed waves, trailing `globe` button), `ErrorInfo-Mac` (`520x460`, `Device: Mac`, unified titlebar), `NewDawn-Mac` (`480x540`, full-bleed sky gradient under traffic lights). |

---

## 2. Per-Platform Pointer, Keyboard & Accessibility Contracts

### iOS (`iPhone`)
- **Pointer / Touch:** Touch targets minimum 44 pt; `.cellRowHover()` / `.interactiveHover()` reserved for live pointer on iOS; swipe actions preserved on `Comments` (`Vote Down` leading, `Vote Up` & own-comment `Edit` trailing), `BlockedUsers`, `FilterRules`, and list rows.
- **Keyboard:** Return in Login moves `Username` -> `Password` -> submit; `CommentComposer` sends on explicit button tap (`arrow.up`) while multiline return inserts a newline; `AppAlert` text fields respect focus/default buttons.
- **Accessibility & Dynamic Type:** All rows scale up to `AX5`; `CommentComposer` sits cleanly in the bottom safe area above the floating tab bar (`16 pt` scroll clearance + soft bottom scroll edge) and remains a single reachable text input + send button (`Post` / `Send`) for VoiceOver, keeping `CommentModerationMenu` actions in the row's VoiceOver accessibility actions rotor.

### iPadOS (`iPad`)
- **Pointer / Trackpad:** Live pointer hover (`.cellRowHover()`, `.interactiveHover(.lift)` on grid covers), secondary click opens context menus with cascading submenus (`Move to`, `Reorder`, `Favorites` category submenu, tag `Copy` submenu).
- **Keyboard:** Tab and arrow navigation across grids, rows, and menus; Full Keyboard Access contextual-menu shortcut opens context menus; Esc dismisses sheets/menus.
- **Presentation & Accessibility:** Regular-width windows retain `GallerySheetView` (`580x660` form sheet) and modal `SettingView` sheet (`580x640` system sheet); `CommentsView` pins `CommentComposer` to the bottom of the sheet with soft bottom scroll edge.

### macOS (`MAC-01`..`MAC-05`, `MAC-10`, `MAC-12`..`MAC-15`)
- **Pointer:** Secondary click / Control-click on any grid cover, tag chip, title, torrent row, or settings rule row opens the native context menu at the pointer (with cascading submenus expanding on hover; no cover drag). On `GalleryDetail-Mac` filled Favorite button: primary click removes favorite; secondary click, Control-click, or click-and-hold opens the 10-category menu. Download folder selection opens an anchored menu beneath the Download button.
- **Keyboard (Phase 26 Scope):**
  - `⌘,` opens `Settings` scene; `⌃⌘S` toggles sidebar; `⌘W` / `Esc` closes `ErrorInfo-Mac` and `NewDawn-Mac` standalone windows; `⌘W` closes `Login-Mac` and `Settings`.
  - `⌘F` focuses toolbar search where present; `⌘R` reloads current browse/Home screen (`Home-Mac`, etc.).
  - `⌘N` opens New Rule sheet in `FilterRules-Mac`; `Delete` / `Backspace` / `⌘⌫` removes focused rule (`FilterRules-Mac`) or saved search (`QuickSearch-Mac`).
  - Inside `Login-Mac`: Return advances `Username` -> `Password` -> submits login.
  - Inside `ReportForm-Mac`: `⌘↩` triggers `Send Report`, `Esc` closes.
  - *(Phase 27 adds reader keyboard paging `←`/`→`/`Space`/`Esc`/`⌘W`/`⌃⌘F` and menu bar `⌘1`..`⌘4` / gallery commands.)*
- **VoiceOver & System Semantics:**
  - Sidebar lists (`Home-Mac`, `Settings-Mac`) expose single-selection list semantics, collapsible section headers (`Browse`, `Library`), and labeled toolbar controls (`Hide Sidebar`, `Reload`, `Show Inspector`, `Share`, `More`).
  - Form sections inside `Settings` read section headers, switch labels/states, Finder reveal buttons (`Show in Finder` / `Open in Files`), and error environment values (`Device: Mac`).
  - `CommentsView` inside the `339 pt` trailing inspector exposes each comment row's moderation accessibility actions, VoiceOver focus updates on Block/Show, and `CommentComposer` input + edit cancel + send button.
  - `QuitConfirmation` native alert reads clear title/explanation and `"Pause & Quit"` / `"Cancel"` choices cleanly to VoiceOver.
