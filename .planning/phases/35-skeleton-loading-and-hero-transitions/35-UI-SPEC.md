---
phase: "35"
slug: skeleton-loading-and-hero-transitions
title: "Skeleton Loading and Hero Transitions"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2027-01-02"
design_coverage: "complete for all primary loading boards, secondary loading surfaces, and hero transition contracts"
platforms: "iOS, iPadOS, macOS, visionOS"
created: "2027-01-02"
updated: "2027-01-02"
---

# Phase 35: Skeleton Loading and Hero Transitions - UI-SPEC Index

> Visual tokens, fills, corner radii, dimensions, typography line-box heights, shimmer timing, and contrast values live only in `../ehpanda-design/app/ehpanda-app.pen` (Updated `2027-01-02`) and its behavior files. This file is an index: it names the approved sections, components, boards, behavior files, and pointer, keyboard, and accessibility contracts without duplicating raw token values. Read the cited boards via `pen-mcp` and the cited behavior files before building and again before verifying.

---

## 1. Design Source & Board Inventory

**Primary design:** `../ehpanda-design/app/ehpanda-app.pen`
**Primary design Updated date:** `2027-01-02` (from `../ehpanda-design/app/STATUS.md`, Primary design table)

### 1.1 Components

| Component Section | Boards | Code Home | Behavior Reference |
| --- | --- | --- | --- |
| `Components / Skeleton` | `SkeletonPlaceholder`, `Skeleton-Spec` | `AppPackage/Sources/AppComponents/Skeleton/` | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md#skeleton-loading-load-01` |
| `Components / LoadingView` | `LoadingView` | `AppPackage/Sources/AppComponents/StateViews.swift` | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md#skeleton-loading-load-01` (retired scope) |
| `Components / UnloadedPage` | `UnloadedPage`, `UnloadedPage-Spec` | `AppPackage/Sources/ReadingFeature/Support/UnloadedPage.swift` | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md#loading-reader-iphone`, `17-reader.md` |
| `Components / LiveTextView` | `LiveTextView` | `AppPackage/Sources/ReadingFeature/Support/LiveTextView.swift` | `../ehpanda-design/app/behavior/22-empty-loading-error-states.md#secondary-loading-surfaces`, `17-reader.md` |

### 1.2 Screen Boards (Section `22. Empty, Loading & Error States` & Cross-References)

| Board | Platform | Surface Covered | Behavior Reference |
| --- | --- | --- | --- |
| `Loading-iPhone` | iOS | Gallery Detail initial skeleton (warm-entry and cold-entry rules) | `22-empty-loading-error-states.md#loading-iphone-loading-ipad`, `13-gallery-detail.md` |
| `Loading-iPad` | iPadOS | Gallery Grid initial skeleton (adaptive grid over large title, floating top tab bar, search bar; switches to List skeletons when List layout is active) | `22-empty-loading-error-states.md#loading-iphone-loading-ipad`, `03-front-page.md` |
| `Loading-Home-iPhone` | iOS | Home initial skeleton (Popular carousel, Front Page wall, Toplists rows, More section) | `22-empty-loading-error-states.md#loading-home-iphone-loading-home-mac`, `02-home.md` |
| `Loading-List-iPhone` | iOS | Gallery List row initial skeleton (`GalleryDetailCell` inset-grouped rows across all browse, Favorites, Search, and Detail Search lists) | `22-empty-loading-error-states.md#loading-list-iphone-loading-grid-iphone-loading-grid-mac`, `03-front-page.md` |
| `Loading-Grid-iPhone` | iOS | Gallery Grid initial skeleton (`GalleryThumbnailCell` grid across all browse, Favorites, Search, and Detail Search lists) | `22-empty-loading-error-states.md#loading-list-iphone-loading-grid-iphone-loading-grid-mac`, `03-front-page.md` |
| `Loading-GalleryDetail-iPad` | iPadOS | Gallery Detail form sheet (`GallerySheetView`) initial skeleton (warm-entry and cold-entry rules) | `22-empty-loading-error-states.md#loading-gallerydetail-ipad-loading-gallerydetail-mac`, `13-gallery-detail.md` |
| `Loading-Home-Mac` | macOS | Home initial skeleton inside sidebar split shell (Popular carousel, Front Page double-row grid, Toplists columns) | `22-empty-loading-error-states.md#loading-home-iphone-loading-home-mac`, `02-home.md#home-mac` |
| `Loading-Grid-Mac` | macOS | Gallery Grid initial skeleton across every macOS list inside sidebar split shell | `22-empty-loading-error-states.md#loading-list-iphone-loading-grid-iphone-loading-grid-mac`, `03-front-page.md` |
| `Loading-GalleryDetail-Mac` | macOS | Gallery Detail Direction A canvas + trailing 4-tab inspector initial skeleton (warm-entry and cold-entry rules) | `22-empty-loading-error-states.md#loading-gallerydetail-ipad-loading-gallerydetail-mac`, `13-gallery-detail.md#gallerydetail-mac` |
| `Loading-Vision` | visionOS | `VisionWindow` glass initial skeletons (Home, Browse grid, Direction A Gallery Detail + `VisionGalleryInspector`) | `22-empty-loading-error-states.md#loading-vision`, `22-empty-loading-error-states.md#visionos-parity` |
| `Loading-Reader-iPhone` | iOS, iPadOS, macOS, visionOS | Explicit exception: Reader `UnloadedPage` keeps page-numbered progress bar across all four platforms (never shimmer rectangles) | `22-empty-loading-error-states.md#loading-reader-iphone`, `17-reader.md` |

### 1.3 Secondary Loading Surfaces (Behavior Spec Driven)

Indexed from `../ehpanda-design/app/behavior/22-empty-loading-error-states.md#secondary-loading-surfaces`:

- **Gallery Previews** (`14-gallery-pages.md`, `PreviewsView`): per-slot thumbnail + page-number caption skeletons while preview URLs load; already-loaded thumbnails remain visible while subsequent batches fetch.
- **Archives** (`14-gallery-pages.md`, `ArchivesView`): balance pill skeletons over option card skeletons inside sheet or trailing inspector tab.
- **Torrents** (`14-gallery-pages.md`, `TorrentsView`): inset-grouped or inspector row skeletons matching title, metadata pills, and trailing download icon.
- **Folder Manager** (`14-gallery-pages.md`, `FolderManagerView`): inset-grouped row skeletons with folder icon, title, and count placeholders.
- **My Tags** (`21-my-tags.md`, `MyTagsView`): tag set selector skeleton plus `MyTagRow` skeletons.
- **E-Hentai Settings** (`19-settings-pages.md`, `EhSettingView`): grouped `Form` section header and labeled control row skeletons.
- **Activity Logs** (`19-settings-pages.md`, `AppActivityLogsView`): log row skeletons with level badge, timestamp, and message placeholders.
- **Downloads initial hydrate** (`10-downloads.md`, `DownloadsView`): list or grid skeletons matching saved display mode only while initial hydration is empty; plus structured skeleton on `DownloadInspectorView` while initial inspection is nil.
- **Live Text scan feedback** (`17-reader.md`, `LiveTextView`): compact unobtrusive scanning capsule or delicate edge shimmer on iOS, iPadOS, and macOS only (excluded on visionOS per `VISION-06`), never obscuring manga artwork.

---

## 2. Structural & Behavioral Contracts

### 2.1 Initial-Load-Only Skeleton Gating (`LOAD-01`)

- Skeletons render **only** when a screen or section has zero loaded content yet (`isEmpty && loadingState == .loading`, `galleryDetail == nil && loadingState == .loading`, or initial empty hydrate).
- Pull-to-refresh (`.refreshable`), toolbar Reload (`Command-R`), History reloads (which retain existing rows instead of clearing before fetch), live in-app filter edits, sort or category switches with cached rows, `openingReader` overlays (kept distinct from list `loadingState`), active download progress ticks, and `FetchMoreFooter` pagination keep existing content visible and **never** flash back to skeletons.
- Skeletons are purpose-built matched-layout views in `AppComponents` (never bare `.redacted(reason: .placeholder)` alone), matching real component layout geometry and cover/preview aspect ratios so content swaps with zero layout shift.
- `LoadingView` is retired from all primary content loads and retained strictly for brief modal or blocking action overlays without a structured content layout (`ReportFormView` delayed pre-form spinner, blocking submission waits, `openingReader` overlay on populated lists, and Account Image Limit status checks).

### 2.2 Adaptive Live Column Counts (iPad, macOS, visionOS)

- On iPad, macOS, and visionOS, every grid skeleton (`GalleryListSkeleton`, `HomeSkeletonView`, `PreviewsView`, `PreviewsSection`, `DownloadsView`) **must derive its column count from each grid's real live adaptive column layout logic** (`GalleryGridLayout.columns(...)`, macOS adaptive `GridItem`, or `PreviewsSection` inspector-aware column calculation) rather than hard-coding the sample column counts drawn on design boards.
- Changing window width, toggling the sidebar or trailing inspector, rotating iPad, or changing Dynamic Type size updates the skeleton column layout identically to the real grid.

### 2.3 Warm-Entry vs Cold-Entry Gallery Detail

- **Warm entry** (navigated from Home or any gallery list with a known `Gallery` value): render the known header metadata (cover artwork, title, uploader, category) immediately on entry while skeletonizing only the still-loading body sections (and active trailing inspector tab on macOS/visionOS).
- **Cold entry** (deep link, Universal Link, or clipboard URL before gallery metadata arrives): skeletonize the header cover, title, uploader, category, and header action buttons alongside the body sections.

### 2.4 Reader Exception & Live Text Scanning

- `UnloadedPage` is explicitly exempt from `LOAD-01` shimmer skeletons across iOS, iPadOS, macOS, and visionOS; it preserves its exact page frame height and page-numbered progress bar.
- Live Text scanning feedback runs only on iOS, iPadOS, and macOS (compiled out on visionOS per `VISION-06`), uses a compact unobtrusive indicator that never obscures artwork, and degrades to a static `"Scanning"` capsule under Reduce Motion.

### 2.5 Native Hero Transitions (`HERO-01` through `HERO-04`)

- **Platform boundary (`AppTools`):** Native `.matchedTransitionSource(id:in:)` and `.navigationTransition(.zoom(sourceID:in:))` are wrapped behind platform-neutral helpers in `AppTools` and active on **iOS, iPadOS, and visionOS**. On **macOS**, where `.navigationTransition(.zoom)` is unavailable in the SDK, the helper resolves to a no-op so macOS keeps standard `NavigationSplitView` push, `.inspector`, warm-entry cover continuity, and native in-window / standalone-window Reader presentation.
- **Scoped identifier types (`AppTools`):**
  - `GalleryHeroID(scope: GalleryHeroScope, gid: String)` prevents duplicate source IDs when the same gallery appears across multiple Home sections, cloned infinite-carousel slides (only canonical/middle-block active slides attach a source), or tabs.
  - `ReaderHeroID` distinguishes `.headerCover(gid:)`, `.listCover(scope:gid:)`, and `.previewPage(gid:page:)`.
- **Transition pairs:**
  1. Browsing card/row/tile (Home, Front Page, Popular, Watched, Toplists, History, Favorites, Downloads, Search Results, Search Recently Viewed, Detail Search) to Gallery Detail (iPhone `NavigationStack` push, iPad `GallerySheetView` form sheet preserving `GallerySheetSizingBridge`, visionOS tab `NavigationStack` push preserving leading ornament and `VisionGalleryInspector`).
  2. Gallery Detail header cover (falling back to Read button when header scrolled off-screen) or list cell cover tap / context menu Read action to `ReadingView` (`fullScreenCover` on iOS/iPadOS/visionOS).
  3. Gallery Detail inline preview strip thumbnail or `PreviewsView` grid thumbnail to `ReadingView` at the tapped page index.
- **Dismissal, updated page targeting, off-screen fallback, and `CloseSwipeGesture` coexistence:**
  - Interactive dismissal (iPhone back-edge swipe, iPad sheet swipe-down, Close button, `Escape`, `Command-W`) returns cleanly to the matching source element.
  - On iOS and iPadOS, `ReadingView`'s `CloseSwipeGesture` liquid bubble owns direct-touch swipe dismissal inside the Reader; the zoom transition's built-in interactive drag gesture must not hijack vertical/horizontal reader scrolling or `CloseSwipeGesture`.
  - When opened from a preview thumbnail and closed on a different `finalPage`, re-target `ReaderHeroID.previewPage(gid:page:)` to `finalPage` if mounted in the underlying viewport; otherwise fall back to the original tapped thumbnail or clean non-zoom dismissal.
  - If the originating card or thumbnail scrolled off-screen, was removed by live filters or favorites removal, or changed columns on rotation/layout switch, resolve the source only while mounted and fall back cleanly to non-zoom fade/slide dismissal without flying to a clipped edge coordinate.

---

## 3. Pointer, Keyboard & Accessibility Contracts

Indexed from `../ehpanda-design/app/behavior/22-empty-loading-error-states.md`, `02-home.md`, `03-front-page.md`, `13-gallery-detail.md`, and `17-reader.md`.

### 3.1 Pointer, Hover & Hit Testing (iPad, macOS, visionOS, Live Input)

- **Hit testing disabled on skeletons:** Every skeleton container applies `.allowsHitTesting(false)` so placeholder rows, tiles, and cards cannot be tapped, clicked, selected, hovered, or context-clicked.
- **No hover effect on skeleton shapes:** Decorative placeholder blocks never attach `.hoverEffect` or `.interactiveHover`. Live input hover detection remains driven by system hover availability, never device idiom.
- **Navigation chrome stays interactive:** Back buttons, tab bar / leading visionOS ornament, sidebar destinations, search/filter fields, and sheet Close buttons stay interactive while content skeletons load. Toolbar actions that depend on unloaded gallery metadata (such as Gallery Detail overflow Archives and Torrents) remain disabled with hover disabled until metadata arrives.
- **Secondary click & menus:** Secondary click and context menus are absent on skeleton shapes and active as designed on loaded warm-entry headers (for example Gallery Detail title copy menu once metadata is present).

### 3.2 Keyboard & Menu Commands (iPad, macOS, visionOS)

- **Focus order:** Keyboard focus (`Tab` / arrow keys) skips non-interactive skeleton containers completely and stays on live chrome (sidebar, tab bar, Back button, search field, Reload, Close).
- **Shortcuts & commands:**
  - `Command-R` (Reload): triggers reload without clearing loaded content or flashing back to skeletons; if triggered while already loading, deduplicates cleanly.
  - `Escape` / `Command-W`: cancels/dismisses active modal sheets (`GallerySheetView`, `FolderManagerView`, `ArchivesView`, `TorrentsView`) and closes Reader cleanly (resolving Hero Transition dismissal or fallback).
  - `Option-Command-I`: toggles Gallery Detail trailing inspector cleanly even while inspector tab content shows skeletons.
  - Default and cancel actions in alerts, dialogs, and sheets remain unchanged; skeleton containers declare neither default nor cancel actions.

### 3.3 VoiceOver & Voice Control (All Platforms)

- **Single container announcement:** Every skeleton screen or loading section container applies `.accessibilityElement(children: .ignore)` with `.accessibilityLabel(.RLocalizable.loading)` (reads `"Loading"`), while all inner placeholder blocks are `.accessibilityHidden(true)`. VoiceOver never reads individual fake cards, title bars, or ratings.
- **Focus stability:** Skeleton containers never steal VoiceOver focus from the navigation bar, sidebar, or Back button. On Hero Transition dismissal (including off-screen fallback), VoiceOver focus restores to the host screen's expected control (`Read` on Gallery Detail, triggering thumbnail, or next visible gallery on a list via `GalleryScrollAnchor.focusReplacement`).
- **Voice Control:** Live navigation controls (`Back`, `Close`, `Reload`, `Read`, `Show All`, tabs, sidebar items) keep their existing spoken names; skeleton shapes expose no Voice Control labels or numbered overlays.

### 3.4 Dynamic Type (iOS & iPadOS)

- Text-line placeholder bar heights and vertical spacing scale via `@ScaledMetric(relativeTo:)` matched to each real label's text style.
- Cover placeholders scale via `@GalleryCoverMetrics` (respecting the cover style's maximum scale cap).
- Skeleton rows and grids mirror every real accessibility layout breakpoint at AX1 through AX5:
  - 1-column grid on iPhone at AX1 to AX5.
  - Cover stacked above text in `GalleryDetailCellSkeleton` below the accessibility row-width threshold at AX1 to AX5.
  - Cover stacked above title in `HeaderSection` skeleton on cold entry at AX1 to AX5.

### 3.5 Reduce Motion, Contrast & Spatial Glass

- **Reduce Motion (`accessibilityReduceMotion`):**
  - Disables the skeleton diagonal shimmer sweep completely, showing a calm static base fill.
  - Swaps skeleton containers to loaded content instantaneously (`animation: nil`).
  - Disables `.navigationTransition(.zoom(...))` scale and spatial morphing completely, falling back to a crisp crossfade or standard non-zooming system transition on every platform.
  - Replaces Live Text scan sweep with a static `"Scanning"` capsule.
- **Increase Contrast (`colorSchemeContrast == .increased`) & Reduce Transparency (`accessibilityReduceTransparency`):**
  - Steps placeholder base fills up to higher contrast on iOS, iPadOS, and macOS.
  - Switches visionOS placeholders from translucent glass fills to an opaque elevated surface with a hairline separator outline.
- **visionOS glass (`Loading-Vision`):**
  - Uses translucent glass-compatible fills directly on the `VisionWindow` glass ground (never flat opaque gray slabs under default transparency) with restrained low-contrast luminous sweep to avoid strobing.
- **RTL locales:** Shimmer sweep direction and skeleton content alignment mirror cleanly under right-to-left layout direction.

---

## 4. Verification Index

| Board / Contract | Implemented By | Verification Coverage |
| --- | --- | --- |
| `SkeletonPlaceholder`, `Skeleton-Spec` | `35-02` | `35-02` unit tests, `35-11` hosted accessibility & Reduce Motion tests |
| `Loading-List-iPhone`, `Loading-Grid-iPhone`, `Loading-iPad`, `Loading-Grid-Mac` | `35-03`, `35-06`, `35-07` | `35-03` adaptive column & gating tests, `35-11` snapshots & hosted tests |
| `Loading-Home-iPhone`, `Loading-Home-Mac` | `35-06` | `35-06` Home/History unit tests, `35-11` snapshots & multi-platform builds |
| `Loading-iPhone`, `Loading-GalleryDetail-iPad`, `Loading-GalleryDetail-Mac` | `35-08` | `35-08` warm/cold Detail unit tests, `35-11` snapshots & hosted tests |
| `Loading-Vision` | `35-02`, `35-03`, `35-06`, `35-07`, `35-08` | `35-11` visionOS Simulator build & UI tests |
| `Loading-Reader-iPhone` (`UnloadedPage` exception & Live Text scan) | `35-05` | `35-05` unit tests, `35-11` iOS/macOS/visionOS build & reader regression |
| Secondary loading surfaces (`Previews`, `Archives`, `Torrents`, `FolderManager`, `MyTags`, `EhSetting`, `AppActivityLogs`, `Downloads`) | `35-04`, `35-07`, `35-08` | `35-04`/`35-07`/`35-08` unit tests, `35-11` `ActivityLogsTitleTests` & hosted checks |
| Hero Transitions (Gallery Detail & Reader + `CloseSwipeGesture` coexistence) | `35-01`, `35-09`, `35-10` | `35-01`/`35-09`/`35-10` unit tests, `35-11` UI tests & multi-platform builds |
