---
phase: 29-image-search
plan: "01"
type: execute
subsystem: image-search-networking-and-models
tags: [image-search, networking, parser, gallery-client, swift-testing]
requires: []
provides:
  - ImageSearchOptions, ImageSearchUploadPayload, ImageSearchUploadEvent, ImageSearchError, ImageSearchSource, SearchSource, and GalleryHost.defaultImageLookupURL
  - Defaults.URL.imageLookupEhentai and Defaults.URL.imageLookupExhentai constants plus f_shash key
  - URLUtil.moreImageSearchList(baseURL:cursor:) preserving f_shash without duplicating next
  - Parser.parseUploadHost(doc:for:) validating HTTPS and per-host trust boundary for var ulhost
  - Zero-dependency CRLF MultipartFormData builder with deterministic boundary and header sanitization
  - Ephemeral-session ImageSearchUploader bypassing DFURLProtocol with explicit Cookie forwarding, monotonic progress, task cancellation, 3xx Location capture, single-attempt POST, and typed error mapping
  - UploadHostDiscoveryRequest, ImageSearchResultsRequest, MoreImageSearchResultsRequest, and GalleryClient closures
affects: [29-02, 29-03, 29-04]
actuals:
  tasks: 3
  plan_head_before: d0d84cb74
tech-stack:
  added: []
  patterns:
    - "Two-stage image search transport: Stage 1 multipart POST on an ephemeral URLSession captures 3xx Location carrying f_shash without auto-following, then Stage 2 GET runs via Request.fetch / DFURLProtocol"
    - "Mutex-backed Sendable URLSessionTaskDelegate / URLSessionDataDelegate avoids @unchecked Sendable and NSLock"
key-files:
  created:
    - AppPackage/Sources/AppModels/Models/ImageSearch.swift
    - AppPackage/Sources/NetworkingFeature/MultipartFormData.swift
    - AppPackage/Sources/NetworkingFeature/Request+ImageSearch.swift
    - AppPackage/Tests/ParserFeatureTests/ImageSearchUploadHostParserTests.swift
    - AppPackage/Tests/NetworkingFeatureTests/MultipartFormDataTests.swift
    - AppPackage/Tests/NetworkingFeatureTests/ImageSearchRequestTests.swift
  modified:
    - AppPackage/Sources/AppTools/Defaults.swift
    - AppPackage/Sources/AppModels/Utilities/URLUtil.swift
    - AppPackage/Sources/ParserFeature/Parser+Shared.swift
    - AppPackage/Sources/GalleryClient/GalleryClient.swift
key-decisions:
  - "Added Sendable ImageSearchUploadPayload and GalleryHost.defaultImageLookupURL in AppModels so NetworkingFeature and downstream client layers share the exact dual-host defaults without duplicating URL logic"
  - "Extracted a shared fetchImageSearchResults helper in Request+ImageSearch.swift so ImageSearchResultsRequest and MoreImageSearchResultsRequest share the Stage 2 GET, status check, ExHentai empty-body guard, and title enrichment pipeline"
  - "Kept ImageSearchStubURLProtocol isolated inside ImageSearchRequestTests.swift rather than altering shared CountingStubProtocol.swift"
requirements-completed: [ISEARCH-02, ISEARCH-03, ISEARCH-04, ISEARCH-05, ISEARCH-06, ISEARCH-09]
completed: 2027-01-01
status: complete
---

# Phase 29 Plan 01: Image Search Networking, Parsing, and GalleryClient Foundation Summary

**Implemented the domain models, dual-host `ulhost` resolver, zero-dependency multipart encoder, ephemeral-session Stage 1 upload transport, Stage 2 result/pagination requests, `GalleryClient` closures, and parallel Swift Testing suites for reverse image search on E-Hentai and ExHentai.**

## Accomplishments

- **Task 1 (Models, Constants, URL Pagination, `ulhost` Parser):**
  - Added `Defaults.URL.imageLookupEhentai` (`https://upld.e-hentai.org/image_lookup.php`), `Defaults.URL.imageLookupExhentai` (`https://upld.exhentai.org/upld/image_lookup.php`), and `Defaults.URL.Component.Key.fShash` in `AppPackage/Sources/AppTools/Defaults.swift`.
  - Created `AppPackage/Sources/AppModels/Models/ImageSearch.swift` with `ImageSearchOptions`, `ImageSearchUploadPayload`, `ImageSearchUploadEvent`, `ImageSearchError`, `ImageSearchSource`, `SearchSource`, and `GalleryHost.defaultImageLookupURL`.
  - Added `URLUtil.moreImageSearchList(baseURL:cursor:)` in `AppPackage/Sources/AppModels/Utilities/URLUtil.swift` to replace any stale `next` parameter while keeping `f_shash` and all other query items intact.
  - Added `Parser.parseUploadHost(doc:for:)` in `AppPackage/Sources/ParserFeature/Parser+Shared.swift`, enforcing HTTPS, empty userinfo, and per-host domain trust boundaries (`e-hentai.org` vs `exhentai.org`) before resolving `image_lookup.php`.
  - Added unit tests in `AppPackage/Tests/ParserFeatureTests/ImageSearchUploadHostParserTests.swift`.

- **Task 2 (`MultipartFormData` and Stage 1 Ephemeral Uploader):**
  - Created `AppPackage/Sources/NetworkingFeature/MultipartFormData.swift` with RFC 2046 CRLF boundaries, header-injection sanitization, injectable boundary, and `MultipartFormData.imageSearch(payload:options:boundary:)` emitting `sfile`, `f_sfile="File Search"`, conditional `fs_similar="on"` / `fs_covers="on"`, and zero `fs_exp`.
  - Created `AppPackage/Sources/NetworkingFeature/Request+ImageSearch.swift` with `UploadHostDiscoveryRequest` and `ImageSearchUploader`:
    - Runs Stage 1 POST on an ephemeral `URLSession` (`httpShouldSetCookies = false`, `httpCookieAcceptPolicy = .never`, `urlCache = nil`), bypassing `DFURLProtocol`.
    - Forwards explicit `Cookie` headers via `HTTPCookie.requestHeaderFields(with:)` (`httpShouldHandleCookies = false`), plus `Origin` and `Referer`.
    - Streams monotonic `0...1` progress events via `Mutex`-backed `ImageSearchUploadDelegate`, cancels immediately on Swift task cancellation without surfacing an error, executes a single POST attempt, intercepts `3xx` `Location` redirects carrying `f_shash` without auto-following HTML, and classifies `bounce_login.php`, `kokomade.jpg`, empty ExHentai 200 responses, IP bans, Cloudflare 403 challenges, `"Please wait a bit longer between each file search."` rate limits, `400`/`413`/`415`/200 refusals, and network failures into `ImageSearchError`.
  - Added parallel unit tests in `AppPackage/Tests/NetworkingFeatureTests/MultipartFormDataTests.swift` and `AppPackage/Tests/NetworkingFeatureTests/ImageSearchRequestTests.swift`.

- **Task 3 (Stage 2 Result Requests and `GalleryClient` Wiring):**
  - Added `ImageSearchResultsRequest` and `MoreImageSearchResultsRequest` in `AppPackage/Sources/NetworkingFeature/Request+ImageSearch.swift` using standard `Request.fetch`, `requireSuccessStatus(_:listPage:)`, empty `"No hits found"` handling, title metadata enrichment, and `next=<cursor>` pagination preserving `f_shash`.
  - Extended `AppPackage/Sources/GalleryClient/GalleryClient.swift` with `fetchImageSearchGalleries` and `fetchMoreImageSearchGalleries` across `.live`, `.noop`, `.unimplemented`, and `.failing(_:)`.
  - Added Stage 2 and pagination unit tests to `AppPackage/Tests/NetworkingFeatureTests/ImageSearchRequestTests.swift`.

## Verification

- `Scripts/lint/fast_check.sh`: passed (including `check_repo.py`, `check_catalogs.py`, 1,503 Python script tests across 6 suites including `test_request_allowlist.py`, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.` across all modules).
- `python3 Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
- Note: `xcodebuild` / `swift test` were not executed locally per workspace policy; Swift compilation and unit test execution for `ParserFeatureTests/ImageSearchUploadHostParserTests`, `NetworkingFeatureTests/MultipartFormDataTests`, and `NetworkingFeatureTests/ImageSearchRequestTests` run on the remote build host.

## Deviations from Plan

None.

## Next Phase Readiness

- `ImageSearch` models, upload transport, Stage 2 result requests, and `GalleryClient` closures are ready for Wave 2 (`ImageSearchClient`, image preparation, `ImageSearchReducer`, `SearchReducer` integration, and UI).

---
*Phase: 29-image-search*
*Completed: 2027-01-01*
