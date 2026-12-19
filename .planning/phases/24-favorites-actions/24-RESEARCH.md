---
phase: 24
slug: favorites-actions
status: complete
researched: 2026-12-19
head: "25ad0dc6b"
design_snapshot: "1796711602-1b7f"
design_gate: blocked-ui-spec
---

# Phase 24: Favorites Actions - Research

> **Requirements:** `FAV-01` through `FAV-11` (`.planning/REQUIREMENTS.md`), with reuse seams for Phase 28 (`SELECT-01`–`SELECT-04`) and Phase 29 (`ISEARCH-02`, `ISEARCH-07`)
> **Roadmap:** `.planning/ROADMAP.md` (Phase 24, `UI hint: yes`)
> **Candidate Note:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (#305)
> **Prior Milestone Research:** `.planning/research/ARCHITECTURE.md`, `FEATURES.md`, `PITFALLS.md`
> **UI Spec Status:** `.planning/phases/24-favorites-actions/24-UI-SPEC.md` (`status: blocked` on `../ehpanda-design` snapshot `1796711602-1b7f`, dated 2026-12-08)

All findings below are verified against `develop` at `25ad0dc6b`. No source code was modified and no `xcodebuild` was run.

---

## 1. Current Favorites Networking, Site Contract & Parsing

### 1.1 Existing Request & Retry Layer

| File | Symbol / Lines | Current Behavior & Gap Against Milestone Rules |
|---|---|---|
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `Request.fetch(_:in:attempts:)` (L70–85) | Defaults to `attempts: 4` and retries every non-cancellation error. **Violates single-attempt write rule** unless a write explicitly passes `attempts: 1`. |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `requireSuccessStatus(_:)` (L96–106) | Accepts `200..<300`, maps `404` to `.notFound`, others to `.networkingFailed`. Not called by either existing favorites write. |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `isCloudflareChallenge(_:)` (L46–54) | Detects `403` with `cf-mitigated: challenge` (also rejected by `requireSuccessStatus`). |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `[URLQueryItem].formURLEncodedString()` (L253–263) | Preserves field order and supports repeated keys (`modifygids[]`). Already used for My Tags batch POSTs (`Request+MyTags.swift:37`). |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `Dictionary.dictString()` (L269–271) | Wraps `formURLEncodedString()` over unordered dictionary keys. **Cannot encode multiple `modifygids[]` entries** for batch moves/deletes. |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `FavoriteCategoriesRequest` (L367–386) | `GET uconfig.php` → `Parser.parseFavoriteCategories`. Called at login/launch by `SettingReducer+Body.swift:246–260`. |
| `AppPackage/Sources/NetworkingFeature/Request+Account.swift` | `FavorGalleryRequest` (L329–365) | `POST gallerypopups.php?gid=<gid>&t=<token>&act=addfav` with `favcat`, `favnote: ""`, `apply: "Add to Favorites"`, `update: "1"`. Uses default `attempts: 4` and discards `(data, response)` (`_ = try await fetch(...)`): **no HTTP status check, no response HTML check**. |
| `AppPackage/Sources/NetworkingFeature/Request+Account.swift` | `UnfavorGalleryRequest` (L367–395) | `POST favorites.php` with `ddact: "delete"`, `modifygids[]: gid`, `apply: "Apply"` via `dictString()` (single gid only). Uses default `attempts: 4` and discards `(data, response)`: **no HTTP status check, no response HTML check**. |
| `AppPackage/Sources/NetworkingFeature/Request+Gallery.swift` | `FavoritesGalleriesRequest` (L294–337), `MoreFavoritesGalleriesRequest` (L339–382) | `GET favorites.php` with `favcat`, `f_search`, `inline_set=fs_*`, `next=<cursor>`. Calls `galleriesWithTitles` + `Parser.parsePageNum` + `parseDateSeekNavigation` + `parseFavoritesSortOrder`. |
| `AppPackage/Sources/NetworkingFeature/Request+Report.swift` | `SendReportRequest` (L41–79) | Modern write precedent: `attempts: 1`, `requireSuccessStatus(response)`, `htmlDocument(data:)`, `Parser.parseResponseError(doc:)`, then response-page verification. |
| `AppPackage/Sources/NetworkingFeature/Request+MyTags.swift` | `massFormFields` (L60–64), `DeleteMyTagSetRequest` (L340–361) | Modern form-array write precedent: `[URLQueryItem]` with repeated `modify_usertags[]` + `formURLEncodedString()` + `attempts: 1` + parsed response verification. |
| `AppPackage/Sources/AppModels/Utilities/URLUtil.swift` | `addFavorite(host:gid:token:)` (L138–146) | Builds `gallerypopups.php?gid=<gid>&t=<token>&act=addfav`. |
| `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift` | `Defaults.URL.favorites(host:)` (L49–51) | Builds `<host>/favorites.php`. |

### 1.2 Site Form Contract (`favorites.php` vs `gallerypopups.php?act=addfav`)

Verified directly against bundled fixture `AppPackage/Sources/TestingSupport/Resources/Parser/List/FavoritesExtendedList.html`:

- **Form markup (L188–191):**
  - `<form id="favform" name="favform" action="" method="post">`
  - `<input id="ddact" name="ddact" type="hidden" value="" />`
  - One checkbox per gallery row with `name="modifygids[]"` and `value="<gid>"` (checked in `count_selected_favs()` / `toggle_all()`, L44–84).
  - `<select id="favsel">` with `<option value="delete">Delete Selected</option>` and `<optgroup label="Change Category">` containing `<option value="fav0">` through `<option value="fav9">`.
  - `<input type="submit" name="apply" value="Confirm" onclick="return check_favform()" />`.
- **Client-side JS (`check_favform()`, L55–74):** copies the selected `<select id="favsel">` value into `#ddact` (`"delete"` or `"fav0"`…`"fav9"`) and submits `#favform`. Note that the existing shipped `UnfavorGalleryRequest` sends `apply=Apply` (and `FavoritesExtendedList.html` submit button has `name="apply" value="Confirm"`); E-Hentai checks presence of `apply` + `ddact` + `modifygids[]`. Keeping `apply=Apply` matches the proven shipped contract (and will be re-confirmed during the `FAV-11` signed-in simulator check).
- **Why Move MUST use `favorites.php` (`ddact=favN`) and NEVER `gallerypopups.php?act=addfav` (`FAV-07`):**
  - `FavorGalleryRequest` posts `favnote=""` and `update="1"` to `gallerypopups.php?act=addfav`. Because EhPanda never reads or edits favorite notes, re-posting `addfav` overwrites any note the user wrote on the site with an empty string.
  - `POST favorites.php` with `ddact=fav\(targetIndex)` + `modifygids[]=<gid>` + `apply=Apply` moves the gallery server-side without touching `favnote`.
- **Why Remove works when the gallery page cannot load (`FAV-06`):**
  - `POST favorites.php` with `ddact=delete` + `modifygids[]=<gid>` + `apply=Apply` requires **only `gid`**; no gallery `token` and no prior `GET /g/<gid>/<token>/`. Even a gallery removed for copyright claim, expunged, or failing HTML parsing can be removed cleanly from its row.
- **Why `FAV-11` requires a signed-in simulator check before Move ships:**
  - Automated scripts cannot sign in past Cloudflare. Before Phase 24 ships Move, a signed-in simulator run must verify on E-Hentai that `POST favorites.php` with `ddact=favN`:
    1. Moves the gallery to folder `N`.
    2. Preserves an existing `favnote` written on the site (`FAV-07`).
    3. Preserves the gallery's original favorited timestamp (`FAV-11`, verified with Favorites sorted by *Favorited Time*). If the site resets the favorited date, Move goes back for an owner decision per `ROADMAP.md`.
    4. Captures the exact live HTTP 200 HTML bodies for `POST favorites.php` (move & delete) and `POST gallerypopups.php?act=addfav` (success & refusal), stripped of all account identifiers before committing any fixture (`ROADMAP.md`).

### 1.3 Response Verification Contract (Milestone Write Rule)

Every favorites write must satisfy: **single attempt (`attempts: 1`), `requireSuccessStatus(response)`, `Parser.parseResponseError(doc:)`, and positive verification that the 2xx HTML body is the expected success page** (a 2xx with a wrong page; login form, front page, error box, or empty body; throws `.parseFailed` or `.loginRequired`).

1. **`ModifyFavoritesRequest` (`POST favorites.php`, Move & Delete):**
   - Body built via `[URLQueryItem]` + `formURLEncodedString()`:
     ```swift
     [URLQueryItem(name: "ddact", value: action.formValue)]
         + gids.map({ URLQueryItem(name: "modifygids[]", value: $0) })
         + [URLQueryItem(name: "apply", value: "Apply")]
     ```
     Guard `!gids.isEmpty` (and valid numeric `gid`s).
   - **Response check (`Parser.parseModifyFavoritesResponse(doc:)`):**
     - First run `Parser.parseResponseError(doc: document)` (catches `kokomade.jpg`, `bounce_login.php`, IP ban, etc.).
     - Verify the document is the signed-in Favorites management page by requiring `//form[@id='favform']` and `//select[@id='favsel']` (note: an empty favorites page after deleting the last favorite still renders `<div class="ido">` with `.fp` folder boxes; verify during the signed-in simulator check whether `#favform` is present when 0 favorites remain! If `#favform` is omitted on a 0-item favorites page, accept either `//form[@id='favform']` OR the 10 `.fp` category boxes `//div[@class='fp' and contains(@onclick, 'favorites.php?favcat=')]`).
     - **Important pitfall:** Do NOT assert that a deleted/moved `gid` is absent from or present on page 1 of the returned HTML. A user with >50 favorites who deletes or moves item #300 (especially when Move preserves favorited date!) will not see item #300 on page 1 before or after the POST. Structural Favorites-page verification + absence of site error banners works at any collection size and for multi-select batches.
     - **Bonus:** The returned `favorites.php` page carries all 10 `<div class="fp">` folder boxes (`FavoritesExtendedList.html:97–155`) with each folder's current name and count; optionally parseable to keep `user.favoriteCategories` fresh if renamed on the site.
2. **`FavorGalleryRequest` (`POST gallerypopups.php?gid=<gid>&t=<token>&act=addfav`, Add only):**
   - Switch to `attempts: 1` and `requireSuccessStatus(response)`.
   - Guard `!gid.isEmpty && !token.isEmpty`.
   - **Response check (`Parser.parseAddFavoriteResponse(doc:)`):**
     - Run `Parser.parseResponseError(doc: document)`.
     - Verify the response is the post-add completion popup (on E-Hentai, a successful `addfav` POST returns a script updating `window.opener` / calling `window.close()`, NOT the add-favorite `<form>` again and NOT an empty `Data()` or error box). Exact markup of both success and refusal (e.g., folder full / bad token) must be confirmed in the signed-in simulator capture; `TestingSupport/Resources` currently has **no** `gallerypopups.php` fixture.
     - Note: Existing `AccountRequestBaselineTests.swift:215–261` currently stubs `Data()` (empty 200) for both `FavorGalleryRequest` and `UnfavorGalleryRequest`; those baseline tests must be updated alongside the response validation change.

### 1.4 Shared Batch-Capable Client Design (Phase 24 + Phase 28 Reuse)

Create a dedicated `FavoritesClient` module under `AppPackage/Sources/FavoritesClient/` (mirroring `GalleryClient`, `MyTagsClient`, `EhSettingClient`; with its own `.swiftlint.yml` containing `parent_config: ../../../.swiftlint.yml`), OR add the three write closures to `GalleryClient`. A dedicated `FavoritesClient` is cleaner (matches `ARCHITECTURE.md` Shared Foundation #2, keeps `GalleryClient` read-only, and lets `GalleryReducer`, `GalleryFavoritesReducer`, and Phase 28 multi-select share one narrow dependency):

```swift
public struct FavoritesClient: Sendable {
    public var addFavorite: @Sendable (
        _ host: GalleryHost,
        _ gid: String,
        _ token: String,
        _ favIndex: Int
    ) async throws(AppError) -> Void

    public var moveFavorites: @Sendable (
        _ host: GalleryHost,
        _ gids: [String],
        _ favIndex: Int
    ) async throws(AppError) -> Void

    public var removeFavorites: @Sendable (
        _ host: GalleryHost,
        _ gids: [String]
    ) async throws(AppError) -> Void
}
```

- Single-row Move calls `moveFavorites(host, [gid], slot)`; Phase 28 (`SELECT-03`) calls `moveFavorites(host, Array(selection), slot)` in one POST.
- Single-row Remove calls `removeFavorites(host, [gid])`; Phase 28 (`SELECT-04`) calls `removeFavorites(host, Array(selection))` in one POST.
- Both `GalleryReducer` and the shared list `GalleryFavoritesReducer` use `@Dependency(\.favoritesClient)`; removing `GalleryReducer`'s direct `FavorGalleryRequest` / `UnfavorGalleryRequest` instantiation so all favorites mutations become 100% deterministic in TCA `TestStore` tests.

### 1.5 Existing Favorite Parsing & Models

| File | Symbol / Lines | Details |
|---|---|---|
| `AppPackage/Sources/AppModels/Gallery/Gallery.swift` | `favoriteTagIndex: Int?` (L122), `favoriteTagName: String?` (L124), `isFavorite: Bool` (L125–127) | `isFavorite` is `favoriteTagIndex != nil \|\| favoriteTagName != nil`. `Codable` via `decodeIfPresent`. |
| `AppPackage/Sources/AppModels/Gallery/GalleryDetail.swift` | `isFavorited: Bool`, `favoriteTagIndex: Int?` (L116), `favoriteTagName: String?` (L118) | Populated by `Parser.parseGalleryDetail`. |
| `AppPackage/Sources/AppModels/Persistent/User.swift` | `favoriteCategories: [Int: String]?` (L43), `favoriteSlot(named:)` (L53–58), `defaultFavoriteSlot(named:)` (L61–66), `getFavoriteCategory(index:)` (L68–74) | `getFavoriteCategory(index:)` returns custom user name from `favoriteCategories[index]`, falling back to localized `.favoriteCategoryDefault(index:)` (`"Favorites N"` in English; localized in all 6 locales). Also replaces literal `"Favorites N"` with the localized default. |
| `AppPackage/Sources/AppTools/Defaults+FavoriteColor.swift` | `Defaults.FavoriteColor.colors` / `color(at:)` (L6–25) | 10 slot palette colors (index 0…9), safely bounds-checked via `.dropFirst(index).first`. |
| `AppPackage/Sources/ParserFeature/Parser+List.swift` | `parseFavoriteMark(postedNode:)` (L272–281), `favoriteSlotsByBorderColour` (L284–286) | Reads `#posted_<gid>` / `#postedpop_<gid>` `onclick` (`popUp`), `title`, and `border-color:#<hex>` (`000`, `f00`, `fa0`, `dd0`, `080`, `9f4`, `4bf`, `00f`, `508`, `e8e`). Active across all 5 display modes (Minimal, Minimal+, Compact, Extended, Thumbnail) and Toplists (`ToplistsCompactList.html` also carries `#posted_<gid>`). |
| `AppPackage/Sources/ParserFeature/Parser+Detail.swift` | `parseFavoriteSlot(gdfNode:)` (L132–139), `favoriteSlot(fromSpriteStyle:)` (L142–150) | Reads slot name from `a#favoritelink` and slot index from `#fav` sprite vertical offset (`-2 - 19 * slot`), falling back to `User.defaultFavoriteSlot(named:)`. |
| `AppPackage/Sources/ParserFeature/Parser+Favorite.swift` | `parseFavoriteCategories(doc:)` (L20–38) | Parses `//div[@id='favsel']//input` on `uconfig.php` into `[Int: String]`. Note: `EhSettingReducer` saves renamed categories on `uconfig.php` (`EhSettingReducer.swift:92`), but does not currently sync the saved names back into `@Shared(.user).favoriteCategories` (opportunistic fix worth considering). |

---

## 2. Gallery Detail Heart UI & Reducer (`FAV-01`–`FAV-03`, `FAV-08`, `FAV-10`)

### 2.1 Current Implementation

- **Header view (`AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift`):**
  - `favoriteColor` (L232–235): `Defaults.FavoriteColor.color(at: galleryDetail.favoriteTagIndex ?? gallery.favoriteTagIndex) ?? Color.accentColor`.
  - `favoriteButton` (L235–272):
    - Base view: `Menu` listing `ForEach(0..<10)` using `user.getFavoriteCategory(index: index)` calling `favorAction(index)`, with icon-only `Label(.accessibilityAddToFavorites, systemSymbol: .heart)`, visible when `!galleryDetail.isFavorited`.
    - Overlay view: plain `Button(action: unfavorAction)` with icon-only `Label(.favorited, systemSymbol: .heartFill)`, `.tint(favoriteColor)`, `.accessibilityLabel(.accessibilityRemoveFromFavorites)`, `.accessibilityAddTraits(.isSelected)`, visible when `galleryDetail.isFavorited`.
    - Shared modifiers: `.platformGlassButtonStyle(.regular.interactive())`, `.buttonBorderShape(.circle)`, `.tint(.accentColor)`, `.disabled(!didLogin)`.
- **View wiring (`AppPackage/Sources/GalleryFeature/GalleryView.swift`):**
  - L68: already mounts `.toast($store.scope(\.$toast, action: \.toast))` (added in Phase 22 for copy toasts!).
  - L109–110: passes `favorAction: { store.send(.favorGallery($0)) }` and `unfavorAction: { store.send(.unfavorGallery) }`.
- **Reducer (`GalleryReducer.swift` & `GalleryReducer+Fetch.swift`):**
  - `State` (`GalleryReducer.swift:74–90`): holds `@Shared(.user)`, `@SharedReader(.setting)`, `@Presents public var toast: AppAlertState<Never>?`, `gallery: Gallery`, `galleryDetail: GalleryDetail?`.
  - `setFavoriteSlot(_:)` (`GalleryReducer.swift:336–342`): updates `favoriteTagIndex` and `favoriteTagName` on both `gallery` and `galleryDetail`; **currently does NOT update `galleryDetail?.isFavorited` directly**, relying on `.anyGalleryOpsDone` triggering `.fetchGalleryDetail`! (Wait: if `fetchGalleryDetail` fails or is slow, `galleryDetail.isFavorited` would lag unless `setFavoriteSlot` also sets `galleryDetail?.isFavorited = (slot != nil)`!)
  - `applyFavoriteState(from:)` (`GalleryReducer.swift:348–360`): resolves `favoriteTagIndex` from `detail.favoriteTagIndex ?? user.favoriteSlot(named: name)` when favorited, clears both when not favorited, and writes back to `gallery`.
  - `favorGallery` / `unfavorGallery` (`GalleryReducer+Fetch.swift:139–185`): calls `FavorGalleryRequest` / `UnfavorGalleryRequest` directly, then routes results through `.anyGalleryOpsDone(result)` (L273–280).
  - **Gap on failure (`FAV-08`):** `.anyGalleryOpsDone` currently only plays `.error` haptic on failure and **shows no toast**. Failed favorite add/move/remove must set `state.toast = .error(caption: ...)` (matching `GalleryReadingReducer` / `DownloadsReducer`), leave state unchanged, and never auto-retry.

### 2.2 Filled-Heart Long-Press Menu Implementation Options (Cross-Platform)

Two SwiftUI primitives support plain tap + long-press folder menu on the filled heart (`FAV-01`–`FAV-03`):

1. **`Menu { ... } label: { ... } primaryAction: { unfavorAction() }`:**
   - **iOS / iPadOS touch:** plain tap runs `primaryAction` (unfavorites immediately, unchanged); long press opens the pull-down menu anchored cleanly to the circular glass button without dimming the whole screen or lifting a preview.
   - **iPadOS pointer / trackpad:** primary click runs `primaryAction`; secondary click or click-and-hold opens the menu.
   - **macOS (Phase 26/27):** `Menu` with `primaryAction` on a circular glass button can render a split/chevron affordance depending on button style; needs verification on macOS (`Build macOS` compiles cleanly, runtime look belongs to Phase 26/27 & design snapshot).
   - **visionOS:** eye-pinch runs `primaryAction`; long pinch opens the menu.
2. **`Button(action: unfavorAction) { ... }.contextMenu { ... }`:**
   - **iOS / iPadOS touch:** plain tap unfavorites; long press dims the backdrop, lifts the circular heart button preview, and opens a context menu.
   - **macOS:** primary click unfavorites; secondary click opens a standard context menu with zero button-chrome distortion.
   - **Candidate note `#305`** explicitly phrases it as "a context menu on the filled heart listing the favorites folders", while the unfilled heart right beneath it is a `Menu`. Design snapshot resolution (`24-UI-SPEC.md` Gap 1) should settle whether `Menu(..., primaryAction:)` or `Button.contextMenu` is used.

In **either** choice:
- **Checkmark on current folder (`FAV-01`):** resolve `currentSlot = galleryDetail.favoriteTagIndex ?? gallery.favoriteTagIndex`. For each `index in 0..<10`:
  - Folder title: `user.getFavoriteCategory(index: index)` (user's custom name, falling back to localized `"Favorites N"`).
  - When `index == currentSlot`: mark with checkmark (native `Toggle` or `Label` / `Picker` selection check, or `Button` with checkmark image) and tapping it invokes `unfavorAction()` (`FAV-03`).
  - When `index != currentSlot`: tapping it invokes `moveFavoriteAction(index)` (`FAV-02`, calling `FavoritesClient.moveFavorites(host, [gid], index)`; NEVER `addFavorite`).
  - Edge case when `galleryDetail.isFavorited == true` and `currentSlot == nil` (e.g., renamed folder whose icon failed to parse before `user.favoriteCategories` was fetched): no folder shows a checkmark; tapping any folder moves the gallery there, and plain tap still removes it.
- **VoiceOver (`FAV-01`–`FAV-03`):** neither `.contextMenu` nor `Menu(..., primaryAction:)` reliably exposes secondary menu items in the VoiceOver Actions rotor (Phase 16 `CONTEXTMENU=not-exposed` rule). Attach explicit `.accessibilityActions` on the filled heart (preserving default activation = "Remove from Favorites" with `.isSelected` trait, and exposing folder-move actions or folder-picker trigger).
- **In-flight gating & state sync (`FAV-08`):** track `isUpdatingFavorite: Bool` (or cancellable ID + disabled/ignored re-entry) while a request is in flight so rapid taps do not race; update `gallery`, `galleryDetail` (including `isFavorited`), AND `@Shared(.favoriteMarks)` only on `.success`, then trigger the existing detail refresh (keeping the confirmed slot if the background refresh fails).

---

## 3. Complete Gallery Surface Inventory & Shared Row-Action Seam

### 3.1 Every Gallery Surface in the Codebase

| # | Screen | Files (View / Reducer) | Layout(s) & Cell(s) | Favorite State Source Today | Current Context Menu | Current Toast |
|---|---|---|---|---|---|---|
| 1 | **Favorites** | `FavoritesFeature/FavoritesView.swift:84`, `FavoritesReducer.swift` | `GalleryList` (`.row` `GalleryDetailCell`, `.grid` `GalleryThumbnailCell`) | Site HTML (`Parser.parseFavoriteMark`); always favorited with slot `0...9` | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 2 | **Front Page** | `HomeFeature/FrontPage/FrontPageView.swift:22`, `FrontPageReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 3 | **Popular** | `HomeFeature/Popular/PopularView.swift:20`, `PopularReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 4 | **Watched** | `HomeFeature/Watched/WatchedView.swift:68`, `WatchedReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`) (login-gated) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 5 | **Toplists** | `HomeFeature/Toplists/ToplistsView.swift:25`, `ToplistsReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`; `ToplistsCompactList.html` carries `#posted_<gid>`) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 6 | **History** | `HomeFeature/History/HistoryView.swift:21`, `HistoryReducer.swift` | `GalleryList` (row + grid) | **`gdata` API (`GalleriesMetadataRequest`); NO favorite info from server!** Always `nil` on cold load unless overlaid by `favoriteMarks`. | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 7 | **Search Results** | `SearchFeature/SearchView.swift:21`, `SearchReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 8 | **Tag / Uploader / Similar Search** | `GalleryFeature/GallerySearch/GallerySearchView.swift:19`, `GallerySearchReducer.swift` | `GalleryList` (row + grid) | Site HTML (`Parser.parseFavoriteMark`) | Row: `Read` only. Grid: **none**. | `reading.toast` only |
| 9 | **Downloads** | `DownloadsFeature/DownloadsView.swift:92–135`, `DownloadGalleryItem.swift`, `DownloadsView+Subviews.swift:400–428`, `DownloadsReducer.swift` | Custom `DownloadRows` (`GalleryAnchoredList` + `GalleryDetailCell`) & `LazyVGrid` (`GalleryThumbnailCell`) | **`DownloadManifest` (`DownloadedGallery+SupportTypes.swift:45–60`); NO favorite info stored!** Always `nil` on cold load unless overlaid by `favoriteMarks`. | Row: `Detail`, `Read`, `Download Status`, `Move to Folder` (download folder!), queue ops, `Delete`. Grid: same minus `Detail`/`Read`, with lifted `preview:`. | `store.toast` (`AppAlertState<Never>?`) |
| 10 | **Home Root** *(non-list sections)* | `HomeFeature/HomeSectionsView.swift`, `HomeView+Sections.swift`, `HomeGalleryInformation.swift`, `GalleryCardCell.swift`, `GalleryRankingCell.swift`, `HomeReducer.swift` | Horizontal carousel (`GalleryCardCell`), 2-row cover wall (`HomeFrontPageCell`), Toplists columns (`GalleryRankingCell`) | Site HTML via `HomeClient` (carries `favoriteTagIndex`, though none of these 3 cells renders `GalleryFavoriteHeart` today) | **None** (and no `GalleryReadingReducer`) | None |
| 11 | **Search Root** *(Recently Viewed strip)* | `SearchFeature/SearchRootView.swift:254–275`, `GalleryHistoryCell.swift`, `SearchRootReducer.swift` | Horizontal strip (`GalleryHistoryCell`) | **`gdata` API**; no favorite info on cold load; cell does not render `GalleryFavoriteHeart` | **None** (and no `GalleryReadingReducer`) | None |

*(Confirmed: `QuickSearchFeature/QuickSearchView.swift` lists saved search keyword strings only; no gallery cells.)*

**Key structural findings from the inventory:**
1. **`GridList` (`GalleryListComponents/GalleryList.swift:413–436`) currently has ZERO `.contextMenu` modifier**, even for `Read`! Phase 24 adds the shared context menu (with a lifted cell preview matching `DownloadGalleryItem.swift:109–115`) to `GridList` as well as `DetailList`.
2. **Downloads label collision (`DownloadGalleryItem.swift:183–191`):** Downloads rows and grid cells already have a submenu titled `"Move to Folder"` (`DownloadsFeature` `.moveToFolder`) for moving a downloaded gallery between local download folders. Adding favorites `"Move to Folder"` (`FAV-05`) on the same menu creates an identical label collision unless disambiguated (see `24-UI-SPEC.md` OQ-1 and Section 6 below).
3. **History & Downloads favorite state (`FAV-08`):**
   - Neither `GalleryHistoryEntry` (`AppModels/Persistent/GalleryHistoryEntry.swift:14–67`) nor `DownloadManifest` (`AppModels/Download/DownloadedGallery+Manifest.swift:9–23`) persists favorite state, and `GalleriesMetadataRequest` (`gdata`) cannot return per-user favorite status.
   - `GalleryDetailCell.swift:271` and `GalleryThumbnailCell.swift:240` both render `GalleryFavoriteHeart(gallery: gallery)` whenever `gallery.isFavorite` is true!
   - When the in-memory `@Shared(.favoriteMarks)` overlay is applied to galleries before rendering, any gallery seen on a site list, opened on Detail, or mutated by a favorites action during the session carries its last-known favorite state into History and Downloads rows automatically; and after any favorites action on a History or Downloads row, the row updates immediately from the site's answer (`FAV-08`).
   - Note: if the user never visited a site list/Detail for a downloaded/history gallery since launch, its last-known state is "not favorite" (`nil`), so the menu offers `Add to Favorites` (which on E-Hentai `addfav` with `update=1` succeeds and updates the row; wait: verify whether running `addfav` on a gallery that was already favorited on the site wipes a note! That is inherent to stale local state as explicitly acknowledged by `FAV-08`: *"Downloads and History rows use their last known state until the action answers"*).

### 3.2 Cross-Screen State Synchronization: `@Shared(.favoriteMarks)`

Modelled on `@Shared(.greeting)` and `@Shared(.tagTranslator)` in `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift`:

```swift
/// Session-scoped favorite slot observed from the site or confirmed by a favorites write.
public enum FavoriteMark: Equatable, Hashable, Sendable {
    case favorited(Int)
    case notFavorited
}

extension SharedKey where Self == InMemoryKey<[String: FavoriteMark]>.Default {
    public static var favoriteMarks: Self {
        Self[.inMemory("favoriteMarks"), default: [:]]
    }
}
```

- **Why `FavoriteMark` (2-case enum) instead of `[String: Int]`:**
  - Key absent → no session override; fall back to `gallery.favoriteTagIndex` / `gallery.favoriteTagName` parsed with that gallery.
  - `.favorited(slot)` → overrides `gallery.favoriteTagIndex = slot`, `gallery.favoriteTagName = user.getFavoriteCategory(index: slot)` everywhere (including History & Downloads!).
  - `.notFavorited` → explicitly clears `favoriteTagIndex = nil` & `favoriteTagName = nil` on every mounted list that still holds an older `Gallery` snapshot (e.g., Front Page or Search still in the back stack after the user removes the favorite in Detail or Favorites).
- **Writers:**
  1. `GalleryFavoritesReducer` & `GalleryReducer` on confirmed `.success` of Add/Move (`.favorited(slot)`) or Remove (`.notFavorited`).
  2. Fresh site HTML list fetches (`FrontPage`, `Popular`, `Watched`, `Toplists`, `Favorites`, `Search`, `GallerySearch`) and `GalleryReducer.fetchGalleryDetailDone` reconcile `favoriteMarks` from the fresh server response (recording `.favorited(slot)` when `slot` is known, or `.notFavorited` when a signed-in site list/detail shows the gallery is not a favorite; taking care NOT to overwrite with `.notFavorited` when signed out!).
  3. **Logout cleanup:** `SettingReducer+Body.swift:300` (`.account(.onLogoutConfirmButtonTapped)`) resets `$favoriteMarks.withLock { $0.removeAll() }` right alongside `$user.withLock { $0 = User() }`.
- **Helper on `Gallery`:** `gallery.applying(favoriteMarks: [String: FavoriteMark], user: User) -> Gallery` (pure, O(1) per cell, unit-testable with plain Swift Testing).

### 3.3 `FavoritesReducer` Per-Folder Cache Rules (`FAV-09`)

`FavoritesReducer.State` (`FavoritesFeature/FavoritesReducer.swift:47–80`) stores per-folder dictionaries keyed by `Int` (`-1` = All, `0...9` = folders):
`rawGalleries`, `rawPageNumber`, `rawDateSeekNavigation`, `rawLoadingState`, `rawFooterLoadingState`, and `emptyFavoritesIndices: Set<Int>`.

On confirmed favorites writes (via `GalleryFavoritesReducer.Delegate` or shared change notification):

| Action | Effect on `FavoritesReducer.State` |
|---|---|
| **Remove (`gids`)** | 1. Remove all `gids` from **every** cached entry in `rawGalleries` (`-1` and `0...9`).<br>2. For each affected key `idx`: if `rawGalleries[idx]` becomes empty AND `keyword.isEmpty` AND `rawPageNumber[idx]?.hasNextPage() != true`, insert `idx` into `emptyFavoritesIndices`.<br>3. If the *currently visible* `favoritesIndex` becomes empty AND `rawPageNumber[favoritesIndex]?.hasNextPage() == true`, send `.fetchMoreGalleries` so the user is never stranded on an empty screen with unloaded pages behind it. |
| **Move (`gids`, to `targetSlot`)** | 1. Remove all `gids` from every cached **specific** folder `idx` where `idx != -1 && idx != targetSlot` (applying the same empty-state / fetch-more rule as above for the currently visible folder).<br>2. In `-1` (**All**): **keep** the rows in place (`FAV-09`) and update their `favoriteTagIndex = targetSlot` and `favoriteTagName` (via `favoriteMarks` + in-place update).<br>3. For `targetSlot`: **invalidate** its cached list (`rawGalleries.removeValue(forKey: targetSlot)`, `rawPageNumber.removeValue(forKey: targetSlot)`, `rawDateSeekNavigation.removeValue(forKey: targetSlot)`, `rawLoadingState.removeValue(forKey: targetSlot)`, `rawFooterLoadingState.removeValue(forKey: targetSlot)`) and `emptyFavoritesIndices.remove(targetSlot)` so switching to `targetSlot` fetches fresh server ordering and never shows a stale "No Favorites Yet" empty state (`PITFALLS.md` Pitfall 4). |
| **Add (`gid`, to `targetSlot`)** *(from Detail or another tab)* | Invalidate cached `-1` and `targetSlot` (or remove from `emptyFavoritesIndices` and mark stale) when Favorites is next visited so newly added galleries appear cleanly without stale empty states. |
| **Failure** | **No mutation** to any cache; show error toast (`FAV-08`). |

*(Note: Also check what happens when a user removes or moves a gallery inside Detail pushed from Favorites; `GalleryReducer` writing `@Shared(.favoriteMarks)` + an optional delegate or revision counter lets `FavoritesReducer` drop the removed/moved row before the user pops back!)*

### 3.4 Shared Row-Action Seam & Future Reuse (Phase 28 `SELECT-*` & Phase 29 `ISEARCH-*`)

Modelled directly on `GalleryReadingReducer` (`GalleryFeature/GalleryReading/GalleryReadingReducer.swift`) + `View.galleryReading(_:)` (`View+GalleryReading.swift`):

1. **`GalleryFavoritesReducer` (embedded scope reducer):**
   - Placement: `GalleryFeature/GalleryFavorites/` (every one of the 8 `GalleryList` hosts AND `DownloadsFeature` already imports `GalleryFeature` in `AppPackage/Package.swift`; zero circular dependencies!).
   - State:
     - `@SharedReader(.setting) var setting: Setting`
     - `@SharedReader(.user) var user: User`
     - `@Shared(.favoriteMarks) var favoriteMarks: [String: FavoriteMark]`
     - `inFlightGIDs: Set<String> = []` (prevents duplicate concurrent writes for the same gallery; allows batch gids)
     - `@Presents public var toast: AppAlertState<Never>?`
     - Optional `@Presents public var folderPicker: FavoriteFolderPickerState?` (if a sheet/confirmationDialog picker is used for VoiceOver rotor or Add/Move; see OQ-2 / OQ-8).
   - Actions:
     - `add(Gallery, to: Int)` / `addDone(gid: String, slot: Int, Result<Void, AppError>)`
     - `move(gids: [String], to: Int)` / `moveDone(gids: [String], slot: Int, Result<Void, AppError>)` *(batch-ready for Phase 28 `SELECT-03`)*
     - `remove(gids: [String])` / `removeDone(gids: [String], Result<Void, AppError>)` *(batch-ready for Phase 28 `SELECT-04`)*
     - `delegate(Delegate)` (`.didAdd(gid: String, slot: Int)`, `.didMove(gids: [String], to: Int)`, `.didRemove(gids: [String])`)
     - `toast(PresentationAction<Never>)`
   - Failure behavior (`FAV-08`): on `.failure(let error)`, remove gids from `inFlightGIDs`, do NOT touch `favoriteMarks` or send a delegate mutation, set `state.toast = .error(caption: error.alertText.isEmpty ? error.localizedDescription : error.alertText)` (or dedicated favorites error mapping matching `DownloadsFeature/AppError+ActionFailureToast.swift`), and trigger `.error` haptic.
   - Success behavior: update `$favoriteMarks`, trigger `.success` haptic, send `.delegate(...)`.
   - View modifier: `.galleryFavorites(store.scope(\.favorites, action: \.favorites))` attaching `.toast(...)` (and folder-picker sheet/dialog if adopted).
2. **`GalleryList` Row-Action Seam (`GalleryListComponents/GalleryList.swift`):**
   - `GalleryListComponents` does **not** import `CookieClient`, `GalleryFeature`, or `FavoritesClient`, and should stay dependency-light and UI-only.
   - Add a `GalleryList` row-action seam parameter (keeping defaults so all existing previews/tests compile without breaking):
     - Context-menu & accessibility-actions closures/builders per `Gallery` (e.g. a `GalleryRowActions` struct or `@ViewBuilder` menu + accessibility-actions builder closures), replacing the hardcoded `.contextMenu { Read }` on `DetailList` (L307–311) and adding the matching `.contextMenu { ... } preview: { ... }` to `GridList` (L413–436).
     - `isSelectionActive: Bool = false` (or an optional selection configuration hook) so Phase 28 (`SELECT-01`) suppresses `.contextMenu` and swipe actions cleanly in both `DetailList` and `GridList` without refactoring `GalleryList` again.
   - **Module-boundary check for `GalleryFavoriteHeart`:** `GalleryDetailCell` and `GalleryThumbnailCell` already read `gallery.isFavorite`. If `GalleryList` (or `GalleryDetailCell`/`GalleryThumbnailCell` directly via `@SharedReader(.favoriteMarks)`; since `GalleryListComponents` already imports `AppModels` and `Sharing`!) resolves effective favorite state, then `GalleryDetailCell` and `GalleryThumbnailCell` in BOTH `GalleryList` AND `DownloadsView` automatically reflect live `@Shared(.favoriteMarks)` updates!
   - **Phase 29 (`ISEARCH-02`, `ISEARCH-07`):** Image search results render via `GalleryList` and scope `GalleryFavoritesReducer`, inheriting all row/grid favorites actions, VoiceOver actions, and error toasts with zero custom code.
3. **VoiceOver `.accessibilityActions` Rules & Pitfalls (`FAV-05`, `FAV-10`):**
   - SwiftUI does **not** expose `.contextMenu` items as VoiceOver custom actions (`16-CONTRAST-AUDIT`, `CONTEXTMENU=not-exposed`). Every favorites action must also be provided through `.accessibilityActions`.
   - SwiftUI hands `.accessibilityActions` to UIKit in **reverse declaration order** (`GalleryView+Subviews.swift:538–544`). Declare them in reverse order so the VoiceOver Actions rotor reads in the intended top-to-bottom menu order.
   - **Critical interaction with `GalleryReadInteraction` (`AppComponents/GalleryReadInteraction.swift:44–46`):** `GalleryReadInteraction` attaches its own `.accessibilityActions { Button(.RLocalizable.read, action: readAction) }`. `DownloadGalleryItem.swift:75–79, 116–125` already layers additional `.accessibilityActions` outside `GalleryReadInteraction`, which iOS merges; keep rotor ordering verified with VoiceOver / accessibility tests.
   - **Critical limitation for submenus in VoiceOver:** Custom `.accessibilityActions` are flat buttons; they cannot open a cascading `Menu`. For `Add to Favorites` / `Move to Folder`, VoiceOver either triggers a native folder-picker sheet/confirmationDialog (cleanest; 1 rotor action instead of 10 per row!) or flattens all 10 folders into the rotor. This is tracked in `24-UI-SPEC.md` OQ-8.
   - **Signed-out hiding (`FAV-10`):** Gate menu items and VoiceOver actions on `@SharedReader(.didLogin)`. When `false`, omit all favorites items completely (hidden, not disabled). On `GalleryList` rows/grids, if `Read` is present, only `Read` remains; if a grid cell has no actions when signed out (and no `readAction`), omit `.contextMenu` altogether so long-press doesn't pop an empty menu.

---

## 4. Localization & Copy Check

### 4.1 Shipped Locales

EhPanda currently ships **6 locales** across every `.xcstrings` catalog (verified in `GalleryFeature/Resources/Localizable.xcstrings`, `AppModels/Resources/Localizable.xcstrings`, `DownloadsFeature/Resources/Localizable.xcstrings`, `Resources/Resources/Localizable.xcstrings`):
- `de` (German)
- `en` (English; `sourceLanguage`)
- `ja` (Japanese)
- `ko` (Korean)
- `zh-Hans` (Simplified Chinese)
- `zh-Hant` (Traditional Chinese)

*(The 41 additional locales including `ru` are deferred to Phase 34; every new key added in Phase 24 must carry reviewed native translations for all 6 shipped locales so `Scripts/catalog/check_catalogs.py` passes with 0 problems.)*

### 4.2 Existing Reusable Keys

| Module / Catalog | Key / Swift Symbol | English Value | Notes |
|---|---|---|---|
| `AppModels` | `favorite_category.all` (`.favoriteCategoryAll`) | `"All"` | Used by `User.getFavoriteCategory(index: -1)`. |
| `AppModels` | `favorite_category.default` (`.favoriteCategoryDefault(index:)`) | `"Favorites %#@index@"` | Already uses labeled `%#@index@` substitution in all 6 locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`). |
| `Resources` | `favorites` (`.RLocalizable.favorites`) | `"Favorites"` | Shared across modules via `ResourceStringSymbols.swift`. |
| `Resources` | `read` / `detail` / `cancel` (`.RLocalizable.*`) | `"Read"` / `"Detail"` / `"Cancel"` | Shared across modules. |
| `GalleryFeature` | `accessibility.add_to_favorites` | `"Add to Favorites"` | Module-local today; already translated in all 6 locales (`de`: "Zu Favoriten hinzufügen", `ja`: "お気に入りに追加", `ko`: "즐겨찾기에 추가", `zh-Hans`: "添加到收藏", `zh-Hant`: "加入收藏"). |
| `GalleryFeature` | `accessibility.remove_from_favorites` | `"Remove from Favorites"` | Module-local today; already translated in all 6 locales (`de`: "Aus Favoriten entfernen", `ja`: "お気に入りから削除", `ko`: "즐겨찾기에서 삭제", `zh-Hans`: "取消收藏", `zh-Hant`: "取消收藏"). |
| `GalleryFeature` & `GalleryListComponents` | `favorited` | `"Favorited"` | Used for `GalleryFavoriteHeart` VoiceOver label and detail stats. |
| `DownloadsFeature` | `move_to_folder` | `"Move to Folder"` | Currently used for local download-folder moves (`de`: "In Ordner verschieben", `ja`: "フォルダに移動", `ko`: "폴더로 이동", `zh-Hans`: "移动到文件夹", `zh-Hant`: "移動到資料夾"). |

### 4.3 New / Promoted Strings Needed for Phase 24

Promote the shared favorites action strings into `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` and expose them in `AppPackage/Sources/Resources/ResourceStringSymbols.swift` (so `GalleryFeature`, `GalleryListComponents`, `FavoritesFeature`, `HomeFeature`, `SearchFeature`, `DownloadsFeature`, and future Phase 28/29 share one single source of truth):

- `add_to_favorites` (`"Add to Favorites"`; can reuse the existing 6-locale translations from `GalleryFeature`'s `accessibility.add_to_favorites`)
- `move_to_folder` (`"Move to Folder"`; can reuse the existing 6-locale translations from `DownloadsFeature`'s `move_to_folder`)
- `remove_from_favorites` (`"Remove from Favorites"`; can reuse the existing 6-locale translations from `GalleryFeature`'s `accessibility.remove_from_favorites`)
- **Depending on `24-CONTEXT.md` decisions:**
  - Disambiguated label on Downloads rows (e.g., `"Move to Favorites Folder"` or a `"Favorites"` submenu/section label) if Downloads separates download-folder moves from favorites moves.
  - Folder-picker title/prompt (e.g., `"Choose Favorites Folder"` / `"Add to Favorites"` / `"Move to Folder"`) if a native picker sheet/dialog is presented for VoiceOver (or row Add/Move).
  - Specific favorites-action failure toast captions if `AppError.alertText` is wrapped with an action-specific message (or reuse `AppError.alertText` / `actionFailureToast` directly).

*(Reminder per `AGENTS.md`: no bare numeric specifiers `%lld`/`%d` in outer values; use labeled `%#@variable@` substitutions if any numeric key is added; keep `en` and `de` plural category sets identical; `ja`/`ko`/`zh-Hans`/`zh-Hant` `other`-only; no hardcoded strings in `.accessibilityLabel`/`.accessibilityHint` due to SwiftLint `accessibility_hardcoded_string`.)*

---

## 5. Existing Tests, Visual Snapshots & Verification Strategy

### 5.1 Existing Test Suites Impacted or to Extend

| Test Target / File | Current Coverage | Phase 24 Action |
|---|---|---|
| `NetworkingFeatureTests/AccountRequestBaselineTests.swift` (L215–261) | Tests `FavorGalleryRequest` and `UnfavorGalleryRequest` form fields with empty 200 `Data()`. | Update for response HTML validation; add `ModifyFavoritesRequest` tests covering: single & batch `modifygids[]` encoding order (`formURLEncodedString()`), `ddact=fav0...fav9` vs `ddact=delete`, `attempts: 1` (single request on `URLError`), non-2xx rejection (`403` Cloudflare, `404`, `500`), and 2xx wrong-page rejection (login wall, `kokomade.jpg`, error box, empty HTML). |
| `ParserFeatureTests/Gallery/GalleryDetailParserTests.swift` (L63–124) & `ParserFeatureTests/List/GalleryStatusParserTests.swift` (L1–98) | Tests detail sprite/name slot parsing and all 5 list modes' `#posted_` border-color parsing. | Add parser tests for `parseModifyFavoritesResponse(doc:)` (valid `FavoritesExtendedList.html`, empty favorites page, login wall, error page) and `parseAddFavoriteResponse(doc:)` (captured popup script vs form/error refusal). |
| `DownloadsFeatureTests/GalleryFavoriteStateTests.swift` (L1–116) | Tests `GalleryReducer` `.favorGalleryDone`, `.unfavorGalleryDone`, `.fetchGalleryDetailDone` slot updates (note: tests `GalleryReducer` despite residing in `DownloadsFeatureTests`). | Update for `FavoritesClient` dependency & error toast on failure; add `.moveFavorite` / `.moveFavoriteDone` tests (verifying `moveFavorites` is called, NEVER `addFavorite`, failure leaves state unchanged and sets `toast`, success updates `gallery`, `galleryDetail.isFavorited`, and `@Shared(.favoriteMarks)`). |
| `FavoritesFeatureTests/*` | `EmptyStateTests`, `GridPaginationTests`, `LoginReturnObservationTests`, `ReadingEntryTests`, `SortOrderKeepTests`, `SortSelectionTests`. | Add `FavoritesActionsTests`: Remove removes from all cached folders + updates `emptyFavoritesIndices` + triggers `fetchMoreGalleries` if visible folder empties with `nextCursor`; Move removes from current specific folder, keeps in All (`-1`), invalidates target folder cache and clears `emptyFavoritesIndices` for target; failure leaves lists untouched and sets toast. |
| `GalleryFeatureTests/*` | `GalleryCopyAndSheetSearchTests`, `GalleryReadingReducerTests`, `HeaderActionsLayoutTests`, etc. | Add `GalleryFavoritesReducerTests` (add, move, remove, in-flight de-duplication, error toast, `@Shared(.favoriteMarks)` write, signed-out guard, logout clear) and detail heart menu/accessibility-action builder tests. |
| `HomeFeatureTests`, `SearchFeatureTests`, `DownloadsFeatureTests`, `GalleryListComponentsTests` | Existing reducer & list tests. | Add tests verifying `@Shared(.favoriteMarks)` overlay on History and Downloads rows, `GalleryList` row-action seam + `isSelectionActive` suppression hook, and signed-out hiding. |

### 5.2 Visual Snapshots & Cross-Platform Gates

- **Existing pixel baselines (`AppPackage/Tests/VisualSnapshotTests/Snapshots/`):**
  - `FavoritesViewSnapshot.swift` (5 states: `favorites-list`, `favorites-grid`, `favorites-empty`, `favorites-signed-out`, `favorites-category-menu`), `GalleryViewSnapshot.swift`, `DownloadsViewSnapshot.swift`, plus all list views (`FrontPageViewSnapshot`, `PopularViewSnapshot`, `WatchedViewSnapshot`, `ToplistsViewSnapshot`, `HistoryViewSnapshot`, `SearchViewSnapshot`, `GallerySearchViewSnapshot`).
  - Resting closed-menu views must remain pixel-identical to existing baselines (no regressions on iOS/iPadOS).
  - Per `AGENTS.md`, verification runs `Scripts/visual/snapshot_advisory.py` over the touched screen groups (`detail`, `favorites`, `downloads`, and list screens) and links the report.
- **Cross-platform builds & lint (`AGENTS.md`):**
  - No `UIKit` / `AppKit` imports or symbols in shared modules (`uikit_boundary` SwiftLint rule).
  - No `systemName:` / `systemImage:` (use `systemSymbol:`), no `Binding(get:set:)`, no unchecked subscripting, no hardcoded accessibility strings.
  - All new tests run in parallel (no `.serialized` suites).
  - Verify `Build macOS`, `Build visionOS`, `Scripts/catalog/check_catalogs.py`, and `Scripts/lint/lint_check.py`.

### 5.3 Mandatory Signed-In Simulator Verification Gate (`FAV-11`)

Before Phase 24 closes (and before Move ships):
1. Sign in to E-Hentai on an iOS Simulator (project-prefixed simulator name per `AGENTS.md`).
2. Add a gallery with a distinctive favorite note on the website, note its exact favorited timestamp in Favorites sorted by *Favorited Time*.
3. Trigger Move (`POST favorites.php` with `ddact=favN`, `modifygids[]`, `apply=Apply`) from the app to another folder.
4. Confirm on the site:
   - Gallery moved to folder `N`.
   - Favorite note is completely intact (`FAV-07`).
   - Favorited timestamp is unchanged (`FAV-11`). *(If reset by the site, stop and escalate Move for an owner decision per `ROADMAP.md`.)*
5. Verify Remove on a gallery whose detail page cannot load (`FAV-06`, or stubbed copyright-takedown/parse-failure detail in UI/unit test + live remove on Favorites row).
6. Capture live response HTML for `POST favorites.php` (move, delete, and delete-last-item) and `POST gallerypopups.php?act=addfav` (success + refusal if reproducible); scrub every account identifier, cookie, username, and session value before committing any test fixture.

---

## 6. Open Product / UX Decisions (for `24-CONTEXT.md` & Design Snapshot)

### Already Settled (Do Not Reopen)

- **Single-row Remove confirmation:** Removes immediately with **no** confirmation, matching the plain heart tap (`ROADMAP.md` Phase 24 Owner decision). Only multi-select Remove confirms (`SELECT-04`).
- **Detail plain heart tap:** Unchanged (`FAV-03`: unfilled opens folder menu, filled removes immediately).
- **Signed-out menus:** Favorites actions are hidden, not disabled (`FAV-10`).
- **Move transport & write safety:** Move always uses `favorites.php` (`ddact=favN`), never `addfav` (`FAV-07`); every write is attempted once and validates the 2xx HTML response (`FAV-08`).

### Genuinely Open Decisions (Aligned with `24-UI-SPEC.md`)

1. **Downloads `"Move to Folder"` disambiguation (`FAV-05`, `24-UI-SPEC.md` OQ-1):** Downloads already uses `"Move to Folder"` (`DownloadGalleryItem.swift:189`) for local download folders. Choose the copy/grouping that separates local download folders from favorites folders (e.g., a dedicated `"Favorites"` submenu or `"Move to Favorites Folder"` / `"Favorite Folder"`).
2. **Detail filled-heart menu mechanism & folder row visuals (`FAV-01`–`FAV-03`, OQ-4):** Confirm `Menu(..., primaryAction:)` (anchored pull-down menu, no backdrop dimming; matching the unfilled heart `Menu`) vs `Button.contextMenu` (lifted preview + dimming), and whether folder rows are plain text + system checkmark or include symbols/slot colors.
3. **Row/grid folder picker UX & VoiceOver folder selection (`FAV-04`, `FAV-05`, OQ-2, OQ-3, OQ-8):**
   - Confirm whether `Add to Favorites` and `Move to Folder` inside a row/grid context menu open as inline cascading submenus (`Menu`) or present a sheet/confirmation dialog, and whether `Move to Folder` shows the current folder checked or omits it.
   - Because VoiceOver custom `.accessibilityActions` cannot expand a nested SwiftUI `Menu`, confirm presenting a native folder-picker sheet/confirmationDialog when VoiceOver invokes `Add to Favorites` or `Move to Folder` (1 clean rotor action instead of 10 per row).
4. **Standard `GalleryList` context menu baseline & surface scope (`FAV-04`, `FAV-05`, OQ-5, OQ-6):**
   - Unify `GalleryList` list/grid context menu baseline (`Read` + favorites vs `Detail` + `Read` + favorites; resolving current drift between `GalleryList.swift` and `09-favorites.md`).
   - Confirm whether favorites context menus stay scoped to the 8 `GalleryList` screens + `DownloadsView` (all list rows and grids), or also extend to Home's non-list cards/wall/rankings (`CardSlideSection`, `HomeFrontPageCell`, `GalleryRankingCell`) and Search Root's Recently Viewed strip (`GalleryHistoryCell`).
5. **History & Downloads favorite heart display (`FAV-08`, OQ-7):** Confirm that `GalleryFavoriteHeart` appears on History and Downloads rows whenever session-scoped `@Shared(.favoriteMarks)` knows the gallery is a favorite (and updates immediately after any favorites action), and confirm that session-only in-memory storage (reset on launch/logout) is the intended "last known state" without adding favorite fields to `GalleryHistoryEntry` or `DownloadManifest`.

---

## 7. Suggested Plan Split (After Design Gate Clears)

| Plan | Requirements | Scope | Key Files |
|---|---|---|---|
| **24-01: Write-Safe Favorites Networking, Parsing & `FavoritesClient`** | `FAV-06`, `FAV-07`, `FAV-08`, `SELECT-03`/`04` seam | Add `ModifyFavoritesRequest` (`[URLQueryItem]`, `ddact=favN`/`delete`, `modifygids[]`, `attempts: 1`, 2xx HTML verification); harden `FavorGalleryRequest` (`attempts: 1`, 2xx HTML verification); add `Parser+Favorite` response validators; add new `FavoritesClient` module + `.swiftlint.yml`; add `@Shared(.favoriteMarks)` + `Gallery.applying(favoriteMarks:user:)` + logout clear; full request/parser unit tests. | `NetworkingFeature/Request+Account.swift`, `ParserFeature/Parser+Favorite.swift`, `FavoritesClient/*`, `AppModels/Persistence/AppSharedKeys.swift`, `SettingFeature/SettingReducer+Body.swift`, `NetworkingFeatureTests`, `ParserFeatureTests` |
| **24-02: Gallery Detail Filled-Heart Menu & Failure Toast** | `FAV-01`, `FAV-02`, `FAV-03`, `FAV-08`, `FAV-10` | Migrate `GalleryReducer` onto `FavoritesClient`; add `.moveFavorite` action + in-flight guard + failure toast + `@Shared(.favoriteMarks)` sync; update `GalleryView+HeaderSection.swift` filled-heart long-press menu (custom folder names + `"Favorites N"` fallback, current checkmark, tap current = remove, tap other = move, plain tap unchanged) + VoiceOver actions; update/extend `GalleryFavoriteStateTests` & `GalleryFeatureTests`. | `GalleryFeature/GalleryReducer*.swift`, `GalleryFeature/GalleryView+HeaderSection.swift`, `GalleryFeature/GalleryView.swift`, `GalleryFeatureTests`, `DownloadsFeatureTests/GalleryFavoriteStateTests.swift` |
| **24-03: Shared Row-Action Seam & `GalleryFavoritesReducer`** | `FAV-04`, `FAV-05`, `FAV-06`, `FAV-08`, `FAV-10`, `SELECT-01` & `ISEARCH-02` seam | Add shared 6-locale strings to `Resources`; build `GalleryFavoritesReducer` + `.galleryFavorites(...)` view modifier (toast, in-flight guard, optional VoiceOver folder picker, batch-ready move/remove actions); add `GalleryList` row-action seam + `GridList` context menu with lifted preview + `isSelectionActive` hook; wire `@SharedReader(.favoriteMarks)` into `GalleryDetailCell` / `GalleryThumbnailCell`. | `Resources/*`, `GalleryFeature/GalleryFavorites/*`, `GalleryListComponents/GalleryList.swift`, `GalleryListComponents/Cells/*`, `GalleryFeatureTests`, `GalleryListComponentsTests` |
| **24-04: Wire All List Surfaces, `FavoritesReducer` Caches & `Downloads`** | `FAV-04`–`FAV-06`, `FAV-08`–`FAV-10` | Wire `GalleryFavoritesReducer` + seam across all 8 `GalleryList` hosts (`Favorites`, `FrontPage`, `Popular`, `Watched`, `Toplists`, `History`, `Search`, `GallerySearch`) and `DownloadsView`/`DownloadGalleryItem` (with disambiguated label + VoiceOver actions); implement `FavoritesReducer` per-folder cache Remove/Move/invalidate rules (`FAV-09`); reconcile `favoriteMarks` on fresh site loads; reducer tests across all hosts. | `FavoritesFeature/*`, `DownloadsFeature/*`, `HomeFeature/*`, `SearchFeature/*`, `GalleryFeature/GallerySearch/*`, `*FeatureTests` |
| **24-05: Signed-In Simulator Verification (`FAV-11`), Scrubbed Fixtures & Advisory Visual Check** | `FAV-07`, `FAV-11`, all `FAV-*` | Run signed-in E-Hentai simulator verification of Move (note + favorited-date preservation), Add, and Remove (including unloadable detail); capture & scrub live response fixtures; run catalog check, lint, iOS/macOS/visionOS builds, full unit tests, and `Scripts/visual/snapshot_advisory.py`. | `TestingSupport/Resources/Parser/*`, `ParserFeatureTests`, `NetworkingFeatureTests`, `24-VERIFICATION.md` |
