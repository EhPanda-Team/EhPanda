---
phase: 30-image-limit
plan: "02"
type: execute
subsystem: image-limit-models-parser-networking
tags: [image-limit, app-models, parser, networking, testing-support, swift-testing]
requires: []
provides:
  - Typed ImageLimitStatus, ImageLimitMode, ImageLimitBalances, ImageLimitPurchaseOffer, ImageLimitPurchaseQuote, and ImageLimitPurchaseError models
  - Exact decimal GalleryPointsParser.parseKGPToGP(_:) and parseGP(_:) with zero floating-point conversion
  - Defaults.URL.home(host:) and Defaults.URL.exchangeGP(host:) endpoint builders
  - Kanna parsers for home.php, exchange.php?t=gp, and Reset/Unlock POST responses in Parser+ImageLimit.swift
  - Scrubbed synthetic HTML fixtures in TestingSupport for all account, IP, unlimited, refusal, and GP exchange states
  - ImageLimitsHomeRequest, ExchangeBalancesRequest, and single-attempt ImageLimitPurchaseRequest (attempts: 1)
affects: [30-03]
actuals:
  tasks: 3
  plan_head_before: 4f0bc33f1
tech-stack:
  added: []
  patterns:
    - "Exact decimal string scaling for kGP -> GP integer arithmetic and overflow-safe Credit conversion checks"
    - "Single-attempt write-once POST (attempts: 1) with 2xx HTML verification for GP-spending purchases"
key-files:
  created:
    - AppPackage/Sources/AppModels/Support/ImageLimit.swift
    - AppPackage/Sources/ParserFeature/Parser+ImageLimit.swift
    - AppPackage/Sources/NetworkingFeature/Request+ImageLimit.swift
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsAccountNormal.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsAccountOverLimit.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsAccountDisabled.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsIPUnrestricted.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsIPRestricted.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsUnlimited.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ImageLimitsPurchaseRefused.html
    - AppPackage/Sources/TestingSupport/Resources/Parser/Other/ExchangeGP.html
    - AppPackage/Tests/AppModelsTests/ImageLimitModelTests.swift
    - AppPackage/Tests/ParserFeatureTests/ParserImageLimitTests.swift
    - AppPackage/Tests/NetworkingFeatureTests/RequestImageLimitTests.swift
  modified:
    - AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift
    - AppPackage/Sources/TestingSupport/HTMLFilename.swift
key-decisions:
  - "ImageLimitPurchaseRequest delegates transport to a private Request helper so response() throws typed ImageLimitPurchaseError directly while reusing fetch(attempts: 1), requireSuccessStatus, and htmlDocument"
  - "Conservative credit conversion in ImageLimitBalances.canAfford requires a positive parsed creditsPerThousandGP rate when GP alone is short of costGP"
requirements-completed: [LIMIT-01, LIMIT-02, LIMIT-03, LIMIT-04, LIMIT-05, LIMIT-06, LIMIT-07]
completed: 2027-01-01
status: complete
---

# Phase 30 Plan 02: ImageLimit Models, Kanna Parsers, Scrubbed Fixtures, and Write-Once Requests Summary

**Added typed `ImageLimit` domain models with exact `kGP` decimal math, `Kanna`-based `home.php` and `exchange.php?t=gp` parsers with 8 synthetic scrubbed fixtures, and single-attempt `ImageLimitPurchaseRequest` (`attempts: 1`).**

## Accomplishments

- Added `AppPackage/Sources/AppModels/Support/ImageLimit.swift` (`GalleryPointsParser`, `ImageLimitBalances`, `ImageLimitPurchaseOffer`, `ImageLimitSeverity`, `ImageLimitMode`, `ImageLimitStatus`, `ImageLimitPurchaseQuote`, `ImageLimitPurchaseError`) and `Defaults.URL.home(host:)` / `Defaults.URL.exchangeGP(host:)` in `Defaults+Runtime.swift`.
- Created 8 synthetic scrubbed HTML fixtures under `AppPackage/Sources/TestingSupport/Resources/Parser/Other/` (registered in `HTMLFilename.swift`), using TEST-NET IP `198.51.100.1` and synthetic counts/balances with zero cookies, usernames, member IDs, or personal data.
- Implemented `Parser.parseImageLimitsHome(doc:)`, `Parser.parseExchangeBalances(doc:)`, and `Parser.parseImageLimitPurchaseResponse(doc:)` in `AppPackage/Sources/ParserFeature/Parser+ImageLimit.swift`, rejecting login walls, IP bans, and 2xx wrong-page HTML while extracting bounded (200-char) sanitized site refusal reasons.
- Implemented `ImageLimitsHomeRequest`, `ExchangeBalancesRequest`, and `ImageLimitPurchaseRequest` (hardcoded `attempts: 1` + `requireSuccessStatus` + HTML verification) in `AppPackage/Sources/NetworkingFeature/Request+ImageLimit.swift`.
- Added parallel unit test suites in `AppModelsTests/ImageLimitModelTests.swift`, `ParserFeatureTests/ParserImageLimitTests.swift`, and `NetworkingFeatureTests/RequestImageLimitTests.swift`.

## Verification

- `Scripts/lint/fast_check.sh`: passed (all script tests, catalog checks, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: passed (`SwiftLint: no violation.`).
- Xcode build/test runs (`xcodebuild` / macOS & visionOS builds): deferred to remote build host per local executor policy.

## Deviations from Plan

- Registered the 8 new synthetic fixtures in `AppPackage/Sources/TestingSupport/HTMLFilename.swift` so `ParserImageLimitTests` and `RequestImageLimitTests` load them through `TestHelper` / `TestFixtures`.

---
*Phase: 30-image-limit*
*Completed: 2027-01-01*
