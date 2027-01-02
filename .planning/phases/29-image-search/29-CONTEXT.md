# Phase 29: Image Search - Context

**Gathered:** 2027-01-01
**Status:** Product decisions and six-language copy pack locked/approved. Pending design boards/UI-SPEC before implementation planning.

<domain>
## Phase Boundary

Users can search E-Hentai and ExHentai galleries by picking an image from the system photo picker, with similarity and cover options, clear upload/error/no-hits states, privacy-preserving handling (neutral filename, no local image storage, no search history entry), and full parity with site filter rules and favorites row actions.

- Entry from Search across iOS 27, iPadOS 27, macOS 27, and visionOS 27 using `PhotosPicker` with zero photo library authorization requested.
- Result list reuses `SearchReducer`, `SearchView`, `GalleryList`, `SiteListFilter`, `SiteListSkip`, and `GalleryFavoritesReducer`.
- Not in this phase: picking from Files, clipboard paste, drag-and-drop, "search this page's image" from the reader, storing uploaded images, or third-party reverse-image engines.

Requirements: ISEARCH-01 to ISEARCH-09.
</domain>

<decisions>
## Implementation Decisions

### Entry Flow and Placement

- **D-01:** Entry flow is sheet-first. Tapping the Image Search button opens `ImageSearchView` containing the system `PhotosPicker`, `Use Similarity Scan` (on by default), `Only Search Covers` (off by default), a privacy footer stating that the selected image is sent to the site and not stored locally, and inline upload progress with Cancel. Users see the options and privacy disclosure before any upload begins.
- **D-02:** Entry placement is available in both the `SearchRootView` toolbar and the `SearchView` results toolbar (or overflow menu on compact widths when toolbar space is tight), allowing a direct pivot from text search results into image search.

### Results Surface and No-Hits State

- **D-03:** While viewing image search results in `SearchView`, show a neutral localized navigation title (never the photo filename or `fs_from`). Hide the keyword `.searchable` field and `SaveSearchButton` (no keyword to save or add to history), keep `FiltersButton` and layout controls active so site filter rules apply normally, and include a toolbar action to search another image or adjust options.
- **D-04:** Empty image-search results render a dedicated no-hits view with image-search-specific copy suggesting enabling Similarity Scan or turning off Only Search Covers, plus an action to pick another photo or adjust options.

### Image Preparation and Exact-File Mode

- **D-05:** In exact-file mode (`useSimilarityScan == false`), refuse unsupported formats (such as HEIC or ProRAW) or oversized files with clear guidance rather than silently converting them (silent conversion changes the file hash and causes false misses), and offer switching on Similarity Scan or picking a supported original file. When `useSimilarityScan == true` (default), convert HEIC/ProRAW or downscale oversized images to a neutral EXIF-stripped JPEG before upload.

### Upload Endpoint and ExHentai Verification

- **D-06:** Use the static per-host live constants (`https://upld.e-hentai.org/image_lookup.php` for E-Hentai and `https://upld.exhentai.org/upld/image_lookup.php` for ExHentai, verified from signed-in `exhentai.org` where `var ulhost = "https://upld.exhentai.org/upld/";` and never `upld.exhentai.org/image_lookup.php`) as defaults for low latency, with automatic session-cached fallback discovery of `var ulhost` from the site's search page if the host changes or fails.

### Deferred Details for Design and Execution

- Exact SF Symbol, sheet/popover geometry across iPhone/iPad/macOS/visionOS, and toolbar placement/overflow rules await design boards in `../ehpanda-design/app/ehpanda-app.pen` and `29-UI-SPEC.md`.
- The six-language copy pack (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), including all requested and companion keys for `D-04` and `D-05`, is approved by product and ready for Phase 29 planning once the design boards land.
- ExHentai signed-in check (`ISEARCH-09`): live signed-in `exhentai.org` `var ulhost = "https://upld.exhentai.org/upld/";` and exact File Search form fields (`action="https://upld.exhentai.org/upld/image_lookup.php"`, `sfile`, `f_sfile="File Search"`, `fs_similar="on"` default ON, `fs_covers="on"` default OFF, no `fs_exp`) are verified. Existing repository fixtures under `AppPackage/Sources/TestingSupport/Resources/Parser/List/` contain only E-Hentai pages and `ExLoginRequired.html`, so end-to-end authenticated ExHentai upload POST + `302` and exact server refusal strings for bad file types/sizes (`ISEARCH-05`) remain to be verified during Phase 29 UAT.
</decisions>

<canonical_refs>
## Canonical References

Read these before planning or building.

- `.planning/phases/29-image-search/29-RESEARCH.md`: wire protocol, `DFURLProtocol` / ephemeral `URLSession` upload design, `CookieClient` host-exact cookie handling, `SearchSource` architecture, platform boundaries, and verification plan.
- `.planning/REQUIREMENTS.md`: `ISEARCH-01`..`ISEARCH-09`.
- `AppPackage/Sources/SearchFeature/`: `SearchRootReducer.swift`, `SearchReducer.swift`, `SearchRootView.swift`, `SearchView.swift`, `SearchPath.swift`.
- `AppPackage/Sources/NetworkingFeature/`: `Request.swift`, `Request+Gallery.swift`, `DFURLProtocol.swift`, `DomainResolver.swift`.
- `AppPackage/Sources/GalleryClient/GalleryClient.swift` and `AppPackage/Sources/CookieClient/CookieClient.swift`.
- `AGENTS.md`: reducer naming, platform boundary, confirmation dialog placement, scroll-edge policy, and string catalog rules.
- `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`: update when adding `ImageSearchView`.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets

- `ParserFeature/Parser+Shared.swift`: `Parser.parseScriptVariable(name:doc:)` already extracts `var <name> = "<value>";` from inline scripts, so reading `var ulhost` for `D-06` fallback discovery requires only a small wrapper.
- `ParserFeature/Parser+Misc.swift` & `Parser+List.swift`: `Parser.parseGalleries` and `Parser.parsePageNum` (`next` query cursor) already parse `?f_shash=...` result pages.
- `SearchFeature/SearchReducer.swift`: `SiteListFilter` (`SiteFilterRules` + `MyTags`), `SiteListSkip`, `GalleryFavoritesReducer`, and `GalleryReadingReducer` already integrate with `GalleryList`.
- `AppTools/`: `.platformScrollEdgeEffect`, `.platformTopBarTrailing`, `.platformDrawer`, `PlatformImage`.

### Integration Points

- `SearchRootReducer.Destination` & `SearchReducer.Destination`: host `.imageSearch(ImageSearchReducer)` so both `SearchRootView` and `SearchView` can present the sheet/popover (`D-02`, `D-03`, `D-04`).
- `AppFeature/DataFlow/AppReducer+MacCommands.swift`: `hasBlockingMacModal` checks `searchRootState.destination` and `searchResults.destination`; `canReloadMainWindow` / `searchColumnReloadEffect` reload `SearchView` via `.fetchGalleries()` (must re-GET `resultURL` without re-uploading); `canFocusMainWindowFind` should return `false` when `SearchView` hides `.searchable` for image results (`D-03`).
</code_context>
