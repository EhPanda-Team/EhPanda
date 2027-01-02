# Phase 33: visionOS App - UI-SPEC Index

**Milestone:** New Platforms & Requested Features
**Phase:** 33 (`VISION-01` through `VISION-09`)
**Design Source:** `../ehpanda-design/app/ehpanda-app.pen`
**Design Updated Date:** `2027-01-01` (from `../ehpanda-design/app/STATUS.md`, Primary design table: Phase 33 visionOS audit and macOS parity updates)
**Design Scope & Rules:** This file is an index into the primary `.pen` design and its section behavior files, not a second design. Zero raw token values are copied here; read visual tokens, spacing, and metrics from `../ehpanda-design/app/ehpanda-app.pen` (via `pen-mcp`) and `../ehpanda-design/app/README.md` / `../ehpanda-design/app/kit-mapping.md`.

---

## 1. Indexed `System (visionOS)` Components & `visionOS` Boards

All Vision Pro boards live on the `visionOS` page and `Components / System (visionOS)` section of `../ehpanda-design/app/ehpanda-app.pen` (drawn at the single dark visionOS glass appearance with `VisionWindow`, `VisionButton`, `VisionFormRow`, `VisionForm`, `VisionSheet`, `VisionReaderOrnament`, and `VisionGalleryInspector`).

| No. | Board / Component | Covered Screens & Figures | Behavior File(s) |
| --- | --- | --- | --- |
| - | `System (visionOS)` | `VisionButton`, `VisionFormRow`, `VisionForm`, `VisionSheet`, `VisionWindow`, `VisionReaderOrnament`, `VisionGalleryInspector` | `../ehpanda-design/app/kit-mapping.md#visionos`, `13-gallery-detail.md#gallerydetail-vision`, `17-reader.md#comments-vision` |
| 01, 20 | `FirstLaunch-Vision` | `01. First Launch (Age Wall)` & `01. First Launch (Analytics)` (two-column Setup Assistant layout on visionOS glass), `01. First Launch (Age Restricted)` (optically centered), `20. Error Info`, `20. New Dawn`, app-wide `Toast` | `01-first-launch.md#firstlaunch-vision`, `20-app-wide.md#firstlaunch-vision` |
| 02-03 | `Home-Vision` | `02. Home`, `03. Front Page` (6-column grid, no layout picker, no trailing inspector) | `02-home.md#home-vision`, `03-front-page.md#home-vision` |
| 04-07 | `Browse-Vision` | `04. Popular`, `05. Watched`, `06. Toplists`, `07. History` (6-column grids, no layout picker, no trailing inspector) | `04-popular.md#browse-vision`, `05-watched.md#browse-vision`, `06-toplists.md#browse-vision`, `07-history.md#browse-vision` |
| 08-10 | `Library-Vision` | `08. Library` (`NavigationSplitView` sidebar + detail), `09. Favorites`, `10. Downloads` (4-column grid beside sidebar / 6-column when collapsed, no layout picker, no trailing inspector, no `Select` multi-select in v1) | `08-library.md#library-vision`, `09-favorites.md#library-vision`, `10-downloads.md#library-vision` |
| 11-12 | `Search-Vision` | `11. Search` (root + pushed `Search (Results)` 6-column grid), `12. Quick Search`, `12. Quick Search (Filters)` (`CategoryView/FiveColumns`), `DateSeek` (`Seek to Date`). (Forward parity drafts on board: `ImageSearchView` / `Image Search` toolbar updates from Phase 29) | `11-search.md#search-vision`, `12-quick-search.md#search-vision` |
| 13-14 | `GalleryDetail-Vision` | `13. Gallery Detail` (Direction A: Ambient Hero Header + 5-button glass action rail + 2-column inset Tags card + 6-column Previews + trailing 4-tab `VisionGalleryInspector` scoped strictly to Gallery Detail), `14. Metadata` (`GalleryInfo`), `14. Previews`, `14. Detail Search` (pushed on active tab stack) | `13-gallery-detail.md#gallerydetail-vision`, `14-gallery-pages.md#gallerydetail-vision` |
| 14 | `GallerySheets-Vision` | `14. Archives` (non-fill `g.circle`/`c.circle` outline symbols, glass platters), `14. Torrents`, `14. Tag Detail`, `14. Folder Manager` (`VisionSheet` overlays) | `14-gallery-pages.md#gallerysheets-vision` |
| 15-17 | `Comments-Vision` | `15. Comments` (pinned bottom `CommentComposer`, no separate Post Comment sheet), `16. Report Form` (`VisionSheet`), `17. Reader` (`VisionReaderOrnament`, no `ControlPanel`, no Live Text translation, no swipe-to-close), `17. Reader (Reading Settings)` figure | `15-comments.md#comments-vision`, `16-report-form.md#comments-vision`, `17-reader.md#comments-vision` |
| 18, 21 | `Settings-Vision` | `18. Settings` (`NavigationSplitView`: `Account`, `General`), `18. Settings (Log In)` (`VisionSheet` + ephemeral Cloudflare `ChallengeWebView`), `21. My Tags` (omits iOS toolbar spacer; forward parity draft: Account Image Limit section from Phase 30) | `18-settings.md#settings-vision`, `21-my-tags.md#settings-vision` |
| 19, 23 | `SettingsPages-Vision` | `19. Appearance`, `19. Downloads`, `19. Reading`, `19. Laboratory`, `19. About` (with `Send Feedback`), `19. App Activity Logs`, `19. Blocked Users`, `19. Filter Rules`, `19. Site Settings` & `19. E-Hentai Settings`, `23. Feedback` (`VisionSheet`) | `19-settings-pages.md#settingspages-vision`, `23-feedback.md#settingspages-vision` |
| 22 | `visionOS parity` | Shared `LoadingView`, `ErrorView` (with `Open in Browser` above `Retry` on My Tags and E-Hentai Settings), `ContentUnavailableView` (empty, not-found, filtered-empty), `NotLoginView`, `UnloadedPage` directly on `VisionWindow` glass | `22-empty-loading-error-states.md#visionos-parity` |

**Forward-Phase Draft Note:** `../ehpanda-design/app/STATUS.md` (`2027-01-01`) includes draft updates for Phase 29 (Image Search) and Phase 30 (Image Limit), which are not yet implemented on `develop`. Phase 33 (`VISION-01`..`VISION-09`) implements visionOS parity for all features shipped on `develop` (through Phase 25.1 / 28 / 31); Phase 29 and Phase 30 UI surfaces on visionOS belong to those respective phases or follow-up parity if merged prior to Phase 33 execution.

---

## 2. Approved Vision Pro v3 Layout & Structural Contracts

1. **First Launch Two-Column Setup Assistant (`01-first-launch.md#firstlaunch-vision`):**
   - Locked `VisionWindow` (`1280 x 720` default size) with no leading tab ornament and no top navigation bar; closing the window quits the app until first launch completes.
   - `Age Wall` and `Analytics` adopt the two-column macOS Setup Assistant layout adapted natively to visionOS glass:
     - **Leading sidebar rail (320 pt):** App icon, `"EhPanda"`, `"First Launch"` subtitle, non-interactive 2-step progress checklist (`1. Age Confirmation`, `2. Analytics` with active pill / completed checkmark badge), and bottom `"Step 1 of 2"` / `"Step 2 of 2"` footer.
     - **Trailing content pane (960 pt):** Left-aligned visionOS typography (`largeTitle` bold + `body` secondary) over a grouped inset glass card (`Age Wall`: 24 pt rounded square checkbox beside adult declaration; `Analytics`: three separated radio rows `Minimal`, `Basic` with `"Recommended"` capsule, `Full`, all unselected on arrival).
     - **Bottom action bar (84 pt):** Leading footnote (Age Wall) or `"Privacy Policy"` external link with `arrow.up.right` (Analytics) and trailing 44 pt `"Continue"` capsule button (disabled glass fill until ticked/selected, then prominent accent fill).
   - `Age Restricted`: Optically centered inside `VisionWindow` with no sidebar rail, no tab ornament, and no bottom bar; uses the visionOS closing footnote directing to Settings if age-range sharing was declined; zero network calls, zero analytics, zero logging.

2. **Root Navigation & Clean Full-Width Grids (`02` through `12`, `18`, `19`):**
   - **Leading Tab Bar Ornament:** `TabView` with `Home` (`house.circle`), `Library` (`books.vertical.circle`), `Search` (`magnifyingglass.circle`), and `Settings` (`gearshape.circle`) inside the `1280 x 720` `VisionWindow`.
   - **Push-Based Gallery Detail Routing:** Selecting a gallery from any tab or sidebar destination (`Home`, `Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads`, `Search`, `Detail Search`) pushes `13. Gallery Detail` onto the active tab's `NavigationStack` (with leading Back button; originating tab remains selected in the leading ornament). Never opens as a modal `GallerySheetView`.
   - **Clean Full-Width Grids:** Every browse, list, and sidebar gallery list (`Front Page`, `Popular`, `Watched`, `Toplists`, `History`, `Favorites`, `Downloads`, `Search Results`, `Detail Search`) renders as a single fixed-style `GalleryThumbnailCell` grid (6 columns full-width at 192 pt cell width; 4 columns beside the 320 pt `NavigationSplitView` sidebar).
     - **No layout picker** (`GalleryLayoutPicker` omitted everywhere).
     - **No inspector toggle** on any browse, list, or sidebar page.
     - **No multi-select `Select` mode in v1** (`G-17`: `Favorites` and `Downloads` operate per gallery via tap and context menu).
   - **Split Views:** `Library` (`Favorites` expandable categories `All` + `0...9`, and `Downloads` folders) and `Settings` (`Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`) each use `NavigationSplitView` with a 320 pt sidebar inside their tab.

3. **Direction A Gallery Detail & Scoped Trailing 4-Tab `VisionGalleryInspector` (`13-gallery-detail.md#gallerydetail-vision`, `14-gallery-pages.md#gallerydetail-vision`):**
   - **Strictly Scoped:** `VisionGalleryInspector` (`.inspector(isPresented:)`) appears **only** on `13. Gallery Detail` (reached from any tab/sidebar destination) and never on browse, list, or sidebar pages.
   - **Main Detail Column (940 pt beside open 340 pt inspector; 1280 pt when collapsed):**
     - Top bar: leading Back button, scroll-reveal title (hidden while hero title is visible at scroll top, revealed once scrolled under the bar), trailing `Share` (`ShareLink`) and `Inspector Toggle` (`sidebar.trailing`, `Option-Command-I`). No `ellipsis` overflow menu (its destinations live inside the inspector).
     - **Ambient Hero Header:** Subtle full-bleed cover-derived ambient wash, 144 x 204 pt elevated cover, category + language eyebrow, 2-line display title (pinch expands/collapses; pinch-and-hold / secondary click opens `Copy Original Title` / `Copy Japanese Title`), clickable uploader link, inline hairline-separated stats rail (no middle dots), and **Unified 5-Button Glass Action Pill Rail** (`Read`, `Download`, `Favorite`, `Rate` / `Edit Rating`, `Find Similar`).
     - **Compact 2-Column Inset Tags Card:** Grouped inset glass card with 76 pt right-aligned namespace labels beside tag chips (monochrome My Tags icons; tap pushes `Detail Search`; pinch-and-hold opens `Detail`, votes, My Tags actions, and `Copy` submenu).
     - **Previews Grid Above the Fold:** Section header + `View All` (pushes `14. Previews`) over 6-column thumbnail grid (stays on main canvas, never inside inspector).
   - **Trailing 4-Tab `VisionGalleryInspector` (340 pt):**
     - Fixed 4-tab glass segmented strip: `Comments` (default active), `Archives`, `Torrents`, `Metadata` (no `+` or `x` buttons).
     - `Comments`: scrollable comment rows with floating bottom text-only `CommentComposer` (`"Add a comment..."` + circular accent `arrow.up`, no separate Post Comment sheet).
     - `Archives`, `Torrents`, `Metadata`: switch in place inside the inspector (matching Mac direction styled natively in visionOS glass); `Tag Detail` opens from a tag's `Detail` menu item inside inspector or `VisionSheet`; `Folder Manager` opens in a `VisionSheet` (`Close` leading, `New Folder` trailing).

4. **Archives Non-Fill Outline Symbols (`14-gallery-pages.md`):**
   - Balance pills in `Archives` (both `VisionGalleryInspector` Archives tab and `ArchivesView` balance strip) use **non-fill outline SF Symbols**: `g.circle` (Gallery Points) and `c.circle` (Credits), never `.fill` variants.
   - Archive cards and disabled `Download to H@H Client` use translucent visionOS glass platter fills (never opaque charcoal).

5. **`17. Reader` Spatial Window & `VisionReaderOrnament` (`17-reader.md#comments-vision`):**
   - Covers the `1280 x 720` `VisionWindow` via `.fullScreenCover` with no leading tab ornament.
   - **Top Bar (when controls visible):** Leading `Close` (`xmark`), centered gallery title and page range, and **only** `Dual-Page Mode` (`rectangle.split.2x1`) and `Reading Settings` (`gearshape`) trailing.
   - **Bottom Ornament (`VisionReaderOrnament`):** Native `.ornament(visibility:attachmentAnchor:contentAlignment:)` anchored at the bottom edge replacing iOS `ControlPanel`; holds leading/trailing page numbers and the scrubber slider (with thumbnail preview history and RTL reversal). Top bar and bottom ornament toggle together.
   - **`17. Reader (Reading Settings)`:** Modal `VisionSheet` / popover over the reader applying changes live: `Direction`, `Always Read Webtoons Vertically`, `Preload Limit`, `Page Spacing`, conditional `Landscape Page Width` (40%-100%, visible when vertical), `Maximum Zoom`, `Double-Tap Zoom`.
   - **Look-and-tap, dual-page, vertical, pinch zoom:** Outer 20% left/right zones turn pages/spreads in single/dual-page modes (RTL-aware); center 60% toggles controls; vertical mode toggles controls on tap anywhere; two-hand `MagnifyGesture` pinch zoom + double-pinch zoom + zoomed pan; page context menu (`Reload`, `Copy`, `Save`, `Save Original`, `Share`).

6. **Explicit Platform Exclusions & Hidden Controls (`VISION-03`, `VISION-05`, `VISION-06`):**
   - **Hidden in Settings & Reader:**
     - `App Icon` row and screen (`Appearance`, `VISION-06`).
     - `Privacy Mask` slider and footer (`Appearance`).
     - `Theme` picker (`Appearance` - single visionOS glass appearance).
     - `Allow Cellular Downloads` / `Network` section (`Downloads`).
     - `Automatic Layout` (`Match Screen Orientation`, `Landscape Direction`, `Portrait Direction` in `Reading`).
     - `Turn Pages with Volume Buttons` (`Reading` and in-reader settings, `VISION-06`).
     - Haptic feedback options and haptic generation (`HapticsClient` is `.noop`, `VISION-06`).
     - `Live Text` translation (`translate` button, popover, and translation pipeline, `VISION-06`).
     - Touch swipe-to-close gesture & liquid bubble (`Reader`, `VISION-03` - dismiss via `Close`, `Escape`, or window close control).
     - macOS `Updates` section (`Check for Updates Automatically`) in `General`.
     - `AltStore Source` link in `About`.
     - Wide toolbar search field inside `App Activity Logs` detail column.
   - **Downloads (`VISION-05`):** Foreground-only queue while open; no `BGContinuedProcessingTask` system card; `DownloadSettingView` displays foreground-only footer.
   - **Laboratory (`19-settings-pages.md#settingspages-vision`):** Full-width visionOS glass platter, solid system-purple symbol tile with white glyph, visionOS hairline divider.
   - **Error Info (`20-app-wide.md#firstlaunch-vision`):** Environment values show `Apple Vision Pro` and `visionOS 27.0` (or runtime OS version), with `24 pt` bottom clearance inside `VisionSheet`.

---

## 3. Input, Accessibility & Contrast Contracts

Every interaction contract below is indexed directly from the `*-Vision` behavior sections of `../ehpanda-design/app/behavior/01` through `23`.

### 3.1 Eye Gaze, Hand Pinch & Indirect Pointer (`Gaze, pinch, and pointer`)
- **Live Input Rule:** Hover effects are driven by live system `.hoverEffect(.highlight)` / `.hoverEffect(.lift)` and `.hoverEffectDisabled(!isEnabled)` without branching on device idiom (`AppTools/InteractiveHover.swift`), responding immediately to eye gaze on visionOS as well as indirect pointer hover.
- **Highlight (`InteractiveHoverEffect.highlight`):** Applied to all interactive buttons, toolbar `VisionButton`s, sidebar rows, `VisionFormRow` controls, switches, sliders, tag chips, metadata rows, inspector tab pills, comment `...` buttons, inline links, composer send button, persistent error toasts, and setup assistant declaration/analytics cards. Disabled controls disable hover (`hoverEffectDisabled(true)`).
- **Lift (`InteractiveHoverEffect.lift`):** Applied to standalone gallery tiles (`GalleryThumbnailCell`), Home carousel/cover-wall/Toplists cards, preview thumbnails, archive cards, and `More` destination cards.
- **Primary Activation:** Direct or indirect pinch (or primary pointer click) activates buttons, opens `GalleryDetail-Vision`, switches inspector tabs, selects archive/rule/favorite rows, copies metadata/magnet links, or toggles the reader chrome / look-and-tap page zones.
- **Context Menus:** Pinch-and-hold or indirect secondary click opens anchored context menus on gallery cells (`Read`, plus signed-in Favorites cascading 10-category submenus, omitted when signed out), gallery title (Title Copy), tag chips (`Detail`, votes, My Tags, `Copy` submenu), filled `Favorite` pill (10-category menu), comments (`Vote`, `Report`, `Block`/`Unblock`, `Edit`), torrents, download folders, blocked users, filter rules, saved searches, `MyTagRow`s, and reader pages. Hovering a submenu item (`Add to Favorites`, `Change Category`, `Copy`, `Move to`) expands its cascading submenu.
- **Drag:** Disabled on browse/detail/settings surfaces outside standard scroll views (carousel, horizontal strips, vertical lists), sliders (scrubber, zoom, page width, simultaneous downloads), and zoomed reader pan (`scale > 1`). Grouped forms on visionOS expose no swipe actions (use context menus on `Blocked Users`, `Filter Rules`, `My Tags`, `Comments`, and `Folder Manager`).

### 3.2 Hardware Keyboard
- **Focus Navigation:** `Tab` and arrow keys move focus across leading tab ornament, sidebar rows (`Space`/`Return` expands/collapses sections or selects), toolbar controls, search fields, form controls, and grid cells.
- **Activation & Submission:** `Space` toggles checkboxes/switches/topic rows and activates focused buttons; `Return` activates focused items, submits search fields, advances `Username -> Password -> Submit` in `Log In` and `Email -> Details` in `Report Form`, and confirms alerts (`Jump to Page`, `Folder Manager`, `New Rule` / `Edit Rule`).
- **Command Shortcuts:**
  - `Option-Command-I` (`⌥⌘I`): Toggle `VisionGalleryInspector` on `13. Gallery Detail`.
  - `Command-Return`: Submit `CommentComposer`, `Report Form`, and `Feedback`.
  - `Command-N`: Open `New Rule` on `Filter Rules`.
  - `Delete` / `Command-Backspace`: Delete focused rule on `Filter Rules`.
- **Reader Keyboard (`17-reader.md#comments-vision`):**
  - `Left Arrow` / `Right Arrow`: Turn page or spread in paged/dual-page modes (RTL-aware: `Left` advances and `Right` goes back in Right-to-Left).
  - `Up Arrow` / `Down Arrow` / `Page Up` / `Page Down`: Scroll in vertical mode.
  - `Space` / `Shift-Space`: Advance forward / step backward one page, spread, or viewport.
  - `Tab`: Cycle through visible top bar buttons and `VisionReaderOrnament` scrubber slider.
  - `Escape`: Dismiss active `Reading Settings` sheet or context menu first, or close reader when none is open.
- **Dismissal:** `Escape` dismisses open menus, confirmation dialogs, alerts, `VisionSheet` modals (opening Discard Confirmation on `Feedback` if dirty), or clears search focus.

### 3.3 VoiceOver
- **Initial & Restored Focus:**
  - First Launch moves initial focus to each step's `.isHeader` title (`Age Wall`, `Analytics`, `Age Restricted`).
  - Dismissing any `VisionSheet` (`Quick Search`, `Filters`, `DateSeek`, `Archives`, `Torrents`, `Tag Detail`, `Folder Manager`, `Download Status`, `Log In`, `Feedback`, `Error Info`, `Reading Settings`) or full-screen `Reader` restores VoiceOver focus to the originating trigger control (`Read` button, preview tile, toolbar button, `Send Feedback`, or cell).
  - Removing or moving a gallery out of a specific Favorites category moves focus to the next remaining gallery, previous if last, or the empty state; blocking a comment moves focus to its collapsed `BlockedCommentRow`.
- **Combined Elements & Spoken Values:**
  - `GalleryThumbnailCell` reads as one element with title, metadata, download progress (`"Downloaded n of n"`), and `"Favorited"` (`GalleryFavoriteHeart`) when known.
  - `Archives` balances read `"Gallery points balance: n"` and `"Credits balance: n"` with decorative coin symbols hidden; file sizes speak full unit words; torrents read seeds/peers/downloads.
  - `MyTagRow`, `FilterRuleRow`, `CommentCell`, `Blocked Users` (`"<title>, <count>"`), `Filter Rules` (`"<Kind>, <Value>"`), and `CookieRow` (`"<key>, valid/invalid"`) each read as combined semantic elements with decorative glyphs/external-link arrows hidden.
  - Reader `VisionReaderOrnament` slider announces `"Page"`, `"n of total"` and receives focus when controls appear; pages expose `Next page`, `Previous page`, and reload actions.
  - `Feedback` countdown announces on first appearance and at 0; `Send` announces `"Sending"` in flight and its disabled hint when disabled.
- **Actions Rotor:** Gallery grid cells, Favorites cells, Downloads cells, gallery title, tag chips, comments, filter rules, and `MyTagRow`s mirror their context menus as custom `.accessibilityActions` in exact menu order, presenting `FavoriteCategoryPickerSheet` inside a `VisionSheet` for `Add to Favorites` / `Change Category`.

### 3.4 Voice Control
- Every visible interactive label (`Continue`, `Read`, `Download`, `Favorite`, `Rate` / `Edit Rating`, `Find Similar`, `Show All`, `Retry`, `Log In`, `Load More`, `Send Feedback`, `Close`, `Done`, `Cancel`, `Send`) matches its accessibility label so Voice Control `"Tap <name>"` works directly without numeric overlays.
- Composite rows (`Setting` sidebar items, `Blocked Users`, `Filter Rules`, `Feedback` topics, `Downloads` / `Favorites` cells) expose their primary title as their Voice Control name and avoid tap-gesture wrappers lacking `.isButton` traits.

### 3.5 Dynamic Type
- Standard visionOS system typography scales across all SwiftUI views without fixed-height clipping or overlapping text:
  - Titles, headers, and list notices wrap freely (`lineLimit(nil)` where unconstrained, or `TitleWidowGuard` on First Launch titles).
  - Multi-element headers (`Home` section headers, `SearchSuggestionSection`, `GalleryDetail` stats/tags, `CommentCell` author+date, `AppActivityLogRow` timestamp+category, `Archives` balances) stack or wrap gracefully via `AdaptiveStack` / `ViewThatFits` when text grows.
  - `VisionSheet` containers (`Error Info`, `Torrents`, `Tag Detail`, `Feedback`, `Filters`, `Reading Settings`) provide bottom padding/scroll clearance so final rows clear rounded sheet corners.

### 3.6 Reduce Motion
- When `accessibilityReduceMotion` is enabled:
  - First Launch step transitions swap via crisp `0.15 s` opacity crossfade (no slide); checkbox/radio changes land immediately.
  - Tab switches, `NavigationSplitView` sidebar expansion/collapse, pushed subpages, live `Filter Rules` re-filtering, Favorites/Downloads membership removals, comment blocking collapse, `GalleryDetail` scroll-reveal bar title, inspector open/close, rating strip unfold, and `Read` progress ring updates occur immediately without spring or sliding animations.
  - `Toast` and `VisionSheet` presentations use instant swaps or `0.15 s` opacity crossfades with zero spring bounce.
  - Reader chrome show/hide uses `0.15 s` crossfade without slide; double-pinch zoom and page-turn zoom reset snap immediately without eased animation.

### 3.7 Glass Contrast & Legibility
- **Opaque Accessibility Surface Fallback:** Whenever `accessibilityReduceTransparency` or `colorSchemeContrast == .increased` is active, translucent inspector chrome/backdrops and ambient cover washes fall back to high-contrast opaque dark surfaces (`GalleryInspectorView.usesOpaqueSurface`, `MacGalleryAmbientWash` reduced-effect mode) and explicit hairline borders.
- **Glass Platter Contrast:**
  - `LaboratorySettingView` uses solid system-purple symbol tiles with white masks and white hairline dividers on visionOS (fixing `#if os(visionOS)` detection rather than `isiOSAppOnVision` alone).
  - `Archives` cards and disabled action buttons use translucent visionOS glass platter fills with accessible contrast rather than opaque dark iOS charcoal.
  - `CommentComposer` uses the visionOS recessed platter fill with hairline rim.
  - `NewDawnView` dims background artwork beneath white greeting/reward copy to preserve at least 4.5:1 contrast.
  - `VisionReaderOrnament` renders inside a native visionOS glass ornament capsule anchored outside/over the bottom edge so page numbers and the scrubber slider remain crisp over bright white manga pages.
- **Non-Color Status Cues:** Download badges (`DownloadBadgeLabel`), cookie validity (`CookieRow`), log severity (`AppActivityLogRow`), favorite slots (`GalleryFavoriteHeart` + slot tint + category name), and error/success toasts (`ToastMessageView`) always pair color with an SF Symbol and text/accessibility label.
