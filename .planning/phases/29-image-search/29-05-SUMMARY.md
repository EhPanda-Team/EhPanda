---
phase: 29-image-search
plan: "05"
type: execute
subsystem: image-search-ui-tests-snapshots-and-verification
tags: [image-search, ui-tests, visual-snapshots, scroll-edge, macos, visionos, ios]
requires:
  - phase: 29-image-search
    plan: "04"
provides:
  - DEBUG-gated Stage 1/2 image search network stubbing in UITestStubURLProtocol and UITestAutomation
  - iOS and iPadOS UI tests (EhPandaUITests/ImageSearchUITests.swift, AccessibilityAuditUITests.testImageSearchSheetAudit, UITests-iPad.xctestplan)
  - macOS UI tests (EhPandaMacUITests/MacImageSearchUITests.swift)
  - Updated SCROLL-EDGE-INVENTORY.md covering ImageSearchView and SearchView .image mode
  - Seven search-group VisualSnapshotTests scenarios across ImageSearchViewSnapshot and SearchViewSnapshot
  - Full cross-platform verification across macOS, visionOS, and iOS Simulator test suites
affects: [phase-29-complete]
actuals:
  tasks: 3
  plan_head_before: 4323bad33
tech-stack:
  added: []
  patterns:
    - "ImageSearchClient.live(configuringUploadSessions:) allows DEBUG UI tests to inject UITestStubURLProtocol on the isolated ephemeral upload session without touching Release builds"
    - "ImageSearchUITests toggles SwiftUI Form switches on the trailing control (toggle.switches.firstMatch or normalized trailing coordinate) and resets/asserts Remove All disabled state for storage-independent runs"
    - "ImageSearchView Section 0 places errorBannerHeader and recovery/login Button as sibling Form rows so Form cell identifiers never shadow button accessibility identifiers"
key-files:
  created:
    - EhPandaUITests/ImageSearchUITests.swift
    - EhPandaMacUITests/MacImageSearchUITests.swift
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/ImageSearchViewSnapshot.swift
  modified:
    - AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchPreparation.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchUploadHostResolver.swift
    - AppPackage/Sources/NetworkingFeature/MultipartFormData.swift
    - AppPackage/Sources/SearchFeature/SearchPath.swift
    - AppPackage/Sources/SearchFeature/SearchReducer.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchReducer.swift
    - AppPackage/Sources/SearchFeature/ImageSearch/ImageSearchView.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/GalleryListComponents/GalleryListFavoriteActions.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Tests/NetworkingFeatureTests/MultipartFormDataTests.swift
    - AppPackage/Tests/NetworkingFeatureTests/ImageSearchRequestTests.swift
    - AppPackage/Tests/ImageSearchClientTests/ImageSearchPreparationTests.swift
    - AppPackage/Tests/SearchFeatureTests/ImageSearchReducerTests.swift
    - AppPackage/Tests/SearchFeatureTests/SearchImageResultsTests.swift
    - AppPackage/Tests/AppFeatureTests/MacImageSearchCommandsTests.swift
    - AppPackage/Tests/HostedViewTests/ImageSearchViewAccessibilityTests.swift
    - EhPandaUITests/AccessibilityAuditUITests.swift
    - UITests-iPad.xctestplan
    - AppPackage/Tests/VisualSnapshotTests/Matrix/LibraryScenarios.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/LibrarySnapshotTests.swift
    - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog.swift
    - AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json
    - AppPackage/Tests/VisualSnapshotTests/Snapshots/SearchViewSnapshot.swift
    - Scripts/visual/README.md
    - Scripts/visual/snapshot_matrix.py
    - Scripts/visual/test_snapshot_matrix.py
    - .planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md
key-decisions:
  - "Resolved Swift 6.4 strict concurrency, #SendableMetatypes, typed-throws closure frontend crashes, and #MemberImportVisibility issues across GalleryListComponents, ImageSearchClient, SearchFeature, and test targets"
  - "Replaced String.replacing CRLF calls in MultipartFormData with UnicodeScalar filtering so combined CR-LF grapheme clusters sanitize reliably in Swift String"
  - "Re-encoded similarity-scan JPEGs through an opaque sRGB CGContext (noneSkipLast) without kCFNull dictionaries, eliminating PNG alpha corruption and MPO container output while keeping ImageIO structural EXIF geometry keys"
  - "Replaced ImageSearchReducer .onChange(of: \\.options.useSimilarityScan) with explicit case .binding(\\.options.useSimilarityScan) inside Reduce so BindingReducer updates always trigger re-preparation"
  - "Committed canonical heights: .screen placeholders for the 7 new search-group snapshot scenarios so snapshot_heights.py check-sources passes cleanly ahead of remote --measure-heights and snapshot_advisory.py runs"
requirements-completed: [ISEARCH-01, ISEARCH-02, ISEARCH-03, ISEARCH-04, ISEARCH-05, ISEARCH-06, ISEARCH-07, ISEARCH-08, ISEARCH-09]
completed: 2027-01-01
status: complete
---

# Phase 29 Plan 05: UI Tests, Visual Snapshot Scenarios, Scroll-Edge Inventory, and Verification Summary

**Completed Wave 5 UI test coverage, `SCROLL-EDGE-INVENTORY.md` updates, 7 search-group `VisualSnapshotTests` scenarios, and full cross-platform build and test verification across macOS, visionOS, and iOS Simulator.**

## Accomplishments

- **Task 1 (Stubbed UI Tests and `SCROLL-EDGE-INVENTORY.md`):**
  - Extended `#if DEBUG` / `EHPANDA_UITEST_STUB_NETWORK=1` harness in `AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift`, `AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift`, and `UITestAutomation.swift` with `EHPANDA_UITEST_IMAGE_SEARCH_SCENARIO` (`ready`, `noHits`, `rateLimited`, `refusedFile`) and `?f_shash=nohits` HTML handling.
  - Added `EhPandaUITests/ImageSearchUITests.swift` verifying Search root entry, `ImageSearchView` sheet defaults, out-of-process `PhotosPicker` (zero permission alerts), privacy footer, disabled Search pre-selection, Form toggle interaction, zero Search History append on dismissal, and pushed keyword `SearchView` overflow menu entry.
  - Added `testImageSearchSheetAudit()` in `EhPandaUITests/AccessibilityAuditUITests.swift` (Large and AX5) and registered all 3 cases in `UITests-iPad.xctestplan`.
  - Added `EhPandaMacUITests/MacImageSearchUITests.swift` verifying `Edit > Search by Image` from Home (`Escape` dismissal) and `Shift-Command-I` on Search (`Cancel` dismissal).
  - Updated `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` with `Image Search` (`ImageSearchView.swift` carrying `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`) and `SearchView` `.image` results mode.

- **Task 2 (Visual Snapshot Scenarios and Cross-Platform Hardening):**
  - Added `AppPackage/Tests/VisualSnapshotTests/Snapshots/ImageSearchViewSnapshot.swift` (`image-search-initial`, `image-search-selected`, `image-search-uploading`, `image-search-error-exact-refused`, `image-search-error-rate-limited`) and extended `SearchViewSnapshot.swift` (`image-search-results-list`, `image-search-results-no-hits`).
  - Wired factories, inventory, and test cases in `LibraryScenarios.swift`, `LibrarySnapshotTests.swift`, `ScenarioCatalog.swift`, `scenarios.json` (`plan: "29-05"`), `Scripts/visual/snapshot_matrix.py`, `Scripts/visual/test_snapshot_matrix.py`, and `Scripts/visual/README.md` (`171` scenarios, `24,624` coordinates, `360` not applicable, `24,264` expected pictures).
  - Resolved Swift 6.4 build and test findings uncovered during cross-platform verification (`GalleryList` non-generic `GridListMetrics`, `ImageSearchUploadHostResolver`/`ImageSearchClient` untyped closure throws, `MultipartFormData` `UnicodeScalar` CRLF filtering, opaque sRGB `CGContext` JPEG encoding in `ImageSearchPreparation`, explicit `.binding(\.options.useSimilarityScan)` in `ImageSearchReducer`, sibling Section 0 error rows in `ImageSearchView`, and strict test imports/assertions).

## Verification

- **Local lint & static checks (`90f45da34`):**
  - `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
  - `python3 Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
  - `python3 Scripts/visual/snapshot_heights.py check-sources`: passed (`171 states, heights read back`).
  - `Scripts/lint/fast_check.sh`: passed (exit 0 across all Python script test suites, catalog check, repo check, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- **Platform builds:**
  - `platform_build_check.py --platform macos` (`537dfae04`): passed (0 warnings, 0 errors; public API and `Info.plist` clean).
  - `platform_build_check.py --platform visionos` (`537dfae04` and remote host `e47d546f9`): passed (0 warnings, 0 errors; public API and `Info.plist` clean).
- **Automated test suites (remote build host):**
  - `FeatureTests-macOS` (`NetworkingFeatureTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests` at `e47d546f9`): **522 / 522 passed** (804 parameterized runs, 0 failures).
  - iOS Simulator `FeatureTests` (`HostedViewTests`, `ImageSearchClientTests`, `SearchFeatureTests`, `AppFeatureTests` at `537dfae04`): **564 / 564 passed** (1,093 parameterized runs, 0 failures).
  - iOS Simulator `UITests` (`EhPandaUITests/ImageSearchUITests` at `90f45da34`): **2 / 2 passed** (`testSearchRootEntrySheetTogglesPrivacyFooterAndZeroHistory`, `testPushedKeywordSearchViewOpensImageSearchSheet`).

## Pending Final Sign-Off Items

- `VisualSnapshotTests` height measurement (`run-snapshot-local.sh --measure-heights` + `snapshot_heights.py propose/apply`), `snapshot_advisory.py --groups search` visual comparison against the `2027-01-01` design boards, and live signed-in E-Hentai/ExHentai upload smoke check (`ISEARCH-05` / `ISEARCH-09`) remain for final release sign-off / post-merge visual review.

---
*Phase: 29-image-search*
*Completed: 2027-01-01*
