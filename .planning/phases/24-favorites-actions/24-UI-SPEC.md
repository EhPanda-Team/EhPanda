---
phase: 24
slug: favorites-actions
status: ready
design_file: "../ehpanda-design/app/ehpanda-app.pen"
design_updated: "2026-12-19"
design_state: "Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, and live textSize updates)"
design_coverage: complete
shadcn_initialized: false
preset: none
created: 2026-12-19
updated: 2026-12-19
---

# Phase 24 - UI Design Contract

> Design index and interaction, pointer, keyboard, and accessibility contract for Phase 24 Favorites Actions (`FAV-01` to `FAV-11`), aligned with `24-CONTEXT.md` and `../ehpanda-design/app/ehpanda-app.pen`.
>
> This document is an index into the primary `.pen` design, not a second design. It carries no design token values (no raw colors or point measurements): read tokens, sizing, and visual styling directly from `../ehpanda-design/app/ehpanda-app.pen` via `pen-mcp`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md`, and the existing SwiftUI components in `AppPackage/Sources/`.

---

## Design Index (Primary `.pen` Design)

Recorded from the **Primary design (.pen)** table in `../ehpanda-design/app/STATUS.md`:

| Field | Value |
| --- | --- |
| Primary design file | `../ehpanda-design/app/ehpanda-app.pen` |
| Updated | `2026-12-19` |
| Revision note (State) | `Complete (Phase 22, Phase 23, Phase 24 Favorites Actions, and live textSize updates)` |
| Reference docs | `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md` |

### New Phase 24 Boards (10 Board Stems)

| Section | Board Stem | Scope |
| --- | --- | --- |
| 03. Front Page | `FrontPage-ContextMenu-iPhone` | Signed-in non-favorite list row lifted with unified `GalleryList` context menu (`Read` + `Add to Favorites` 10-category cascading submenu) |
| 03. Front Page | `FrontPage-Grid-ContextMenu-iPad` | Signed-in non-favorite grid cell lifted in padded rounded card preview with unified `GalleryList` context menu on iPad |
| 09. Favorites | `Favorites-ContextMenu-iPhone` | Signed-in favorite list row lifted with unified `GalleryList` context menu (`Read` + `Change Category` 10-category submenu with current category checked and disabled + destructive `Remove from Favorites`) |
| 09. Favorites | `Favorites-Grid-ContextMenu-iPhone` | Signed-in favorite grid cell lifted in padded rounded card preview with unified `GalleryList` context menu |
| 09. Favorites | `Favorites-ContextMenu-States` | Light and Dark specimens of all shared `GalleryList` menu states (signed-in non-favorite, signed-in favorite, signed-out `Read` only, open `Add to Favorites` submenu, open `Change Category` submenu) |
| 09. Favorites | `Favorites-CategoryPicker-iPhone` | Shared `FavoriteCategoryPickerSheet` native sheet presented for VoiceOver Actions rotor category selection |
| 10. Downloads | `Downloads-ContextMenu-iPhone` | Signed-in finished download list row showing `DownloadBadgeLabel` and `GalleryFavoriteHeart` lifted with the 5-section context menu (`Detail`, `Read` / `Download Status`, `Move to` / Favorites section / `Delete`; empty queue section omitted) |
| 10. Downloads | `Downloads-Grid-ContextMenu-iPad` | Signed-in Downloads grid cell lifted in padded rounded card preview (`Detail` and `Read` omitted; `Download Status`, `Move to`, Favorites section, `Delete`) |
| 13. Gallery Detail | `GalleryDetail-FavoriteMenu-iPhone` | Favorited gallery header with filled heart's anchored 10-category pull-down `Menu` open (no backdrop dimming, current category checked) on iPhone |
| 13. Gallery Detail | `GalleryDetail-FavoriteMenu-iPad` | Favorited gallery header with filled heart's anchored 10-category pull-down `Menu` open inside the iPad gallery form sheet |

### Affected Sections, Existing Boards, and Behavior Files (12 Updated Behavior Files)

| Section | Behavior File | Existing Affected Boards (Screens, macOS, visionOS) | Code Area |
| --- | --- | --- | --- |
| 02. Home | `../ehpanda-design/app/behavior/02-home.md` | `Home-iPhone`, `Home-iPad`, `Home-Mac`, `Home-Vision` (explicit scope exclusion of non-list cards) | `AppPackage/Sources/HomeFeature/` |
| 03. Front Page | `../ehpanda-design/app/behavior/03-front-page.md` | `FrontPage-iPhone`, `FrontPage-Grid-iPhone`, `FrontPage-iPad`, `FrontPage-Grid-iPad`, `FrontPage-Mac`, `Home-Vision` (canonical shared `GalleryList` contract) | `AppPackage/Sources/HomeFeature/`, `AppPackage/Sources/GalleryListComponents/GalleryList.swift` |
| 04. Popular | `../ehpanda-design/app/behavior/04-popular.md` | `Popular-iPhone`, `Popular-Grid-iPhone`, `Popular-iPad`, `Popular-Grid-iPad`, `Popular-Mac`, `Browse-Vision` | `AppPackage/Sources/HomeFeature/` |
| 05. Watched | `../ehpanda-design/app/behavior/05-watched.md` | `Watched-iPhone`, `Watched-Grid-iPhone`, `Watched-iPad`, `Watched-Grid-iPad`, `Watched-Mac`, `Browse-Vision` | `AppPackage/Sources/HomeFeature/` |
| 06. Toplists | `../ehpanda-design/app/behavior/06-toplists.md` | `Toplists-iPhone`, `Toplists-Grid-iPhone`, `Toplists-iPad`, `Toplists-Grid-iPad`, `Toplists-Mac`, `Browse-Vision` | `AppPackage/Sources/HomeFeature/` |
| 07. History | `../ehpanda-design/app/behavior/07-history.md` | `History-iPhone`, `History-Grid-iPhone`, `History-iPad`, `History-Grid-iPad`, `History-Mac`, `Browse-Vision` | `AppPackage/Sources/HomeFeature/` |
| 09. Favorites | `../ehpanda-design/app/behavior/09-favorites.md` | `Favorites-iPhone`, `Favorites-Grid-iPhone`, `Favorites-Empty-iPhone`, `Favorites-SignedOut-iPhone`, `Favorites-CategoryMenu-iPhone`, `Favorites-iPad`, `Favorites-Grid-iPad`, `Library-Mac`, `Library-Vision` | `AppPackage/Sources/FavoritesFeature/`, `AppPackage/Sources/GalleryListComponents/Cells/` |
| 10. Downloads | `../ehpanda-design/app/behavior/10-downloads.md` | `Downloads-List-iPhone`, `Downloads-Grid-iPhone`, `Downloads-ActiveFailed-iPhone`, `Downloads-List-iPad`, `Downloads-Mac`, `Library-Vision` | `AppPackage/Sources/DownloadsFeature/` |
| 11. Search | `../ehpanda-design/app/behavior/11-search.md` | `Search-iPhone`, `Search-iPad` (explicit exclusion of Recently Viewed `GalleryHistoryCell`); `SearchResults-iPhone`, `SearchResults-Grid-iPhone`, `SearchResults-iPad`, `SearchResults-Grid-iPad`, `SearchResults-Mac`, `Search-Vision` | `AppPackage/Sources/SearchFeature/` |
| 13. Gallery Detail | `../ehpanda-design/app/behavior/13-gallery-detail.md` | `GalleryDetail-iPhone`, `GalleryDetail-Favorited-iPhone`, `GalleryDetail-iPad`, `GalleryDetail-Mac`, `GalleryDetail-Vision` | `AppPackage/Sources/DetailFeature/` |
| 14. Gallery Pages | `../ehpanda-design/app/behavior/14-gallery-pages.md` | `DetailSearch-iPhone`, `DetailSearch-Grid-iPhone`, `DetailSearch-Grid-iPad`, `DetailSearch-Mac`, `GalleryDetail-Vision` | `AppPackage/Sources/DetailFeature/` |
| 20. App-Wide | `../ehpanda-design/app/behavior/20-app-wide.md` | `Toast-States`, `ErrorInfo-iPhone`, `ErrorInfo-iPad`, `ErrorInfo-Mac`, `FirstLaunch-Vision` | `AppPackage/Sources/AppComponents/`, `AppPackage/Sources/SystemNotification/` |

### Relevant Reusable Components

- Product components (see `../ehpanda-design/app/STATUS.md` Components section): `HeaderSection`, `GalleryDetailCell`, `GalleryThumbnailCell`, `GalleryFavoriteHeart`, `DownloadBadgeLabel`, `ToastMessageView`, `ErrorInfoView`.
- System components (see `../ehpanda-design/app/kit-mapping.md`): `Menu`, `ContextMenu`, `Sheet`, `List`, `Button`, `NavigationBar`, `ScrollEdgeEffect`.

---

## Surface and Component Contract

### 1. Gallery Detail Filled-Heart Category Menu (`FAV-01` to `FAV-03`, `FAV-07`, `FAV-08`, `FAV-10`)

- **Unfavorited state (`heart`):** Native pull-down `Menu` listing all 10 favorite categories in slot order (`0...9`, user's custom site names falling back to `"Favorites N"`), plain text with no checkmark, icons, or slot-color dots. Plain tap opens the menu; choosing a category adds the gallery to that category.
- **Favorited state (`heart.fill`):** Native `Menu(..., primaryAction:)` preserving the exact existing circular Liquid Glass button geometry and slot tint (`--favorite-slot-*` or `--tint` fallback as defined in `app/ehpanda-app.pen` and `HeaderSection`).
  - Plain tap triggers `primaryAction` and removes the gallery from favorites immediately with no confirmation dialog.
  - Long press (or live-pointer secondary click) opens the anchored 10-category pull-down menu with no backdrop dimming, listing all 10 plain-text categories (`0...9`) with a leading system checkmark on the current category when known (no checkmark if unknown).
  - Choosing any other category moves the gallery via `POST favorites.php` (`ddact=favN`, preserving favorite note and timestamp).
  - Choosing the currently checked category removes the gallery from favorites immediately with no confirmation dialog.
- **Signed out (`FAV-10`):** Button remains `.disabled(!didLogin)`; neither tap, long press, nor secondary click opens a menu.
- **Pending and failure (`FAV-08`):** No optimistic state switch; the heart holds its previous filled/unfilled state and slot tint until the site confirms, and duplicate triggers for the same gallery are gated while in flight. Success updates heart tint and session-scoped `@Shared(.favoriteMarks)` with the success haptic. Failure leaves state unchanged, attempts once, plays the error haptic, and shows the persistent diagnostic error toast (Section 6 below).

### 2. Unified `GalleryList` Row and Grid Context Menus (`FAV-04` to `FAV-06`, `FAV-08` to `FAV-10`)

Applies identically to list rows (`GalleryDetailCell`) and grid cells (`GalleryThumbnailCell`) across all 8 `GalleryList` screens: **Front Page** (`03`), **Popular** (`04`), **Watched** (`05`), **Toplists** (`06`), **History** (`07`), **Favorites** (`09`), **Search Results** (`11`), and **Detail Search** (`14`).

- **Menu sections (exact order, no section headers):**
  1. `Read` (`book.fill`), when the list provides a read action. No redundant `Details` item (tapping the cell opens Detail).
  2. Separated Favorites section (shown **only when signed in**; omitted completely with no divider and no disabled items when signed out; if neither `Read` nor signed-in Favorites actions exist, omit `.contextMenu` completely):
     - **Not favorited:** `Add to Favorites` (`heart`), inline cascading `Menu` listing all 10 favorite categories (`0...9`, plain text, no checkmark, icons, or slot-color dots).
     - **Favorited:** `Change Category` (`heart.fill`), inline cascading `Menu` listing all 10 favorite categories (`0...9`, plain text) with a leading system checkmark on the current category when known and the checked current category **disabled** (a no-op, never removing from favorites; if current category is unknown, no checkmark and all 10 enabled). Directly below it: `Remove from Favorites` (`heart.slash`, destructive role), removing immediately with no confirmation dialog.
- **Lifted preview:** List rows use the system inset-grouped row lift; grid cells lift `GalleryThumbnailCell` inside a padded rounded card preview on `.background` at the measured cell width (matching Downloads grid cells, per `FrontPage-Grid-ContextMenu-iPad`, `Favorites-Grid-ContextMenu-iPhone`, and `Downloads-Grid-ContextMenu-iPad`).
- **Row-state operation (`FAV-06`):** All row/grid favorites actions execute directly from row identity without loading the gallery detail page, so expunged or unloadable galleries remain removable and movable.
- **Pending and failure (`FAV-08`):** No optimistic state switch; duplicate triggers for the same gallery are gated while in flight; success updates `@Shared(.favoriteMarks)` and plays the success haptic; failure leaves state unchanged, attempts once, plays the error haptic, and shows the persistent diagnostic error toast.

### 3. Downloads List and Grid Context Menus (`FAV-04` to `FAV-06`, `FAV-08`, `FAV-10`)

Applies to `Downloads` list rows (`GalleryDetailCell`) and grid cells (`GalleryThumbnailCell`) per `10-downloads.md`, `Downloads-ContextMenu-iPhone`, and `Downloads-Grid-ContextMenu-iPad`:

- **Row swipe actions (list only):** Unchanged. Favorites actions live in the context menu and VoiceOver Actions rotor, not in row swipe actions.
- **Context menu sections (exact order, no section headers; any empty section omitted with no gap and no doubled divider):**
  1. `Detail` (`info.circle`), `Read` (`book.fill`) (list rows only; omitted on grid cells).
  2. `Download Status` (`list.bullet.rectangle.portrait`), `Move to` (`folder`, inline cascading submenu of other local download folders when movable; shortened from `"Move to Folder"`).
  3. Queue section (omitted when empty): `Update` (`arrow.trianglehead.2.clockwise.rotate.90`), `Pause` (`pause.fill`) or `Resume` (`play.fill`), `Download Now` (`arrow.down.circle`), `Download Next` (`text.line.first.and.arrowtriangle.forward`), `Reorder` (`arrow.up.arrow.down`, submenu: `Move Up`, `Move Down`, `Download Last`).
  4. Favorites section (shown **only when signed in**; flat one-level section with no `"Favorites"` wrapper submenu; omitted completely when signed out):
     - **Not favorited:** `Add to Favorites` (`heart`, inline cascading 10-category submenu, plain text, no checkmark).
     - **Favorited:** `Change Category` (`heart.fill`, inline cascading 10-category submenu with leading system checkmark on current category when known and checked current category disabled; or no checkmark and all 10 enabled when unknown) and `Remove from Favorites` (`heart.slash`, destructive role, immediate removal with no confirmation).
  5. `Delete` (`trash`, destructive role, opens Delete Download confirmation dialog).
- **Lifted preview:** Grid cells use the padded rounded card preview matching `Downloads-Grid-ContextMenu-iPad`.

### 4. Shared VoiceOver Category Picker Sheet (`FavoriteCategoryPickerSheet`)

Specified by `Favorites-CategoryPicker-iPhone`, `03-front-page.md`, `09-favorites.md`, `10-downloads.md`, `13-gallery-detail.md`, and `14-gallery-pages.md`:

- **Trigger:** Presented when VoiceOver activates `Add to Favorites` or `Change Category` from a `GalleryList` or `Downloads` row/grid Actions rotor, or activates `"Change Favorite Category"` on the Gallery Detail filled heart (because VoiceOver custom actions cannot expand a nested cascading `Menu`).
- **Container:** Native `.sheet` holding a `NavigationStack` with `.inline` navigation title `"Choose Favorite Category"`, leading `Button(role: .close)` (`xmark`, `.cancellationAction`), soft top scroll edge effect (`.platformScrollEdgeEffect(.soft, for: .top)`), `.presentationDetents([.medium, .large])` on iPhone, centered form sheet on iPad, and stacked over the iPad gallery sheet when triggered from Gallery Detail or Detail Search.
- **Content:** One inset-grouped `List` of the 10 plain-text favorite categories (`0...9`, user's custom site names falling back to `"Favorites N"`).
- **Selection mode behavior:**
  - From `Add to Favorites` (or when current category is unknown): no checkmark, all 10 rows enabled.
  - From row/grid `Change Category`: trailing tint checkmark on the current category, `.isSelected` trait, and disabled (no-op).
  - From Gallery Detail filled heart (`"Change Favorite Category"`): trailing tint checkmark on the current category with `.isSelected` trait, **kept enabled** so activating it removes the gallery from favorites while activating any other category moves it.

### 5. Session-Scoped Favorite Indicators and Favorites List Membership Updates (`FAV-08`, `FAV-09`)

- **`GalleryFavoriteHeart` on History and Downloads (`07-history.md`, `09-favorites.md`, `10-downloads.md`):** Both list rows and grid cells show `GalleryFavoriteHeart` (`heart.fill` in secondary label color, matching Favorites list/grid placement alongside the page count or `DownloadBadgeLabel`) whenever session-scoped `@Shared(.favoriteMarks)` knows the gallery is favorited, updating immediately after any favorites action. Cleared on app launch and sign-out; never persisted on `GalleryHistoryEntry` or `DownloadManifest`.
- **Favorites screen live membership updates (`09-favorites.md`):**
  - After server confirmation of `Remove from Favorites`, remove the gallery from the current list/grid and all cached categories (showing `Favorites-Empty-iPhone` when the last row leaves and no more pages remain).
  - After server confirmation of `Change Category`, remove the gallery from a specific category (`0...9`) while keeping it in `All` (`-1`) and invalidating the target category cache.
  - Animate membership removal with `.default` (instant with no animation under Reduce Motion).

### 6. Failed-Action Persistent Diagnostic Error Toast (`FAV-08`)

Specified by `20-app-wide.md`, `Toast-States`, `ErrorInfo-iPhone`, and `ErrorInfo-iPad`:

- Failed `Add to Favorites`, `Change Category`, or `Remove from Favorites` on any surface presents the standard persistent diagnostic `ToastMessageView` (`autoHide: false` with `ErrorInfo`) using an action-specific bold title (`"Couldn't Add to Favorites"`, `"Couldn't Change Category"`, or `"Couldn't Remove from Favorites"`) and the error reason underneath.
- Plays the `.error` haptic, announces via VoiceOver, stays until dismissed (downward flick) or replaced, and taps through to `ErrorInfoView`.
- When triggered from Gallery Detail or Detail Search inside the iPad gallery sheet, both the toast and `ErrorInfoView` present over the gallery sheet.

### 7. Explicit Scope Exclusions

- **Home Root (`02-home.md`):** Non-list cards and sections (`CardSlideSection`, `HomeFrontPageCell`, `GalleryRankingCell`) do **not** carry favorites context menus.
- **Search Root (`11-search.md`):** Horizontal Recently Viewed strip (`GalleryHistoryCell`) does **not** carry favorites context menus.
- **Downloads Swipe Actions (`10-downloads.md`):** Row swipe actions do **not** add favorites actions.

---

## Copywriting and Localization Reference

Shared favorites UI copy lives in `Resources` across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) with zero em dashes (U+2014). Symbols use `SFSafeSymbols` (`systemSymbol:`).

| Element | English Copy | SF Symbol |
| --- | --- | --- |
| Add to Favorites action / menu / VoiceOver unfilled heart | `Add to Favorites` | `heart` |
| Change Category row/grid submenu & VoiceOver action | `Change Category` | `heart.fill` |
| Remove from Favorites action / VoiceOver filled heart | `Remove from Favorites` | `heart.slash` (menu) / `heart.fill` (detail header) |
| Downloads local folder submenu (shortened for disambiguation) | `Move to` | `folder` |
| Gallery Detail filled-heart VoiceOver custom action | `Change Favorite Category` | N/A |
| VoiceOver category picker sheet title | `Choose Favorite Category` | N/A |
| Row/grid favorite indicator VoiceOver label | `Favorited` | `heart.fill` (`GalleryFavoriteHeart`) |
| Failed Add error toast title | `Couldn't Add to Favorites` | Standard error toast (`20-app-wide.md`) |
| Failed Change Category error toast title | `Couldn't Change Category` | Standard error toast (`20-app-wide.md`) |
| Failed Remove error toast title | `Couldn't Remove from Favorites` | Standard error toast (`20-app-wide.md`) |

---

## Pointer, Keyboard, and Accessibility Contract

### Live Hover Input Rule

Hover availability MUST be judged from live input present right now, never from device type, idiom, screen size, or user agent. An iPhone or iPad with a connected trackpad or mouse can hover; Vision Pro hovers with eyes and hands alone. Any hover effect, or any hint shown only when hover is unavailable, MUST follow live input capability and react when input changes.

### Pointer and Secondary Click (iOS, iPadOS, macOS, visionOS)

| Surface | iOS and iPadOS (Live Pointer Input) | macOS (`*-Mac` Proposals) | visionOS (`*-Vision` Proposals) |
| --- | --- | --- | --- |
| Gallery Detail favorite heart (`13-gallery-detail.md`) | Visible heart uses `.interactiveHover(.highlight, in: .circle)` (hover disabled on hidden sibling); default pointer style; primary click on unfilled heart opens 10-category menu; primary click on filled heart runs `primaryAction` (removes immediately); secondary click on filled heart opens anchored 10-category menu at button; no drag | Primary click on filled heart removes immediately; secondary click, Control-click, or click-and-hold opens 10-category pull-down menu (current category checked); no drag | Eye gaze highlights circular button; pinch removes immediately; pinch-and-hold or indirect secondary click opens 10-category menu (current category checked) |
| `GalleryList` rows and grids (all 8 screens: `03` to `07`, `09`, `11`, `14`) | List rows use `.cellRowHover()`; grid cells use `.interactiveHover(.lift)` with `GalleryThumbnailCell`'s rounded-rect shape; default pointer style; primary click opens Detail (cover click opens Read); secondary click opens unified context menu at pointer (lifted card preview on grid); hovering `Add to Favorites` or `Change Category` expands cascading submenu; no drag | Grid-only layout; secondary click or Control-click opens unified context menu at pointer; hovering `Add to Favorites` or `Change Category` expands 10-category submenu; no drag | Grid-only layout; pinch-and-hold or indirect secondary click opens unified context menu (`Read` + signed-in Favorites submenus) |
| `Downloads` rows and grids (`10-downloads.md`) | List rows use `.cellRowHover()`; grid cells use `.interactiveHover(.lift)` with `GalleryThumbnailCell`'s rounded-rect shape; default pointer style; secondary click opens 5-section context menu at pointer (lifted card preview on grid); hovering `Move to`, `Reorder`, `Add to Favorites`, or `Change Category` expands cascading submenu; no drag | Grid-only layout; secondary click or Control-click opens context menu at pointer (`Download Status`, `Move to`, queue actions, signed-in Favorites actions, `Delete`); hovering submenus expands them; no drag | Grid-only layout (`Library-Vision`); pinch-and-hold or indirect secondary click opens Downloads context menu matching `Downloads-Mac` |
| `DetailSearch` inside iPad gallery sheet (`14-gallery-pages.md`) | Follows shared `GalleryList` pointer rules above; sheet resize adds no hover effect, pointer style, secondary-click menu, or drag of its own | Follows `FrontPage-Mac` / `DetailSearch-Mac` grid pointer rules | Follows `GalleryDetail-Vision` grid pointer rules |

### Keyboard, Shortcuts, Menu Commands, Default/Cancel Actions, and Focus Order

- **Keyboard shortcuts and menu-bar commands:** None assigned to favorites actions on iOS, iPadOS, macOS, or visionOS.
- **Gallery Detail (`13-gallery-detail.md`):**
  - Focus order (Full Keyboard Access / keyboard navigation): visits title, favorite button (in header order after Download and before Read), and each tag chip.
  - Default action: `Space` or `Return` runs the favorite button's primary action (opening 10-category menu on unfilled heart; removing immediately on filled heart).
  - Contextual menu: system contextual-menu command (iPadOS/iOS Full Keyboard Access and macOS) opens the anchored 10-category menu on the filled heart.
  - Inside open menus: arrow keys move through items, `Return` activates, `Escape` cancels without change.
- **`GalleryList` and `Downloads` (`03-front-page.md`, `10-downloads.md`, `14-gallery-pages.md`):**
  - Focus order: `Tab` and arrow keys move through each list row or grid cell.
  - Default action: `Space` or `Return` opens Detail.
  - Contextual menu: Full Keyboard Access contextual-menu command opens the row/grid context menu; arrow keys navigate items and cascading submenus; `Return` activates; `Escape` cancels.
- **`FavoriteCategoryPickerSheet` (`09-favorites.md`):**
  - Focus order: `Tab` and arrow keys move through the leading Close button and all 10 category rows (`0...9`).
  - Default action: `Space` or `Return` activates an enabled category row.
  - Cancel action: Close (`Button(role: .close)` / `.cancellationAction`) and `Escape` dismiss without change.
- **`ErrorInfoView` (`20-app-wide.md`):** Close button (`xmark`, `.cancellationAction`, `Escape` on macOS) dismisses the sheet.

### VoiceOver Labels, Values, Traits, Actions, and Focus Restoration

- **Gallery Detail favorite heart (`13-gallery-detail.md`):**
  - Unfilled heart: label `"Add to Favorites"`; double-tap opens the 10-category menu.
  - Filled heart: label `"Remove from Favorites"`, `.isSelected` trait, `.accessibilityValue` set to current category name when known (omitted if unknown); double-tap removes immediately.
  - Custom accessibility action on filled heart: `"Change Favorite Category"` presents `FavoriteCategoryPickerSheet` (current category checked with trailing tint checkmark + `.isSelected`, kept enabled so activating removes and activating any other category moves).
  - Focus restoration: dismissing `FavoriteCategoryPickerSheet` restores VoiceOver focus to the favorite button.
- **`GalleryList` cells (all 8 screens: `03-front-page.md`, `09-favorites.md`):**
  - Each cell is one button labelled by its cell; `GalleryFavoriteHeart` reads `"Favorited"`.
  - One shared builder drives `.contextMenu` and `.accessibilityActions` so VoiceOver Actions rotor order matches menu order: `Read`, then signed-in `Add to Favorites`, or `Change Category` and `Remove from Favorites` (Favorites actions omitted when signed out).
  - Invoking `Add to Favorites` or `Change Category` from the Actions rotor presents `FavoriteCategoryPickerSheet` (for `Change Category`, current category has trailing tint checkmark + `.isSelected` and is disabled; if unknown or opened from `Add to Favorites`, no checkmark and all 10 enabled).
  - Focus restoration: dismissing `FavoriteCategoryPickerSheet` restores VoiceOver focus to the originating cell, except when removing or moving removes the row from `Favorites` (`09-favorites.md`), in which case focus moves to the next remaining gallery, or to the previous gallery if the removed gallery was last, or to the empty state / navigation bar if the category is now empty.
- **`Downloads` cells (`10-downloads.md`):**
  - Row reads gallery metadata, `GalleryFavoriteHeart` (`"Favorited"`) when known favorited, and download state.
  - List layout: swipe actions surface as native accessibility actions alongside queue operations and signed-in Favorites actions (`Add to Favorites`, or `Change Category` and `Remove from Favorites`, ordered before `Delete`; omitted when signed out).
  - Grid layout: Actions rotor order is `Read`, `Download Status`, `Move`, `Update`, `Pause` or `Resume`, queue operations, signed-in Favorites actions, and `Delete` last.
  - Invoking `Add to Favorites` or `Change Category` presents `FavoriteCategoryPickerSheet`, returning focus to `rowFocus` on dismiss.
- **Persistent error toast (`20-app-wide.md`):** Announced by VoiceOver when it appears, exposed as one accessibility element read after screen content, and activates `ErrorInfoView` on tap (over the iPad gallery sheet when raised from Gallery Detail or Detail Search).

### Voice Control Names

- **Gallery Detail (`13-gallery-detail.md`):** `"Add to Favorites"` (unfilled heart), `"Remove from Favorites"` (filled heart), and visible category names inside the open menu.
- **`GalleryList` (`03-front-page.md`):** `"Read"`, `"Add to Favorites"`, `"Change Category"`, `"Remove from Favorites"`, and each favorite category name.
- **`Downloads` (`10-downloads.md`):** `"Move to"` (`folder`), `"Change Category"` (`heart.fill`), `"Move"` (swipe), `"Add to Favorites"`, `"Remove from Favorites"`, and `"Delete"` maintain distinct spoken names so local download folders and remote favorites categories never collide.

### Dynamic Type (AX1 to AX5), Reduce Motion, and Contrast

- **Dynamic Type (AX1 to AX5):**
  - Gallery Detail favorite button scales with `@ScaledMetric(relativeTo: .callout)`.
  - System pull-down menus (Gallery Detail) and context menus (`GalleryList`, `Downloads`) follow native system menu sizing: they widen, wrap long custom category and folder names, drop row symbols at accessibility sizes, and cap height with internal vertical scrolling when taller than available room (including inside the iPad form sheet and at AX1 to AX5).
  - `FavoriteCategoryPickerSheet` rows wrap freely at `.body` with system accessible minimum target height and scroll vertically inside the sheet.
- **Reduce Motion:**
  - Gallery Detail switches heart filled/unfilled state and slot tint immediately with no animation.
  - `GalleryList`, `Favorites`, and `Downloads` drop heart state transitions and list/grid membership removal animations (rows remove immediately with no animation).
  - Failed-action error toast switches its entrance to the system Reduce Motion fade specified in `20-app-wide.md`.
- **Contrast and non-color state cues:**
  - All menus, checkmarks, destructive labels, hearts, and sheets rely on system semantic tokens meeting WCAG 2.2 AA contrast across Light, Dark, and Increase Contrast appearances.
  - Color never carries state alone: outline (`heart`) vs filled (`heart.fill`) heart shapes, leading/trailing checkmarks, `heart.slash` plus destructive label, `folder` + `"Move to"` vs `heart.fill` + `"Change Category"`, and VoiceOver traits/values distinguish every state.

---

## Checker Sign-Off

- [x] Primary `.pen` design (`../ehpanda-design/app/ehpanda-app.pen`, Updated `2026-12-19`) covers all UI-facing Phase 24 requirements (`FAV-01` to `FAV-06`, `FAV-08` to `FAV-10`) across all 10 new boards and affected existing boards
- [x] All 12 updated behavior files (`02`, `03`, `04`, `05`, `06`, `07`, `09`, `10`, `11`, `13`, `14`, `20`) verified complete for pointer, keyboard, VoiceOver, Voice Control, Dynamic Type (AX1 to AX5), Reduce Motion, and contrast across iOS, iPadOS, macOS, and visionOS
- [x] Live hover input rule explicitly documented (no device/idiom/screen-size gating)
- [x] Zero token values, zero git commit hashes, and zero hygiene/privacy violations

**Approval:** ready
