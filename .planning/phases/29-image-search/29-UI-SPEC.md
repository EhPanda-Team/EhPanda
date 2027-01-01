---
phase: "29"
slug: image-search
title: "Image Search"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2027-01-01"
design_coverage: "covered across iOS, iPadOS, macOS, and visionOS; see section 7 for verification notes"
platforms: "iOS, iPadOS, macOS, visionOS"
created: "2027-01-01"
updated: "2027-01-01"
---

# Phase 29 - UI Design Contract

> Sizes, colors, spacing, radii, materials, durations, and typography live solely in `../ehpanda-design/app/ehpanda-app.pen` (Updated `2027-01-01`) and `../ehpanda-design/app/behavior/11-search.md`. This document is an index into that primary design: it records the `.pen` Updated date, maps requirements to sections, boards, and behavior files, and summarizes the pointer, keyboard, accessibility, and copywriting contracts with zero token values. Open the cited boards through `pen-mcp` in Light and Dark (and across `textSize` axes including AX5) before building and again before closing verification.

## 1. Design Index

Recorded from the **Primary design (.pen)** table in `../ehpanda-design/app/STATUS.md`:

| Field | Value |
| --- | --- |
| Primary design file | `../ehpanda-design/app/ehpanda-app.pen` |
| Updated | `2027-01-01` |
| Reference guides | `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/README.md`, `../ehpanda-design/app/kit-mapping.md`, `../ehpanda-design/docs/developer.md` |
| Primary behavior file | `../ehpanda-design/app/behavior/11-search.md` |
| Delegated list/state behavior files | `../ehpanda-design/app/behavior/03-front-page.md` (shared gallery list, Filter Rules, Favorites context menu, VoiceOver actions), `../ehpanda-design/app/behavior/12-quick-search.md` (Filters sheet/popover), `../ehpanda-design/app/behavior/22-empty-loading-error-states.md` (`LoadingView`, `ErrorView`, `NotLoginView`) |

### Affected Sections and Boards

| Section | Page | Boards | Code Area |
| --- | --- | --- | --- |
| `11. Search` | Screens | `Search-iPhone`, `Search-Empty-iPhone`, `SearchResults-iPhone`, `SearchResults-Grid-iPhone`, `Search-iPad`, `SearchResults-iPad`, `SearchResults-Grid-iPad`, `ImageSearch-iPhone`, `ImageSearch-Uploading-iPhone`, `ImageSearch-Errors-States`, `ImageSearchResults-iPhone`, `ImageSearchResults-NoHits-iPhone`, `ImageSearch-iPad`, `ImageSearchResults-iPad` | `AppPackage/Sources/SearchFeature/`, `AppPackage/Sources/GalleryListComponents/` |
| `11. Search` | macOS | `Search-Mac`, `SearchResults-Mac`, `ImageSearch-Mac`, `ImageSearchResults-Mac` | `AppPackage/Sources/SearchFeature/`, `AppPackage/Sources/AppFeature/View/Mac/` |
| `11-12. Search, Quick Search` | visionOS | `Search-Vision` | `AppPackage/Sources/SearchFeature/` |
| `Components` | Components | System components (`Sheet`, `Form`, `ListSection`, `Row`, `Toggle`, `Button`, `ProgressView`, `ToolbarItem`, `ToolbarItemGroup`, `NavigationBar`, `ScrollEdgeEffect`, `Menu`, `Popover`, `MacSheet`, `VisionSheet`, `VisionButton`) and product components (`ContentUnavailableView`, `ErrorView`, `LoadingView`, `NotLoginView`, `FetchMoreFooter`, `GalleryDetailCell`, `GalleryThumbnailCell`, `GalleryLayoutPicker`) | `AppPackage/Sources/AppComponents/`, `AppPackage/Sources/GalleryListComponents/`, `AppPackage/Sources/AppTools/` |

## 2. Requirement Coverage

| Requirement | Boards | Behavior File Sections (`../ehpanda-design/app/`) | Status |
| --- | --- | --- | --- |
| `ISEARCH-01` entry button and zero-permission `PhotosPicker` | `Search-iPhone`, `Search-Empty-iPhone`, `Search-iPad`, `SearchResults-iPhone`, `SearchResults-iPad`, `ImageSearch-iPhone`, `ImageSearch-iPad`, `Search-Mac`, `SearchResults-Mac`, `ImageSearch-Mac`, `Search-Vision` | `behavior/11-search.md` (`Search-iPhone`..`Search-iPad`, `SearchResults-*`, `ImageSearch-iPhone, ImageSearch-iPad`, `Search-Mac`, `ImageSearch-Mac`, `Search-Vision`) | Covered |
| `ISEARCH-02` E-Hentai ordinary gallery list results | `ImageSearchResults-iPhone`, `ImageSearchResults-iPad`, `ImageSearchResults-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearchResults-*`, `ImageSearchResults-Mac`, `Search-Vision`) | Covered |
| `ISEARCH-03` similarity scan (default ON) and covers only (default OFF) toggles | `ImageSearch-iPhone`, `ImageSearch-iPad`, `ImageSearch-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearch-iPhone, ImageSearch-iPad`, `ImageSearch-Mac`, `Search-Vision`) | Covered |
| `ISEARCH-04` neutral upload filename and neutral results header (zero filename shown) | `ImageSearch-iPhone`, `ImageSearch-iPad`, `ImageSearchResults-iPhone`, `ImageSearchResults-iPad`, `ImageSearch-Mac`, `ImageSearchResults-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearch-iPhone, ImageSearch-iPad`, `ImageSearchResults-*`, `ImageSearch-Mac, ImageSearchResults-Mac`) | Covered |
| `ISEARCH-05` uploading progress + cancel, no hits, rate-limited, refused file (general + exact-file recovery), network failure, signed-out ExHentai | `ImageSearch-Uploading-iPhone`, `ImageSearch-Errors-States`, `ImageSearchResults-NoHits-iPhone`, `ImageSearch-iPad`, `ImageSearch-Mac`, `ImageSearchResults-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearch-Uploading-iPhone`, `ImageSearch-Errors-States`, `ImageSearchResults-*`, `ImageSearch-Mac, ImageSearchResults-Mac`, `Search-Vision`), `behavior/22-empty-loading-error-states.md` | Covered |
| `ISEARCH-06` pagination and refresh preserving image search source | `ImageSearchResults-iPhone`, `ImageSearchResults-iPad`, `ImageSearchResults-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearchResults-*`, `ImageSearchResults-Mac`, `Search-Vision`) | Covered |
| `ISEARCH-07` filter rules and favorites row/grid actions parity | `ImageSearchResults-iPhone`, `ImageSearchResults-iPad`, `ImageSearchResults-Mac`, `Search-Vision` | `behavior/11-search.md` (`ImageSearchResults-*`), delegating to `behavior/03-front-page.md` (`Every gallery list`) and `behavior/12-quick-search.md` | Covered |
| `ISEARCH-08` privacy footer, zero local image storage, excluded from search history | `ImageSearch-iPhone`, `ImageSearch-iPad`, `ImageSearch-Mac`, `ImageSearchResults-*`, `Search-Vision` | `behavior/11-search.md` (`ImageSearch-iPhone, ImageSearch-iPad`, `ImageSearchResults-*`, `ImageSearch-Mac`, `Search-Vision`) | Covered |
| `ISEARCH-09` signed-in ExHentai search and signed-out prompt | `ImageSearch-Errors-States`, `ImageSearch-iPhone`, `ImageSearch-iPad`, `ImageSearch-Mac`, `ImageSearchResults-*` | `behavior/11-search.md` (`ImageSearch-Errors-States`, `ImageSearchResults-*`) | Covered (live ExHentai upload POST verified in Phase 29 UAT) |

## 3. Surface Structure Contract

Every visual dimension, surface ground, spacing, corner radius, and font style is read directly from the cited boards and `behavior/11-search.md`.

### 3.1 Search Entry Triggers

- **Search Root (`SearchRootView`):** Trailing toolbar places Image Search (`photo.badge.magnifyingglass`, accessible label `"Search by Image"`), Quick Search (`text.magnifyingglass`), and Filters (`line.3.horizontal.decrease`) in leading-to-trailing order across iPhone, iPad, macOS, and visionOS.
- **Keyword Search Results (`SearchView`):** On iPhone and iPad, `"Search by Image"` (`photo.badge.magnifyingglass`) sits in the trailing overflow menu alongside Seek to Date, Quick Search, and Save Search so the user can pivot without backing out. On macOS and visionOS, Image Search sits directly in the trailing toolbar.
- **macOS Menu Bar (`MacCommands`):** `Edit > Search by Image…` sits directly below `Find…` with shortcut `⇧⌘I`, opening `ImageSearchView` in the Search column.

### 3.2 Sheet-First Entry (`ImageSearchView`)

- **Presentation:**
  - **iPhone (`ImageSearch-iPhone`):** Large `.sheet` with hidden drag indicator, inline navigation title `"Image Search"`, leading `Button(role: .close)`, grouped `Form`, soft top and bottom scroll edge effects (`.platformScrollEdgeEffect`), and pinned bottom `.safeAreaBar`.
  - **iPad (`ImageSearch-iPad`):** Centered native form `.sheet` with the same grouped form, inline title, close button, and bottom action bar.
  - **macOS (`ImageSearch-Mac`):** Centered modal `MacSheet` (never a popover, so opening the system `PhotosPicker` panel never auto-dismisses the UI). Header title `"Image Search"`, no top-left close button, trailing bottom capsule bar with `"Cancel"` and `"Search"`.
  - **visionOS (`Search-Vision`):** Centered `VisionSheet` with the same photo section, options section, privacy footer, inline upload progress, and error banners.
- **Sections & States:**
  - **Section 0 (conditional inline error banner, `ImageSearch-Errors-States`):** Shown at top of form on Stage 1 error while keeping the chosen photo and toggles intact. Covers Rate Limited (`clock.badge.exclamationmark`), Exact-File Refusal (`photo.badge.exclamationmark` with plain borderless accent-tinted `"Match Similar Images"` recovery button below the hairline divider inside the grouped card alongside `"Change Photo"`), General Refused File (`photo.badge.exclamationmark`), Upload Network Error (`wifi.exclamationmark`), and Signed-Out ExHentai (`lock.circle.fill` with plain borderless accent-tinted `"Log In"` button below the hairline divider inside the grouped card).
  - **Section 1 (Photo Picker & Neutral Preview):** Uses out-of-process `PhotosPicker(matching: .images)` with zero photo library permission. Empty state shows the interactive `"Choose Photo"` card; loading state swaps to a centered `ProgressView` at equal height; selected state shows a neutral aspect-fit thumbnail preview (zero filename, asset ID, file size, or EXIF anywhere) above a `"Change Photo"` (`photo.on.rectangle`) button row.
  - **Section 2 (`"Options"`):** `"Match Similar Images"` toggle (ON by default) and `"Search Covers Only"` toggle (OFF by default), followed by the always-visible verbatim privacy footer.
  - **Upload In-Flight (`ImageSearch-Uploading-iPhone`, `ImageSearch-Mac`):** Locks sheet dismissal (`.interactiveDismissDisabled(true)`), disables `"Change Photo"`, both toggles, and Close; bottom bar transitions to `"Uploading Image…"` + tabular percentage + determinate linear `ProgressView` (indeterminate fallback if progress unavailable) + `"Cancel"`. Cancelling aborts the task immediately and preserves the selected photo and option toggles.

### 3.3 Image Search Results (`SearchView` in `.image` Mode)

- **Navigation & Chrome (`ImageSearchResults-iPhone`, `ImageSearchResults-iPad`, `ImageSearchResults-Mac`, `Search-Vision`):**
  - Neutral inline title `"Image Search Results"` (with subtitle `"Search"` on macOS and visionOS); never displays any filename or `fs_from`.
  - Hides the keyword `.searchable` field and hides `Save Search`; records zero Search History entries and emits zero keyword search analytics.
  - Active toolbar controls: `GalleryLayoutPicker` (iOS/iPadOS only), Image Search (`photo.badge.magnifyingglass`), `Filters` (`line.3.horizontal.decrease`), and `Seek to Date` when available.
  - Re-searching from results replaces the active image search source in place rather than stacking duplicate results pages.
- **Compact Scrollable Header (`ImageSearchHeader`):** Sits at the top of the list/grid scroll content (scrolls away with content). Shows the transient in-memory preview thumbnail (neutral `photo` fallback if absent, hidden from VoiceOver), neutral heading (zero filename), active option chips (`"Match Similar Images"` and/or `"Search Covers Only"` when ON), and a trailing `"Edit Image Search"` / `"Edit"` capsule button that reopens `ImageSearchView` with active preview and options.
- **Results, Pagination, Filtering & Favorites Parity:** Reuses `GalleryList` (iPhone list / grid, iPad list / grid, macOS grid, visionOS grid), cursor pagination (`next=`) preserving `f_shash`, pull-to-refresh and macOS `⌘R` re-GETting page 1 of `resultURL` without re-uploading bytes, live in-place `Filters` / Filter Rules / `SiteListSkip` / `FilteredEmptyView`, and unified Favorites context menu + VoiceOver `FavoriteCategoryPickerSheet`.
- **Empty & Stage 2 Error States:**
  - Zero hits (`ImageSearchResults-NoHits-iPhone`): dedicated `ImageSearchNoHitsView` below `ImageSearchHeader` (`photo.badge.questionmark`, `"No Matching Galleries"`, broadening guidance, `"Edit Image Search"` glass capsule button + `"Choose Photo"`), wrapped in `ViewThatFits` with a `ScrollView` fallback at AX1-AX5.
  - Stage 2 network error: `ErrorView` with `Retry` (re-GETs `resultURL` without re-uploading).
  - Stage 2 signed-out ExHentai: `NotLoginView` with `"Log In"`.

## 4. Pointer, Keyboard, and Gaze Contract

Summarized strictly from `../ehpanda-design/app/behavior/11-search.md` (apply hover from live input availability, never device idiom):

| Platform / Input | Control / Surface | Behavior |
| --- | --- | --- |
| Live pointer hover (iOS/iPadOS with pointer, macOS, visionOS) | `ImageSearchView` picker card, `"Change Photo"`, and inline error recovery rows (`"Match Similar Images"`, `"Log In"`) | `.cellRowHover()` |
| Live pointer hover | `ImageSearchView` option switches | `SwitchTrackHoverShape()` (native AppKit switch hover on macOS) |
| Live pointer hover | `"Search"`, `"Cancel"`, `"Edit Image Search"`, No-Hits action capsule | `.interactiveHover(.highlight, in: .capsule)` (with `.disabled` placed after hover modifier) |
| Live pointer hover | Result list rows / grid tiles | Standard `GalleryList` hover and secondary-click context menu per `behavior/03-front-page.md` |
| Hardware keyboard (iPadOS / macOS / visionOS) | Open Image Search | `⇧⌘I` on `SearchRootView`, `SearchView`, and macOS `Edit > Search by Image…` from any window destination |
| Hardware keyboard | Inside `ImageSearchView` | `Tab` traverses controls in reading order; `Space` toggles switches or activates buttons; `⌘↩` (and `Return` on macOS) starts search when enabled; `Esc` cancels an in-flight upload (preserving photo & toggles) or dismisses the idle sheet |
| Hardware keyboard | Inside `ImageSearchResults` | `⌘R` reloads page 1 of `resultURL` without re-uploading; `⌘F` is disabled because `.searchable` is hidden |
| visionOS gaze & pinch | Toolbar buttons, sheet controls, result cells | Eye gaze highlights interactive controls and cells; pinch activates or opens Detail; pinch-and-hold or indirect secondary click opens result cell context menu; no drag |

## 5. Accessibility, Dynamic Type, and Reduce Motion Contract

Summarized strictly from `../ehpanda-design/app/behavior/11-search.md`:

- **VoiceOver Reading Order (`ImageSearchView`):** `Close` (iOS/iPadOS) -> `"Image Search"` (header trait) -> inline Section 0 error banner when present (receives focus + error haptic on Stage 1 error) -> `"Choose Photo"` (or `"Selected photo for image search"` image trait with zero filename, followed by `"Change Photo"`) -> `"Options"` (header trait) -> `"Match Similar Images"` switch -> `"Search Covers Only"` switch -> privacy footer -> `"Search"` (or `"Uploading image, <percent>%"` progress status + `"Cancel"` while uploading).
- **VoiceOver (`ImageSearchResults`):** Toolbar Image Search button announces `"Search by Image"`; `ImageSearchHeader` preview thumbnail is `accessibilityHidden(true)`, heading carries neutral text (zero filename), active chips and `"Edit Image Search"` read in order; result rows and grid tiles inherit full `GalleryList` VoiceOver actions including `FavoriteCategoryPickerSheet` from the Actions rotor.
- **Voice Control:** Every visible button and switch responds to its visible localized label (`"Search by Image"`, `"Choose Photo"`, `"Change Photo"`, `"Match Similar Images"`, `"Search Covers Only"`, `"Search"`, `"Cancel"`, `"Edit Image Search"`).
- **Dynamic Type (`xSmall` through `AX5`):** Navigation bars stay at system bar sizing; all sheet labels, toggle titles, privacy footer, error banners, progress labels, header text/chips, and button titles scale freely without truncation or `.minimumScaleFactor` / `.dynamicTypeSize(...)` caps. At `AX1` through `AX5`: thumbnail preview stays bounded; error banner symbols stack above text; upload label and percentage stack vertically; `ImageSearchHeader` stacks thumbnail + heading, wrapping chips, and full-width edit button; `ImageSearchNoHitsView` uses `ViewThatFits` with a `ScrollView` fallback so actions never clip.
- **Reduce Motion (`@Environment(\.accessibilityReduceMotion)`):** Preview updates, error banner appearances, progress state transitions, and live re-filtering switch immediately or use a crisp opacity crossfade without spring bounce or position animation. Register any new `reduceMotion` gates in `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`.
- **Contrast & Non-Color Cues:** Error states always pair semantic destructive color with an explicit SF Symbol (`clock.badge.exclamationmark`, `photo.badge.exclamationmark`, `wifi.exclamationmark`, `lock.circle.fill`) and clear prose; disabled `"Search"` uses distinct disabled fill/label states.

## 6. Copywriting Contract

All 23 new keys across all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) are approved and stored in `.planning/phases/29-image-search/29-STRINGS.json`, targeting `AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings`. Plan `29-02` imports all 23 keys verbatim and verifies `Scripts/catalog/check_catalogs.py` exits 0.

| Key | Catalog | English Value | Notes |
| --- | --- | --- | --- |
| `image_search` | `SearchFeature` | `Image Search` | Sheet navigation title |
| `image_search_entry_button` | `SearchFeature` | `Search by Image` | Toolbar accessibility label, overflow item, tooltip, macOS `Edit` menu command |
| `image_search_results_title` | `SearchFeature` | `Image Search Results` | Neutral results navigation title (zero filename) |
| `image_search_choose_photo` | `SearchFeature` | `Choose Photo` | Initial photo picker button and No-Hits secondary action |
| `image_search_change_photo` | `SearchFeature` | `Change Photo` | Replace selected photo button |
| `image_search_selected_photo_accessibility` | `SearchFeature` | `Selected photo for image search` | VoiceOver label for preview thumbnail (zero filename) |
| `image_search_start` | `SearchFeature` | `Search` | Primary sheet CTA button |
| `image_search_options_header` | `SearchFeature` | `Options` | Form section header |
| `image_search_use_similarity_scan` | `SearchFeature` | `Match Similar Images` | Similarity toggle (default ON) & exact-file recovery CTA |
| `image_search_only_search_covers` | `SearchFeature` | `Search Covers Only` | Covers toggle (default OFF) |
| `image_search_privacy_footer` | `SearchFeature` | `Your photo is uploaded to the site without its original filename to run the search. EhPanda doesn’t keep the photo or save the search to your history.` | Entry sheet privacy footer |
| `image_search_uploading` | `SearchFeature` | `Uploading Image…` | Upload progress label |
| `image_search_uploading_progress_accessibility` | `SearchFeature` | `Uploading image, %#@percent@%%` | VoiceOver progress readout (`percent`: `lld`, CLDR `one`/`other` for `en`/`de`, `other` for CJK; literal `%` escaped as `%%` in `.xcstrings`) |
| `image_search_no_hits_title` | `SearchFeature` | `No Matching Galleries` | Dedicated no-hits heading |
| `image_search_no_hits_description` | `SearchFeature` | `Try another photo. You can also broaden your search by turning on Match Similar Images or turning off Search Covers Only.` | Dedicated no-hits body |
| `image_search_no_hits_action` | `SearchFeature` | `Edit Image Search` | No-Hits primary CTA and `ImageSearchHeader` button |
| `image_search_rate_limited_title` | `SearchFeature` | `Too Many Searches` | Rate-limit banner heading |
| `image_search_rate_limited_description` | `SearchFeature` | `The site limits how often you can search by image. Wait a moment, then try again.` | Rate-limit banner body (no fake countdown) |
| `image_search_refused_file_title` | `SearchFeature` | `Image Not Accepted` | Refused file banner heading |
| `image_search_refused_file_description` | `SearchFeature` | `The site didn’t accept this image format or file size. Choose a smaller JPEG or PNG image and try again.` | Server / general refusal body |
| `image_search_exact_file_refused_description` | `SearchFeature` | `Exact matching can’t convert or resize this photo without breaking the match. Turn Match Similar Images back on, or choose an original JPEG, PNG, or GIF within the size limit.` | Exact-file mode refusal body |
| `image_search_network_error_title` | `SearchFeature` | `Network Error` | Stage 1 upload network error heading |
| `image_search_network_error_description` | `SearchFeature` | `The image couldn’t be uploaded because of a network error. Check your network connection, then try again.` | Stage 1 upload network error body |

Reused shipped keys (no duplicate catalog entries): `Resources` `.cancel`, `.edit`, `.login`, `.retry`, `.search`; `AppComponents` `need_login` (`"Log in to use this feature."`, exposed as a static `LocalizedStringResource` on `NotLoginView` in Plan `29-02`).

## 7. Verification Index

| Board | Built By | Live / Advisory Check |
| --- | --- | --- |
| `Search-iPhone`, `Search-Empty-iPhone`, `Search-iPad` (updated trailing toolbar) | `29-04` | `29-04`, `29-05` (`snapshot_advisory.py --groups search`) |
| `SearchResults-iPhone`, `SearchResults-iPad` (overflow `"Search by Image"`) | `29-04` | `29-04`, `29-05` |
| `ImageSearch-iPhone`, `ImageSearch-iPad` | `29-03` | `29-03`, `29-05` |
| `ImageSearch-Uploading-iPhone` | `29-03` | `29-03`, `29-05` |
| `ImageSearch-Errors-States` | `29-03` | `29-03`, `29-05` |
| `ImageSearchResults-iPhone`, `ImageSearchResults-iPad` | `29-04` | `29-04`, `29-05` |
| `ImageSearchResults-NoHits-iPhone` | `29-04` | `29-04`, `29-05` |
| `Search-Mac`, `SearchResults-Mac`, `ImageSearch-Mac`, `ImageSearchResults-Mac` | `29-03`, `29-04` | `29-05` (macOS build + UI tests + live comparison) |
| `Search-Vision` | `29-03`, `29-04` | `29-05` (visionOS build check + simulator check) |
