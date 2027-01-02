---
phase: 30-image-limit
verified: 2027-01-01T19:05:00Z
status: human_needed
score: "11/11 requirements implemented in code; 18/18 code & static checks verified; 3 human/visual/live-site checks open"
code_head: "99c7f722f"
branch: "feat/phase-30-image-limit"
docs_head_before_verification: "3a9447619"
behavior_unverified: 3
---

# Phase 30: Image Limit Verification Report

**Phase Goal:** Show signed-in users their image viewing limit, Gallery Points (`GP`), and Credits in Account settings, let them confirm and purchase Reset or 24-Hour Unlock from Account settings and from the reader's limit error, and detect `509s.gif` alongside `509.gif` across the reader, downloader, and page detection.
**Verified:** 2027-01-01T19:05:00Z
**Status:** `human_needed` (all `LIMIT-01`..`LIMIT-11` code paths, spend-safety guards, 6-locale strings, accessibility/Reduce Motion invariants, and static/lint gates verified; visual snapshot height measurement + advisory review, interactive `MacImageLimitUITests` execution, and live signed-in `home.php`/`exchange.php?t=gp` UAT remain open)
**Branch / Code HEAD:** `feat/phase-30-image-limit` (verified code commit `99c7f722f`; prior summary commit `3a9447619`)

## Summary Verdict

- **Overall verdict:** `human_needed` (zero code gaps found; `0` compile/lint/catalog/isolation defects).
- **Static & source verification run directly on this checkout (`3a9447619`):**
  - `python3 Scripts/catalog/check_catalogs.py`: **PASSED** (`0 problems in 27 catalogs, 1386 keys`).
  - `Scripts/lint/fast_check.sh --no-tests`: **PASSED** (dependency allowlist, SwiftLintPlugins pins, test plans, string catalogs, lint-suppression check, Ruff, ShellCheck, shfmt, actionlint).
  - `python3 Scripts/lint/lint_check.py --swiftlint all`: **PASSED** (`SwiftLint: no violation.`).
  - `python3 Scripts/lint/app_storage_isolation.py check`: **PASSED** (`0 break(s) of the app-storage isolation rule.`).
  - `python3 Scripts/visual/snapshot_heights.py check-sources`: **PASSED** (`170 states, heights read back`).
  - `python3 Scripts/visual/snapshot_matrix.py --totals`: **PASSED** (`170` scenarios, `24,480` coordinates, `24,120` expected).
  - 6-locale parity check (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) comparing `.planning/phases/30-image-limit/30-STRINGS.json` against `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings`: **PASSED** (29/29 keys and all 6 locales match).
  - Hygiene & forbidden-copy scan over Phase 30 sources and `git diff develop..HEAD`: **PASSED** (zero timer/countdown/regeneration strings, zero machine-specific home paths, zero non-UTC timezone leaks, zero em dashes in added/Phase 30 files).
- **Cross-checked build and test evidence recorded in `30-06-SUMMARY.md` and `30-07-SUMMARY.md` (commit `99c7f722f` / `985c235ae`):**
  - `platform_build_check.py --platform macos`: **PASSED** (0 warnings, 0 errors, public API guard clean).
  - `platform_build_check.py --platform visionos`: **PASSED** (0 warnings, 0 errors, public API guard clean).
  - `FeatureTests-macOS` (`99c7f722f`): **1,142 / 1,142 PASSED** (1,799 runs, 0 failures, 1 expected failure).
  - iOS Simulator `FeatureTests` (`985c235ae`, plus `12 / 12` `HostedViewTests` re-verified on `99c7f722f`): **1,026 / 1,026 PASSED** (1,809 runs, 0 failures).
  - iPhone Simulator `EhPandaUITests/ImageLimitUITests` (`99c7f722f`): **7 / 7 PASSED** (0 failures).
  - iPad Simulator `UITests-iPad` `EhPandaUITests/ImageLimitUITests` (`99c7f722f`): **7 / 7 PASSED** (0 failures).

## Code-Level Invariant & Requirement Verification

### 1. Parsing & Balance Models (`LIMIT-01`, `LIMIT-02`, `LIMIT-03`, `LIMIT-08`, `LIMIT-11`)

| Check | Status | Code Evidence |
| --- | --- | --- |
| `home.php` mode parsing (`accountBased`, `ipBased` restricted/unrestricted, `unlimited`) | VERIFIED | `AppPackage/Sources/ParserFeature/Parser+ImageLimit.swift` (`parseImageLimitsHome(doc:)`, `parseAccountBasedMode`, `parsePurchaseOffer`) parses real `used`/`limit` integers, `resetOffer`/`unlockOffer`, IP-based mode, and unlimited mode while rejecting login walls, IP bans, and missing `#Image Limits` containers as `AppError.parseFailed` / response error. |
| `exchange.php?t=gp` GP & Credits parsing without floating-point `Double` for `kGP` | VERIFIED | `AppPackage/Sources/AppModels/Support/ImageLimit.swift` (`GalleryPointsParser.parseKGPToGP(_:)`, `parseGP(_:)`) scales decimal/comma `kGP` strings via integer decimal math (`1 kGP = 1,000 GP`) with overflow reporting; `Parser.parseExchangeBalances(doc:)` reads `Buy GP` Credits, `Sell GP` GP/kGP, and 24h/8h `Credits per 1000 GP` rate (`ImageLimitBalances.canAfford(costGP:)`). |
| Zero placeholder zeros on fetch failure | VERIFIED | `ImageLimitReducer.State.loadState` transitions from `.idle`/`.failed` to `.loading` and `.failed(error)`; `AccountImageLimitSection.swift` renders `ProgressView` + `"Loading..."` during initial load and `"Couldn't load image limit details."` + `"Retry"` on `.failed`, never substituting zeros. |
| Signed-out isolation | VERIFIED | `AccountSettingView.swift` gates `AccountImageLimitSection` on `@SharedReader(.didLogin)`; `AccountSettingReducer.swift` checks `cookieClient.didLogin` in `.onPresented`, `.galleryHostChanged`, and `.loadCookies`; `SettingReducer+Body.swift` sends `.imageLimit(.resetForSignedOut)` across `macAccount` and pushed `.account` on logout; `ReaderPagesAccessibility.swift` gates the `"Reset Image Limit"` / `"Unlock for 24 Hours"` VoiceOver action on `isSignedIn`. |

### 2. Spend Safety & Zero Countdowns (`LIMIT-04`, `LIMIT-05`, `LIMIT-06`, `LIMIT-07`)

| Check | Status | Code Evidence |
| --- | --- | --- |
| Single-attempt POST (`attempts: 1`) + HTTP 2xx + HTML verification | VERIFIED | `AppPackage/Sources/NetworkingFeature/Request+ImageLimit.swift` (`ImageLimitPurchaseRequest.response()`) uses `transport.fetch(request, in: urlSession, attempts: 1)`, `transport.requireSuccessStatus(response)`, and `Parser.parseImageLimitPurchaseResponse(doc:)`, which rejects 2xx wrong-page HTML as `.appError(.parseFailed)` and extracts bounded (200-char) refusal reasons as `.siteRefused(reason)`. |
| Live cost re-read before dialog & exclusive destructive confirm trigger | VERIFIED | `AppPackage/Sources/ImageLimitFeature/ImageLimitReducer.swift` handles `.purchaseButtonTapped` by calling `imageLimitClient.fetchPurchaseQuote(host, offer.kind)`, suppresses the dialog if `!quote.status.isPurchaseAffordable`, presents `.confirmationDialog` stating live `%#@cost@` GP and Credits conversion notice, and invokes `imageLimitClient.purchaseResetOrUnlock` exclusively in `.confirmationDialog(.presented(.confirmPurchase(let quote)))`. |
| Insufficient funds disabled with reason; failed purchase preserves balances | VERIFIED | `AccountImageLimitSection.swift` and `ReaderImageLimitView.swift` keep the Reset/Unlock button disabled (`.disabled(!isActionEnabled)` / `.disabled(!isPurchaseEnabled)`) and display `AccessibilityIdentifiers.imageLimitInsufficientFundsReason` (`exclamationmark.triangle.fill` + `"Not enough Gallery Points and Credits to cover the cost."`). On `.purchaseDone(.failure)`, `ImageLimitReducer` leaves `loadState` balances untouched and emits `.delegate(.purchaseFailed)`. |
| Confirmation dialog anchored to stable trigger button | VERIFIED | `.confirmationDialog` is attached directly to the Reset/Unlock `Button` in both `AccountImageLimitSection.swift` and `ReaderImageLimitView.swift`, never hoisted to `Form`, `List`, or conditional overlays. |
| Zero countdown timers or regeneration promises | VERIFIED | Source scan across `AppPackage/Sources/ImageLimitFeature`, `AppPackage/Sources/ImageLimitClient`, `AppPackage/Sources/AppModels/Support/ImageLimit.swift`, and `30-STRINGS.json` confirmed zero `Timer`, `Task.sleep`, countdown, or regeneration rate references across code and all 6 locales. |

### 3. Centralized `509.gif` / `509s.gif` & Reader Recovery (`LIMIT-09`, `LIMIT-10`)

| Check | Status | Code Evidence |
| --- | --- | --- |
| Centralized `ImagePlaceholderFingerprint` | VERIFIED | `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift` defines `509.gif` (`28,658` bytes, SHA-1 `f54b887b017694dc25eb1a1404f71981885f8ed9`), `509s.gif` (`1,009` bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`), and all 4 URL suffixes (`exhentai.org/img/509.gif`, `ehgt.org/g/509.gif`, `exhentai.org/img/509s.gif`, `ehgt.org/g/509s.gif`). |
| `DownloadClient`, `ParserFeature`, `NetworkingFeature`, and `ImageClient` delegation | VERIFIED | `DownloadClient` (`DownloadClient+Manager.swift`, `DownloadClient+ResponseValidationHelpers.swift`, `DownloadClient+ResponseValidation.swift`) delegates all URL suffix and byte-count checks to `ImagePlaceholderFingerprint` with zero duplicated constants. `Parser.parseGalleryNormalImageURL`, `Parser.parseResponseError(doc:)`, and `GalleryMPVImageURLRequest` reject both `509.gif` and `509s.gif` URLs as `AppError.imageLimitReached`. `ImageClient.readerImageData` rejects limit URLs before cache/network, purges poisoned cached placeholders, rejects matching bytes without caching, and `fetchReaderImageAssetResult(url:onProgress:)` returns `Result<ImageAsset, AppError>`. |
| Reader `ReaderImageLimitView`, gesture/accessibility isolation, single-dialog scoping, and single-page reload | VERIFIED | `ReadingViewComponents.swift` (`ByteRoutedReaderImage`, `ImageContainer`, `HorizontalImageStack`) propagates `.failed(.imageLimitReached)` to `ReadingReducer.Action.onWebImageFailed`, renders `ReaderImageLimitView` inside `UnloadedPage` on both macOS and non-macOS paths, and scopes `.confirmationDialog` ownership via `presentsConfirmationDialog`. `ReadingView.swift` disables `dragGesture`, `tapGesture`, `magnificationGesture`, and `AdvancedList` gestures and moves `ReaderPagesAccessibility` to `.background` via `PagesAccessibilityAttachment` while `hasBlockedShownPage` is true. On purchase success, `ReadingReducer+Body.swift` reloads only `pendingLimitReloadPages` once via `reloadLimitBlockedPage` (`pageReloadTokens` increment or URL clear + `.fetchImageURLs`), never calling `reloadAllWebImages`. |
| Modal / dialog input interruption guards | VERIFIED | `ReadingReducer.State.hasActiveModalOrDialog` (`destination != nil || imageLimit.isConfirmationPresented`) suspends Auto-Play, iOS volume-button paging (`shouldObserveVolumeButtons`), `closeSwipeGesture`, and macOS `Escape`/pan/shortcuts (`ReadingView+Mac.swift`). |

### 4. Cross-Platform, Localization, Accessibility, Reduce Motion & Hygiene

| Check | Status | Evidence |
| --- | --- | --- |
| 6-locale parity (`30-STRINGS.json`) | VERIFIED | `check_catalogs.py` (`0 problems in 27 catalogs, 1386 keys`) + JSON equality check confirm all 29 Phase 30 keys in `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings` match `30-STRINGS.json` across `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant` with named `%#@...@` numeric substitutions and valid CLDR plural categories. |
| Platform boundary (`PLAT-03`), Liquid Glass, Dynamic Type AX5, and Reduce Motion | VERIFIED | Shared modules use `SwiftUI` and `AppTools` (`PlatformImage`, `Color(system:)`, `.platformGlassProminentButtonStyle()`, `.platformGlassButtonStyle()`, `.cellRowHover()`, `.interactiveHover()` ordered before `.disabled(...)`). `AccountImageLimitSection` and `ReaderImageLimitView` support `dynamicTypeSize.isAccessibilitySize` / `ViewThatFits(in: .vertical)`, high-contrast opaque capsule fallback, ungated `.contentTransition(.numericText())`, and `reduceMotion`-gated progress/state animations matching `ReduceMotionGatingSourceTests`. |
| Scroll-edge inventory | VERIFIED | `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` audited in Plan 30-06; inline `AccountImageLimitSection` and `ReaderImageLimitView` introduce no new scroll hosts. |
| Privacy & text hygiene | VERIFIED | Tracked-file and `git diff develop..HEAD` checks confirm zero machine-specific home paths, zero non-UTC timezone leaks, zero real names, and zero em dashes in Phase 30 files. |

## Open Human, Visual, and Live-Site Items

The following items require human execution or live signed-in verification before closing Phase 30:

1. **Visual Snapshot Height Measurement & Advisory Inspection (`30-06`):**
   - `AppPackage/Tests/VisualSnapshotTests/Snapshots/AccountSettingViewSnapshot.swift` (`settings-account-image-limit-over-limit`, `settings-account-image-limit-ip-restricted`, `settings-account-image-limit-error`, `settings-account-image-limit-confirmation`) and `AppPackage/Tests/VisualSnapshotTests/Snapshots/ReadingViewSnapshot.swift` (`reader-image-limit`, `reader-image-limit-signed-out`) still carry `heights: .screen` placeholders, and `settings-account-signed-in` should have its committed heights re-measured after adding the Image Limit section.
   - Run `Scripts/visual/snapshot_heights.py --measure-heights`, re-run `VisualSnapshotTests/ScenarioInventoryTests`, and run/review `Scripts/visual/snapshot_advisory.py --groups settings,reader` against the cited boards in `../ehpanda-design/app/ehpanda-app.pen`.
2. **Interactive macOS UI Test Execution (`EhPandaMacUITests/MacImageLimitUITests`):**
   - `MacImageLimitUITests` compiled cleanly in `UITests-macOS` and needs an interactive run under an authorized macOS GUI test runner to exercise Settings Account Image Limit, confirmation dialog, and reader `Escape` dialog dismissal on macOS.
3. **Live Signed-In Authenticated UAT (`LIMIT-01`, `LIMIT-02`, `LIMIT-05`, `LIMIT-06`, `LIMIT-10`):**
   - Sign in on a simulator or device, verify live `home.php` and `exchange.php?t=gp` values in Account settings (`e-hentai.org` and `exhentai.org`), open the live pre-confirm cost dialog, verify `Cancel` preserves balances, and run a real Reset/Unlock POST or verify live `509s.gif` placement only with explicit owner approval.

## Covered Phase 30 Files

- Planning & specs: `.planning/phases/30-image-limit/30-CONTEXT.md`, `30-UI-SPEC.md`, `30-STRINGS.json`, `30-01`..`30-07-PLAN.md`, `30-01`..`30-07-SUMMARY.md`, `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`
- Core models, clients, parsers & requests: `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`, `AppPackage/Sources/AppModels/Support/ImageLimit.swift`, `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift`, `AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift`, `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidationHelpers.swift`, `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidation.swift`, `AppPackage/Sources/ImageClient/ImageClient.swift`, `AppPackage/Sources/NetworkingFeature/Request+Image.swift`, `AppPackage/Sources/NetworkingFeature/Request+ImageLimit.swift`, `AppPackage/Sources/ParserFeature/Parser+Image.swift`, `AppPackage/Sources/ParserFeature/Parser+ResponseError.swift`, `AppPackage/Sources/ParserFeature/Parser+ImageLimit.swift`, `AppPackage/Sources/ImageLimitClient/ImageLimitClient.swift`
- Shared UI & feature integrations: `AppPackage/Sources/ImageLimitFeature/ImageLimitReducer.swift`, `AppPackage/Sources/ImageLimitFeature/Views/AccountImageLimitSection.swift`, `AppPackage/Sources/ImageLimitFeature/Views/ReaderImageLimitView.swift`, `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings`, `AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift`, `AppPackage/Sources/AppComponents/AppAlertState.swift`, `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift`, `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift`, `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`, `AppPackage/Sources/ReadingFeature/ReadingReducer.swift`, `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift`, `AppPackage/Sources/ReadingFeature/ReadingReducer+ImageFetch.swift`, `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`, `AppPackage/Sources/ReadingFeature/ReadingView.swift`, `AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift`, `AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift`
- Tests, UI stubs & snapshot scenarios: `AppPackage/Tests/AppModelsTests/ImagePlaceholderFingerprintTests.swift`, `AppPackage/Tests/AppModelsTests/ImageLimitModelTests.swift`, `AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift`, `AppPackage/Tests/DownloadsFeatureTests/DownloadImageParsingTests.swift`, `AppPackage/Tests/ImageClientTests/ImageClientTests.swift`, `AppPackage/Tests/ImageLimitClientTests/ImageLimitClientTests.swift`, `AppPackage/Tests/ImageLimitFeatureTests/ImageLimitReducerTests.swift`, `AppPackage/Tests/NetworkingFeatureTests/RequestImageLimitPlaceholderTests.swift`, `AppPackage/Tests/NetworkingFeatureTests/RequestImageLimitTests.swift`, `AppPackage/Tests/ParserFeatureTests/ParserImageLimitPlaceholderTests.swift`, `AppPackage/Tests/ParserFeatureTests/ParserImageLimitTests.swift`, `AppPackage/Tests/SettingFeatureTests/AccountImageLimitTests.swift`, `AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift`, `AppPackage/Tests/ReadingFeatureTests/ReadingImageLimitTests.swift`, `AppPackage/Tests/HostedViewTests/AccountImageLimitAccessibilityTests.swift`, `AppPackage/Tests/HostedViewTests/ReaderImageLimitAccessibilityTests.swift`, `AppPackage/Tests/AppFeatureTests/UITestImageLimitStubTests.swift`, `EhPandaUITests/ImageLimitUITests.swift`, `EhPandaUITests/AccessibilityAuditUITests+ImageLimit.swift`, `EhPandaMacUITests/MacImageLimitUITests.swift`, `AppPackage/Tests/VisualSnapshotTests/*`
