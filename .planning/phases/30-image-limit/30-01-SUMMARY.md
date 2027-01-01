---
phase: 30-image-limit
plan: "01"
type: execute
subsystem: image-limit-placeholder-detection
tags: [image-limit, app-models, download-client, parser, networking, image-client, swift-testing]
requires: []
provides:
  - Centralized 509.gif and 509s.gif byte/SHA-1 fingerprints and URL suffix matching in ImagePlaceholderFingerprint
  - DownloadClient delegation to ImagePlaceholderFingerprint across URL, file-size pre-gate, body, and cached-asset validation
  - Page-detection rejection of 509.gif and 509s.gif in Parser.parseGalleryNormalImageURL, Parser.parseResponseError(doc:), and GalleryMPVImageURLRequest
  - ImageClient.fetchReaderImageAssetResult(url:onProgress:) preserving AppError.imageLimitReached without swallowing errors into nil
affects: [30-05]
actuals:
  tasks: 3
  plan_head_before: bbee5e7f2
tech-stack:
  added: []
  patterns:
    - "Single source of truth for 509.gif and 509s.gif byte/SHA-1 and URL matching in ImagePlaceholderFingerprint"
    - "Result-returning reader asset fetch preserving AppError.imageLimitReached"
key-files:
  created:
    - AppPackage/Tests/AppModelsTests/ImagePlaceholderFingerprintTests.swift
    - AppPackage/Tests/ParserFeatureTests/ParserImageLimitPlaceholderTests.swift
    - AppPackage/Tests/NetworkingFeatureTests/RequestImageLimitPlaceholderTests.swift
  modified:
    - AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidationHelpers.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidation.swift
    - AppPackage/Sources/ParserFeature/Parser+Image.swift
    - AppPackage/Sources/ParserFeature/Parser+ResponseError.swift
    - AppPackage/Sources/NetworkingFeature/Request+Image.swift
    - AppPackage/Sources/ImageClient/ImageClient.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadImageParsingTests.swift
    - AppPackage/Tests/ImageClientTests/ImageClientTests.swift
key-decisions:
  - "Added TaskLocal testingEntries on ImagePlaceholderFingerprint so parallel unit tests exercise the 1,009-byte 509s.gif detection path without network access or extra binary fixtures"
  - "Updated ImageClientTests.purgesCachedPlaceholderAndRefetchesImage and rejectsLimitPlaceholderFromNetworkWithoutCachingIt to use real CDN URLs because readerImageData now rejects 509 placeholder URLs before cache or network"
requirements-completed: [LIMIT-10]
completed: 2027-01-01
status: complete
---

# Phase 30 Plan 01: Centralized 509/509s Detection and ImageClient Error Preservation Summary

**Centralized `509.gif` and `509s.gif` detection in `ImagePlaceholderFingerprint`, wired `DownloadClient` / `ParserFeature` / `NetworkingFeature` to reject both placeholders as `AppError.imageLimitReached`, and exposed `ImageClient.fetchReaderImageAssetResult(url:onProgress:)`.**

## Accomplishments

- Extended `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift` with `509s.gif` (`1_009` bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`), `imageLimitReachedByteCounts`, `candidateByteCounts`, `matchesCandidateByteCount(_:)`, `matchesImageLimitByteCount(_:)`, `imageLimitReachedURLSuffixes`, `isImageLimitReachedURL(_:)`, and `isImageLimitReachedURLString(_:)`.
- Removed duplicated `509` URL suffix lists and single-byte-count gates from `DownloadClient` (`DownloadClient+Manager.swift`, `DownloadClient+ResponseValidationHelpers.swift`, `DownloadClient+ResponseValidation.swift`).
- Updated `Parser.parseGalleryNormalImageURL(doc:index:)`, `Parser.parseResponseError(doc:)`, and `GalleryMPVImageURLRequest.response()` to reject `509.gif` and `509s.gif` URLs as `AppError.imageLimitReached`.
- Updated `ImageClient.readerImageData` to reject limit placeholder URLs before cache or network access, and added `ImageClient.fetchReaderImageAssetResult(url:onProgress:)` returning `Result<ImageAsset, AppError>` while keeping `fetchReaderImageAsset` source-compatible for Plan 30-05.
- Added and extended parallel unit tests in `AppModelsTests/ImagePlaceholderFingerprintTests.swift`, `DownloadsFeatureTests/DownloadImageParsingTests.swift`, `ParserFeatureTests/ParserImageLimitPlaceholderTests.swift`, `NetworkingFeatureTests/RequestImageLimitPlaceholderTests.swift`, and `ImageClientTests/ImageClientTests.swift`.

## Verification

- `Scripts/lint/fast_check.sh`: passed (all script tests, catalog checks, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
- Xcode build/test runs (`xcodebuild` / macOS & visionOS builds): deferred to remote build host per local executor policy.

## Deviations from Plan

- `ImageClientTests.purgesCachedPlaceholderAndRefetchesImage` and `rejectsLimitPlaceholderFromNetworkWithoutCachingIt` previously passed `https://ehgt.org/g/509.gif` as the request URL; because `readerImageData` now rejects known limit placeholder URLs upfront before touching `DataCache` or `URLSession`, those two tests were updated to use normal CDN URLs while dedicated tests cover upfront rejection of `509.gif` and `509s.gif` URLs.

---
*Phase: 30-image-limit*
*Completed: 2027-01-01*
