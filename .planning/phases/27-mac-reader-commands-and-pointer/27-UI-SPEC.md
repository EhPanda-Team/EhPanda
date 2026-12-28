---
phase: "27"
slug: mac-reader-commands-and-pointer
title: "macOS Reader, Commands & Pointer"
status: blocked
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2026-12-28"
design_coverage: incomplete
platforms: "macOS"
created: "2026-12-28"
---

# Phase 27 - UI Design Contract

## UI-SPEC BLOCKED

Phase 27 (`MAC-06`, `MAC-07`, `MAC-08`, `MAC-09`, `MAC-11`, `MAC-16`) cannot proceed to UI planning against `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2026-12-28` in `../ehpanda-design/app/STATUS.md`). While several macOS boards and behavior sections exist from the 2026-12-28 design update, critical boards, behavior specs, menu bar commands, save-panel flows, swipe-action parity items, and macOS pointer/keyboard/accessibility lines required by Phase 27 are missing or unreferenced in `../ehpanda-design/app/behavior/`.

A separate designer session in `../ehpanda-design` (following `docs/designer.md`) must update `app/ehpanda-app.pen`, the affected `app/behavior/*.md` files (plus `app/kit-mapping.md` where noted), and `app/STATUS.md` before Phase 27 UI planning proceeds.

---

## 1. Current Design Coverage Index (`Updated: 2026-12-28`)

No raw token values are copied into this index; visual geometry, materials, colors, and typography live in `../ehpanda-design/app/ehpanda-app.pen` and `../ehpanda-design/app/README.md` (`mac` scope).

| Requirement | Existing Boards (`ehpanda-app.pen`) | Existing Behavior Docs (`../ehpanda-design/app/behavior/`) | Coverage Status |
|---|---|---|---|
| `MAC-06` (Resizable macOS reader, pinch zoom, paged/dual/vertical modes, stage 1 in-window vs window) | `Reader-Mac`, `Reader-InWindow-Mac` (Section 17, `macOS`) | `17-reader.md` (`Reader-Mac` only) | **Blocked** (`Reader-InWindow-Mac` unreferenced in `17-reader.md`; pinch zoom, paged/vertical modes, and macOS pointer/context-menu specs missing) |
| `MAC-07` (Keyboard paging `←`/`→`/`Space`, `Esc`/`⌘W` close, `⌃⌘F` full screen) | `Reader-Mac`, `Reader-InWindow-Mac` | `17-reader.md` (`Reader-Mac`) | **Blocked** (Window `←`/`→`/`Space`/`⌘W`/`Esc`/`⌃⌘F` covered on `Reader-Mac`; `Reader-InWindow-Mac` `⌘W`/`Esc`/`⌃⌘F` scoping, vertical Up/Down, and backward Space missing) |
| `MAC-08` (Menu bar commands & shortcuts: `⌘1`–`⌘4`, Reload, current-gallery Download/Favorite/Open in Browser/Copy Link, Open Gallery From Clipboard; Check for Updates deferred to Phase 32) | None | Partial (`02-home.md` & `11-search.md` mention `⌘R` / `⌘F` locally; no menu bar spec exists) | **Blocked** (Menu bar structure, `⌘1`–`⌘4` mapping, shortcuts, enablement, and clipboard/gallery command behavior completely missing) |
| `MAC-09` (Mouse equivalents of every iOS swipe action via secondary-click menu or visible button) | `Downloads-Mac`, `Torrents-Mac`, `BlockedUsers-Mac`, `FilterRules-Mac`, `MyTags-Mac`, `Comments-Mac`, `QuickSearch-Mac`, `FolderManager-Mac` | `10-downloads.md`, `12-quick-search.md`, `14-gallery-pages.md`, `15-comments.md`, `19-settings-pages.md`, `21-my-tags.md` | **Blocked** (Covered on Downloads, Torrents, Blocked Users, Filter Rules, My Tags; missing on Comments own-comment Edit, Quick Search Edit Saved Search, and Folder Manager rename/delete) |
| `MAC-11` (Save page image via macOS save panel, no Photos entitlement) | None | None (`17-reader.md` iOS `Reader-Menus-States` only; omitted from `Reader-Mac`) | **Blocked** (Reader page context menu, Save / Save Original save panel flow, filename/extension, and feedback missing on macOS) |
| `MAC-16` (macOS unit & UI test plans; pixel baseline stays iOS/iPadOS only) | N/A | N/A | **Ready** (Non-visual test infrastructure; carries over `AppToolsTests`, `AppComponentsTests`, `FirstLineCapMetricsTests`, `PlatformImageTests`, and macOS `QuickSearchListEditingTests`) |

---

## 2. Exact Gaps to Close Before Unblocking

### Gap 1: `Reader-InWindow-Mac` Undocumented (`MAC-06`, `MAC-07`)

`Reader-InWindow-Mac` exists in `../ehpanda-design/app/ehpanda-app.pen` (`1280 x 800`) and is listed in `../ehpanda-design/app/STATUS.md` (Section 17, `macOS`), and `scripts/check-pen.py` currently fails with:
`[ERROR] behavior-stem-ref (app/behavior/17-reader.md): Section 17 (Reader) board stem 'Reader-InWindow-Mac' is not referenced in behavior doc.`

Because `MAC-06` Stage 1 presents the reader over the main window before any separate-window spike, `../ehpanda-design/app/behavior/17-reader.md` must document `Reader-InWindow-Mac`:

- **Presentation scope over main window:** Whether the in-window reader covers the entire main window (over the sidebar and toolbar, hiding or covering sidebar chrome) or only the detail/content column, and how `ReadingToolbar` / the leading Close control / traffic lights sit in that overlay.
- **Close and full-screen behavior (`MAC-07`):** Confirm that `Escape` and `⌘W` close the in-window reader overlay rather than closing the main window while the reader is active, and specify how `View > Enter Full Screen` (`⌃⌘F`) behaves for the in-window reader.
- **Multiple windows vs single overlay:** Clarify transition between `Reader-InWindow-Mac` (Stage 1) and `Reader-Mac` (`WindowGroup(for:)`, Stage 2 if the separate-window spike passes).

### Gap 2: `Reader-Mac` Missing Modes, Trackpad Pinch Zoom & Input/Accessibility Lines (`MAC-06`, `MAC-07`)

`../ehpanda-design/app/behavior/17-reader.md` (`## Reader-Mac`) currently specifies only the two-page spread (`HorizontalImageStack`), `←`/`→`/`Space` paging, `⌘W`/`Esc`/`⌃⌘F`, the top Liquid Glass toolbar (`square.grid.2x2`, `book`, `text.viewfinder`, `gearshape`), the floating bottom thumbnail strip, and basic VoiceOver labels. Missing from `17-reader.md` (and `kit-mapping.md` line 213, which still refers to the retired `ControlPanel` on macOS):

- **Trackpad pinch zoom and pan (`MAC-06`):** Magnification gesture support (`Maximum Zoom`, `Double-Tap Zoom` or double-click zoom behavior), pan/scroll behavior while zoomed, zoom reset on page turn or resize, and how pinch zoom interacts with paged, dual-page, and vertical modes on macOS.
- **Paged (single-page LTR/RTL) and vertical reading modes (`MAC-06`):** Layout and paging behavior in a resizable macOS window when `Dual-Page Mode` is off or `Direction` is `Vertical` (vertical scroll wheel/trackpad vs `←`/`→`/`↑`/`↓`/`Space` keys, whether tap/click side zones turn pages in single-page/dual-page modes, whether `Landscape Page Width` or `Page Spacing` apply on macOS, and how the floating thumbnail strip maps single pages vs spreads).
- **Controls visibility and Live Text on macOS:** Exact auto-hide / pointer-hover / click toggle trigger for the top toolbar and floating thumbnail strip, hover effects and cursor styles on toolbar buttons, thumbnail strip items, and Live Text blocks, plus `Shift+Space` (if supported) or arrow behavior in vertical mode.
- **macOS accessibility and motion lines (`17-reader.md`):** `Input and accessibility (iOS and iPadOS)` covers iOS/iPadOS only. Add macOS lines for Tab/Full Keyboard Access focus order (toolbar buttons, thumbnail strip, page area), VoiceOver navigation order and thumbnail strip labels, Voice Control names (`Thumbnails`, `Dual-Page Mode`, `Live Text`, `Reading Settings`, `Close`), Reduce Motion behavior for the floating toolbar/thumbnail strip and zoom transitions, and contrast guarantees over `--reader-background` and page artwork.

### Gap 3: Menu Bar Commands & Keyboard Shortcuts (`MAC-08`)

No behavior file in `../ehpanda-design/app/behavior/` defines the macOS menu bar structure or `MAC-08` commands (`02-home.md` mentions `⌃⌘S` and `⌘R`, `11-search.md` mentions `⌘F`, `18-settings.md` mentions `⌘,`, and `17-reader.md` mentions `⌃⌘F` and `⌘W`, leaving all other menu bar commands unspecified):

- **Menu bar organization and titles:** Which menus (`File`, `Edit`, `View`, `Navigate`/`Go`, `Gallery`, `Window`) host the phase commands, exact command titles, and menu dividers.
- **Sidebar / tab switching (`⌘1` to `⌘4`):** Which four destinations `Command-1` through `Command-4` select (e.g. `Home`, `Search`, `Favorites`, `Downloads`, or `Home`, `Library` / `Favorites`, `Search`, `Downloads` - the macOS sidebar has `Home`, `Search`, 5 `Browse` items, and 2 `Library` items, so the exact 4-item mapping must be decided in the behavior doc).
- **`Reload` (`⌘R`):** Confirm `⌘R` placement in the menu bar and exact behavior/disabled states across every browse/library view (`Home`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads` scan, `Search Results`, `Detail Search`, `Gallery Detail`).
- **Current-gallery commands (`Download`, `Favorite`, `Open in Browser`, `Copy Link`):**
  - Menu placement, keyboard shortcuts, and disabled states when no gallery is active, when signed out, or while loading.
  - Exact action when invoked from the menu bar: e.g., whether `Download` starts downloading into the default/first folder or opens/prompts when multiple folders exist, and whether `Favorite` toggles favorite status or opens/selects a default category.
  - Success/failure feedback (e.g., `"Copied to Clipboard"` toast on `Copy Link`, error toast on failure).
- **`Open Gallery From Clipboard`:** Menu placement, keyboard shortcut, supported URL handling (pushing `GalleryDetail-Mac` in the main window), and user feedback (toast or alert) when the clipboard does not contain a recognized gallery URL.
- *(Note: `Check for Updates` under `MAC-08` is explicitly deferred to Phase 32 `MACDIST-03` per `.planning/ROADMAP.md`.)*

### Gap 4: Mouse Equivalents for All iOS Swipe Actions (`MAC-09`)

Auditing all nine `.swipeActions` sites in `AppPackage/Sources/` against `../ehpanda-design/app/behavior/`:

- **Already covered in behavior files:**
  - `Downloads` (`10-downloads.md`, `Downloads-Mac`): secondary-click context menu (`Download Status`, `Move to` submenu, queue actions, signed-in Favorites actions, `Delete`).
  - `Torrents` (`14-gallery-pages.md`, `Torrents-Mac`): row context menu (`Download`), plus click to copy magnet link. *(Needs confirmation under Gap 5 on whether `Download` presents a save panel on macOS.)*
  - `Blocked Users` (`19-settings-pages.md`, `BlockedUsers-Mac`): row context menu (`Unblock <name>`).
  - `Filter Rules` (`19-settings-pages.md`, `FilterRules-Mac`): row context menu (`Edit`, `Delete`), plus `Delete`/`Backspace`/`⌘⌫`.
  - `My Tags` (`21-my-tags.md`, `MyTags-Mac`): row context menu (`Remove`).
- **Missing or incomplete in behavior files:**
  1. **Comments own-comment `Edit` (`15-comments.md` -> `Comments-Mac`):** On iOS, `Edit` (`square.and.pencil`) on the user's own comment exists only in trailing `.swipeActions` (own comments hide `…` and show a disabled vote row in the context menu). `Comments-Mac` mentions votes, Report, and Block in `…` and the context menu, and inline editing in `CommentComposer`, without specifying how a macOS mouse user triggers `Edit` on their own comment (e.g., enabled `Edit` in the secondary-click context menu and/or a visible edit button on own comment rows).
  2. **Quick Search `Edit Saved Search` (`12-quick-search.md` -> `QuickSearch-Mac`):** On iOS, trailing `.swipeActions` offer `Delete` and `Edit Saved Search` (`square.and.pencil`). `QuickSearch-Mac` specifies deleting via context menu or `Delete` key and reordering via drag, and omits Edit mode, without specifying how a macOS mouse user opens `Edit Saved Search` (e.g., `Edit` in the row's secondary-click context menu or a visible edit button).
  3. **Folder Manager `Rename Folder` and `Delete` (`14-gallery-pages.md` -> `FolderManager-Mac`, `10-downloads.md` -> `Downloads-Mac`):** On iOS, `FolderManagerView` has trailing `.swipeActions` for `Delete` and `Rename Folder` (`square.and.pencil`). `FolderManager-Mac` only describes the anchored dropdown menu on `GalleryDetail-Mac`'s Download button (`New Folder…`), and neither `FolderManager-Mac` nor `Downloads-Mac` specifies where `Manage Folders` lives on macOS or how a mouse user renames or deletes a download folder (secondary-click context menu or visible row buttons).

### Gap 5: Save Panel on macOS (`MAC-11`)

`../ehpanda-design/app/behavior/17-reader.md` documents `Save` and `Save Original` only in `Reader-Menus-States` (iOS/iPadOS long-press menu) and omits them completely from `Reader-Mac`:

- **Reader page secondary-click context menu on macOS:** Confirm items and order (`Reload`, `Copy`, `Save`, `Save Original` when an original image URL exists, `Share`), disabled states while loading/failed, and how `Share` behaves on macOS (`NSSharingServicePicker` / `ShareLink`).
- **Save panel behavior (`MAC-11`):** Specify that `Save` and `Save Original` open a native macOS save panel (`NSSavePanel` / `.fileExporter`, using existing `com.apple.security.files.user-selected.read-write` entitlement with no Photos entitlement), the default suggested filename and image format extension, cancel behavior, and success/error toast feedback.
- **Torrents `.torrent` download (`14-gallery-pages.md` -> `Torrents-Mac`):** Clarify whether `Download` in `Torrents-Mac` also presents a macOS save panel or a share picker.

---

## 3. Existing macOS Interaction Contract (Already Documented at `2026-12-28`)

The following behavior lines are already defined in `../ehpanda-design/app/behavior/` and carry directly into Phase 27 once the gaps above are closed:

- **Reader keyboard (`17-reader.md`, `Reader-Mac`):** `←` and `→` turn pages (automatically flipped when reading right to left); `Space` advances forward; `Escape`, `⌘W`, and the window close button close the reader; `View > Enter Full Screen` (`⌃⌘F`) toggles full screen and auto-hides the toolbar until the pointer moves to the top edge.
- **Reader toolbar & bottom tray (`17-reader.md`, `Reader-Mac`):** Top leading window controls + floating Liquid Glass title capsule (gallery title + `"Pages X-Y of N"`); trailing circular Liquid Glass buttons (`square.grid.2x2` Thumbnail Strip toggle, `book` Dual-Page Mode, `text.viewfinder` Live Text, `gearshape` Reading Settings sheet); bottom floating Liquid Glass thumbnail tray with spread-grouped thumbnails, accent active border/pill, hairline progress track, and `"Pages X-Y of N"` readout; clicking any thumbnail jumps directly to that spread/page. Touch swipe-to-close and volume-button paging are iOS/iPadOS only and never present on macOS.
- **Existing swipe-action parity (`10-downloads.md`, `14-gallery-pages.md`, `19-settings-pages.md`, `21-my-tags.md`):**
  - `Downloads-Mac`: Secondary click / Control-click opens context menu (`Download Status`, `Move to` folder submenu, queue actions, signed-in Favorites actions, `Delete`); hovering submenus expands them.
  - `Torrents-Mac`: Click copies magnet link; secondary-click context menu holds `Download`.
  - `BlockedUsers-Mac`: Secondary-click context menu holds `"Unblock <name>"` (immediate, no confirmation).
  - `FilterRules-Mac`: Secondary-click context menu holds `"Edit"` and `"Delete"`, plus `Delete`/`Backspace`/`⌘⌫` on a focused row; `⌘N` adds rule.
  - `MyTags-Mac`: Click opens Edit Tag sheet; secondary-click context menu holds `Remove`.
- **VoiceOver (`17-reader.md`, `Reader-Mac`):** Window title reads the gallery title; each page reads its page number; toolbar buttons read `Thumbnails`, `Dual-Page Mode`, `Live Text`, and `Reading Settings`.
