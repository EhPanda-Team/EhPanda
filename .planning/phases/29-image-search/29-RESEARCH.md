# Phase 29: Image Search - Research

**Researched:** 2027-01-01
**Domain:** Reverse image search on E-Hentai and ExHentai (`ISEARCH-01`..`ISEARCH-09`) across iOS 27, iPadOS 27, macOS 27, and visionOS 27
**Confidence:** HIGH for existing codebase integration points, live E-Hentai and ExHentai form HTML/JS (`e-hentai.org` and signed-in `exhentai.org`), and SDK `PhotosPicker` availability; MEDIUM-LOW for exact server-side refusal/throttle edge strings (unverified against live upload POST)

## Summary

Phase 29 adds reverse image search ("File Search") to the Search tab (`SearchFeature`) while reusing the existing gallery list pipeline, parser, filter rules (`SiteListFilter` / `SiteListSkip`), and favorites row actions (`GalleryFavoritesReducer` / `GalleryListFavoriteActions`).

Key findings from inspecting the live `e-hentai.org` page, the Xcode 27.3 SDK interfaces, and the current `AppPackage/Sources` tree:

1. **Live E-Hentai wire contract verified:** `https://e-hentai.org/` defines `var ulhost = "https://upld.e-hentai.org/";`, and `ehg_index.c.js` (`show_filesearch_pane`) injects `<form action="<ulhost>image_lookup.php" method="post" enctype="multipart/form-data">` with fields `sfile` (file), `f_sfile` (`"File Search"`), `fs_similar` (`"on"` when enabled, checked by default), and `fs_covers` (`"on"` when enabled, unchecked by default). `fs_exp` is absent from the live form. On success, the POST answers `302` with `Location: https://e-hentai.org/?f_shash=<40-hex>&fs_from=<filename>` (plus optional query parameters). On rate limit, it answers `200 text/plain` with `"Please wait a bit longer between each file search."`. On empty results, the redirected list page renders `"No hits found"` inside an ordinary list layout (`Parser.parseGalleries` returns `[]`).
2. **Live ExHentai wire contract verified (`ISEARCH-09`) and cookie scoping:** Signed-in `https://exhentai.org/` defines `var ulhost = "https://upld.exhentai.org/upld/";` (note the `/upld/` path segment, unlike E-Hentai's `https://upld.e-hentai.org/`), and File Search renders `<form action="https://upld.exhentai.org/upld/image_lookup.php" method="post" enctype="multipart/form-data">` with the same inputs (`sfile`, `f_sfile="File Search"`, `fs_similar="on"` checked by default, `fs_covers="on"` unchecked by default, no `fs_exp`). The upload endpoint resolver must parse `var ulhost = "..."` dynamically (or map E-Hentai -> `https://upld.e-hentai.org/image_lookup.php` and ExHentai -> `https://upld.exhentai.org/upld/image_lookup.php`) and never assume `upld.exhentai.org/image_lookup.php`. Because `CookieClient` stores `ipb_member_id`, `ipb_pass_hash`, and `igneous` with host-exact domains (`exhentai.org` and `s.exhentai.org`, not `.exhentai.org`), `HTTPCookieStorage.shared.cookies(for:)` will NOT automatically send session cookies to `upld.exhentai.org` or `upld.e-hentai.org`; the upload request must explicitly attach `CookieClient.sessionCookies(for: host.url)`.
3. **Domain fronting (`DFURLProtocol`) and upload progress conflict on `URLSession.shared`:** When `Setting.bypassesSNIFiltering` is enabled, `DFClient` registers `DFURLProtocol` globally on `URLSession.shared`. `DFURLProtocol` intercepts *every* `http`/`https` request on `URLSession.shared` via `LegacyCFReadStream`, does not list `upld.e-hentai.org` or `upld.exhentai.org` in `ResolvableDomain`, buffers the entire `HTTPBody()` in memory without reporting `didSendBodyData` progress, and auto-follows 3xx redirects without exposing `f_shash` to `SearchReducer` if handled blindly. Using a two-step flow (Step 1: `POST` upload on an ephemeral `URLSession` with a `URLSessionTaskDelegate` for real upload progress, cancellation, and `willPerformHTTPRedirection` capture; Step 2: `GET` on the captured `Location` URL via `Request.fetch` / `URLSession.shared`) solves progress, cancellation, retry safety (`attempts: 1`), pagination (`next=` cursor), and pull-to-refresh without re-uploading.
4. **`PhotosPicker` compiles identically across iOS, iPadOS, macOS, and visionOS with zero permissions:** Verified in `_PhotosUI_SwiftUI.swiftinterface` for `iPhoneOS27.3.sdk`, `MacOSX27.3.sdk`, and `XROS27.3.sdk`. Neither `NSPhotoLibraryUsageDescription` nor `PHPhotoLibrary` authorization is required; `App/EhPanda-macOS.entitlements` already includes `com.apple.security.files.user-selected.read-write`.
5. **Phase 24 & Phase 25 already wired the result-list requirements (`ISEARCH-07`):** Unlike older architecture notes that proposed filtering inside `GalleryClient`, `SearchReducer` and `SearchView` already apply `SiteListFilter` (`SiteFilterRules` + `MyTags` hidden tags), `SiteListSkip` (capped consecutive hidden-page skipping and `FilteredEmptyView`), `galleriesWithTitles` tag enrichment, and `GalleryFavoritesReducer` / `GalleryListFavoriteActions`. Image search results routed into `SearchReducer` inherit all of these automatically, while `SearchReducer` must guard *out* keyword history recording (`delegate(.searchPerformed)`), `SaveSearchButton` (`canSaveSearch`), and keyword `AnalyticsSignal.searchPerformed` (`ISEARCH-04`, `ISEARCH-08`).
6. **Design repo & copy status:** `../ehpanda-design/app/STATUS.md` (Updated `2026-12-31`) and `../ehpanda-design/app/behavior/11-search.md` contain **no** Image Search boards or behavior specs yet. Product has approved the 6-language copy pack (including all requested and companion keys for `D-04` and `D-05`), which is ready for Phase 29 planning once `@design` lands the `.pen` boards.

---

## 1. Requirements Coverage (`ISEARCH-01`..`ISEARCH-09`)

| Requirement | Summary | Technical Mechanism | Notes / Gaps |
| --- | --- | --- | --- |
| `ISEARCH-01` | Start image search from a button in Search; system photo picker with no photo library permission | `PhotosPicker` / `.photosPicker(isPresented:selection:matching: .images)` in `SearchFeature`; no `PHPhotoLibrary` API, no `NSPhotoLibraryUsageDescription` | Entry button on `SearchRootView` (optionally `SearchView` too; see Open Questions) |
| `ISEARCH-02` | Result returned as an ordinary gallery list on E-Hentai | Step 1 multipart POST -> `302` `Location` (`?f_shash=...&fs_from=...`); Step 2 `GET` parsed with `galleriesWithTitles` + `Parser.parsePageNum` + `Parser.parseDateSeekNavigation` -> `SearchReducer` / `SearchView` | Reuses `GalleryList` (list & grid layouts) |
| `ISEARCH-03` | Toggle `Use Similarity Scan` (default ON) and `Only Search Covers` (default OFF) before searching | `fs_similar=on` when enabled, `fs_covers=on` when enabled; omitted when disabled | Exact SHA-1 match when Similarity Scan is OFF interacts with HEIC/JPEG transcoding (see Section 4) |
| `ISEARCH-04` | Photo filename never sent to site or shown in result header; neutral upload filename | Fixed neutral multipart filename (e.g. `"image.jpg"` / `"image.png"`), `PhotosPickerItem.itemIdentifier` / filename ignored; `SearchView` navigation title uses localized generic title (not `fs_from` or keyword) | Also clear/omit `.searchable` keyword field or separate image source from keyword |
| `ISEARCH-05` | Clear states: uploading with progress + cancel, no hits, rate-limit message + retry later advice, refused file (type/size), network failure | `URLSessionTaskDelegate` progress stream (`0...1`) + Swift task cancellation; distinct `AppError` / `ImageSearchError` cases mapped to entry/list error views | Exact site refusal body strings (bad file / oversized file) unverified against live server |
| `ISEARCH-06` | Load further result pages keeping image search source | Store `SearchSource.image(resultBaseURL: URL, ...)` in `SearchReducer.State`; `fetchMoreGalleries` appends `next=<cursor>` to `resultBaseURL` | Pull-to-refresh also re-GETs `resultBaseURL` without re-uploading bytes |
| `ISEARCH-07` | Result list has same filter rules and favorites row actions as other site lists | Inherited directly via `SearchReducer` (`siteListFilter`, `SiteListSkip`, `GalleryFavoritesReducer`) and `SearchView` (`GalleryList`, `.galleryFavorites`) | Verify `SaveSearchButton` is disabled/hidden for image source; clarify `FiltersButton` behavior |
| `ISEARCH-08` | Entry footer states image is sent to the site; searched images not stored; image searches excluded from search history | Privacy notice in entry `Section` footer; keep `Data` transient in memory only (cleared once `302` URL resolves or sheet closes); skip `delegate(.searchPerformed)` and `historyKeywords` | Never log image bytes, dimensions, filename, or `f_shash` |
| `ISEARCH-09` | Signed-in ExHentai user can search by image against ExHentai | `https://upld.exhentai.org/upld/image_lookup.php` (parsed from `var ulhost = "https://upld.exhentai.org/upld/"` or mapped per host) + attach `CookieClient.sessionCookies(for: host.url)` (`ipb_member_id`, `ipb_pass_hash`, `igneous`) | Live ExHentai form & `ulhost` verified signed-in; verify authenticated upload POST + `302` during Phase 29 UAT |

---

## 2. Existing Codebase & Architecture Analysis

### 2.1 `SearchFeature` (`SearchRootReducer`, `SearchReducer`, `SearchPath`, `SearchRootView`, `SearchView`)

Inspected files:
- `AppPackage/Sources/SearchFeature/SearchRootReducer.swift`
- `AppPackage/Sources/SearchFeature/SearchReducer.swift`
- `AppPackage/Sources/SearchFeature/SearchPath.swift`
- `AppPackage/Sources/SearchFeature/SearchRootView.swift`
- `AppPackage/Sources/SearchFeature/SearchView.swift`

Key observations:
- **`SearchRootReducer` (`SearchRootView`)**:
  - Owns `path = StackState<SearchPath.State>()`, `@Presents public var destination: Destination.State?` (`.filters`, `.quickSearch`), `keyword`, and `historyGalleries`.
  - Toolbar trailing items currently hold `QuickSearchButton` and `FiltersButton` (`.platformTopBarTrailing`), rendered as native sheet on iOS/iPadOS/visionOS and anchored popover on macOS (`macQuickSearchPopover`, `macFiltersPopover`).
  - `SearchRootReducer` listens to `.path(.element(id: _, action: .search(.delegate(.searchPerformed(keyword)))))` and calls `state.appendHistoryKeywords([keyword])`.
  - `pushSearch` pushes `.search(.init(keyword: state.keyword))` onto `path` via `appendGuardingDuplicate`, then sends `.onPresented`.
- **`SearchPath`**:
  - `SearchPath` enum has `.search(SearchReducer)` and `.gallery(GalleryPath.Body)`.
  - `SearchPath.State.routeKey` returns `"search"` for `.search`. If two searches or an image search can be pushed, verify `appendGuardingDuplicate` behavior: `SearchRootView` pushes `.search` only from the root, so `routeKey == "search"` is fine when pushing from root, or can include the source key (`"search/image"` vs `"search/keyword"`) if pushing a new image search while a keyword search is on the stack.
- **`SearchReducer` (`SearchView`)**:
  - Today assumes keyword-only search: `keyword: String`, `lastKeyword: String`, `canSaveSearch`, `galleryClient.fetchSearchGalleries(host, lastKeyword, filter)`, `galleryClient.fetchMoreSearchGalleries(host, lastKeyword, filter, cursor)`.
  - Every `fetchGalleries` call unconditionally sends `.delegate(.searchPerformed(...))` and `fetchGalleriesDone` unconditionally emits `analyticsClient.send(.searchPerformed(shape: SearchShape(keyword: keyword), resultCount: ...))`.
  - `SearchView` binds `.searchable(text: $store.keyword, placement: .platformDrawer)`, `.navigationTitle(store.lastKeyword)`, and `SaveSearchButton` (disabled via `!store.canSaveSearch`).
  - `SearchView` already wires `GalleryList` with `siteListFilter`, `SiteListSkip`, `GalleryFavoritesReducer`, `GalleryReadingReducer`, `DownloadBadges`, `DateSeekButton`, `FiltersButton`, `QuickSearchButton`, and `GalleryLayoutPicker(scope: .search)`.
  - **Important side effect in `SearchReducer`**: `.onChange(of: \.keyword)` updates `state.lastKeyword = state.keyword` when `!state.keyword.isEmpty`. When presenting image search results, `keyword` and `lastKeyword` must stay `""`, or `SearchSource` must explicitly distinguish `.keyword` from `.image`!

### 2.2 Introducing `SearchSource` in `SearchReducer`

Model the search source explicitly in `AppModels` or `SearchFeature`:

```swift
public enum SearchSource: Equatable, Sendable {
    case keyword(String)
    case image(ImageSearchSource)
}

public struct ImageSearchSource: Equatable, Sendable {
    public let resultURL: URL
    public let useSimilarityScan: Bool
    public let onlySearchCovers: Bool
}
```

How `SearchReducer` behaves when `source` is `.image(let imageSource)`:
1. **`onPresented`**: If `initialResult: GalleriesResult?` was already fetched when confirming upload, or if `fetchGalleries` fetches `imageSource.resultURL` via `galleryClient.fetchImageSearchResults(host, imageSource.resultURL)`, it populates `galleries`, `pageNumber`, `dateSeekNavigation`, and runs `settleFirstPage(&state)` (which handles `SiteListFilter` + `SiteListSkip` automatic next-page fetching up to 5 hidden pages!).
   - **Recommended two-stage handoff:** Keep upload (`POST` -> `302` `resultURL` + progress + cancel + rate-limit/refused-file errors) inside an `ImageSearchReducer` (presented in the Image Search sheet/popover from `SearchRootReducer`), and once `resultURL` is returned, dismiss the entry UI and push `SearchReducer` with `source: .image(...)` (optionally also fetching page 1 right inside `SearchReducer`, OR passing the already-fetched page 1 `GalleriesResult` if we want instant display - though fetching page 1 inside `SearchReducer` gives standard `LoadingView` + retryable `ErrorView` on network failure!). Wait: if Step 2 (`GET resultURL`) happens inside `SearchReducer.onPresented`, `SearchView` gets native `LoadingView` / `ErrorView` / pull-to-refresh for free, and the ephemeral image bytes are already freed the moment the `302` returns!
2. **`fetchMoreGalleries`**:
   - Calls `galleryClient.fetchMoreImageSearchGalleries(host, imageSource.resultURL, cursor)` (which appends `next=<cursor>` to `imageSource.resultURL`).
3. **Pull-to-refresh (`fetchGalleries()` with `nil` keyword)**:
   - Re-fetches `imageSource.resultURL` (GET) without re-uploading the image or hitting the upload rate limit.
4. **Switching to keyword search from `SearchView`**:
   - If `.searchable` remains visible on `SearchView` during image results and the user submits a non-empty keyword (`onSubmit(of: .search)` -> `.fetchGalleries()`), `SearchReducer` switches `source` to `.keyword(keyword)`, updates `lastKeyword`, records history, and fetches keyword results. (Alternative: hide `.searchable` while `source` is `.image`; see Open Questions for `@design` / `@product`.)
5. **History, Saved Search, and Analytics suppression (`ISEARCH-04`, `ISEARCH-08`)**:
   - When `source` is `.image`:
     - Do **not** send `.delegate(.searchPerformed(...))`.
     - Do **not** send `analyticsClient.send(.searchPerformed(shape: ...))` (remember `AnalyticsSignal` is strictly closed per Phase 20-12 and must not receive image data or fabricated keyword shapes).
     - `canSaveSearch` returns `false` (disabling `SaveSearchButton`).
     - `navigationTitle` displays a localized generic title (e.g., `"Image Search"`), **never** `fs_from` or any filename.

### 2.3 `AppFeature` Mac Integration (`AppReducer+MacCommands.swift`)

Inspected `AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift` and `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift`:
- `canReloadMainWindow` checks `case .searchResults(let state): return state.loadingState != .loading`, and `searchColumnReloadEffect` dispatches `.searchRoot(.path(.element(id: id, action: .search(.fetchGalleries()))))`.
  - Because `fetchGalleries(nil)` re-fetches `imageSource.resultURL` when `source` is `.image`, macOS `Command-R` Reload will work seamlessly for image search results!
- `hasBlockingMacModal` checks `searchRootState.destination != nil` and `state.destination != nil` on `.searchResults`. Adding `.imageSearch(ImageSearchReducer)` to `SearchRootReducer.Destination` (and optionally `SearchReducer.Destination`) automatically blocks conflicting sidebar/menu commands while the sheet/popover is open!
- `canFocusMainWindowFind` (`Command-F`) is `true` for `.searchRoot` and `.searchResults`. If `.searchable` is hidden on image-search `SearchView`, `canFocusMainWindowFind` should return `false` when `state.isImageSearch` (or `SearchView` can keep `.searchable` so `Command-F` lets the user pivot to a keyword search).

### 2.4 `NetworkingFeature`, `GalleryClient`, and `ParserFeature`

Inspected files:
- `AppPackage/Sources/NetworkingFeature/Request.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Gallery.swift`
- `AppPackage/Sources/NetworkingFeature/Request+GalleryTitles.swift`
- `AppPackage/Sources/NetworkingFeature/DFURLProtocol.swift`
- `AppPackage/Sources/NetworkingFeature/DFRequest.swift`
- `AppPackage/Sources/NetworkingFeature/DFStreamHandler.swift`
- `AppPackage/Sources/NetworkingFeature/DomainResolver.swift`
- `AppPackage/Sources/GalleryClient/GalleryClient.swift`
- `AppPackage/Sources/ParserFeature/Parser+List.swift`
- `AppPackage/Sources/ParserFeature/Parser+Misc.swift`
- `AppPackage/Sources/ParserFeature/Parser+ResponseError.swift`
- `AppPackage/Sources/AppTools/Defaults.swift`
- `AppPackage/Sources/AppModels/Utilities/URLUtil.swift`

#### Multipart Upload Request & Progress (`Request+ImageSearch.swift` + `MultipartFormData`)
- Build a small ~40-line `MultipartFormData` helper in `NetworkingFeature` with an injectable `boundary` string so unit tests can assert exact CRLF headers, field order, neutral filename, `Content-Type`, and closing `--boundary--\r\n` bytes.
- Never add a third-party multipart package (checked against `Scripts/lint/check_repo.py` allowlist and `.planning/research/STACK.md`).
- **Headers & Cookies**:
  - `Content-Type: multipart/form-data; boundary=<boundary>`
  - `Origin` / `Referer`: `host.url.absoluteString` (standard browser behavior for E-Hentai/ExHentai form POSTs).
  - `Cookie`: Read unexpired cookies from `CookieClient.sessionCookies(for: host.url)` (or passed in by `GalleryClient` / `ImageSearchClient`), serialized via `HTTPCookie.requestHeaderFields(with:)` and set on `URLRequest` (`httpShouldHandleCookies = false` or merged with jar cookies). This guarantees `ipb_member_id`, `ipb_pass_hash`, and `igneous` reach `upld.e-hentai.org` / `upld.exhentai.org` / `exhentai.org` despite `CookieClient` storing host-exact cookies!
- **Upload Transport (`URLSession` vs `DFURLProtocol`)**:
  - Use a dedicated `URLSession(configuration: .ephemeral, delegate: progressDelegate, delegateQueue: nil)` (with `httpShouldSetCookies = false` or explicit `Cookie` header) for the upload `POST` (`attempts: 1`, no retry!).
  - Why ephemeral `URLSession` instead of `URLSession.shared`:
    1. `URLProtocol.registerClass(DFURLProtocol.self)` on `URLSession.shared` routes requests through `LegacyCFReadStream`, which buffers `httpBody` synchronously without emitting `didSendBodyData` progress and auto-follows `302` redirects.
    2. An ephemeral `URLSession` gives native `URLSessionTaskDelegate` `didSendBodyData` progress events (`AsyncThrowingStream` yielding progress `0.0...1.0` and finally `.completed(URL)`) and instant `task.cancel()` on Swift Task cancellation!
    3. `willPerformHTTPRedirection` intercepts the `302`, captures `Location` (resolved relative to the request URL if relative, and normalized to `host.url` scheme/host if needed), cancels the redirect (`completionHandler(nil)`), and returns the `URL` immediately.
  - **Domain fronting (`bypassesSNIFiltering`) edge case**:
    - Today `ResolvableDomain` in `DomainResolver.swift` does **not** contain `upld.e-hentai.org`, `upload.e-hentai.org`, or `upld.exhentai.org`. Only `e-hentai.org` and `exhentai.org` are in `ResolvableDomain`.
    - Step 2 (`GET` on the redirected `https://e-hentai.org/?f_shash=...` or `https://exhentai.org/?f_shash=...`) runs through `Request.fetch(_:in:)` (`URLSession.shared`), so `DFURLProtocol` **automatically** fronts Step 2 and all subsequent `next=` pages!
    - What if a user with `bypassesSNIFiltering == true` cannot reach `upld.e-hentai.org` directly without SNI bypass (or uses `exhentai.org/upload/image_lookup.php`, which IS on `exhentai.org`)?
      - Note: `CFReadStream` in `DFURLProtocol` does not emit upload progress, and `ResolvableDomain` uses hardcoded IP pools. If Step 1 fails with a network/TLS error while `bypassesSNIFiltering` is ON, fallback via `URLSession.shared` (or adding `upld.e-hentai.org` to `ResolvableDomain` if verified to share Cloudflare/E-Hentai IPs) can be evaluated, OR note this clearly as a network limitation in research. Let's check: in `UITestStubURLProtocol`, UI tests register `UITestStubURLProtocol` globally and on custom `session.protocolClasses` in `UITestAutomation.swift` - if `NetworkingFeature` allows injecting `URLSessionConfiguration` or `URLSession` (for tests using `MockURLProtocol`), tests remain 100% isolated and parallelizable!
- **LiveCheck allowlist (`Scripts/live-check/test_request_allowlist.py`)**:
  - `LiveCheckTests` enforces GET-only requests; any new `...Request` in `NetworkingFeature` that uses `httpMethod = "POST"` or `galleriesWithTitles` is automatically detected as a POST type and must **not** be referenced in `LiveCheckTests`.

#### Upload Response Classification (`ISEARCH-05`, `ISEARCH-09`)
When the upload `POST` responds (redirect intercepted via `willPerformHTTPRedirection`):
1. **`HTTP 302` (or `301`/`303`/`307`/`308`) with valid `Location` URL**:
   - Validate `Location` points to a list URL (typically `?f_shash=...` on `e-hentai.org` / `exhentai.org`). Return `resultURL`.
2. **`HTTP 403` with `cf-mitigated: challenge`** (`isCloudflareChallenge(response)`):
   - Return `.cloudflareChallengeFailed` (consistent with `Request.swift`).
3. **`HTTP 200` (no redirect)**:
   - Check `Parser.parseResponseError(content:)` first (catches `kokomade.jpg`, `"access to exhentai.org is restricted"` -> `.loginRequired`; `"The ban expires in"` -> `.ipBanned`; `"bounce_login.php"` -> `.loginRequired`).
   - Check rate-limit text: `"Please wait a bit longer between each file search."` (case-insensitive substring `"please wait a bit longer between each file search"` or `"wait a bit longer"`) -> `.imageSearchRateLimited` (maps to `ISEARCH-05` rate-limit message with retry-later advice).
   - Check file refusal patterns in plain text / HTML body (e.g., invalid image format, file too large, empty upload, `"invalid"` / `"too large"` / `"could not"` / `"unsupported"` / `"not a valid image"`, or any non-empty 200 refusal body from the upload endpoint) -> `.imageSearchFileRefused(reason)` (or dedicated error state).
4. **HTTP `413` (Payload Too Large) / `400` / `415`**:
   - Map `413` / `415` -> file refused (size/type). Other `4xx`/`5xx` -> `.networkingFailed` (or `.loginRequired` if redirected to login).
5. **Transport `URLError` (timeout, offline, DNS)**:
   - Map to `.networkingFailed`. If cancelled (`URLError.cancelled` / `Task.isCancelled`), silently stop upload and restore idle state without showing an error alert.

#### Step 2 Result Fetching & Pagination (`ISEARCH-02`, `ISEARCH-06`)
- `ImageSearchResultsRequest` (GET `resultURL`, with optional `next: cursor` appended via `URLUtil.moreImageSearchList(baseURL:cursor:)`):
  - Uses standard `Request.fetch(URLRequest(url: url), in: urlSession)` (retries 4x safely because GET is idempotent, supports `DFURLProtocol`, respects `UITestStubURLProtocol`).
  - Checks `try requireSuccessStatus(response, listPage: data)`.
  - Parses HTML via `htmlDocument(data: data)` -> `galleriesWithTitles(doc: document, host: host, in: urlSession)` -> `GalleriesResult(pageNumber: Parser.parsePageNum(doc:), dateSeekNavigation: Parser.parseDateSeekNavigation(doc:, host: host.url), galleries: galleries)`.
  - **No-hits state (`ISEARCH-05`)**:
    - Verified live HTML for `https://e-hentai.org/?f_shash=0000...&fs_from=image.jpg`: `<p style="text-align:center; font-style:italic; margin-bottom:10px">No hits found</p>` inside the list container, with no `<table class="itg">`.
    - `Parser.parseGalleries` returns `[]` (and `Parser.parsePageNum` returns `PageNumber()` with `nextCursor == nil`).
    - In `SearchReducer.settleFirstPage`, `rawCount == 0` yields `.siteEmpty`. Today `SearchReducer` sets `state.loadingState = .failed(.notFound)`.
    - For `ISEARCH-05`, if we distinguish `.image` no-hits from generic `.notFound` (e.g., `ErrorView` with an image-search-specific no-hits title/description or a dedicated `.noImageSearchHits` / `ContentUnavailableView`), the user gets clear copy explaining no matching galleries were found for the image (and can retry or try another image / toggle similarity scan). Note: check whether `no hits` should offer "Search Another Image" or "Retry".
  - **Pagination (`ISEARCH-06`)**:
    - `Parser.parsePageNum` already reads `//div[@class='searchnav']//a` containing `"Next"` and extracts the `next` query parameter into `PageNumber.nextCursor`.
    - `MoreImageSearchResultsRequest` builds `baseResultURL.appending(queryItems: [.next: cursor])` (removing any stale `next` query item first so `next` never duplicates). Because `baseResultURL` carries `f_shash=...` (and `fs_from=...`, etc.), page 2, 3, ... keep the exact image search source!

---

## 3. Live Site Wire Facts (Verified vs Unverified)

### Verified on `https://e-hentai.org/` (2027-01-01, guest GET)

1. **Inline JS variable on `https://e-hentai.org/`**:
   `var ulhost = "https://upld.e-hentai.org/";`
2. **Form markup from `https://e-hentai.org/z/0381/ehg_index.c.js` (`show_filesearch_pane`)**:
   - Action: `ulhost + "image_lookup.php"` -> `https://upld.e-hentai.org/image_lookup.php`
   - Method: `POST`, `enctype="multipart/form-data"`
   - Fields:
     - `sfile`: `<input type="file" name="sfile" ... />`
     - `f_sfile`: `"File Search"` (`<input type="submit" name="f_sfile" value="File Search" />`)
     - `fs_similar`: `"on"` when checked (`checked="checked"` by default; label `"Use Similarity Scan"`)
     - `fs_covers`: `"on"` when checked (unchecked by default; label `"Only Search Covers"`)
   - Note: `fs_exp` (search expunged) is **not** in the current form.
3. **Result page HTML (`https://e-hentai.org/?f_shash=...&fs_from=image.jpg`)**:
   - `#searchbox` shows `<p>Showing galleries with file: <em>image.jpg</em></p>` and, when `fs_similar` was off, `<p>Similarity Scan was disabled for this search. You must start a new search to alter this.</p>`.
   - Empty result renders `<p style="text-align:center; font-style:italic; margin-bottom:10px">No hits found</p>`.
   - Category filter `<table class="itc">` is absent on `f_shash` result pages; on-device `SiteListFilter` (`SiteFilterRules` + `MyTags` hidden tags) provides all rule filtering (`ISEARCH-07`).

### Verified on Signed-In `https://exhentai.org/` (2027-01-01, `ISEARCH-09`)

1. **Inline JS variable on `https://exhentai.org/`**:
   `var ulhost = "https://upld.exhentai.org/upld/";` (note the `/upld/` path segment, unlike E-Hentai's `https://upld.e-hentai.org/`).
2. **Form markup rendered on clicking File Search on ExHentai**:
   - Action: `https://upld.exhentai.org/upld/image_lookup.php` (`method="post"`, `enctype="multipart/form-data"`).
   - Exact inputs:
     - `sfile`: file input
     - `f_sfile`: submit button, value `"File Search"`
     - `fs_similar`: checkbox, value `"on"`, checked by default
     - `fs_covers`: checkbox, value `"on"`, unchecked by default
   - No `fs_exp` field.
3. **Resolver requirement**:
   - The upload endpoint resolver must parse `var ulhost = "..."` dynamically (or map `.ehentai` -> `https://upld.e-hentai.org/image_lookup.php` and `.exhentai` -> `https://upld.exhentai.org/upld/image_lookup.php`), and never assume `upld.exhentai.org/image_lookup.php`.

### Unverified / Remaining Upload POST Checks (`ISEARCH-05`, `ISEARCH-09`)

1. **End-to-end signed-in ExHentai upload POST**:
   - Verify authenticated `POST https://upld.exhentai.org/upld/image_lookup.php` with forwarded session cookies returns `302` `Location: https://exhentai.org/?f_shash=...` during Phase 29 execution/UAT.
2. **Exact server refusal messages and max file size / allowed formats**:
   - Site accepted a 91 KB JPEG in prior research checks (`STACK.md`). Exact maximum byte size (commonly ~10-20 MB on E-Hentai), exact accepted MIME/formats (JPEG, PNG, GIF, WebP?), and exact plain-text/HTML refusal strings for unsupported types or oversized files remain unverified until a controlled test during Phase 29 verification.

---

## 4. Image Processing, `PhotosPicker`, and Privacy (`ISEARCH-01`, `ISEARCH-03`, `ISEARCH-04`, `ISEARCH-08`)

### 4.1 `PhotosPicker` Across Platforms

Checked `_PhotosUI_SwiftUI.swiftinterface` in Xcode 27.3 (`iPhoneOS27.3.sdk`, `MacOSX27.3.sdk`, `XROS27.3.sdk`):
- `import PhotosUI` + `import SwiftUI` exposes `PhotosPicker`, `PhotosPickerItem`, and `.photosPicker(isPresented:selection:matching:preferredItemEncoding:)` with `@available(iOS 16.0, macOS 13.0, *)` and availability on visionOS 27 (no `@available(visionOS, unavailable)`).
- Using the default picker (without passing `photoLibrary: PHPhotoLibrary.shared()`) runs out-of-process and requests **zero** photo library permission. Do **not** add `NSPhotoLibraryUsageDescription` to `App/Info.plist` (only `NSPhotoLibraryAddUsageDescription` for saving images exists today).
- On macOS, `App/EhPanda-macOS.entitlements` already grants `com.apple.security.files.user-selected.read-write`.
- Keep `PhotosPickerItem` (which is `@unchecked Sendable` in Apple's SDK) in the SwiftUI view layer (`@State private var pickerItem: PhotosPickerItem?`), load `Data` asynchronously in the view or an `ImageSearchPreparation` helper, and pass a plain `Sendable` prepared payload (or error) into the reducer so `SearchFeature` / `ImageSearchReducer` stays strictly `Sendable` and `Equatable` under Swift 6.4 and easily testable with `TestStore`.

### 4.2 Transcoding, EXIF Stripping, and the Exact-Match vs Similarity Trade-Off

This is a subtle technical interaction between `ISEARCH-03` and `ISEARCH-04`:
- **When `Use Similarity Scan` is ON (default):**
  - Re-encode/downscale via `ImageIO` (`CGImageSourceCreateWithData` -> `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize: 2048`, `kCGImageSourceCreateThumbnailWithTransform: true` -> `CGImageDestinationCreateWithData` as `UTType.jpeg` at quality `0.85`).
  - Benefits:
    1. Converts HEIC, Live Photo still images, WebP, TIFF, and ProRAW into universally accepted JPEG.
    2. Caps memory and upload payload size (typically 100-600 KB instead of 5-30 MB originals).
    3. **Strips all EXIF/GPS/TIFF camera metadata** (only pixel orientation is baked into the pixels via `CreateThumbnailWithTransform`).
    4. Uses neutral upload filename `"image.jpg"` and `Content-Type: image/jpeg`.
- **When `Use Similarity Scan` is OFF (exact file SHA-1 lookup):**
  - E-Hentai computes `f_shash` as the SHA-1 of the uploaded file bytes. Re-encoding or resizing changes the SHA-1, so an exact-file search on a re-encoded image will never match the original file stored in a gallery!
  - However, `PhotosPickerItem` with `preferredItemEncoding: .compatible` transcodes HEIC to JPEG automatically, and large files (e.g. > 10-20 MB) or non-web formats (HEIC/RAW) may be refused by the server.
  - **Recommended approach (confirm with `@product`):**
    - Load `PhotosPickerItem` with `preferredItemEncoding: .automatic` (or `.current` when Similarity Scan is OFF, `.compatible` when Similarity Scan is ON).
    - If `useSimilarityScan == true`: always run ImageIO downscale + EXIF-stripped JPEG encoding (`filename = "image.jpg"`).
    - If `useSimilarityScan == false`: inspect the loaded bytes' `UTType` / `CGImageSourceGetType` (`UTType.jpeg`, `UTType.png`, `UTType.gif`, `UTType.webP`):
      - If already JPEG/PNG/GIF/WebP and under a client size ceiling (e.g. 10 MB or 20 MB), send the **original bytes untouched** with neutral filename `"image.<ext>"` (`image.jpg`, `image.png`, `image.gif`, `image.webp`) so exact SHA-1 matching works!
      - If oversized or an unsupported format (e.g. HEIC/TIFF when exact-file mode is requested), surface the clear refused-file state (or ask `@product` whether exact-file mode should fall back to re-encoding or refuse with an explanation).
  - Client-side validation before upload: reject non-image bytes (`CGImageSourceCreateWithData` nil or frame count 0) and oversized files (e.g. > 20 MB) immediately with the refused-file state (`ISEARCH-05`) before hitting the network.

### 4.3 Zero Persistence & No History (`ISEARCH-08`)

- Keep picked image `Data` strictly in memory inside the active upload/entry state; clear it immediately upon upload completion (`302` received), cancellation, or sheet dismissal. Never write to `Caches`, `Documents`, `tmp`, `UserDefaults`, or `@Shared`.
- Never log `filename`, `Data.count`, or `f_shash` via `OSLogExt` or `CrashReporting` / `AnalyticsClient`.
- Never call `SearchRootReducer.appendHistoryKeywords` and never emit `AnalyticsSignal.searchPerformed`.

---

## 5. Platform Boundaries (iOS 27, iPadOS 27, macOS 27, visionOS 27)

Verified against `AGENTS.md`, `.swiftlint.yml` (`uikit_boundary`, `no_raw_scroll_edge_effect`, `system_name_image_parameter`, `reducer_naming`), and `AppPackage/Sources/AppTools/`:

1. **No UIKit / AppKit in `SearchFeature` or `NetworkingFeature`**:
   - Use `ImageIO` (`CGImageSource`, `CGImageDestination`), `UniformTypeIdentifiers` (`UTType`), `PhotosUI`, and `AppTools`'s `PlatformImage` (if displaying a thumbnail preview of the selected photo via `Image(platformImage:)`).
   - Never import `UIKit` or `AppKit` in shared source files.
2. **Entry UI Presentation per Platform**:
   - **iOS (iPhone)**: `.sheet` (`NavigationStack` + `Form` + `.platformScrollEdgeEffect(.soft, for: .top)` + `.toolbarTitleDisplayMode(.inline)`), matching `FiltersView` / `QuickSearchView` / `NewSavedSearchView`.
   - **iPadOS**: `.sheet` (form sheet, matching `Filters-iPad`, `QuickSearch-iPad`), or popover if `@design` specifies; `PhotosPicker` presents as a system popover/sheet automatically.
   - **macOS**: Look at `SearchRootView.swift` lines 113-139: `QuickSearchButton` and `FiltersButton` open anchored popovers (`macQuickSearchPopover`, `macFiltersPopover`). However, opening a `PhotosPicker` panel from inside a transient macOS `.popover` can auto-dismiss the popover when focus moves to the Photos picker window!
     - **Important macOS verification item:** Test whether `.photosPicker(isPresented:selection:)` inside an anchored `popover` closes the popover on macOS 27. If it does, use `.sheet` on macOS (like `LoginView` / `FeedbackView` / `EditSavedSearchView`) or trigger `PhotosPicker` inline / use `.sheet` for Image Search on macOS.
   - **visionOS**: `SearchRootView` presents `.sheet` identically to iPadOS. Remember to update `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` if a new scrollable page (`ImageSearchView`) is added (`AGENTS.md` Scroll-edge policy).
3. **Result View (`SearchView`) Across Platforms**:
   - Already compiles and runs on iOS, iPadOS, macOS (grid-only via `effectiveDisplayMode` in `GalleryList`), and visionOS.
   - Note `SearchView` macOS toolbar uses `ToolbarItemGroup(placement: .platformTopBarTrailing)` and `SearchRootView` uses `ToolbarItem(placement: .platformTopBarTrailing)`.

---

## 6. Open Questions for `@product`

1. **Entry flow (Sheet-first vs Picker-first):**
   - *Option A (Recommended):* Tapping the Image Search button in Search opens an Image Search entry sheet/popover containing: photo selection button (`PhotosPicker`) + preview thumbnail once picked, `Use Similarity Scan` toggle (ON by default), `Only Search Covers` toggle (OFF by default), the privacy footer (`ISEARCH-08`), and the Search/Upload button (which transitions in-place to upload progress + Cancel, and shows rate-limit/refused-file/network errors inline for retry).
   - *Option B:* Tapping the Image Search button opens `PhotosPicker` immediately, and picking a photo opens a confirmation sheet with the two toggles, footer, Search button, and upload progress. (Weakness: user cannot change toggles or read the privacy footer before picking, and canceling the sheet loses the pick.)
   - **Recommendation:** Option A satisfies `ISEARCH-01`, `ISEARCH-03`, `ISEARCH-05`, and `ISEARCH-08` cleanly in one predictable flow.
2. **Where the Image Search button lives (`ISEARCH-01`):**
   - Definitely on `SearchRootView` (the Search tab root). Should `SearchView` (pushed search results) also have an Image Search button in its toolbar/overflow menu, or only `SearchRootView`?
   - **Recommendation:** Start with `SearchRootView` trailing toolbar (alongside `QuickSearchButton` and `FiltersButton`); optionally also expose "Image Search" inside `SearchView`'s overflow menu on iOS/iPadOS (or toolbar on macOS) if `@design` wants quick re-search from results.
3. **Search bar & Filters toolbar behavior on `SearchView` when displaying image search results (`ISEARCH-04`, `ISEARCH-07`):**
   - When `SearchView` shows image search results:
     - `SaveSearchButton`: clearly disabled/hidden (`ISEARCH-08`, no keyword to save).
     - `.searchable` field: keep visible (empty, prompt `"Search"`) so the user can type a keyword to start a new keyword search from the results page, OR omit `.searchable` when `source` is `.image`?
     - `FiltersButton`: keep visible (edits `@Shared(.searchFilter)` for future keyword searches, or hide/disable if confusing because E-Hentai `f_shash` ignores category/advanced query filters while `SiteFilterRules` runs on-device)?
   - **Recommendation:** Keep `FiltersButton` if `@design` treats toolbar parity uniformly, or hide `FiltersButton` and `SaveSearchButton` on image results while keeping `GalleryLayoutPicker` + `DateSeekButton` (disabled when nil) + `QuickSearchButton` (and optionally `ImageSearchButton`).
4. **No-hits state copy (`ISEARCH-05`):**
   - On keyword search, `ErrorView(error: .notFound)` shows `"Not Found"` / `"There seems to be nothing here."` + `Retry`. Should image-search empty results use a tailored no-hits state (e.g., `"No Matching Galleries"` / `"No galleries matched this image. Try enabling Similarity Scan or choosing another image."` with `"Choose Another Image"` / `"Retry"`), or reuse `.notFound`?
   - **Recommendation:** Dedicated no-hits message when `source` is `.image`, especially when `useSimilarityScan == false` (matching `ISEARCH-05`: "no hits" listed distinctly).
5. **Exact-match (`useSimilarityScan == false`) handling of HEIC/oversized photos:**
   - When `Use Similarity Scan` is OFF, re-encoding HEIC -> JPEG changes the SHA-1 hash so exact matching fails silently. Should exact-file mode send raw compatible bytes (`JPEG`/`PNG`/`GIF`/`WebP`) untouched and show the refused-file message if a photo is an unsupported format (e.g. raw HEIC/ProRAW) or exceeds size limits, OR fall back to JPEG re-encoding?
   - **Recommendation:** Send original bytes untouched for compatible formats (`JPEG`/`PNG`/`GIF`/`WebP`) under the size cap, and convert HEIC with a clear note or surface refused-file error if incompatible/oversized.
6. **Upload host discovery (`ROADMAP.md` Phase 29 Note):**
   - Keep `https://upld.e-hentai.org/image_lookup.php` (E-Hentai) and the verified ExHentai endpoint as constants (with `Parser.parseUploadHost` reading `var ulhost` as fallback on failure), OR always `GET` the home page first to read `ulhost`?
   - **Recommendation:** Constant per host + optional fallback refresh of `ulhost` from the site's front page if the constant fails, avoiding an extra round-trip on every search.

---

## 7. Required UI / Design Surface from `@design`

Reference repository: `../ehpanda-design/app/` (`ehpanda-app.pen`, `STATUS.md`, `behavior/11-search.md`). Currently **no Image Search boards or behavior docs exist**.

### 7.1 Components & Screen States Needed

1. **Toolbar Entry (`SearchRootView`)**:
   - Trailing toolbar button (`ImageSearchButton`) placed alongside `QuickSearchButton` and `FiltersButton` across iPhone, iPad, macOS, and visionOS.
   - Check compact iPhone width and AX5 Dynamic Type toolbar crowding (3 trailing buttons vs 2).
   - SF Symbol selection (e.g., `photo.badge.magnifyingglass`, `photo`, or `camera.viewfinder` - verify availability in SF Symbols 7 / `SFSafeSymbols`).
2. **Image Search Entry Sheet / Popover (`ImageSearchView`)**:
   - **iPhone** (`.sheet` with `.medium`/`.large` detent or `NavigationStack` `Form` with Close `xmark` button).
   - **iPad** (form sheet matching `Filters-iPad` / `QuickSearch-iPad`).
   - **macOS** (sheet or anchored popover matching `Filters-Mac` / `QuickSearch-Mac`, confirming `PhotosPicker` focus interaction).
   - **visionOS** (`Search-Vision` sheet).
   - **States to design**:
     1. **Initial / Ready (No photo chosen yet)**: Photo picker trigger row/card (`Choose Photo` / `Select Photo`), `Use Similarity Scan` toggle (ON by default), `Only Search Covers` toggle (OFF by default), and Section footer privacy notice (`ISEARCH-08`).
     2. **Photo Selected**: Neutral thumbnail preview (no filename shown anywhere! `ISEARCH-04`), option to change photo, toggles still editable, primary `Search` action button (unless picking auto-starts upload - confirm with `@product`).
     3. **Uploading (`ISEARCH-05`)**: Determinate progress indicator (`ProgressView(value:)` + percentage or status text) and `Cancel` button; toggles and photo picker disabled while in flight.
     4. **Error States inside Entry (`ISEARCH-05`)**:
        - Rate-limited (site message + retry later guidance)
        - Refused file (unsupported type or too large, prompt to choose another photo)
        - Network failure (retry / choose another photo)
        - Signed-out ExHentai (`loginRequired` prompt / Sign In button if active host is ExHentai and session is missing ExHentai auth)
3. **Image Search Results (`SearchResults` variant)**:
   - Navigation title: generic localized title (`"Image Search"`, never the filename! `ISEARCH-04`).
   - Toolbar state: `GalleryLayoutPicker`, `SaveSearchButton` disabled or hidden, `DateSeekButton` (disabled when nil), `QuickSearchButton`, `FiltersButton` (confirm visibility/behavior).
   - **No Hits state (`ISEARCH-05`)**: Centered `ContentUnavailableView` / `ErrorView` variant for empty image search results (with `Retry` or `Choose Another Image`).
   - List & Grid cells, context menus, `FetchMoreFooter`, `FilteredEmptyView` (`ISEARCH-07`): identical to existing `SearchResults` boards.

### 7.2 Suggested Board List for `../ehpanda-design/app/ehpanda-app.pen` (Section `11. Search`)

- `ImageSearch-iPhone` (initial + photo picked)
- `ImageSearch-Uploading-iPhone` (determinate progress + Cancel)
- `ImageSearch-Errors-States` (rate-limit, refused file, network error, signed-out ExHentai)
- `ImageSearch-iPad`
- `ImageSearch-Mac`
- `ImageSearchResults-iPhone` (and `ImageSearchResults-NoHits-iPhone`)
- `ImageSearchResults-iPad`
- `ImageSearchResults-Mac`
- `Search-Vision` update (entry button + sheet + results)

### 7.3 Accessibility, Pointer, and Keyboard Surface for `11-search.md`

- **VoiceOver**:
  - Toolbar entry button reads localized label (`"Image Search"`), button trait.
  - Selected photo preview has a generic accessibility label (e.g., `"Selected photo"`), never an asset identifier or filename.
  - Progress indicator announces upload status and percentage (`ProgressView(value:)`).
  - Privacy footer is readable in order after the options section.
  - Result list inherits all `GalleryList` VoiceOver actions (Favorites `Add to Favorites`, `Move to Folder`, `Remove from Favorites`, `Read`).
- **Dynamic Type (Standard .. AX5)**:
  - Entry form rows wrap cleanly; photo preview scales or maintains safe bounds; upload progress + Cancel stack cleanly at AX1-AX5.
- **Reduce Motion**:
  - Progress bar and state transitions respect `@Environment(\.accessibilityReduceMotion)` (no bouncy scale/spring transitions).
- **Pointer & Keyboard (iPad / macOS)**:
  - Hover highlights on entry button, photo picker button, Cancel/Search buttons.
  - `Escape` dismisses the Image Search sheet/popover (or cancels in-flight upload); `Command-R` reloads the result page (`AppReducer+MacCommands`).

---

## 8. Exact User-Facing Strings Needed from `@naming` (6 Languages)

> **Status (2027-01-01):** The 6-language copy pack (including all requested keys below and companion keys for `D-04` and `D-05`) has been approved by product and is ready for Phase 29 planning once `@design` lands the `.pen` boards.

All new strings must be added to `SearchFeature/Resources/Localizable.xcstrings` (or `AppModels/Resources/Localizable.xcstrings` / `Resources/Resources/Localizable.xcstrings` for shared `AppError` cases) across all **6 currently shipped locales**: `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`. Follow `AGENTS.md` labeled format rules (`%#@variable@` for numerics, `%@` positional for strings, coherent plural categories).

### Copy Inventory Needed

1. **Entry & Navigation Titles**:
   - `image_search` (Navigation title & toolbar button label, e.g. `"Image Search"`)
   - `image_search_results_title` (Result screen title if distinct from `"Image Search"`)
2. **Photo Picker & Selected State**:
   - `image_search_choose_photo` (Button label when no photo is picked yet, e.g. `"Choose Photo"`)
   - `image_search_change_photo` (Button label when a photo is already selected, e.g. `"Change Photo"`)
   - `image_search_selected_photo_accessibility` (VoiceOver label for thumbnail preview, e.g. `"Selected photo"`)
   - `image_search_start` (Primary search/upload button if two-step, e.g. `"Search"`; note `Resources` already has `"search"` if reused)
3. **Search Options (`ISEARCH-03`)**:
   - `image_search_use_similarity_scan` (Toggle label, e.g. `"Use Similarity Scan"`)
   - `image_search_only_search_covers` (Toggle label, e.g. `"Only Search Covers"`)
   - `image_search_options_header` (Optional section header, e.g. `"Options"`)
4. **Entry Privacy Footer (`ISEARCH-08`)**:
   - `image_search_privacy_footer` (Must clearly state that the selected image is uploaded/sent to the active site to perform the search, and is not stored locally; e.g. `"The selected image is sent to %@ to search for matching galleries. Searched images are not stored."` - confirm whether host name `%@` is interpolated or phrased neutrally without `%@`)
5. **Upload Progress & Cancel (`ISEARCH-05`)**:
   - `image_search_uploading` (Status label, e.g. `"Uploading image…"`)
   - `cancel` (Already exists in `Resources/Resources/Localizable.xcstrings`)
6. **Error & Empty States (`ISEARCH-05`)**:
   - `image_search_no_hits_title` (Title when no galleries match, e.g. `"No Matching Galleries"`)
   - `image_search_no_hits_description` (Guidance, e.g. `"No galleries matched this image. Try another image or enable Similarity Scan."`)
   - `image_search_rate_limited_title` (Title, e.g. `"Rate Limited"`)
   - `image_search_rate_limited_description` (Advises waiting and retrying later, e.g. `"Please wait a bit longer before searching by image again."`)
   - `image_search_refused_file_title` (Title, e.g. `"Unsupported File"` or `"Image Not Accepted"`)
   - `image_search_refused_file_description` (Explains unsupported format or file too large, e.g. `"The selected image type or size could not be used. Please choose another photo."`)
   - `image_search_network_error` / reuse existing `AppError.networkingFailed` (`"Network Error"` / `"A network error occurred."` + `"Retry"` already localized in `AppModels` & `Resources`)

---

## 9. Verification & Testing Strategy

1. **Networking & Parser Unit Tests (`NetworkingFeatureTests`, `ParserFeatureTests`)**:
   - `MultipartFormDataTests`: deterministic boundary, CRLF line endings, exact fields (`sfile` with neutral `"image.jpg"`, `f_sfile="File Search"`, `fs_similar="on"` / omitted, `fs_covers="on"` / omitted), zero `fs_exp`.
   - `ImageSearchRequestTests`: isolated `URLSession` + stub protocol verifying `302` redirect capture (not auto-followed blindly), explicit cookie forwarding for E-Hentai and ExHentai (`igneous` + `ipb_member_id` + `ipb_pass_hash`), `attempts == 1` (no retry on transport error), `200 text/plain` rate-limit detection, refused-file detection, and pagination cursor preservation (`next=` appended to `resultURL`).
   - `LiveCheckTests` allowlist check: run `Scripts/lint/fast_check.sh` to ensure `test_request_allowlist.py` passes (no POST request added to `LiveCheckTests`).
2. **Image Preparation Unit Tests (`SearchFeatureTests`)**:
   - EXIF/GPS metadata stripped when re-encoding for Similarity Scan ON (verify `CGImageSourceCopyPropertiesAtIndex` contains no `{GPS}` or `{Exif}` camera fields).
   - Non-image / empty data rejected as refused file.
   - Oversized payload rejected cleanly.
3. **Reducer Tests (`SearchFeatureTests`, `@Suite(.isolatedAppStorage)`)**:
   - Default options: `useSimilarityScan == true`, `onlySearchCovers == false`.
   - Upload progress updates, cancellation stops upload and resets state cleanly, errors map to the four distinct failure states.
   - Image search completion clears transient image bytes, does **not** append to `historyKeywords`, does **not** emit `AnalyticsSignal.searchPerformed`, keeps `canSaveSearch == false`, and applies `SiteListFilter` + `SiteListSkip` + `GalleryFavoritesReducer` identically to keyword search.
   - Pagination (`fetchMoreGalleries`) preserves `ImageSearchSource.resultURL`.
4. **Build & Lint Gates**:
   - `Scripts/lint/fast_check.sh` (includes `check_catalogs.py` for 6-locale parity and `check_repo.py` for `.swiftlint.yml` / `parallelizable: true`).
   - `Scripts/lint/lint_check.py` (iOS build + SwiftLint).
   - `Scripts/lint/platform_build_check.py` (macOS 27 and visionOS 27 compilation parity).
   - UI tests + visual advisory report (`Scripts/visual/snapshot_advisory.py`) once `@design` boards and implementation land.

---
*Phase: 29-image-search*
*Researched: 2027-01-01*
