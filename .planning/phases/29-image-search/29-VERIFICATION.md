---
phase: 29-image-search
verified: 2027-01-01T17:34:29Z
status: human_needed
score: "9/9 requirements implemented and unit/hosted/iOS-iPadOS UI-verified; human/live verification pending for visual snapshots, advisory review, macOS UI test execution, and signed-in ExHentai upload UAT"
branch: feat/phase-29-image-search
code_commit: 449447f59
fingerprint_version: 5
covered_files:
  - .planning/phases/29-image-search/29-01-PLAN.md
  - .planning/phases/29-image-search/29-01-SUMMARY.md
  - .planning/phases/29-image-search/29-02-PLAN.md
  - .planning/phases/29-image-search/29-02-SUMMARY.md
  - .planning/phases/29-image-search/29-03-PLAN.md
  - .planning/phases/29-image-search/29-03-SUMMARY.md
  - .planning/phases/29-image-search/29-04-PLAN.md
  - .planning/phases/29-image-search/29-04-SUMMARY.md
  - .planning/phases/29-image-search/29-05-PLAN.md
  - .planning/phases/29-image-search/29-05-SUMMARY.md
  - .planning/phases/29-image-search/29-CONTEXT.md
  - .planning/phases/29-image-search/29-RESEARCH.md
  - .planning/phases/29-image-search/29-STRINGS.json
  - .planning/phases/29-image-search/29-UI-SPEC.md
  - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppComponents/StateViews.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
  - AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift
  - AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift
  - AppPackage/Sources/AppFeature/View/Mac/MacFocusedValues.swift
  - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
  - AppPackage/Sources/AppModels/Models/ImageSearch.swift
  - AppPackage/Sources/AppModels/Utilities/URLUtil.swift
  - AppPackage/Sources/AppTools/Defaults.swift
  - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
  - AppPackage/Sources/GalleryClient/GalleryClient.swift
  - AppPackage/Sources/GalleryListComponents/GalleryList.swift
  - AppPackage/Sources/GalleryListComponents/GalleryListFavoriteActions.swift
  - AppPackage/Sources/ImageSearchClient/.swiftlint.yml
  - AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift
  - AppPackage/Sources/ImageSearchClient/ImageSearchPreparation.swift
  - AppPackage/Sources/ImageSearchClient/ImageSearchUploadHostResolver.swift
  - AppPackage/Sources/NetworkingFeature/MultipartFormData.swift
  - AppPackage/Sources/NetworkingFeature/Request+ImageSearch.swift
  - AppPackage/Sources/ParserFeature/Parser+Shared.swift
  - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchButton.swift
  - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchHeader.swift
  - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchNoHitsView.swift
  - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift
  - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchView.swift
  - AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings
  - AppPackage/Sources/SearchFeature/SearchPath.swift
  - AppPackage/Sources/SearchFeature/SearchReducer.swift
  - AppPackage/Sources/SearchFeature/SearchRootReducer.swift
  - AppPackage/Sources/SearchFeature/SearchRootView.swift
  - AppPackage/Sources/SearchFeature/SearchView.swift
  - AppPackage/Tests/AppFeatureTests/MacImageSearchCommandsTests.swift
  - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
  - AppPackage/Tests/FeatureTests-macOS.xctestplan
  - AppPackage/Tests/FeatureTests.xctestplan
  - AppPackage/Tests/HostedViewTests/ImageSearchResultsAccessibilityTests.swift
  - AppPackage/Tests/HostedViewTests/ImageSearchViewAccessibilityTests.swift
  - AppPackage/Tests/ImageSearchClientTests/.swiftlint.yml
  - AppPackage/Tests/ImageSearchClientTests/ImageSearchClientTests.swift
  - AppPackage/Tests/ImageSearchClientTests/ImageSearchPreparationTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/ImageSearchRequestTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/MultipartFormDataTests.swift
  - AppPackage/Tests/ParserFeatureTests/ImageSearchUploadHostParserTests.swift
  - AppPackage/Tests/SearchFeatureTests/ImageSearchReducerTests.swift
  - AppPackage/Tests/SearchFeatureTests/SearchImageResultsTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/LibrarySnapshotTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog.swift
  - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/ImageSearchViewSnapshot.swift
  - AppPackage/Tests/VisualSnapshotTests/Snapshots/SearchViewSnapshot.swift
  - EhPandaMacUITests/MacImageSearchUITests.swift
  - EhPandaUITests/AccessibilityAuditUITests.swift
  - EhPandaUITests/ImageSearchUITests.swift
  - Scripts/visual/README.md
  - Scripts/visual/snapshot_matrix.py
  - Scripts/visual/test_snapshot_matrix.py
  - UITests-iPad.xctestplan
covered_digest: "v5:sha256:55b1fee86dfaeff3e5cd50c81a2cee131067b830f27b5bd8c908e14a7b4f53e3"
---

# Phase 29: Image Search Verification Report

**Phase Goal:** Users can search E-Hentai and ExHentai galleries by picking an image from the system photo picker, with similarity and cover options, clear upload/error/no-hits states, privacy-preserving handling, and full parity with site filter rules and favorites row actions.
**Verified:** 2027-01-01T17:34:29Z
**Branch / Code HEAD:** `feat/phase-29-image-search` (`449447f59`)
**Status:** `human_needed`

## Summary Verdict

- **Overall status:** `human_needed`.
- **What is verified in code and automated suites:** All 9 requirements (`ISEARCH-01`..`ISEARCH-09`) and all 6 product decisions (`D-01`..`D-06`) in `.planning/phases/29-image-search/29-CONTEXT.md` and `.planning/REQUIREMENTS.md` are implemented across `AppModels`, `AppTools`, `ParserFeature`, `NetworkingFeature`, `GalleryClient`, `ImageSearchClient`, `GalleryListComponents`, `SearchFeature`, `AppFeature`, and the UI/snapshot test suites.
- **Cross-check of recorded test evidence (`29-05-SUMMARY.md`) and local static verification (`449447f59`):**
  - Local static/lint gates executed directly against `449447f59` pass with exit 0: `Scripts/lint/lint_check.py --swiftlint all` (`SwiftLint: no violation.`), `Scripts/lint/app_storage_isolation.py check` (`0 break(s) of the app-storage isolation rule.`), `Scripts/visual/snapshot_heights.py check-sources` (`171 states, heights read back`), `Scripts/catalog/check_catalogs.py` (`0 problems in 26 catalogs, 1380 keys`), `Scripts/lint/fast_check.sh --no-tests` (dependency allowlist, SwiftLintPlugins pins, test plans, string catalogs, Ruff, ShellCheck, shfmt, actionlint), `Scripts/Tests/check-cookie-logging-tests.sh`, `Scripts/check-cookie-logging.sh`, and `Scripts/live-check` tests (52/52 OK).
  - Exact 23-key 6-locale parity between `.planning/phases/29-image-search/29-STRINGS.json` and `AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings` verified (`23` keys, `0` mismatches across `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
  - Hygiene scan across all added lines in `develop..HEAD` confirms zero absolute home paths, zero non-UTC machine timezone strings, zero agent/workspace identifiers, and zero new em dashes (U+2014).
  - Recorded remote-host test/build evidence in `.planning/phases/29-image-search/29-05-SUMMARY.md` (not re-run locally per workspace rule prohibiting local `xcodebuild`/`swift test`/`simctl`):
    - `platform_build_check.py --platform macos` (`537dfae04`): passed (0 warnings, 0 errors; public API and `Info.plist` clean).
    - `platform_build_check.py --platform visionos` (`537dfae04`, `e47d546f9`): passed (0 warnings, 0 errors; public API and `Info.plist` clean).
    - `FeatureTests-macOS` (`NetworkingFeatureTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests` at `e47d546f9`): `522 / 522` passed (`804` parameterized runs, `0` failures).
    - iOS Simulator `FeatureTests` (`HostedViewTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests` at `537dfae04`): `564 / 564` passed (`1,093` parameterized runs, `0` failures).
    - iOS Simulator `UITests` (`EhPandaUITests/ImageSearchUITests` at `90f45da34`): `2 / 2` passed (`0` failures).
    - iPhone Simulator `UITests` (`EhPandaUITests/AccessibilityAuditUITests/testImageSearchSheetAudit` at `a67f46cff`): `1 / 1` passed (`0` failures).
    - iPad Simulator `UITests-iPad` (`EhPandaUITests/ImageSearchUITests` + `EhPandaUITests/AccessibilityAuditUITests/testImageSearchSheetAudit` at `a67f46cff`): `3 / 3` passed (`0` failures).
- **Scope note (macOS picker):** Per locked `29-CONTEXT.md` (lines 11-13) and `.planning/REQUIREMENTS.md` (Future Requirements), Phase 29 uses out-of-process `PhotosPicker` across all four platforms (iOS 27, iPadOS 27, macOS 27, visionOS 27) and intentionally defers Files/`NSOpenPanel`, clipboard paste, and drag-and-drop to a future phase. On macOS, `ImageSearchView` presents inside a centered modal `.sheet` (never a popover) so opening the system `PhotosPicker` panel never auto-dismisses the sheet.
- **Remaining open human / live / visual items (`human_needed`):**
  1. **Visual snapshot height measurement & `search` advisory report (`29-05` Tasks 2 & 3):** All 7 new search-group scenarios in `ImageSearchViewSnapshot.swift` and `SearchViewSnapshot.swift` currently commit `heights: .screen` placeholders; `run-snapshot-local.sh --measure-heights`, `snapshot_heights.py propose/apply`, `Scripts/visual/snapshot_advisory.py --groups search`, and side-by-side board inspection (`Light`, `Dark`, `AX5`) have not yet been executed (`.capture/phase-29/` is empty).
  2. **Live signed-in ExHentai upload POST & server refusal/rate-limit UAT (`ISEARCH-09`, `ISEARCH-05`, `29-05` Task 3):** Live signed-in `exhentai.org` form markup and `var ulhost = "https://upld.exhentai.org/upld/";` were verified during research, and stubbed unit tests cover every response path, but live authenticated ExHentai upload POST + `302` + pagination + pull-to-refresh + filters/favorites + zero-history UAT and live server refusal string checks remain open.
  3. **macOS UI tests and live `PhotosPicker` end-to-end walkthrough:** `EhPandaMacUITests/MacImageSearchUITests` (`UITests-macOS`) is written and compiles, but execution results are not yet recorded; additionally, stubbed `ImageSearchUITests` stops before picking a photo from the out-of-process system `PhotosPicker`, leaving live photo selection -> upload -> results interaction for manual/UAT confirmation.

---

## 1. Requirements & Design Decisions Coverage

| ID | Requirement / Decision | Code Evidence | Test Evidence | Status |
| --- | --- | --- | --- | --- |
| `ISEARCH-01`, `D-01`, `D-02` | Entry button in Search (`SearchRootView` & `SearchView`); out-of-process `PhotosPicker` with zero photo library permission | `ImageSearchButton.swift`, `SearchRootView.swift` (trailing toolbar, `⇧⌘I` on `!os(macOS)`), `SearchView.swift` (overflow menu on iOS/iPadOS keyword mode; toolbar on `.image` mode & macOS/visionOS), `ImageSearchView.swift` (`PhotosPicker(selection:matching: .images, preferredItemEncoding:)` with zero `PHPhotoLibrary` usage); `App/Info.plist` omits `NSPhotoLibraryUsageDescription` | `ImageSearchUITests` (`2/2` iPhone, `2/2` iPad), `AccessibilityAuditUITests/testImageSearchSheetAudit` (`1/1` iPhone, `1/1` iPad), `MacImageSearchUITests.swift` (written), `ImageSearchViewAccessibilityTests` (`large`, `accessibility5`) | Automated verified (`iPhone`, `iPad`); live `PhotosPicker` selection & `macOS` UI test run pending |
| `ISEARCH-02`, `D-03` | E-Hentai upload (`upld.e-hentai.org/image_lookup.php`), `302` `Location` capture without following, Stage 2 GET as ordinary `GalleryList` | `Defaults.URL.imageLookupEhentai`, `MultipartFormData.imageSearch`, `ImageSearchUploader` (ephemeral `URLSession`, `willPerformHTTPRedirection` `completionHandler(nil)`), `ImageSearchResultsRequest`, `GalleryClient.fetchImageSearchGalleries`, `SearchReducer` (`.image` mode), `SearchView` (`GalleryList`) | `MultipartFormDataTests`, `ImageSearchRequestTests`, `SearchImageResultsTests` (`522/522` macOS, `564/564` iOS per `29-05-SUMMARY.md`) | Code + offline verified; live E-Hentai UAT pending |
| `ISEARCH-03`, `D-05` | `Match Similar Images` default ON, `Search Covers Only` default OFF; `fs_similar="on"` / `fs_covers="on"`, zero `fs_exp` | `ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: false)`, `MultipartFormData.imageSearch`, `ImageSearchView` `optionsSection` | `MultipartFormDataTests`, `ImageSearchReducerTests`, `ImageSearchUITests` | Verified |
| `ISEARCH-04`, `D-03`, `D-05` | Neutral filename (`image.<ext>`), EXIF/GPS/TIFF/IPTC stripping + 2048px sRGB JPEG downscale, neutral results header (zero filename / `fs_from`) | `ImageSearchPreparation.prepare` (ImageIO `CGImageSourceCreateThumbnailAtIndex` max 2048px + transform baked + opaque sRGB `CGContext` + `CGImageDestination` with `kCGImageDestinationEmbedThumbnail: false`), `ImageSearchView` (`.imageSearchSelectedPhotoAccessibility`), `SearchView` (`.imageSearchResultsTitle`), `ImageSearchHeader` (`accessibilityHidden(true)` thumbnail, zero filename) | `ImageSearchPreparationTests`, `MultipartFormDataTests`, `ImageSearchViewAccessibilityTests`, `ImageSearchResultsAccessibilityTests` | Verified |
| `ISEARCH-05`, `D-04`, `D-05` | Uploading progress + Cancel, no hits, rate-limit message, exact-file refusal + one-tap recovery, general refused file, network failure, signed-out ExHentai | `ImageSearchUploadDelegate` monotonic `0...1` progress + Swift task cancellation; `ImageSearchReducer` (`cancelUploadTapped` preserves photo/options; `enableSimilarityScanRecoveryTapped`); `ImageSearchView` Section 0 error banners + `progressViewStyle(.linear)` + `.interactiveDismissDisabled(store.isUploading)`; `ImageSearchPreparation` exact-file passthrough (`<= 10 MB` JPEG/PNG/GIF/WebP) or `.exactFileRefused`; `ImageSearchNoHitsView` + `SearchReducer.settleFirstPage` (`isImageSearchNoHits`) | `ImageSearchRequestTests`, `ImageSearchPreparationTests`, `ImageSearchReducerTests`, `SearchImageResultsTests`, `ImageSearchViewAccessibilityTests`, `ImageSearchResultsAccessibilityTests` | Code + stubbed tests verified; live server refusal string UAT pending |
| `ISEARCH-06`, `D-03` | Cursor pagination (`next=`) and pull-to-refresh / `⌘R` preserving `f_shash` without re-uploading | `URLUtil.moreImageSearchList(baseURL:cursor:)`, `MoreImageSearchResultsRequest`, `GalleryClient.fetchMoreImageSearchGalleries`, `SearchReducer.fetchGalleries` / `fetchMoreGalleries`, `AppReducer+MacCommands` (`canReloadMainWindow`) | `ImageSearchUploadHostParserTests`, `ImageSearchRequestTests`, `SearchImageResultsTests`, `MacImageSearchCommandsTests` | Verified |
| `ISEARCH-07`, `D-03` | Filter rules, My Tags Hidden, `SiteListSkip`, `FilteredEmptyView`, and Favorites row/grid actions parity | `SearchReducer` (`siteListFilter`, `SiteListSkip`, `GalleryFavoritesReducer`, `GalleryReadingReducer`), `SearchView` (`GalleryList`, `FiltersButton`, `GalleryLayoutPicker`) | `SearchImageResultsTests` (`imageResultsPreserveFilterRulesSkipCapAndFavoritesParity`), `GalleryListFavoritesAccessibilityTests` | Verified |
| `ISEARCH-08`, `D-01`, `D-03` | Privacy footer across all 6 locales, zero local image persistence, excluded from Search History and keyword analytics | `ImageSearchView` `optionsSection` footer (`image_search_privacy_footer` in 6 locales); `ImageSearchReducer` clears `rawPickedData` and `preparedPayload` on `.completed` and `.closeButtonTapped`, writes zero disk/UserDefaults state; `SearchReducer` suppresses `.delegate(.searchPerformed)`, `AnalyticsSignal.searchPerformed`, `SaveSearchButton` (`canSaveSearch == false`), and hides `.searchable` | `29-STRINGS.json` 23-key parity check (`check_catalogs.py` 0 problems), `ImageSearchReducerTests`, `SearchImageResultsTests` (`AnalyticsClient.unimplemented`), `ImageSearchUITests` (zero recent keywords/galleries after sheet dismiss) | Verified |
| `ISEARCH-09`, `D-06` | Signed-in ExHentai (`upld.exhentai.org/upld/image_lookup.php`), dynamic `var ulhost` fallback with trust boundary, explicit host-exact `Cookie` forwarding, signed-out prompt | `Defaults.URL.imageLookupExhentai`, `Parser.parseUploadHost(doc:for:)`, `ImageSearchUploadHostResolver` (session-scoped in-memory actor cache, HTTPS + `e-hentai.org`/`exhentai.org` trust check), `ImageSearchClient` (pre-flight `ipb_member_id`/`ipb_pass_hash`/`igneous != mystery` gate, fallback retry strictly on `.networkFailed`), `ImageSearchUploader` (`HTTPCookie.requestHeaderFields(with:)`), `SearchView` (`NotLoginView` `loginAction`) | `ImageSearchUploadHostParserTests`, `ImageSearchRequestTests`, `ImageSearchClientTests`, `ImageSearchReducerTests` | Code + stubbed tests verified; live signed-in ExHentai POST UAT pending (`human_needed`) |

---

## 2. Code-Level & Policy Audit

| Check | Outcome | Evidence |
| --- | --- | --- |
| Upload endpoint defaults & `ulhost` trust boundary | Pass | `Defaults.URL.imageLookupEhentai` = `https://upld.e-hentai.org/image_lookup.php`; `Defaults.URL.imageLookupExhentai` = `https://upld.exhentai.org/upld/image_lookup.php`. `Parser.parseUploadHost(doc:for:)` requires `https`, nil `user`/`password`, and host matching `e-hentai.org` or `exhentai.org` subdomains. |
| Ephemeral upload session & single-attempt policy | Pass | `ImageSearchUploader.defaultConfiguration()` uses `.ephemeral` (`httpShouldSetCookies = false`, `httpCookieAcceptPolicy = .never`, `urlCache = nil`), bypassing `URLSession.shared` / `DFURLProtocol`. `ImageSearchUploadDelegate` uses `Synchronization.Mutex` (zero `@unchecked Sendable`, zero `NSLock`), executes one POST per `upload(...)` call (`ImageSearchClient` retries once only on `.networkFailed` if `var ulhost` yields a distinct URL), and captures `3xx` `Location` via `completionHandler(nil)`. |
| Exact-file vs Similarity preparation (`D-05`) | Pass | Similarity ON scales max edge to `2048` px, bakes EXIF orientation, redraws into opaque sRGB `CGContext` (`noneSkipLast`), encodes JPEG without embedded thumbnail/EXIF/GPS/TIFF/IPTC dictionaries, and labels `image.jpg`. Similarity OFF validates `CGImageSourceGetType` against JPEG/PNG/GIF/WebP and `<= 10 MB`, passing raw bytes untouched as `image.<ext>` and throwing `.exactFileRefused` otherwise. |
| Neutrality & zero history/analytics leaks | Pass | `ImageSearchView` never reads `PhotosPickerItem.itemIdentifier` or filenames. `SearchReducer` in `.image` mode sets `canSaveSearch == false`, skips `.delegate(.searchPerformed)` and `AnalyticsSignal.searchPerformed`. `SearchView` hides `.searchable`, `.macFindFocusable()`, `SaveSearchButton`, and `QuickSearchButton` in `.image` mode. |
| macOS commands & modal sheet presentation | Pass | `MacCommands` adds `Edit > Search by Image` (`⇧⌘I`) via `ImageSearchStrings.searchByImageCommandLabel`. `AppReducer+MacCommands` sets `canFocusMainWindowFind` to `false` when `.searchResults` is `.image`, routes `macCommandImageSearch` to `.search` sidebar and opens `ImageSearchView`, and keeps `⌘R` reloading `resultURL` without re-uploading. Both `SearchRootView` and `SearchView` present `ImageSearchView` via `.sheet` on macOS. |
| Scroll-edge, Reduce Motion, Pointer Hover, AX5, Platform Boundary | Pass | `ImageSearchView` `Form` carries `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])` and is listed in `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`. `ReduceMotionGatingSourceTests` updated (`40` reads / `53` predicates / `117` mentions). Hover modifiers precede `.disabled(...)` (`PointerHoverAuditTests` needs zero new allowances). Zero `UIKit`/`AppKit` imports in shared modules (`ImageSearchClient`, `SearchFeature`). |
| `LiveCheckTests` POST allowlist | Pass | `Scripts/live-check` unit suite (`52/52` OK) confirms no POST request is referenced in `LiveCheckTests`. |
| Privacy & repository hygiene | Pass | Zero absolute home paths, zero non-UTC machine timezone strings, zero agent/workspace IDs, and zero new em dashes (U+2014) in any added lines of `develop..HEAD`. |

---

## 3. Verification Runs Observed & Recorded

### 3.1 Local Static & Lint Gates Executed Against `449447f59`

| Command | Result | Exact Output / Scope |
| --- | --- | --- |
| `python3 Scripts/lint/lint_check.py --swiftlint all` | Pass (`0`) | `SwiftLint: no violation.` across all modules |
| `python3 Scripts/lint/app_storage_isolation.py check` | Pass (`0`) | `0 break(s) of the app-storage isolation rule.` |
| `python3 Scripts/visual/snapshot_heights.py check-sources` | Pass (`0`) | `171 states, heights read back` (7 new search-group states use `.screen` placeholders pending `--measure-heights`) |
| `python3 Scripts/catalog/check_catalogs.py` | Pass (`0`) | `0 problems in 26 catalogs, 1380 keys` |
| `29-STRINGS.json` parity check | Pass (`0`) | `23` keys in `SearchFeature/Resources/Localizable.xcstrings`, `0` mismatches across 6 locales |
| `Scripts/lint/fast_check.sh --no-tests` | Pass (`0`) | Dependency allowlist, pins, test plans, catalogs, lint-suppression scan, Ruff, ShellCheck, shfmt, actionlint clean |
| `Scripts/lint/check_repo.py` + `Scripts/Tests/check-cookie-logging-tests.sh` + `Scripts/check-cookie-logging.sh` + `Scripts/live-check` | Pass (`0`) | Repo module `.swiftlint.yml` & `parallelizable: true` valid; cookie logging fixtures & audit passed; `52` live-check allowlist tests OK |
| `Scripts/visual/snapshot_matrix.py --totals` | Pass (`0`) | `171` scenarios, `24,624` coordinates, `360` not applicable, `24,264` expected pictures |

### 3.2 Remote Build & Test Evidence (`29-05-SUMMARY.md` + Post-Code Simulator Runs)

*(Not re-executed locally per workspace restriction on local `xcodebuild`/`swift test`/`simctl` runs.)*

| Suite / Check | Recorded Commit | Recorded Outcome |
| --- | --- | --- |
| `platform_build_check.py --platform macos` | `537dfae04` | Passed (`0` warnings, `0` errors; public API & `Info.plist` clean) |
| `platform_build_check.py --platform visionos` | `537dfae04`, `e47d546f9` | Passed (`0` warnings, `0` errors; public API & `Info.plist` clean) |
| `FeatureTests-macOS` (`NetworkingFeatureTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests`) | `e47d546f9` | `522 / 522` passed (`804` parameterized runs, `0` failures) |
| iOS Simulator `FeatureTests` (`HostedViewTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests`) | `537dfae04` | `564 / 564` passed (`1,093` parameterized runs, `0` failures) |
| iPhone Simulator `UITests` (`EhPandaUITests/ImageSearchUITests`) | `90f45da34` | `2 / 2` passed (`0` failures) |
| iPhone Simulator `UITests` (`EhPandaUITests/AccessibilityAuditUITests/testImageSearchSheetAudit`) | `a67f46cff` | `1 / 1` passed (`0` failures) |
| iPad Simulator `UITests-iPad` (`EhPandaUITests/ImageSearchUITests` + `EhPandaUITests/AccessibilityAuditUITests/testImageSearchSheetAudit`) | `a67f46cff` | `3 / 3` passed (`0` failures) |

---

## 4. Remaining Human / Live / Visual Checks (`human_needed`)

1. **Snapshot heights & `search` visual advisory review (`29-05` Tasks 2 & 3):**
   - Run `Scripts/visual/run-snapshot-local.sh --measure-heights` and apply measured heights via `Scripts/visual/snapshot_heights.py propose` + `apply` to replace `.screen` placeholders on the 7 new search-group states (`image-search-initial`, `image-search-selected`, `image-search-uploading`, `image-search-error-exact-refused`, `image-search-error-rate-limited`, `image-search-results-list`, `image-search-results-no-hits`).
   - Run `Scripts/visual/snapshot_advisory.py --groups search` against the merge base and compare all new/updated captures side by side with the `2027-01-01` `.pen` boards (`Light`, `Dark`, `AX5`).
2. **Signed-in ExHentai upload UAT & live refusal-string check (`ISEARCH-09`, `ISEARCH-05`, `29-05` Task 3):**
   - Signed in to ExHentai on device/simulator: pick a photo via `PhotosPicker`, verify `POST https://upld.exhentai.org/upld/image_lookup.php` -> `302` `Location: https://exhentai.org/?f_shash=...`, verify results render as an ordinary gallery list, confirm page 2 (`next=`) pagination, confirm pull-to-refresh re-GETs without re-uploading, confirm filter rules & favorites context menu actions, and confirm Search History stays clean.
   - Verify live server rate-limit and file-refusal responses match `ImageSearchUploadDelegate` classification.
3. **macOS UI tests and live `PhotosPicker` walkthrough:**
   - Execute `UITests-macOS` (`EhPandaMacUITests/MacImageSearchUITests`) and confirm green runs alongside a live `PhotosPicker` photo-pick walkthrough on macOS/iPadOS/visionOS.
