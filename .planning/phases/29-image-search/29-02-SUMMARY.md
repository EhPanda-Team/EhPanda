---
phase: 29-image-search
plan: "02"
type: execute
subsystem: image-search-client-and-copy
tags: [image-search, image-io, metadata-stripping, localization, tca-dependency, swift-testing]
requires:
  - phase: 29-image-search
    plan: "01"
provides:
  - ImageSearchClient module with ImageSearchPreparation, ImageSearchUploadHostResolver, and TCA DependencyKey
  - ImageSearchClientTests module registered with parallelizable: true in FeatureTests and FeatureTests-macOS test plans
  - All 23 Phase 29 localization keys imported verbatim from 29-STRINGS.json into SearchFeature/Resources/Localizable.xcstrings
  - NotLoginView.messageResource exposed in AppComponents
  - Image Search identifiers added to AutomationIdentifiers
affects: [29-03, 29-04]
actuals:
  tasks: 3
  plan_head_before: 2dd1331aa
tech-stack:
  added: []
  patterns:
    - "ImageIO CGImageSourceCreateThumbnailAtIndex + CGImageDestinationCreateWithData with CFDataCreateMutable and kCFNull strips EXIF, GPS, TIFF, and IPTC metadata and bakes orientation into upright pixels without UIKit or AppKit"
    - "Actor-backed ImageSearchUploadHostResolver caches var ulhost overrides in memory per session only and falls back once on ImageSearchError.networkFailed"
key-files:
  created:
    - AppPackage/Sources/ImageSearchClient/.swiftlint.yml
    - AppPackage/Sources/ImageSearchClient/ImageSearchPreparation.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchUploadHostResolver.swift
    - AppPackage/Sources/ImageSearchClient/ImageSearchClient.swift
    - AppPackage/Tests/ImageSearchClientTests/.swiftlint.yml
    - AppPackage/Tests/ImageSearchClientTests/ImageSearchPreparationTests.swift
    - AppPackage/Tests/ImageSearchClientTests/ImageSearchClientTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Tests/FeatureTests.xctestplan
    - AppPackage/Tests/FeatureTests-macOS.xctestplan
    - AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings
    - AppPackage/Sources/AppComponents/StateViews.swift
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
key-decisions:
  - "Used CFDataCreateMutable instead of NSMutableData in ImageSearchPreparation.swift to satisfy the shared-module uikit_boundary check without UIKit or AppKit imports"
  - "Grouped upload parameters into UploadContext inside ImageSearchClient.swift to keep helper signatures concise and within SwiftLint function_parameter_count limits"
  - "Shortened the exact-file recovery automation identifier to imageSearchEnableSimilarityButton so it stays within SwiftLint's 40-character identifier_name limit"
requirements-completed: [ISEARCH-01, ISEARCH-03, ISEARCH-04, ISEARCH-05, ISEARCH-08, ISEARCH-09]
completed: 2027-01-01
status: complete
---

# Phase 29 Plan 02: ImageSearchClient Module, Metadata Stripping, and 6-Locale Copy Pack Summary

**Created the `ImageSearchClient` and `ImageSearchClientTests` modules with ImageIO metadata-stripping and exact-file validation, session-cached `ulhost` fallback resolution, signed-out ExHentai pre-flight gating, all 23 Phase 29 6-language strings, `NotLoginView.messageResource`, and `AutomationIdentifiers`.**

## Accomplishments

- **Task 1 (`ImageSearchClient` Module, Preparation, Host Resolver, Package & Test Plans):**
  - Registered `ImageSearchClient` and `ImageSearchClientTests` in `AppPackage/Package.swift`, linked `ImageSearchClient` into `AppFeature`, `SearchFeature`, and `SearchFeatureTests`, added `.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) to both module roots, and added `ImageSearchClientTests` with `parallelizable: true` to `AppPackage/Tests/FeatureTests.xctestplan` and `AppPackage/Tests/FeatureTests-macOS.xctestplan`.
  - Implemented `ImageSearchPreparation` using `ImageIO`, `CoreGraphics`, `CoreFoundation`, and `UniformTypeIdentifiers` (zero UIKit/AppKit):
    - Similarity Scan ON: downscales to max 2048 px, bakes EXIF orientation into pixels, strips `{Exif}`, `{GPS}`, `{TIFF}`, and `{IPTC}` via `kCFNull`, emits neutral `image.jpg`, and produces a 400 px EXIF-stripped JPEG `previewData`.
    - Similarity Scan OFF (`D-05`): passes compatible JPEG, PNG, GIF, and WebP originals <= 10 MB through untouched with neutral `image.<ext>`, and throws `ImageSearchError.exactFileRefused` for unsupported formats or oversized files.
  - Implemented `ImageSearchUploadHostResolver` (session-scoped actor cache with `var ulhost` fallback) and `ImageSearchClient` (`.live`, `.noop`, `.unimplemented`, `@Dependency(\.imageSearchClient)`) with signed-out ExHentai pre-flight gating (`ImageSearchError.loginRequired`) and single-retry `ulhost` fallback strictly on `.networkFailed`.

- **Task 2 (`ImageSearchClientTests`):**
  - Added parallel unit tests in `AppPackage/Tests/ImageSearchClientTests/ImageSearchPreparationTests.swift` covering EXIF/GPS/TIFF/IPTC removal, orientation-6 pixel baking, 2048 px downscaling, exact-file passthrough, unsupported/oversized `.exactFileRefused`, and empty/corrupt `.refusedFile`.
  - Added parallel unit tests in `AppPackage/Tests/ImageSearchClientTests/ImageSearchClientTests.swift` covering signed-out ExHentai zero-request gating, ExHentai cookie isolation, `ulhost` fallback discovery and session caching on `.networkFailed`, and non-retry on `.rateLimited` / `.refusedFile`.

- **Task 3 (6-Locale Copy Pack, `NotLoginView`, and `AutomationIdentifiers`):**
  - Imported all 23 approved Phase 29 keys verbatim from `.planning/phases/29-image-search/29-STRINGS.json` across `en`, `de`, `ja`, `ko`, `zh-Hans`, and `zh-Hant` into `AppPackage/Sources/SearchFeature/Resources/Localizable.xcstrings`.
  - Added `NotLoginView.messageResource` in `AppPackage/Sources/AppComponents/StateViews.swift`.
  - Added all 14 Image Search accessibility identifiers in `AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift`.

## Verification

- `Scripts/catalog/check_catalogs.py`: `0 problems in 26 catalogs, 1380 keys` (exact 23-key parity against `29-STRINGS.json` verified).
- `Scripts/lint/fast_check.sh`: passed (including `check_repo.py` `.swiftlint.yml` + `parallelizable: true` checks, `check_catalogs.py`, Python script tests, cookie logging audit, Ruff, ShellCheck, shfmt, and actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.` across all modules).
- `python3 Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
- Note: `xcodebuild` / `swift test` were not executed locally per workspace policy; multi-platform builds (`iOS`, `macOS`, `visionOS`) and `ImageSearchClientTests` run on the remote build host.

## Deviations from Plan

- Named the recovery identifier `imageSearchEnableSimilarityButton` instead of `imageSearchEnableSimilarityRecoveryButton` so it conforms to SwiftLint's 40-character `identifier_name` rule.

## Next Phase Readiness

- `ImageSearchClient`, 6-locale strings, and `AutomationIdentifiers` are ready for Wave 3 (`29-03`: `ImageSearchReducer`, `ImageSearchView`, `SearchRootReducer`, `SearchRootView`, `SCROLL-EDGE-INVENTORY.md`).

---
*Phase: 29-image-search*
*Completed: 2027-01-01*
