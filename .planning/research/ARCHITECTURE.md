# Architecture Research

**Domain:** Native iOS client for a gallery website (SwiftUI + The Composable Architecture, local Swift package, swift-sharing persistence, string catalogs). Milestone "New Platforms & Requested Features", 15 features on an existing codebase.
**Researched:** 2026-12-13
**Confidence:** HIGH for integration points (read from the code at the current `develop` tree); MEDIUM for site-facing requests (taken from the app's own fixtures and public client behaviour, not run against a signed-in account); LOW where marked "unverified".

Scope: the 15 items of the brief. macOS and visionOS are out of scope here, but every new UIKit or private-API seam below is named so the platform research can gate it.

## Standard Architecture

### System Overview (as it is today)

```
┌───────────────────────────────────────────────────────────────────────────┐
│ App shell  App/EhPandaApp.swift  ->  AppFeature (AppReducer, TabBarView)    │
│ Sheets: GallerySheetView (deep link / iPad), SettingView, NewDawn, ErrorInfo │
├───────────────────────────────────────────────────────────────────────────┤
│                      Feature reducers (@Reducer, "Reducer" suffix)          │
│  Home*  Search*  Favorites  Downloads  Setting*   <- tab hosts of lists     │
│  GalleryReducer (detail)  PreviewsReducer  CommentsReducer  GallerySearch   │
│  GalleryReadingReducer (list -> reader, no detail)   ReadingReducer (reader)│
│  Hosts stack GalleryPath (gallery | previews | comments | gallerySearch |   │
│  galleryInfo) and route through GalleryNavigation.nextScreen                │
├───────────────────────────────────────────────────────────────────────────┤
│                      Shared UI                                              │
│  GalleryListComponents: GalleryList (row/grid), cells, GalleryAnchoredList   │
│  AppComponents: toasts (AppAlertState), hover, privacy mask, sheet bits      │
├───────────────────────────────────────────────────────────────────────────┤
│                      Clients (@Dependency, live/preview/test values)        │
│  GalleryClient  HomeClient  EhSettingClient  MyTagsClient  DownloadClient    │
│  ClipboardClient  HapticsClient  CookieClient  ImageClient  FileClient ...   │
├───────────────────────────────────────────────────────────────────────────┤
│  NetworkingFeature (Request+*.swift, one struct per request)                 │
│  ParserFeature (Parser+*.swift, Kanna HTML)   AppModels (models, URLUtil)    │
├───────────────────────────────────────────────────────────────────────────┤
│  Persistence: swift-sharing in AppModels/Persistence/AppSharedKeys.swift     │
│  appStorage (setting, user, galleryHistory, filters, savedSearches,          │
│  blockedCommentUsers ...)  and inMemory (greeting, tagTranslator, ...)       │
│  Strings: 27 .xcstrings catalogs, locales = knownRegions in the .pbxproj     │
└───────────────────────────────────────────────────────────────────────────┘
```

### Component Responsibilities (the ones the 15 features touch)

| Component | Responsibility | File(s) |
|-----------|----------------|---------|
| `ReadingReducer` | Reader state: `ReaderPosition` (single page truth), image URL fetch, progress flush on dismiss | `AppPackage/Sources/ReadingFeature/ReadingReducer*.swift`, `Support/ReaderPosition.swift` |
| `ReadingView`, `AdvancedList`, `HorizontalPager` | Vertical strip (`AdvancedList`, `.scrollPosition(anchor: .center)`) and horizontal pager; `isActive` page drives animated-image playback | `ReadingFeature/ReadingView.swift`, `Support/AdvancedList.swift`, `ReadingViewComponents.swift` |
| `GalleryReadingReducer` | Opens the reader straight from a list row, with no detail beneath; every host embeds it with `Scope` and `.galleryReading(store)` | `GalleryFeature/GalleryReading/` |
| `GalleryReducer` (+Fetch, +Actions, +Download, +MyTags) | Detail screen: favorite/unfavorite, tag votes, My Tags, history write (`saveGalleryHistory`) | `GalleryFeature/GalleryReducer*.swift` |
| `GalleryList` | The one row/grid list used by 8 hosts (Search, Favorites, Toplists, Popular, Watched, History, FrontPage, GallerySearch); today its only row menu item is Read | `GalleryListComponents/GalleryList.swift` |
| `GalleryClient` | Single seam for every site list fetch (13 closures) and the gdata metadata fetch | `GalleryClient/GalleryClient.swift`; Home root keeps its own `HomeClient` |
| `EhSettingClient` | The three requests of the site settings page, including `performProfileAction` | `EhSettingClient/EhSettingClient.swift` |
| `FavoritesReducer`, `DownloadsReducer`, `DownloadRowReducer` | Favorites folders and paging; downloads list with per-row confirmation dialogs | `FavoritesFeature/`, `DownloadsFeature/` |
| `Setting` model | Whole-struct `appStorage("setting")`, hand-written decode, additive fields stored optional | `AppModels/Persistent/Setting.swift` |
| `HomePaneSheet` | Existing UIKit bridge to `UISheetPresentationController` | `HomeFeature/HomePaneSheet.swift` |

## Recommended Project Structure (new vs modified)

New modules follow the existing rules: `Reducer` suffix, a `.swiftlint.yml` with `parent_config: ../../../.swiftlint.yml`, a target in `AppPackage/Package.swift`, a mirrored test target, and any new `appStorage` key declared in `AppSharedKeys.swift` (test suites that reach it need `.isolatedAppStorage`, enforced by `Scripts/lint/app_storage_isolation.py`).

```
AppPackage/Sources/
├── AppModels/
│   ├── Persistent/BlockRules.swift          # NEW  rule model + schema version (LOCAL-BLOCK-RULES)
│   ├── Persistent/Setting.swift             # MOD  optional fields: landscape width, volume paging
│   ├── Persistence/AppSharedKeys.swift      # MOD  .blockRules (appStorage), .favoriteMarks (inMemory)
│   ├── Support/ImagePlaceholderFingerprint  # MOD  second 509 fingerprint (509s.gif)
│   ├── Support/ImageLimit.swift             # NEW  quota, GP, credits, mode, reset cost models
│   ├── Utilities/URLUtil.swift              # MOD  tag search URL, image-search URL, home.php, exchange.php
│   └── Gallery/GalleriesResult (+hiddenCount)  # MOD additive field
├── NetworkingFeature/
│   ├── Request+Favorites.swift              # NEW  FavoritesBatchRequest (move/remove many)
│   ├── Request+ImageSearch.swift            # NEW  multipart upload, follows redirect to list HTML
│   ├── Request+ImageLimit.swift             # NEW  home.php, exchange.php, reset/unlock POSTs
│   ├── Multipart.swift                      # NEW  small multipart body builder
│   └── Request+Account.swift                # MOD  FavorGalleryRequest keeps the add call only
├── ParserFeature/
│   ├── Parser+ImageLimit.swift              # NEW  home.php limits box + exchange.php balances
│   └── Parser+Profile.swift / Parser+Misc   # MOD  only if the clone needs more of the uconfig page
├── FavoritesClient/                         # NEW  add / move / remove, one dependency
├── ImageLimitClient/                        # NEW  fetch status, reset, unlock (wraps the requests)
├── ImageLimitFeature/                       # NEW  ImageLimitReducer + row view + confirm dialog, shared by Setting and Reader
├── VolumeButtonClient/                      # NEW  the private hook behind an AsyncStream, iOS-only, isolated
├── GalleryListComponents/                   # MOD  row/grid menu seam + selection mode
├── AppComponents/                           # MOD  SelectionToolbar, SheetDetentBridge (UIKit), CopyText helper
├── GalleryFeature/                          # MOD  tag/title copy, favorite menu, GallerySheetView bridge
├── ReadingFeature/                          # MOD  see per-feature table
├── ReadingSettingFeature/                   # MOD  two new rows
├── FavoritesFeature/, DownloadsFeature/     # MOD  selection state and bulk actions
├── SearchFeature/                           # MOD  image search entry and source
├── SettingFeature/                          # MOD  Account row, block rules screen, profile clone
└── HomeFeature/, GalleryClient/             # MOD  filter hook on list results
```

### Structure Rationale

- **New clients, not new reducers, own site calls.** `GalleryClient`, `EhSettingClient`, `MyTagsClient` show the pattern: one dependency per concern, `live` forwards to `Request` structs, `unimplemented` for tests. `FavoritesClient` and `ImageLimitClient` follow it.
- **`ImageLimitFeature` is a module of its own** because two features that must not depend on each other need it: `SettingFeature` (Account row) and `ReadingFeature` (limit error). `ReadingFeature` already imports `NetworkingFeature`, so the chain `ReadingFeature -> ImageLimitFeature -> ImageLimitClient -> NetworkingFeature` adds no cycle.
- **`VolumeButtonClient` is isolated** so the private API sits behind one `#if os(iOS)` file, one `.swiftlint.yml`, and a `noop` value for previews, tests and other platforms.
- **Persisted settings stay in `Setting` as optional storage** (the webtoon preference at `Setting.swift` is the precedent), so no schema bump and no migration are needed for the two reader settings.

## Architectural Patterns

### Pattern 1: Embedded scope reducer plus view modifier (host-agnostic behaviour)

**What:** `GalleryReadingReducer` is a small reducer with its own `State`, `Action`, toast and `flushAction`, scoped into each host (`Scope(\.reading, action: \.reading, GalleryReadingReducer.init)`) and presented by `.galleryReading(store.scope(...))`. Hosts only embed it and forward the scene-phase flush.
**When to use:** any behaviour needed by several list hosts: the favorites row actions and (if chosen) a block-rule "hide" action.
**Trade-offs:** one edit per host (8 for lists) but no behaviour duplication. Alternative is a delegate per host, which duplicates logic eight times.

### Pattern 2: Session-scoped in-memory shared key for cross-screen overlays

**What:** `@Shared(.greeting)` (`AppSharedKeys.swift`) is an `inMemory` key written by two features through a merge rule. The same shape suits `favoriteMarks: [gid: Int?]`: written when a favorites action succeeds, read by `GalleryList` and by detail.
**When to use:** the 8 hosts hold galleries in different shapes (`rawGalleries[Int: [Gallery]]` in Favorites, flat arrays elsewhere). Mutating each host's array is error-prone; an overlay applied at render time updates every list, and detail, at once.
**Trade-offs:** an overlay can go stale when the site changes elsewhere; reset on launch and on pull-to-refresh of a host (the host's fresh parse wins by clearing the entry).

### Pattern 3: Pure engine plus thin client hook (moderation precedent)

**What:** comment moderation is a pure `CommentFilter` over a bundled term list, a persisted `blockedCommentUsers` key, and a Setting screen (`SettingFeature/BlockedUsers`). The block-rules engine repeats it: pure matcher in `AppModels`, key `.blockRules`, screen beside Blocked Users.
**When to use:** LOCAL-BLOCK-RULES. Test the matcher with plain Swift Testing, no store.

### Pattern 4: Additive optional fields on whole-struct persisted models

**What:** `Setting` decodes with `decodeIfPresent` for fields added after v1 (`webtoonVerticalReadingPreference`, `orientationReadingPreferences`), exposed through a computed non-optional property. Add the field to `CodingKeys` and `init(currentFrom:)`.
**When to use:** LANDSCAPE-WIDTH (`landscapeStripWidthPercent`), VOLUME-PAGING (`turnsPagesWithVolumeButtons`). `Setting.schemaVersion` stays 2.

### Pattern 5: UIKit sheet bridge (precedent exists)

**What:** `HomeFeature/HomePaneSheet.swift` already configures `UISheetPresentationController` from SwiftUI. TAG-SEARCH-IPAD needs a much smaller sibling that only reads the hosting sheet and sets `selectedDetentIdentifier`; SwiftUI `presentationDetents` is not honoured for iPad form sheets, which is why a bridge is needed.

## Data Flow

### Row action flow (FAVORITES-ACTIONS, shared with MULTI-SELECT)

```
Row long press / heart menu (GalleryList cell)
    ↓ closure from host: GalleryRowActions (favorite state, folders, callbacks)
GalleryFavoritesReducer (scoped in each host, owns toast + in-flight gids)
    ↓ FavoritesClient.add / move / remove     (site call)
    ↓ success
@Shared(.favoriteMarks) updated  ->  GalleryList re-renders heart + menu everywhere
    ↓ delegate .didChange(gids, slot)  ->  Favorites host removes/moves the row; Detail refetch not needed
```

### List fetch with local filtering (LOCAL-BLOCK-RULES)

```
Host reducer -> galleryClient.fetchXxx
    -> live closure: Request -> parsed [Gallery]
    -> BlockedGalleryFilter(rules, user.myTags hidden flags, filter)    <- pure engine
         missing tags? -> fetchGalleriesMetadata(gid/token batch)        <- existing gdata path
    -> GalleriesResult(galleries: kept, hiddenCount: n)
Host: page came back empty but has next page -> send fetchMore (same loop FavoritesReducer already has)
```

### Image limit (IMAGE-LIMIT)

```
Account row / Reader limit error
    ↓ ImageLimitReducer.onPresented  -> ImageLimitClient.fetchStatus (home.php box + exchange.php)
    ↓ user taps Reset or 24-hour Unlock -> confirmation dialog with cost from the parsed page
    ↓ ImageLimitClient.reset/unlock -> refetch status -> toast; reader retries the failed page
Detection: ImageClient.fetchReaderImageAsset + DownloadClient fingerprint -> AppError.imageLimitReached
```

### State Management

```
@Shared(.setting) ----> ReadingReducer / ReadingSettingReducer (direct shared writes, no action)
@Shared(.user).myTags -> block engine, tag menus      @Shared(.galleryHistory) -> read flag, resume page
@Shared(.favoriteMarks)  (new, inMemory)  <-> GalleryFavoritesReducer, GalleryList, GalleryReducer
@Shared(.blockRules)     (new, appStorage) <-> block-rules screen, GalleryClient live hook
```

### Key Data Flows (per feature, with files)

| # | Feature | Integration points | New vs modified |
|---|---------|--------------------|-----------------|
| 1 | O-1 READ-FLAG-THUMB | Thumbnail taps send `.updateReadingProgress(page)` then open the reader (`GalleryView.swift` preview strip; `PreviewsView.swift`). `GalleryReducer.updateReadingProgress` upserts in place and never calls `recordGalleryOpen`; `recordGalleryOpen` runs only in `GalleryReducer.handleOnPresented` (`+Actions.swift`). The list shortcut (`GalleryReadingReducer.open`) also never records an open. Seam: record once where every host converges, `ReadingReducer` `.onPresented` (`ReadingReducer+Body.swift`), through `@Shared(.galleryHistory)` `recordGalleryOpen`. | MOD `ReadingReducer+Body.swift`; test in `ReadingFeatureTests`. Exact failing path not reproduced (needs one on-device trace before planning). |
| 2 | O-2 READER-CURRENT-PAGE | Vertical strip names the page under `.scrollPosition($position, anchor: .center)` (`AdvancedList.swift`); `isActive` is `index == activeStackIndex` from `store.position.displayedPage` (`ReadingView.imageStack`), and `AnimatedImage(isAnimating: .constant(isActive))` plays only that page (`ReadingViewComponents.swift`). A short first or last page can never reach the center, so it is never active. Fix at the scroll-geometry layer: when the content offset is at the top or bottom edge, report the first or last page as shown. | MOD `AdvancedList.swift` (`onScrollGeometryChange` edge rule), `ReaderPosition.swift` if the settle report changes, tests in `ReadingFeatureTests` list tests. No new module. Heavily documented geometry; expect device checks. |
| 3 | #466 TAG-COPY | `TagRow.tagContextMenu` (`GalleryView+Subviews.swift`) gets a Copy `Menu`. Copy goes through a reducer action so the toast and haptic match Info/Torrents: add `.copyText(String)` to `GalleryReducer` (it has `toast` but no clipboard dependency yet). Search URL: new `URLUtil` builder for the tag page. | MOD `GalleryView+Subviews.swift`, `GalleryReducer(+Actions)`, `URLUtil.swift`, GalleryFeature catalog. Needs the shared copy helper (see Shared Foundations). |
| 4 | #341 TITLE-COPY | Title is a `Button` toggling expansion (`GalleryView+HeaderSection.swift`, `textColumn`); add `.contextMenu` with Copy Original Title and Copy Japanese Title (disabled when `gallery.jpnTitle` is nil). Same `.copyText` action. | MOD `GalleryView+HeaderSection.swift`, `HeaderActionsLayout` if the title is hoisted, `GalleryReducer`. |
| 5 | #434 TAG-SEARCH-IPAD | The sheet is `TabBarView`'s `.sheet(item: $store.scope(\.presentationState.$gallery ...))` hosting `GallerySheetView`; tag search is `.gallerySearch` pushed on `GallerySheetReducer.path`. Trigger derives from state with no new reducer state: `store.path.last` is `.gallerySearch`. A representable inside `GallerySheetView` finds `sheetPresentationController` and moves between medium/large detents; shrink after the Back slide (timing noted in the candidate). | NEW `AppComponents/SheetDetentBridge.swift` (UIKit, iOS-only); MOD `GallerySheetView.swift`. Sibling of `HomePaneSheet`. |
| 6 | #479 READER-SWIPE-CLOSE | Existing dismiss: `controlPanelDismissGesture` on the X button, `gestureHandler.onControlPanelDismissGestureEnded` (`ReadingView+Gestures.swift`, `GestureHandler.swift`). New: a close-gesture state machine (idle, tracking, armed, popped, cancelled) driven by a `DragGesture` on the pages (horizontal modes) or an edge-swipe region (vertical mode), disabled when `gestureHandler.scale != 1`. It must coexist with `PageTapGesture`/`magnificationGesture` (already composed through `SimultaneousGesture` in `AdvancedList`). Bubble is a pure SwiftUI overlay driven by the machine's progress. Ending calls the existing `.onPerformDismiss` so the synchronous progress flush still runs. Haptics: `HapticsClient` only exposes `generateFeedback(style)` and notification feedback, so add `intensity`-capable feedback (impact with intensity, rigid/soft) as an additive client closure. | NEW `ReadingFeature/Support/CloseSwipe*.swift` (state machine, bubble view, pure and unit-testable), MOD `ReadingView.swift`, `ReadingView+Gestures.swift`, `HapticsClient` (additive closure, update `noop`/`unimplemented`). No reducer state needed beyond the existing dismiss action; keep the machine view-local so it does not churn the store at drag frequency. |
| 7 | #305 FAVORITES-ACTIONS | See Shared Foundations 1 and 2. Detail: heart menu in `GalleryView+HeaderSection.swift` (today category menu shows only when not favorited) calls the existing `.favorGallery(slot)` for add and a new move action; row/grid menus via `GalleryList`. `FavoriteMarks` overlay feeds `GalleryFavoriteHeart`. Favorites host handles remove/move by dropping the row from `rawGalleries[favoritesIndex]` (Remove) and from the current folder only (Move; stays in All, index -1). Downloads and History rows read the last known state (`Gallery.favoriteTagIndex`) plus the overlay. Hidden when signed out (`cookieClient.didLogin` / `@SharedReader(.didLogin)`). | NEW `FavoritesClient`, `GalleryFavoritesReducer` (in `GalleryFeature`, next to `GalleryReadingReducer`), `Request+Favorites.swift`; MOD `GalleryList.swift` (+ both cell types), `GalleryReducer+Fetch.swift` (use the client), all 8 list hosts (embed scope + modifier), `DownloadsView` rows, `Request+Account.swift`. |
| 8 | #338 LANDSCAPE-WIDTH | Strip width is whatever the list offers: `StripPageLayout` sizes a page to the proposed width (`Support/UnloadedPage.swift`) and `AdvancedList` re-positions on container width change. Cap the width once, at the list content (`.frame(maxWidth:)` centred on the `LazyVStack`, not per page), so the scroll container width, the width-change re-positioning and `AboveScreenHeightLock` keep their inputs. Setting row in `ReadingSettingView` shown only for landscape plus vertical. | MOD `Setting.swift` (optional field + CodingKeys), `ReadingSettingView.swift`, `AdvancedList.swift`/`ReadingView.pages`, ReadingSetting catalog. Interacts with O-2 (same file) and READER-SWIPE-CLOSE (edge region sits outside the narrowed strip). |
| 9 | #350 PROFILE-CLONE | Entry is `.createDefaultEhProfile` (`SettingReducer+Body.swift`), reached from `handleFetchEhProfileIndexDone` when the verify request says the profile is missing. Route the whole sequence through `EhSettingClient`: `fetchSettings` (read the one profile, its `EhSetting.ehProfiles.count`), `performProfileAction(.create, name: "EhPanda")`, select the new profile (`profile_set`), then `submitChanges` with the copied values. The `EhSetting` model already carries every field `SubmitEhSettingChangesRequest` posts. With more than one profile, skip the copy. Pure function `EhSetting.cloned(forNewProfile:)` keeps the copy testable. | MOD `SettingReducer+Body.swift`, `EhSettingClient` (the comment there says the create request is outside the client; bring it in), `EhSetting+Extensions.swift`. Writes to the user's site account: success and failure are both silent today, add a failure log. |
| 10 | #467 VOLUME-PAGING | New `VolumeButtonClient` (stream of `.up/.down`, `start/stop`), live value uses the private button hook and HUD hide in one iOS-only file; `noop` elsewhere. `ReadingReducer` starts it in `.onPresented` and stops it on dismiss and scene change when the setting is on, and maps events to the existing `.turn(toPage:)` via the same `PageHandler.page(turningFrom:by:...)` used by tap zones (`ReadingView.turnPage(by:)`). Fail silently when the hook is unavailable. | NEW `VolumeButtonClient`; MOD `Setting.swift`, `ReadingSettingView.swift`, `ReadingReducer(+Body)` (effect with cancel id), `Package.swift`. Spike evidence says it works; the phase tests silent switch, headphones, battery. |
| 11 | #321 LOCAL-BLOCK-RULES | Single choke point: `GalleryClient.live` closures (and `HomeClient` for Home root's Front Page, Popular, Toplists carousel fetches). Rules: My Tags hidden flags first (`@Shared(.user).myTags`, enabled tag sets, `MyTag.isHidden`), then own rules (title, uploader, tag, namespace) in `.blockRules`. Rows without tags (compact/thumbnail layouts) are enriched through `fetchGalleriesMetadata` (gdata, `Request+GalleriesMetadata.swift`). Popular also applies `Filter.minRating`/page range on device. Not applied to Favorites, History, Downloads. | NEW `AppModels/Persistent/BlockRules.swift`, engine, Setting screen next to `BlockedUsers`; MOD `GalleryClient.swift`, `HomeClient.swift`, `GalleriesResult` (+`hiddenCount`), list hosts for the "empty page, more pages" continue (reuse `FavoritesReducer` loop shape), `AppSharedKeys.swift`. |
| 12 | #254 IMAGE-SEARCH | Result is an ordinary list page, so `Parser`/`GalleriesResult` are reused. Request: multipart POST of the image to the site's image-lookup endpoint (host differs for ExHentai; cookies required), following the redirect to the list HTML (`fetch` uses `URLSession`, which follows redirects). Search state needs a source: `SearchReducer` today is keyword-only (`fetchGalleries(String?)`); add `SearchSource` (keyword or image query) and a next-page URL cursor (the site's Next link carries the shash; `fetchDateSeekGalleries(host, url)` already fetches an arbitrary URL). Picker: SwiftUI `PhotosPicker` (no permission prompt). Results go through the block-rule filter. | NEW `Request+ImageSearch.swift`, `Multipart.swift`, `GalleryClient` closure `fetchImageSearchGalleries`, picker view in `SearchFeature`; MOD `SearchReducer.swift`, `SearchRootView`, `URLUtil.swift`. Endpoint and form fields are unverified (see Integration Points). |
| 13 | MORE-LANGUAGES | Locales come from `knownRegions` in `EhPanda.xcodeproj/project.pbxproj`; `Scripts/catalog/check_catalogs.py` reads them and fails any key missing any locale (including `shouldTranslate: false` keys). About 27 catalogs, 1.3 MB today. The checker hard-codes plural rules (`OTHER_ONLY_LOCALES = ja, ko, zh-Hans, zh-Hant`; en equals de), `CatalogTextTests` asserts exactly six locales, and `TranslatableLanguage` maps tag-translation languages. Reader already normalises layout direction explicitly (`ReadingView.swift` pager sets `.environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)` and re-normalises pages to LTR; `ControlPanel.swift` pins parts to LTR), so RTL audit starts there. | MOD `project.pbxproj` (`knownRegions`), `Info.plist` localizations if listed, `check_catalogs.py` (plural categories for ar, ru, pl, cs, sk, sl, hr, uk, lt, he; other-only for th, vi, id, ms, bn?, etc. per CLDR), `CatalogTextTests`, every catalog. Add locales last (see Build Order). |
| 14 | R-2 IMAGE-LIMIT | See Shared Foundation 6. Detection: `ImagePlaceholderFingerprint` (byte count + SHA-1 of the 509 asset, used by `ImageClient` and `DownloadClient`) and the URL suffix list `imageLimitReachedImageURLSuffixes` (`DownloadClient+Manager.swift`) know only `509.gif`; add the `509s.gif` fingerprint and URL suffix together so reader and downloads stay in lockstep. Reader: the failed page currently shows only a reload button (`ImageContainer`, `ReadingViewComponents.swift`); for `.imageLimitReached` show the Reset / Unlock action and embed `ImageLimitReducer` in `ReadingReducer`. Account row: `AccountSettingView` gets a section row; `SettingReducer` embeds the same reducer. | NEW `ImageLimitFeature`, `ImageLimitClient`, `Request+ImageLimit.swift`, `Parser+ImageLimit.swift`, fixtures; MOD `ImagePlaceholderFingerprint.swift`, `DownloadClient+Manager.swift` (+ validation helpers), `ReadingViewComponents.swift`, `ReadingReducer`, `AccountSettingView/Reducer`. |
| 15 | R-4 MULTI-SELECT | Favorites: selection state on `FavoritesReducer` (`isSelecting`, `selection: Set<String>`), toolbar actions Move / Remove call `FavoritesClient.move/remove(gids)`, which is one POST (site form posts `ddact` plus repeated `modifygids[]`; verified in the Favorites fixtures' JavaScript: `ddact` takes `delete` or `fav0`..`fav9`). Downloads: `DownloadsReducer` already has per-gid `deleteDownload`, `toggleDownloadPause` (direction read from `displayStatus`), `performQueueOperation`; batch Pause means toggling only `.active` rows, Resume only `.inactive`, Delete one confirmation on a stable toolbar control (project rule: no dialogs on containers). | MOD `GalleryList.swift` (selection binding + checkmarks, shared with item 7), `FavoritesReducer/View`, `DownloadsReducer`, `DownloadsView`; NEW `AppComponents/SelectionToolbar`. |

## Scaling Considerations

This is a single-user client; the scale questions are data size and surface area.

| Scale | Architecture adjustments |
|-------|--------------------------|
| 1 to 25 gallery list rows per page | Block filter and favorite overlay are O(n) per page; no concern. |
| Filtered page empty with more pages | Needs the continue-fetch loop; cap consecutive empty continues (for example 5) so a broad rule cannot walk a whole list in one gesture. |
| 47 locales x 27 catalogs | Catalog files grow about 8x in locale entries (largest today: `AppModels` 472 KB, `SettingFeature` 244 KB, `GalleryFeature` 199 KB); the checker and `CatalogTextTests` must stay fast; translation volume, not code, is the cost. |
| `galleryHistory` cap 1000 | Recording an open from the reader adds no new growth; the existing launch prune still applies. |

### Scaling Priorities

1. **First bottleneck:** translation effort per new string once 47 locales ship; hence the ordering below.
2. **Second bottleneck:** reader geometry. The vertical list and pager carry long measured-behaviour comments; every reader item risks the resume page, so batch reader work and test on device.

## Anti-Patterns

### Anti-Pattern 1: Mutating each host's gallery array after a favorites action

**Common mistake:** after Move or Remove, find the gallery in every host's state and edit it.
**Why it's wrong:** the 8 hosts store galleries differently (`rawGalleries[Int: [Gallery]]`, arrays, `IdentifiedArray` rows), and Detail holds its own copy.
**Do this instead:** one `favoriteMarks` overlay read at render time; only the Favorites host removes rows, by a delegate.

### Anti-Pattern 2: Using the add-favorite call to move a gallery

**Common mistake:** re-post `FavorGalleryRequest` with a new `favcat`.
**Why it's wrong:** it sends `favnote: ""` and would wipe a note written on the site (`Request+Account.swift`). The site's own Move uses the favorites form.
**Do this instead:** `FavoritesBatchRequest` with `ddact=favN` for Move and `ddact=delete` for Remove; reserve `FavorGalleryRequest` for adding a non-favorite.

### Anti-Pattern 3: Filtering in the view or per reducer

**Common mistake:** hide rows in `GalleryList` or in each of eight reducers.
**Why it's wrong:** pagination, "no more results" and the page cursor are computed from the unfiltered result; a view-level filter shows blank screens and breaks fetch-more triggers (`onScrollVisibilityChange` on the last row).
**Do this instead:** filter in the client layer, return `hiddenCount`, continue fetching when a page empties.

### Anti-Pattern 4: Adding locales to `knownRegions` early

**Common mistake:** add the 41 new locales at the start of the milestone.
**Why it's wrong:** `check_catalogs.py` then fails every new string in every phase until all 47 locales are filled.
**Do this instead:** build features with the six current locales, add the 41 at the end, and check right-to-left layout earlier with Xcode's right-to-left pseudolanguage (no catalog change).

### Anti-Pattern 5: Driving the close-swipe from the store

**Common mistake:** send an action per drag frame.
**Why it's wrong:** the reader store also drives page position and image loading; per-frame writes re-evaluate the whole reader.
**Do this instead:** keep the gesture state machine in a view-local value and send only `.onPerformDismiss` at the end.

### Anti-Pattern 6: Putting the volume hook in `ReadingFeature`

**Common mistake:** call the private selectors from the view.
**Why it's wrong:** untestable, breaks previews, and spreads the private surface.
**Do this instead:** `VolumeButtonClient` with a `noop`, one live file.

## Integration Points

### External Services

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| Site favorites page (`favorites.php`) | POST form: `ddact` (`delete`, `fav0`..`fav9`), `modifygids[]` (repeatable), `apply`. Already used for delete by `UnfavorGalleryRequest`. | Confirmed in the fixtures (`Parser/List/Favorites*List.html` script: `update_fav_action`, `check_favform`). Whether Move keeps the favorited date is unverified and must be checked in the app before Move ships. |
| Site image search | Multipart POST to the image-lookup endpoint on `upload.e-hentai.org` (E-Hentai) or the `exhentai.org/upload` path (ExHentai), fields for the file, similarity, covers-only, expunged; the response redirects to a list page with a `f_shash` query. | Not in the repo and not verifiable here; taken from other open clients. Treat as MEDIUM-LOW until the spike on a signed-in device. The brief says two hosts and a cookie for the second. |
| Site home page and exchange page (`home.php`, `exchange.php`) | GET + parse the Image Limits box (used, limit, reset cost, account or IP mode) and balances (GP, Credits); POST for Reset and 24-hour Unlock. | No fixture of either page exists; no parser exists. Capture signed-in fixtures first (reset and unlock form field names unverified). IP modes show no numbers. |
| Site settings page (`uconfig.php`) | `EhSettingClient` (fetch, submit, profile actions). | Request/parse already exist; clone is orchestration only. What the site seeds into a new profile is unverified; the clone overwrites it explicitly. |
| gdata API | `fetchGalleriesMetadata` batches gid/token pairs. | Reused to give tag-less rows tags for the block engine; respect the existing batch size and add a per-page memo so a re-filter does not refetch. |
| Photos | SwiftUI `PhotosPicker` | Out-of-process picker, no usage string needed (only `NSPhotoLibraryAddUsageDescription` exists in `App/Info.plist` for saving). |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| `GalleryList` <-> list hosts | Closures (`navigateAction`, `readAction`) today; add one `GalleryRowActions` value (menu builder + selection binding) | Single API change that serves items 7 and 15; all 8 call sites update together. |
| `GalleryFeature` <-> `FavoritesFeature` | Delegate from `GalleryFavoritesReducer` | `FavoritesFeature` already imports `GalleryFeature`; keep the reducer in `GalleryFeature`. |
| `ReadingFeature` <-> `ImageLimitFeature` | Child `Scope` plus a delegate `.retryPage(Int)` | `ReadingFeature` must not import `SettingFeature`. |
| `ReadingFeature` <-> `VolumeButtonClient` | `@Dependency`, AsyncStream | Effect uses a `ReadingCancelID` case so dismissal stops the hook. |
| `GalleryClient`/`HomeClient` <-> block engine | Direct call in `live`; engine in `AppModels` | `GalleryClient` becomes a reader of `appStorage` keys, so its tests need `.isolatedAppStorage`. |
| `SettingFeature` <-> `EhSettingClient` | Existing dependency | Bring the profile create into the client so the clone is testable end to end. |

## Shared Foundations (build once, used by several features)

1. **Row/grid action seam in `GalleryList` (items 7, 15, and any future row menu).** One `GalleryRowActions` parameter: a `@ViewBuilder` context menu for a gallery plus an optional `selection: Binding<Set<String>>?`. The seam replaces the ad hoc `.contextMenu { Read }` (`GalleryList.swift`, both `DetailList` and `GridList`), keeps `GalleryReadInteraction`, shows a checkmark and suppresses navigation while selecting. Downloads rows are a separate list (`DownloadsView`) and use the same selection value type and `SelectionToolbar`, not `GalleryList`.
2. **`FavoritesClient` plus `favoriteMarks` overlay (items 7, 15).** One bulk-capable client, one overlay, so single-row Move, heart-menu Move and multi-select Move are the same call with different gid sets. `GalleryReducer` favorite/unfavorite migrate onto it.
3. **Copy helper (items 3, 4).** Three reducers already repeat "toast + clipboard + success haptic" (`GalleryInfoReducer`, `TorrentsReducer`, `AccountSettingReducer`). Add one `Effect`/reducer helper in `ClipboardClient` plus `AppAlertState.copiedToClipboardSucceeded`, adopt it in `GalleryReducer`, and leave the others for opportunistic reuse.
4. **Optional-field `Setting` pattern (items 8, 10)** with `ReadingSettingView` rows; both rows disable themselves by context (landscape plus vertical; iOS only).
5. **Filter engine (items 11, 12).** One pure engine over `Gallery` plus a small enrichment step; image search results and every `GalleryClient` list pass through it, so there is a single place to test, and the "Popular needs min rating and page range on device" rule is part of the same engine rather than a second filter.
6. **Site account client (items 9, 14).** Both items read and write pages of the account (`uconfig`, `home`, `exchange`); both parse HTML with Kanna under `ParserFeature` and add fixtures under `TestingSupport/Resources`.
7. **Catalog discipline (every feature).** Every new key goes into the module's `Localizable.xcstrings` for the six current locales (labeled `%#@variable@` substitutions for numerics, per the project rules), and the checker must pass at each phase.

## Suggested Build Order

Dependencies: foundations 1 and 2 before items 7 and 15; foundation 5 before 12; image-limit core before its reader part; reader items share files, so they are serialized and grouped; MORE-LANGUAGES last because of the catalog check.

| Phase | Items | Why here |
|-------|-------|----------|
| A. Detail polish | 3 TAG-COPY, 4 TITLE-COPY, 5 TAG-SEARCH-IPAD | Small, no site risk, no shared-component dependency; lands the copy helper and the sheet bridge. |
| B. Reader | 1 O-1, 2 O-2, 8 LANDSCAPE-WIDTH, 6 READER-SWIPE-CLOSE, 10 VOLUME-PAGING | One phase because they all touch `ReadingView`/`AdvancedList`/`ReadingReducer`. Order inside: O-1 (isolated quick win), O-2 (edge geometry), LANDSCAPE-WIDTH (changes strip width before gestures are tuned), SWIPE-CLOSE (depends on final strip width for the vertical edge region), VOLUME-PAGING last (new client, device-tested, no geometry). |
| C. Favorites and selection | foundations 1 and 2, then 7 FAVORITES-ACTIONS, then 15 MULTI-SELECT | Selection reuses the row seam and the bulk request. Downloads selection can go in the same phase after Favorites. Verify the favorited-date behaviour of Move on the simulator before Move ships. |
| D. Account | 9 PROFILE-CLONE, 14 IMAGE-LIMIT (Account row, then reader action, 509s.gif) | Both extend `SettingFeature` and site-account requests; the reader part needs phase B's reader to be stable. Capture signed-in fixtures first. |
| E. Lists | 11 LOCAL-BLOCK-RULES, then 12 IMAGE-SEARCH | Blocking changes `GalleryClient` results and host paging; image search then inherits it. Verify signed in whether the site already hides Hidden tags on Popular and Toplists. |
| F. Languages | 13 MORE-LANGUAGES | Last: adds locales to `knownRegions` after every string exists; extends the catalog checker's plural rules and `CatalogTextTests`; RTL reader check on ar, he, ur (pseudolanguage checks can start in phase B). |

Phases A, C, D, E are independent of one another apart from the notes above, so their order can change; B before D and E before F are the firm constraints.

## Risks Specific to This Architecture

- **Reader geometry regression** (items 2, 6, 8): measured behaviours are recorded in code comments (`AdvancedList`, `AboveScreenHeightLock`, `ReaderPosition`); each change needs the existing reader list tests plus a device check.
- **Private API** (item 10): one isolated module, runtime-resolved symbols, silent failure; per-OS drift is the maintenance cost. Marketplace distribution policy is outside this research.
- **Site writes** (items 7, 9, 14, 15): add call, favorites form, profile submit and limit reset spend or change account state; each needs a confirmation or a reversible flow, and the unimplemented test values catch un-stubbed calls.
- **`GalleryList` signature change** touches 8 hosts at once: do it as one reviewable change before any feature uses it.

## Sources

- Repository code and planning maps: `.planning/PROJECT.md`, `.planning/codebase/ARCHITECTURE.md` and `STRUCTURE.md` (older than the tree; the code was treated as authority), `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`.
- Files read for this document: `AppPackage/Package.swift`, `AppModels/Persistence/AppSharedKeys.swift`, `AppModels/Persistent/Setting.swift`, `GalleryHistory+Operations.swift`, `GalleryListComponents/GalleryList.swift`, `GalleryClient/GalleryClient.swift`, `EhSettingClient/EhSettingClient.swift`, `ReadingFeature/*`, `GalleryFeature/*`, `FavoritesFeature/FavoritesReducer.swift`, `DownloadsFeature/DownloadsReducer.swift`, `SettingFeature/*`, `NetworkingFeature/Request+Account.swift`, `Request+Gallery.swift`, `ImagePlaceholderFingerprint.swift`, `Scripts/catalog/check_catalogs.py`, `Scripts/lint/app_storage_isolation.py`, the Favorites list fixtures under `AppPackage/Sources/TestingSupport/Resources/Parser/List/`.
- Site behaviour beyond the fixtures (image-lookup endpoint and fields, `home.php` reset form, `exchange.php`) comes from public behaviour of other clients and could not be fetched or run from this environment: unverified.
- Apple APIs named (`UISheetPresentationController`, `PhotosPicker`, `onScrollGeometryChange`, `ScrollPosition`) were not re-checked against iOS 27 documentation in this pass (no documentation fetch tool was available); `HomePaneSheet` and the reader already use the sheet and scroll APIs on the current SDK.

---
*Architecture research for: EhPanda feature integration*
*Researched: 2026-12-13*
