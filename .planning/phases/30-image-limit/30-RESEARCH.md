---
phase: 30
slug: image-limit
status: ready-for-design
researched: 2027-01-01
head: "2dd4b8050"
design_gate: required
---

# Phase 30: Image Limit - Research

> **Requirements:** `LIMIT-01` through `LIMIT-11` (`.planning/REQUIREMENTS.md`)
> **Roadmap:** `.planning/ROADMAP.md` (Phase 30, `UI hint: yes`, depends on Phase 23)
> **Candidate Note:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (R-2)
> **Prior Milestone Research:** `.planning/research/ARCHITECTURE.md`, `.planning/research/FEATURES.md`, `.planning/research/PITFALLS.md`, `.planning/research/STACK.md`

All codebase and design findings below were verified directly against `feat/phase-30-image-limit` (at `2dd4b8050`) and `../ehpanda-design/app/` (`STATUS.md` Updated `2026-12-31`). No live signed-in requests were issued during research, and no source code was modified.

## Summary

Phase 30 adds signed-in image viewing quota visibility (`home.php`), Gallery Points (`GP`) and Credits display (`exchange.php` / `home.php`), user-confirmed Reset / 24-hour Unlock purchases, reader limit-error recovery, and `509s.gif` detection across the reader, downloader, and page detection.

Five structural findings shape the phase plan:

1. **No Image Limit UI, parser, or request implementation exists yet, while the 6-language copy pack is approved.** `SettingFeature` (`AccountSettingReducer`, `AccountSettingView`), `NetworkingFeature`, and `ParserFeature` have no `home.php` or `exchange.php` endpoints, and `../ehpanda-design/app/STATUS.md` (`Updated: 2026-12-31`) has no Image Limit boards or behavior entries in `18-settings.md` or `17-reader.md`. The 6-language copy pack (all Phase 30 keys with named `%#@variable@` substitutions and CLDR plurals) is approved by product and ready for Phase 30 planning once the `.pen` boards land from the design pass.
2. **A critical reader bug currently hides `.imageLimitReached`.** `ImageClient.readerImageData` (`AppPackage/Sources/ImageClient/ImageClient.swift`) throws `AppError.imageLimitReached` when bytes match `509.gif`, **but `ImageClient.fetchReaderImageAsset` catches every error and returns `nil`**. `ByteRoutedReaderImage` (`AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`) then calls `onFailed()`, which sets `imageURLLoadingStates[page] = .failed(.webImageFailed)` instead of `.failed(.imageLimitReached)`. Additionally, `Parser.parseGalleryNormalImageURL` and `GalleryMPVImageURLRequest` do not reject `509.gif` / `509s.gif` URLs at page-detection time.
3. **`509` detection is split across three uncoordinated places.** `ImagePlaceholderFingerprint` (`AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`) knows only `509.gif` (28,658 bytes, SHA-1 `f54b887b017694dc25eb1a1404f71981885f8ed9`), `DownloadClient+Manager.swift` hardcodes `imageLimitReachedImageURLSuffixes` with only `509.gif`, and `DownloadClient+ResponseValidationHelpers.swift` / `DownloadClient+ResponseValidation.swift` pre-gate file inspection on `== ImagePlaceholderFingerprint.imageLimitReachedByteCount`. Centralizing both byte fingerprints and URL suffixes in `ImagePlaceholderFingerprint` prevents `509s.gif` (1,009 bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`) from drifting between reader, downloader, and page detection.
4. **Account settings and Reader cannot depend on each other.** `SettingFeature` imports `GalleryFeature` and `ReadingSettingFeature`, while `ReadingFeature` imports `ReadingSettingFeature` and `NetworkingFeature`. Introducing dedicated `ImageLimitClient` and `ImageLimitFeature` modules avoids module cycles and lets both `AccountSettingReducer` and `ReadingReducer` share one tested confirmation and state machine.
5. **Live account-based `home.php` and `exchange.php?t=gp` markup is verified; IP-based and POST variants still need capture.** Live structural inspection confirmed the exact DOM and form fields for account-based `home.php` (`Image Limits` box) and `exchange.php?t=gp` (`Credits` + `kGP` balances and `Credits per 1000 GP` rates). IP-based unrestricted/restricted, unlimited/donator, and Reset/Unlock POST response/error HTML remain to be captured with identifiers scrubbed before committing fixtures.

---

## 1. Phase Requirements Map (`LIMIT-01`..`LIMIT-11`)

| ID | Requirement | Primary Modules | Key Constraints & Design Rules |
| :--- | :--- | :--- | :--- |
| `LIMIT-01` | Signed-in user sees image limit row in Account settings with `used` / `limit` numbers and progress bar; clamp bar when `used > limit` while showing real numbers; VoiceOver `"used of limit"`; color not sole signal. | `SettingFeature`, `ImageLimitFeature`, `ParserFeature`, `AppModels` | Clamp fraction `min(max(Double(used) / Double(limit), 0), 1)`; format integers with `.formatted(.number)`; non-color over-limit indicator (numeric text + label/symbol); progress fills from leading edge in RTL. |
| `LIMIT-02` | User sees Gallery Points (`GP`) and Credits in the same section. | `ImageLimitFeature`, `SettingFeature`, `ParserFeature` | Parse typed `Int` balances from `exchange.php` / `home.php` with explicit `GP` vs `kGP` unit handling; do not reuse `User.galleryPoints` / `User.credits` raw archive strings. |
| `LIMIT-03` | IP-based tracking shows mode (unrestricted or restricted) without numbers; unlimited accounts show no bar. | `AppModels`, `ParserFeature`, `ImageLimitFeature` | Explicit enum states (`accountBased`, `ipBased(isRestricted: Bool)`, `unlimited`); never synthesize fake `0 / 0` numbers for IP-based or unlimited accounts. |
| `LIMIT-04` | No regeneration rate or countdown anywhere. | `ImageLimitFeature`, `SettingFeature`, `ReadingFeature` | No timer, no rate text, no background polling of `home.php`. |
| `LIMIT-05` | Account-based user can Reset after confirmation stating GP cost (re-read right before confirm) and Credit conversion notice when GP is short; GP never spent from retry or automated paths. | `ImageLimitFeature`, `ImageLimitClient`, `NetworkingFeature` | Re-fetch `home.php` (and `exchange.php` if needed) immediately on Reset tap before presenting `.confirmationDialog`; single-attempt POST (`attempts: 1`); spend reachable only from destructive confirm button. |
| `LIMIT-06` | IP-based user can use 24-hour Unlock after the same confirmation. | `ImageLimitFeature`, `ImageLimitClient`, `NetworkingFeature` | Same pre-confirm live cost re-read, Credit conversion notice, `attempts: 1` POST, and response verification. |
| `LIMIT-07` | Insufficient GP + Credits disables purchase with reason; failed purchase leaves balances unchanged and shows site reason. | `ImageLimitFeature`, `ParserFeature`, `NetworkingFeature` | Compute affordability against typed GP + convertible Credits (and respect site disabled flags if present); never optimistically decrement balances; parse site error/refusal message verbatim (bounded/sanitized) or fall back to `AppError`. |
| `LIMIT-08` | Refresh when row appears and after purchase; failed fetch shows error row with retry, never zeros. | `AccountSettingReducer`, `SettingReducer`, `ImageLimitFeature` | Trigger fetch on `AccountSettingReducer.onPresented` (and macOS `selectMacScreen(.account)`) + post-purchase; distinguish `.loading`, `.loaded`, and `.failed` (showing Error row + Retry, never `0`). |
| `LIMIT-09` | Reader limit error offers Reset or Unlock when signed in and mode allows; page reloads once after purchase. | `ReadingFeature`, `ImageLimitFeature`, `ImageClient` | Surface `.imageLimitReached` in `ImageContainer`; embed `ImageLimitReducer`; after purchase success, reload only that failed page once (never `reloadAllWebImages`, never auto-retry loop). |
| `LIMIT-10` | Detect `509s.gif` alongside `509.gif` in reader, downloader, and page detection. | `AppModels`, `ImageClient`, `DownloadClient`, `ParserFeature`, `NetworkingFeature` | Centralize fingerprints (`28,658` / `1,009`) and URL suffixes (`509.gif`, `509s.gif` on `ehgt.org/g/` and `exhentai.org/img/`) in `ImagePlaceholderFingerprint`. |
| `LIMIT-11` | Row is absent when signed out. | `AccountSettingView`, `AccountSettingReducer`, `ImageLimitFeature` | Gate section/row visibility and initial fetch on `@SharedReader(.didLogin)` / `cookieClient.didLogin`; signed-out users trigger zero `home.php` / `exchange.php` requests. |

---

## 2. Current Codebase Audit & Gaps

### 2.1 `SettingFeature` (`AccountSettingReducer`, `AccountSettingView`, `SettingReducer`)

Inspected files:
- `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift`
- `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`
- `AppPackage/Sources/SettingFeature/SettingView.swift`
- `AppPackage/Sources/SettingFeature/SettingPath.swift`

Key observations:
- **Account screen structure (`AccountSettingView.swift:24-67`):** `Form` with 3 sections today:
  1. Website segmented picker (menu picker on macOS) + `AccountSection` (signed out: `Log In`; signed in: `Log Out`, `My Tags`, `<Host> Settings`, `Show New Dawn Greeting`).
  2. Local blocking section: `BlockedUsersRow`, `FilterRulesRow` (shown signed in and signed out).
  3. `CookieSection` (`E-Hentai` and `ExHentai` `CookieRow`s + `Copy Cookies`).
- **Where the Image Limit section belongs (`LIMIT-01`, `LIMIT-02`, `LIMIT-11`):** Placed as its own `Section` in `AccountSettingView`'s `Form` when `didLogin == true` (e.g., directly below the Website/Account section and above Blocked Users/Filter Rules, or inside its own named section - exact placement to be locked by the design pass). Completely absent from the `Form` when `didLogin == false` (`LIMIT-11`).
- **Appear lifecycle on all platforms (`LIMIT-08`):**
  - On iOS, iPadOS, and visionOS, `SettingReducer.present(_:_:)` (`SettingReducer+Body.swift:326-331`) sends `SettingPath.State.account(.init()).onPresentedAction` -> `.account(.onPresented)` when Account is pushed.
  - On macOS, `SettingView` renders `AccountSettingView(store: store.scope(\.macAccount, action: \.macAccount))` directly in the Settings `NavigationSplitView` detail column. `SettingReducer` triggers `.macAccount(.onPresented)` inside `loadUserSettingsDone` (`SettingReducer+Body.swift:124-127`, when `selectedMacScreen` defaults to `.account`) and `selectMacScreen(.account)` (`SettingReducer+Body.swift:395-404`).
  - **Gap:** When Settings is already open on `.account` on macOS and the user signs in via the standalone Login window (`standaloneLogin(.presented(.loginDone))` at `SettingReducer+Body.swift:315-321`), `SettingReducer` currently sends `.macAccount(.loadCookies)` only - it must also refresh Account's image limit status when `didLogin` becomes `true`. Similarly on iOS/iPadOS/visionOS, `AccountSettingReducer` stays on the `NavigationStack` while `LoginView` is pushed and popped (`SettingReducer+Body.swift:287-297`); observing `cookieClient.cookiesDidChange()` (or a `didLogin` transition from `false` -> `true`) ensures returning from Login immediately triggers the image limit fetch without waiting for a re-push!
- **Logout cleanup (`SettingReducer+Body.swift:373-384`):** `handleLogout` clears `user`, `favoriteMarks`, `siteProfileCopy`, cookies, and cached images. When logging out on macOS (where `macAccount` stays mounted), `AccountSettingReducer` must also reset its image limit state to initial/idle and cancel any in-flight `home.php`/`exchange.php` fetch.

### 2.2 `ReadingFeature` & `ImageClient`

Inspected files:
- `AppPackage/Sources/ReadingFeature/ReadingReducer.swift`
- `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift`
- `AppPackage/Sources/ReadingReducer+ImageFetch.swift`
- `AppPackage/Sources/ReadingFeature/ReadingView.swift`
- `AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift`
- `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`
- `AppPackage/Sources/ReadingFeature/Support/UnloadedPage.swift`
- `AppPackage/Sources/ImageClient/ImageClient.swift`

Key findings:
1. **Swallowed `.imageLimitReached` error in `ImageClient`:**
   - `ImageClient.readerImageData` (`ImageClient.swift:163-208`) checks `if let placeholder = ImagePlaceholderFingerprint.match(data) { throw placeholder.error }`, throwing `AppError.imageLimitReached` for `509.gif`.
   - `ImageClient.fetchReaderImageAsset` (`ImageClient.swift:150-161`) catches all errors and returns `nil`.
   - `ByteRoutedReaderImage.load()` (`ReadingViewComponents.swift:592-615`) calls `fetchReaderImageAsset`, receives `nil`, and calls `onFailed()`, which emits `ReadingReducer.Action.onWebImageFailed(page)`, unconditionally setting `state.imageURLLoadingStates[page] = .failed(.webImageFailed)` (`ReadingReducer+Body.swift:189`).
   - Result: Even though `ReadingReducer.State.imageURLLoadingStates` is `[Int: LoadingState]` (which carries `AppError`), a `509.gif` downloaded from a CDN URL is *always* misclassified as `.webImageFailed` in the reader UI!
   - **Fix:** Add a Result-returning or typed-throwing reader load method on `ImageClient` (e.g., `fetchReaderImageAssetResult(url:onProgress:) async -> Result<ImageAsset, AppError>` alongside keeping `fetchReaderImageAsset` if tests/callers still use it, or migrating `ByteRoutedReaderImage` to pass the `AppError` through `onFailed(AppError)`). Note: any error other than `.imageLimitReached` (or specific `AppError` mapping) preserves `.webImageFailed` behavior where existing `ReadingFeature` tests/UI expect `.webImageFailed`, while `.imageLimitReached` (and `.loginRequired` if desired, or explicitly `.imageLimitReached`) propagates verbatim as `.failed(.imageLimitReached)`.
2. **No `.imageLimitReached` UI in `ImageContainer`:**
   - `ImageContainer` (`ReadingViewComponents.swift:447-517`) renders `UnloadedPage` with only the page number and a reload `Button` whenever `loadingState != .idle` (and `ProgressView` when `.loading`), identically on iOS/iPadOS/visionOS and `#if os(macOS)`.
   - Also check `ImageContainer.reloadImage()` (`ReadingViewComponents.swift:519-526`):
     ```swift
     private func reloadImage() {
         if let error = loadingState.failed {
             if case .webImageFailed = error {
                 loadRetryAction(index)
             } else {
                 refetchAction(index)
             }
         }
     }
     ```
     Notice that when `error == .imageLimitReached`, tapping Retry today calls `refetchAction(index)` (`GalleryNormalImageURLRefetchRequest`, which retries up to 4 times and hits the site repeatedly - dangerous on a limit condition!). Under `LIMIT-09`, when a page hits `.imageLimitReached`, the view should display the image-limit error state with Reset / 24-hour Unlock (when signed in and mode allows) instead of triggering blind 4-attempt URL refetches, and after a successful purchase it reloads that page **once**.
3. **What "reload the page once after a purchase" (`LIMIT-09`) must handle:**
   - Case A: `state.imageURLs[page]` is `nil` (because `ThumbnailURLsRequest`, `GalleryNormalImageURLsRequest`, or `GalleryMPVImageURLRequest` failed with `.imageLimitReached` at page-detection time). Single reload clears `imageURLLoadingStates[page] = .idle` and dispatches `.fetchImageURLs(page)`.
   - Case B: `state.imageURLs[page]` is a `509.gif` or `509s.gif` URL (if cached or stored before detection). Because re-downloading a `509.gif` URL will always return `509.gif`, single reload must clear that `509` URL from `state.imageURLs[page]` (or mark `refetchImageURLs(page)` once, with `attempts: 1`, never 4 retries!). Better yet, page detection (`Parser+Image` / `GalleryMPVImageURLRequest`) rejects `509.gif` / `509s.gif` URLs upfront so `state.imageURLs[page]` never stores a `509` URL in the first place (see Section 2.4)!
   - Case C: `state.imageURLs[page]` is a real CDN image URL (`.../h/.../image.jpg`) whose body returned `509.gif` / `509s.gif` bytes while limited. `ImageClient.readerImageData` never caches placeholder bytes (`ImageClient.swift:194-196`). So after Reset/Unlock, clearing `imageURLLoadingStates[page] = .idle` and changing a per-page `reloadToken` (or calling `.onWebImageRetry(page)` with a per-page reload trigger on `ByteRoutedReaderImage`'s `.task(id:)`) causes `ByteRoutedReaderImage` to re-run `load()` **exactly once**! (Note: currently `ByteRoutedReaderImage` keys `.task(id: url)`. If `url` did not change, merely flipping `loadingState` from `.failed(.imageLimitReached)` back to `.idle` works *only* because `ImageContainer` swaps between the `UnloadedPage` error branch and `image(url: imageURL)` branch! Still, passing an explicit per-page reload ID or resetting `imageURLLoadingStates[page] = .idle` makes the single reload deterministic and testable.)
   - **Important (`LIMIT-09` & `PITFALLS.md` Pitfall 5):** Do NOT call `.reloadAllWebImages` after a purchase (that clears all pages and triggers reloads across the visible window, risking extra 50-hit reload charges). Reload only the specific page(s) currently showing the limit error or the targeted page! Also check dual-page spread mode on iPad/macOS: if both visible pages in a spread show `.imageLimitReached`, decide whether purchasing from one page reloads just that page (`"the page reloads once after a purchase"`, `LIMIT-09`) or also clears other `.failed(.imageLimitReached)` pages without triggering background fetches until visible. Reloading the tapped/active page (and resetting any other `.failed(.imageLimitReached)` states to `.idle` only if visible or keeping it strictly to the triggered page) should be explicitly specified in `ReadingReducer`.
4. **Error deduplication (`signalsErrors`):**
   - `ReadingReducer+Body.swift:69` runs `.signalsErrors(of: \.imageURLLoadingStates, on: .reading, oncePerKindIn: \.surfacedErrorKinds)`. Surfacing `.failed(.imageLimitReached)` works with this telemetry pipeline cleanly (one anonymized `.imageLimitReached` signal per session, zero GP/balance metadata).

### 2.3 `DownloadClient` & `DownloadsFeature`

Inspected files:
- `AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidation.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidationHelpers.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Cache.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+PageDownload.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+PageDownloadHelpers.swift`
- `AppPackage/Sources/AppModels/Download/DownloadFailure.swift`
- `AppPackage/Tests/DownloadsFeatureTests/DownloadImageParsingTests.swift`

Key findings:
- `DownloadClient+Manager.swift:84-87` defines:
  ```swift
  public static let imageLimitReachedImageURLSuffixes = [
      "exhentai.org/img/509.gif",
      "ehgt.org/g/509.gif"
  ]
  ```
- `DownloadClient+ResponseValidationHelpers.swift:127-159` (`isImageLimitReachedResponse`): checks `Self.imageLimitReachedImageURLSuffixes`, then checks `guard byteCount == ImagePlaceholderFingerprint.imageLimitReachedByteCount`, then calls `isImageLimitReachedAssetData(data)` (`ImagePlaceholderFingerprint.match(data) == .imageLimitReached`).
- `DownloadClient+ResponseValidation.swift:285-299` (`loadPlaceholderDataIfNeeded`): checks `byteCount == ImagePlaceholderFingerprint.loginRequiredByteCount || byteCount == ImagePlaceholderFingerprint.imageLimitReachedByteCount` before reading file bytes for fingerprint verification!
- `DownloadClient+Cache.swift:125-149` (`detectCachedAssetError`): calls `isImageLimitReachedAssetData(data)` (`ImagePlaceholderFingerprint.match(data) == .imageLimitReached`).
- `DownloadClient+PageDownload.swift:340-352` (`isFatalAccountAppError`): `.imageLimitReached` is fatal, cancels remaining tasks in the gallery's batch, and records `DownloadFailure(code: .imageLimitReached, message: error.alertText)`.
- `DownloadClient+PageDownloadHelpers.swift:38-40`: `AppError.imageLimitReached.isRetryable` is `false` (`AppError.swift:56`), so `downloadPage` never auto-retries `.imageLimitReached` even when `autoRetryFailedPages` is enabled.
- **Note on Downloads scope:** `LIMIT-01`..`LIMIT-11` do NOT ask for a Reset/Unlock purchase button inside `DownloadsView`; `LIMIT-09` specifies Reset/Unlock on the reader error and `LIMIT-10` specifies `509s.gif` detection in the reader, the downloader, and page detection. Fixing `DownloadClient` to detect `509s.gif` alongside `509.gif` automatically routes `509s.gif` downloads through `isFatalAccountAppError(.imageLimitReached)` and `DownloadFailureCode.imageLimitReached`.

### 2.4 `ParserFeature`, `NetworkingFeature`, and `AppModels`

Inspected files:
- `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`
- `AppPackage/Sources/AppModels/Persistent/User.swift`
- `AppPackage/Sources/AppModels/Support/AppError.swift`
- `AppPackage/Sources/AppModels/Utilities/URLUtil.swift`
- `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift`
- `AppPackage/Sources/AppTools/Defaults.swift`
- `AppPackage/Sources/ParserFeature/Parser+User.swift`
- `AppPackage/Sources/ParserFeature/Parser+ResponseError.swift`
- `AppPackage/Sources/ParserFeature/Parser+Image.swift`
- `AppPackage/Sources/NetworkingFeature/Request.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Image.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Detail.swift`

Key findings:
1. **`home.php` and `exchange.php` URLs do not exist yet in `Defaults.URL` / `URLUtil`.**
   - `Defaults.URL` (`AppModels/Utilities/Defaults+Runtime.swift`) needs `home(host: GalleryHost)` (`host.url.appending(path: "home.php")`) and `exchange(host: GalleryHost)` (`host.url.appending(path: "exchange.php")`) - or `ehentai` equivalents if `home.php` / `exchange.php` are queried on the active `GalleryHost` (note: verify during signed-in capture whether `exhentai.org/home.php` and `exhentai.org/exchange.php` behave identically to `e-hentai.org/home.php` and `e-hentai.org/exchange.php`, or if `exchange.php` lives only on `e-hentai.org`).
2. **Existing GP / Credits parsing is archive-only and string-typed.**
   - `Parser.parseCurrentFunds(doc:)` (`Parser+User.swift:32-55`) scrapes `<p>` text on `galleryarchiver.php` looking for `"GP"`, `"[?]"`, `"Credits"`, stripping commas into raw `(galleryPoints: String, credits: String)`.
   - `User.galleryPoints: String?` and `User.credits: String?` (`AppModels/Persistent/User.swift:40-41`) hold those strings in `@Shared(.user)` for `ArchivesView`.
   - `exchange.php` shows GP in `kGP` (e.g., `"12.345 kGP"` or `"1,234 kGP"`) and Credits, whereas `home.php` shows reset costs in `GP` (e.g., `"5,000 GP"` or similar - verify exact markup in signed-in capture). Using raw `String`s or conflating `kGP` with `GP` would be off by 1,000x (`PITFALLS.md` Pitfall 5).
3. **Page detection gaps for `509.gif` and `509s.gif` (`LIMIT-10`):**
   - `Parser.parseResponseError(doc:)` (`Parser+ResponseError.swift:11-20`) explicitly checks `//img[contains(@src, 'kokomade.jpg')]` -> `.loginRequired`, and `parseResponseError(content:)` checks `"you have exceeded your image viewing limits"` and `"you have reached the image limit, and do not have sufficient gp to buy a download quota"` -> `.imageLimitReached`.
   - Neither `Parser.parseGalleryNormalImageURL(doc:index:)` (`Parser+Image.swift:26-49`) nor `GalleryMPVImageURLRequest` (`Request+Image.swift:257-357`) checks whether the parsed `imageURL` is `509.gif` or `509s.gif`. If the site serves `<div id="i3"><img id="img" src="https://ehgt.org/g/509.gif">` (or `509s.gif`, or `exhentai.org/img/509.gif` / `509s.gif`) or MPV `imagedispatch` JSON returns `"i": ".../509.gif"` / `509s.gif`, page detection currently treats it as a normal page image URL!
   - Also check `Parser.parseResponseError(doc:)` / `parseResponseError(content:)`: none of the 25 list/detail HTML fixtures in `TestingSupport/Resources/Parser/` contain `509.gif` or `509s.gif`. Adding `ImagePlaceholderFingerprint.isImageLimitReachedURL(_:)` checks in `Parser.parseGalleryNormalImageURL`, `GalleryMPVImageURLRequest`, and `Parser.parseResponseError(doc:)` (e.g., `//img` `src` matching `imageLimitReachedURLSuffixes`, or `//div[@id='i3']//img`) closes all page-detection entry points.
   - Also verify during signed-in/live check whether gallery thumbnail/preview sprites or `GalleryCover` / `PreviewsView` can receive `509s.gif`, and whether `Parser+Detail.swift` / `Parser+Preview.swift` can detect `509s.gif` URLs if present in `background:url(...)` styles.

---

## 3. Architecture & Module Design

### 3.1 Module Graph (Zero Dependency Cycles)

Following `.planning/research/ARCHITECTURE.md`:

```
AppModels (ImagePlaceholderFingerprint + ImageLimit models + Defaults.URL)
   ↑
ParserFeature (Parser+ImageLimit.swift, Parser+Image.swift, Parser+ResponseError.swift)
   ↑
NetworkingFeature (Request+ImageLimit.swift, Request+Image.swift)
   ↑
ImageLimitClient (@Dependency client: live / noop / unimplemented / failing)
   ↑
ImageLimitFeature (ImageLimitReducer + Account section rows + Reader limit banner/controls + confirmation dialog)
   ↑                      ↑
SettingFeature         ReadingFeature
(AccountSetting)       (ImageContainer / ReadingReducer)
```

Why this separation is required:
- `SettingFeature` already imports `GalleryFeature` and `ReadingSettingFeature`; `ReadingFeature` cannot import `SettingFeature` without creating a heavy dependency chain and potential cycle.
- Every new module in `AppPackage/Package.swift` MUST include:
  - A `.swiftlint.yml` at `AppPackage/Sources/<Module>/.swiftlint.yml` containing `parent_config: ../../../.swiftlint.yml` (enforced by `Scripts/lint/check_repo.py`).
  - Shared `swiftSettings` (`ExistentialAny`, `InternalImportsByDefault`, `MemberImportVisibility`, etc.).
  - Mirrored test target(s) in `AppPackage/Tests/<Module>Tests/` linked with `.testNetworkGuard` via `PackageDescription.Target.testTarget(module:)`.
  - No `UIKit` / `AppKit` imports or types in any shared file (`uikit_boundary` SwiftLint rule & `Scripts/lint/public_api_check.py`).

### 3.2 `AppModels`: Fingerprints, Typed GP Units & Quota Models

#### A. Centralized `ImagePlaceholderFingerprint` (`LIMIT-10`)
Extend `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`:
- Keep `case loginRequired` and `case imageLimitReached` (so all existing callers comparing `== .imageLimitReached` continue working cleanly, or expose a `PlaceholderVariant` if tests want to inspect `509` vs `509s`).
- Replace single-constant `imageLimitReachedByteCount` / `imageLimitReachedSHA1` with collection-backed matching + helper APIs used by `ImageClient`, `DownloadClient`, and `ParserFeature`:
  - `509.gif`: `byteCount: 28_658`, `sha1: "f54b887b017694dc25eb1a1404f71981885f8ed9"`
  - `509s.gif`: `byteCount: 1_009`, `sha1: "6a0379fb64e30cc810f1ef368f586d714beddb04"`
  - `imageLimitReachedURLSuffixes`:
    - `"exhentai.org/img/509.gif"`
    - `"ehgt.org/g/509.gif"`
    - `"exhentai.org/img/509s.gif"`
    - `"ehgt.org/g/509s.gif"`
  - `public static func isImageLimitReachedURL(_ url: URL) -> Bool`: case-insensitive suffix match against `imageLimitReachedURLSuffixes` (ignoring query string / fragment via `url.path` or `absoluteString` suffix after stripping query/fragment).
  - `public static func matchesCandidateByteCount(_ byteCount: Int) -> Bool`: checks `loginRequiredByteCount` (`144_844`) and all `imageLimitReached` byte counts (`28_658`, `1_009`).
- Update `DownloadClient+Manager.swift`, `DownloadClient+ResponseValidationHelpers.swift`, and `DownloadClient+ResponseValidation.swift` to read exclusively from `ImagePlaceholderFingerprint` instead of duplicating constants.

#### B. Typed GP / Credits & Quota Models (`LIMIT-01`..`LIMIT-07`)
Create `AppPackage/Sources/AppModels/Support/ImageLimit.swift`:
- **Typed currency/point value (`GalleryPointsAmount` or integer GP + parser):**
  - Store GP internally as integer GP (`Int`, e.g., `12.345 kGP` = `12_345` GP; `1.5 kGP` = `1_500` GP; `5,000 GP` = `5_000` GP) using exact decimal string multiplication by 1,000 for `kGP` (never `Double` floating-point arithmetic, avoiding rounding drift).
  - Parse both `"12,345 GP"` / `"12345"` (GP) and `"12.345 kGP"` / `"12,345.6 kGP"` (`kGP`).
  - Store Credits as integer `Int`.
- **`ImageLimitStatus` (Equatable, Sendable):**
  - `mode: ImageLimitMode`:
    - `.accountBased(used: Int, limit: Int, resetAction: ImageLimitPurchaseOffer?)`
    - `.ipBased(isRestricted: Bool, unlockAction: ImageLimitPurchaseOffer?)`
    - `.unlimited`
  - `balances: ImageLimitBalances?`:
    - `galleryPoints: Int`
    - `credits: Int`
    - `exchangeRate: Int?` (if `exchange.php` / `home.php` reports the GP-per-Credit or Credit conversion rule; needed to compute `LIMIT-07` affordability accurately when `GP < costGP`!)
- **`ImageLimitPurchaseOffer` (Equatable, Sendable):**
  - `kind: Kind` (`.resetLimit`, `.unlock24Hours`)
  - `costGP: Int`
  - `canAffordWithGPOnly: Bool` (or computed `balances.galleryPoints >= costGP`)
  - `isAffordable: Bool` (can cover `costGP` with GP + convertible Credits, AND site form did not mark the action unavailable/disabled; if unaffordable, carry `insufficiencyReason` or expose via UI state)
  - `formActionFields: [String: String]` or typed action payload parsed from the `home.php` form so the POST matches live site inputs (`LIMIT-05`, `LIMIT-06`).
- **Clamping helper on `ImageLimitMode`:**
  - `progressFraction: Double?`: returns `nil` unless `.accountBased(used, limit, _)`. If `limit <= 0`, clamp safely to `used > 0 ? 1.0 : 0.0`; otherwise `min(max(Double(used) / Double(limit), 0.0), 1.0)`.
  - `isOverLimit: Bool`: `used > limit` (drives accessible non-color indicator alongside text & bar).

### 3.3 `NetworkingFeature` & `ParserFeature`

#### Verified Live Markup Contract (`home.php` & `exchange.php?t=gp`)

Structural capture of live signed-in pages verified the following exact HTML contract (with synthetic values shown):

1. **`home.php` (`Image Limits` box):**
   - `<h2>Image Limits</h2>` is followed immediately by `<div class="homebox">` containing:
     - `<p>You are currently at <strong>1,234</strong> towards your account limit of <strong>5,000</strong>.</p>`
     - `<p>You can reset your image quota by spending <strong>1,234</strong> GP.</p>`
     - `<form action="" method="post"><p><input type="submit" name="reset_imagelimit" value="Reset Quota" style="width:120px"></p></form>` (when cost is `0` or unavailable, the `<input>` carries `disabled="disabled"`).
   - Reset POST payload: `reset_imagelimit=Reset+Quota` (`application/x-www-form-urlencoded`).
   - `home.php` does not display `GP` or `Credits` balances in the Image Limits box; those are fetched from `exchange.php?t=gp`.

2. **`exchange.php?t=gp` (The GP Exchange):**
   - URL: `https://e-hentai.org/exchange.php?t=gp` (and check `exhentai.org` parity during capture).
   - Inside `<div class="outer">`, the two market summary blocks (`Last 8 Hours (Credits per 1000 GP)` and `Last 24 Hours (Credits per 1000 GP)`) expose `<strong>High</strong>: {high} Credits`, `<strong>Low</strong>: {low} Credits`, `<strong>Avg</strong>: {avg} Credits`, and `<strong>Vol</strong>: {vol} kGP` (e.g., `Avg: 200 Credits` per `1000 GP`), which can inform Credit-to-GP shortfall affordability checks (`LIMIT-07`).
   - Inside the balance `<div class="outer">`, two `<div style="margin-top:5px; font-weight:bold">` rows appear:
     - Under `<h2>Buy GP</h2>`: `Available: 42,000 Credits`
     - Under `<h2>Sell GP</h2>`: `Available: 125 kGP` (`1 kGP = 1,000 GP`; convert integer/decimal `kGP` to `GP` via exact decimal scaling by `1,000`).

#### `Parser+ImageLimit.swift` (`ParserFeature`)
Uses `Kanna` (existing dependency, no second HTML parser):
1. `parseImageLimitsHome(doc: any HTMLDocument) throws -> ImageLimitHomeSnapshot`:
   - Checks `Parser.parseResponseError(doc: doc)` first; rejects login walls (`kokomade`, `bounce_login.php` without home markup) -> `.loginRequired` and IP bans -> `.ipBanned`.
   - Verifies the document is actually `home.php` (presence of `<h2>Image Limits</h2>` / `<div class="homebox">`), throwing `.parseFailed` if a 2xx page is the wrong page (`REQUIREMENTS.md` rule: "a 2xx answer with the wrong page counts as a failure").
   - Extracts:
     - Mode: account-based (`used` / `limit` integers from `<strong>` tags inside the `Image Limits` `<div class="homebox">`, parsing comma-separated numbers), IP-based unrestricted, IP-based restricted, or unlimited/donator.
     - Reset / Unlock form (`name="reset_imagelimit"`, `value`, `disabled` attribute, and GP cost from the `"spending <strong>...</strong> GP"` paragraph; plus IP-based unlock form fields once captured).
     - Any site error/notice banner returned after a Reset/Unlock POST (e.g. insufficient funds / cooldown / refusal text) so failed purchases surface the site's reason (`LIMIT-07`).
2. `parseExchangeBalances(doc: any HTMLDocument) throws -> ImageLimitBalances`:
   - Verifies the document is `exchange.php?t=gp` (presence of `Buy GP` / `Sell GP` inside `<div class="outer">`).
   - Parses `Available: {credits} Credits` under `<h2>Buy GP</h2>` -> `Int` Credits, `Available: {kgp} kGP` under `<h2>Sell GP</h2>` -> `Int` GP (`kGP * 1,000`), plus optional `Last 24 Hours` `High` / `Avg` Credits per `1000 GP` rate (`LIMIT-02`, `LIMIT-07`).
   - Throws `.parseFailed` on unexpected HTML.

#### `Request+ImageLimit.swift` (`NetworkingFeature`)
- `ImageLimitsHomeRequest` (`GET <host>/home.php`):
  - Idempotent read (`fetch` default retries allowed, `requireSuccessStatus(response)`), parses via `Parser.parseImageLimitsHome`.
- `ExchangeBalancesRequest` (`GET <host>/exchange.php?t=gp`):
  - Idempotent read (`requireSuccessStatus(response)`), parses via `Parser.parseExchangeBalances`. (Note: verify whether `exchange.php?t=gp` is served on `exhentai.org` or only `e-hentai.org`.)
- `ImageLimitPurchaseRequest` (`POST <host>/home.php`):
  - **CRITICAL (`LIMIT-05`, `LIMIT-06`, Pitfall 1 & Pitfall 5):**
    - Submits `reset_imagelimit=Reset+Quota` (or the captured IP-unlock field) with `attempts: 1` (`fetch(request, in: urlSession, attempts: 1)`). Never retry a GP-spending POST!
    - MUST call `try requireSuccessStatus(response)`.
    - MUST parse the returned HTML (`Parser.parseImageLimitsHome` or refusal message check) to verify the purchase actually returned the `home.php` page and detect any site refusal message (throwing a typed error carrying the site's reason if the purchase failed on a 2xx response).

#### Host Selection (`e-hentai.org` vs `exhentai.org`)
- As noted in `.planning/research/FEATURES.md`: E-Hentai image limits, GP, and Credits are account-wide across E-Hentai and ExHentai.
- Query `state.setting.galleryHost` (or `ehentai` fallback if `exchange.php` is E-Hentai-only - **must be verified in the signed-in capture plan**, Section 5). Querying one host per fetch (not duplicating per host) satisfies `LIMIT-02`/`LIMIT-08` cleanly.

### 3.4 `ImageLimitClient` & `ImageLimitFeature`

#### `ImageLimitClient`
Dependency struct (`@Dependency(\.imageLimitClient)`) with:
- `fetchStatus: @Sendable (GalleryHost) async throws(AppError) -> ImageLimitStatus`
  - Fetches `home.php` and `exchange.php` (in parallel via `async let` if both are separate requests, or single `home.php` if `home.php` carries balances + separate `exchange.php` for exact `kGP`/Credits/rate).
- `fetchPurchaseCost: @Sendable (GalleryHost, ImageLimitPurchaseOffer.Kind) async throws(AppError) -> ImageLimitPurchaseQuote`
  - Performs a fresh read immediately before presenting the confirmation dialog (`LIMIT-05`: "The cost is re-read from the site just before the confirmation"). Returns updated `ImageLimitStatus` + verified `costGP` + affordability + form payload.
- `purchaseResetOrUnlock: @Sendable (GalleryHost, ImageLimitPurchaseQuote) async throws(ImageLimitPurchaseError) -> ImageLimitStatus` (or `AppError` carrying site refusal reason)
  - Executes the single-attempt POST (`attempts: 1`) and returns the refreshed `ImageLimitStatus` parsed from the response (or re-fetches if needed, without ever repeating the POST).
- Standard `.liveValue`, `.previewValue` (`.noop`), `.testValue` (`.unimplemented`).

#### `ImageLimitFeature` (`ImageLimitReducer`)
Shared TCA reducer embedded via `Scope` in both `AccountSettingReducer` and `ReadingReducer`:
- **State (`ImageLimitReducer.State`):**
  - `loadState: LoadState` (`.idle`, `.loading`, `.loaded(ImageLimitStatus)`, `.failed(AppError)`)
    - Note (`LIMIT-08`): Keep `.failed` distinct from `.loaded` with zero fallback. If an initial load fails, show Error + Retry (never zeros). If a post-appear refresh fails while previous status existed, decide in UI-SPEC whether to show Error row or preserve status with error banner/retry; on initial/failed fetch, Error row with Retry is mandatory.
  - `isPreparingPurchase: Bool` (true while re-reading cost right before confirmation)
  - `isPurchasing: Bool` (true while single-attempt POST is in flight; disables duplicate taps)
  - `@Presents var confirmationDialog: ConfirmationDialogState<Dialog>?`
  - `@Presents var toast: AppAlertState<Never>?` (or delegate failure/success to parent toast so Reader and Account share consistent toast presentation - Note: `AccountSettingReducer` and `ReadingReducer` both already own `@Presents var toast: AppAlertState<Never>?`, so emitting `.delegate(.purchaseSucceeded(ImageLimitPurchaseOffer.Kind))` / `.delegate(.purchaseFailed(reason:))` lets the host own the toast cleanly while `ImageLimitReducer` owns the confirmation dialog!)
- **Strict Spend Safety Contract (`LIMIT-05`, `LIMIT-06`, `LIMIT-07`, Pitfall 5):**
  1. Tapping `Reset` or `24-hour Unlock` dispatches `.purchaseButtonTapped` -> sets `isPreparingPurchase = true` -> calls `imageLimitClient.fetchPurchaseCost(host, kind)`.
  2. When `.fetchPurchaseCostDone(.success(quote))` arrives:
     - Updates `status = quote.status`.
     - If `!quote.offer.isAffordable`, does NOT show a spend dialog (updates UI disabled state / shows insufficient-funds reason).
     - Otherwise, builds `ConfirmationDialogState` with:
       - Exact GP cost formatted in GP (e.g., `5,000 GP` or `20,000 GP`).
       - Explicit Credit conversion notice when GP is short (or always in the confirmation text per `LIMIT-05`: "shows the cost in GP and says Credits may be converted when GP is short").
       - Destructive confirm button (`ButtonState(role: .destructive, action: .confirmPurchase(quote))`) and Cancel button (`ButtonState(role: .cancel)`).
  3. **ONLY `.confirmationDialog(.presented(.confirmPurchase(let quote)))` can invoke `imageLimitClient.purchaseResetOrUnlock`.** There is no public action that spends GP directly without passing through the presented confirmation dialog.
  4. On `.purchaseDone(.success(updatedStatus))`: updates `loadState = .loaded(updatedStatus)` (`LIMIT-08` refresh after purchase), sets `isPurchasing = false`, emits `.delegate(.purchaseSucceeded)`.
  5. On `.purchaseDone(.failure(error))`: **leaves existing `balances` and `used/limit` completely unchanged** (`LIMIT-07`), sets `isPurchasing = false`, surfaces the site's reason (via delegate toast / alert).

### 3.5 Integration Points

#### A. `SettingFeature` (`AccountSettingReducer` + `AccountSettingView` + `SettingReducer`)
- `AccountSettingReducer.State` embeds `public var imageLimit = ImageLimitReducer.State()`.
- `AccountSettingReducer.Action` adds `case imageLimit(ImageLimitReducer.Action)`.
- On `.onPresented`: if `cookieClient.didLogin`, send `.imageLimit(.refresh)`.
- On `cookiesDidChange()` (`loadCookies`): detect `didLogin` state changes:
  - Signed out -> signed in: send `.imageLimit(.refresh)` so returning from Login loads the section automatically.
  - Signed in -> signed out: send `.imageLimit(.resetForSignedOut)`.
- On `galleryHostChanged`: if `didLogin`, optionally refresh `imageLimit` (or keep active host in sync).
- Forward `ImageLimitReducer` failure/success delegates to `AccountSettingReducer.State.toast` (with `ErrorInfo` support) and optionally sync integer GP/Credits into `@Shared(.user)` if appropriate (keeping `ArchivesView`'s string expectation intact, i.e., `String(balances.galleryPoints)` without commas, matching `Parser.parseCurrentFunds`!).
- Attach `.confirmationDialog` directly to the Reset / 24-hour Unlock `Button` inside the Account `Form` section (`AGENTS.md`: confirmation dialog placement on stable action source, never on the whole `Form`!).

#### B. `ReadingFeature` (`ReadingReducer` + `ReadingViewComponents` + `ReadingView`)
- `ReadingReducer.State` embeds `var imageLimit = ImageLimitReducer.State()`.
- **Image load failure propagation:**
  - `ImageClient` exposes `fetchReaderImageAssetResult(url:onProgress:) async -> Result<ImageAsset, AppError>`.
  - `ByteRoutedReaderImage` passes `AppError` to `onFailed: (AppError) -> Void` -> `ReadingReducer.Action.onWebImageFailed(page, error)`.
  - In `ReadingReducer+Body.swift`:
    - When `error == .imageLimitReached`, set `state.imageURLLoadingStates[page] = .failed(.imageLimitReached)`.
    - For other errors, preserve existing `.failed(.webImageFailed)` behavior.
  - In `ReadingReducer+Body.swift`, when `.imageLimit(.refreshIfNeeded)` runs (on first `.imageLimitReached` error while `cookieClient.didLogin` is true, or lazily on `ImageContainer` appear for `.failed(.imageLimitReached)`): fetch `ImageLimitStatus` once (NEVER spending GP!) so the reader limit error view knows whether the account mode allows Reset or 24-hour Unlock, or is unlimited/disabled/signed-out (`LIMIT-09`).
- **Single-page reload after purchase (`LIMIT-09`):**
  - Record `targetPage: Int` when the user taps Reset / Unlock from page `N`'s limit error (in `ReadingReducer`, e.g., `pendingLimitReloadPage: Int?`).
  - When `.imageLimit(.delegate(.purchaseSucceeded))` fires:
    - Clear `pendingLimitReloadPage` and reload **only that page once**:
      - If `state.imageURLs[page] == nil` or `ImagePlaceholderFingerprint.isImageLimitReachedURL(url)` -> clear URL if 509 and send `.fetchImageURLs(page)` (with `imageURLLoadingStates[page] = .idle`).
      - Else (`state.imageURLs[page]` is a real CDN image URL) -> set `state.imageURLLoadingStates[page] = .idle` and increment a per-page `reloadTriggers[page]` (or reset `ImageContainer` view state cleanly so `ByteRoutedReaderImage.load()` executes once).
    - Never loop or auto-retry if the single reload still hits `.imageLimitReached`.
- **Confirmation dialog stability in Reader (`AGENTS.md` rule):**
  - Attach `.confirmationDialog` on the Reset / 24-hour Unlock `Button` inside the limit error view (or a stable non-scrolling anchor if the page can scroll while the dialog is open; note `AdvancedList` keeps rendered cells alive in the viewport, and `HorizontalPager` keeps the current page visible). Verify on iPad popover presentation that the dialog anchor stays stable and does not dismiss unexpectedly.

---

## 4. Platform Boundaries (iOS / iPadOS / macOS / visionOS)

Following `AGENTS.md` ("Platform boundary") and `AppPackage/Sources/AppTools/`:

1. **Zero UIKit / AppKit in shared modules (`PLAT-03`):**
   - `AppModels`, `NetworkingFeature`, `ParserFeature`, `ImageLimitClient`, `ImageLimitFeature`, `SettingFeature`, and `ReadingFeature` shared files MUST NOT import `UIKit` or `AppKit` or name any `UIKit` / `AppKit` type (enforced by SwiftLint `uikit_boundary` and `Scripts/lint/public_api_check.py`).
   - Use SwiftUI standard controls (`ProgressView(value:total:)`, `LabeledContent`, `Button`, `ContentUnavailableView`, `.confirmationDialog`, `Text(_:format:.number)`) and `AppTools` wrappers (`Color(system:)`, `.cellRowHover()`, `.interactiveHover()`, `.platformGlassButtonStyle()`, `.platformScrollEdgeEffect()`).
2. **iOS & iPadOS:**
   - **Account Settings:** Grouped `Form` section in `AccountSettingView`. On regular-width iPad, `SettingView` sits inside a modal form sheet (`580 x 640`), so `.confirmationDialog` presents as a popover anchored to the Reset / Unlock button (`AGENTS.md`).
   - **Reader:** `UnloadedPage` displays the limit-reached state cleanly in both `.strip` (respecting `Landscape Page Width` narrowing via `UnloadedPage`!) and `.pager` / dual-page spread (`UnloadedPageFrame`).
3. **macOS:**
   - **Account Settings (`Settings-Account-Mac`):** `AccountSettingView` renders inside `SettingView`'s `.formStyle(.grouped)` detail column (`800 x 720` Settings window). Confirm `.buttonStyle(.plain)` / standard Mac button styling inside `MacForm` (`AccountSettingView.swift:203-214`) and `.confirmationDialog` / alert rendering on macOS 27. Also wire `SettingReducer.standaloneLogin(.presented(.loginDone))` to refresh `.macAccount.imageLimit`.
   - **Reader (`Reader-Mac`, `Reader-InWindow-Mac`):** `ImageContainer` already has `#if os(macOS)` compact inline layout (`ReadingViewComponents.swift:464-491`); update that `#if os(macOS)` branch for `.failed(.imageLimitReached)` as well, respecting `macReaderBody`'s `.onExitCommand` rule (`ReadingView+Mac.swift:127-131` checks `if store.destination == nil` - ensure an open Reset/Unlock confirmation dialog does not close the reader window on Escape!).
4. **visionOS:**
   - **Account Settings (`Settings-Vision`):** Uses the shared `AccountSettingView` inside `SettingView`'s `NavigationSplitView` (`VisionForm` / `VisionFormRow` styling).
   - **Reader (`Comments-Vision`):** Uses the shared `ReadingView` / `ImageContainer` non-macOS path; must build cleanly on visionOS Simulator (`Scripts/lint/platform_build_check.py --platform visionos`).
5. **Accessibility, Dynamic Type & RTL (All Platforms):**
   - **Dynamic Type (`xSmall`..`AX5`):** Stack label and numbers vertically above `.large` (`AdaptiveStack` or `dynamicTypeSize > .large`), wrap reason/error text without truncation (`fixedSize(horizontal: false, vertical: true)`), and avoid fixed-width single-line clipping.
   - **VoiceOver:**
     - Progress bar announces `"<used> of <limit>"` (localized format, e.g. `%#@used@ of %#@limit@`).
     - When `used > limit`, announce the over-limit state clearly in text and accessibility value (color is never the only signal, `LIMIT-01`).
     - GP and Credits rows follow `ArchivesView` precedent (`accessibilityElement(children: .ignore)` with explicit localized labels `"Gallery Points balance: ..."` / `"Credits balance: ..."`).
   - **RTL (`ar`, `he`, `ur`):** `ProgressView(value:total:)` fills from the leading edge automatically under SwiftUI layout direction; numeric formatting uses locale-aware `.formatted(.number)` without hardcoded `/` concatenation pitfalls (use localized format string).

---

## 5. Signed-In HTML Capture Plan & Fixture Scrubbing

Because E-Hentai forum login is behind Cloudflare and image-limit/GP pages require an authenticated session, **signed-in HTML captures are required before finalizing `Parser+ImageLimit.swift` and `Request+ImageLimit.swift`**. (Can use the existing E-Hentai account from the password book during capture execution.)

### 5.1 Pages & Responses Status

| # | Target | Method & URL | Status & Fields |
| :--- | :--- | :--- | :--- |
| 1 | Account-based `home.php` | `GET https://e-hentai.org/home.php` | **Structural markup verified:** `<h2>Image Limits</h2>` + `<div class="homebox">`, `<strong>{used}</strong>` / `<strong>{limit}</strong>`, `spending <strong>{cost}</strong> GP`, form `name="reset_imagelimit" value="Reset Quota"` with optional `disabled="disabled"`. Still check `exhentai.org/home.php` parity and commit scrubbed fixture. |
| 2 | IP-based `home.php` (unrestricted & restricted) | `GET https://e-hentai.org/home.php` | **Pending capture:** exact wording & DOM structure for IP-based unrestricted (no numbers) and IP-based restricted (`24-hour Unlock` form field name/value, GP cost, `disabled` attribute). |
| 3 | Unlimited / Donator `home.php` (if reachable) | `GET https://e-hentai.org/home.php` | **Pending capture:** exact markup when image viewing is unlimited (verify no bar / no Reset form). |
| 4 | `exchange.php?t=gp` | `GET https://e-hentai.org/exchange.php?t=gp` | **Structural markup verified:** inside `.outer`, `Available: {credits} Credits` under `<h2>Buy GP</h2>`, `Available: {kgp} kGP` under `<h2>Sell GP</h2>`, plus `Last 8/24 Hours (Credits per 1000 GP)` `High`/`Low`/`Avg`. Still check `exhentai.org` parity and commit scrubbed fixture. |
| 5 | Reset / Unlock POST response (success & refusal) | `POST https://e-hentai.org/home.php` | **Pending capture:** confirm HTTP status, returned HTML (direct `home.php` vs redirect), and exact error/refusal HTML/text when funds are insufficient or action is refused (`LIMIT-07`). |
| 6 | Live `509s.gif` & `509.gif` check | `GET https://ehgt.org/g/509s.gif` and `https://exhentai.org/img/509s.gif` (plus `509.gif`) | Byte lengths (`1,009` / `28,658`) and SHA-1s (`6a0379fb...` / `f54b887b...`) verified; confirm where `509s.gif` appears in live HTML / MPV responses. |

### 5.2 Scrubbing Rules Before Committing Fixtures

Before placing any captured HTML into `AppPackage/Sources/TestingSupport/Resources/Parser/Other/`:
1. **Remove all session/account identifiers:** replace/remove `ipb_member_id`, `ipb_pass_hash`, `igneous`, `sk`, usernames/display names, profile IDs, email addresses, and any user-specific URL tokens.
2. **Remove network/location identifiers:** scrub client IP addresses shown in IP-based Image Limits boxes (replace with documentation/TEST-NET IP such as `198.51.100.1` or `203.0.113.10`), H@H client IDs/IPs, and country/region strings if personal.
3. **Normalize balances & timestamps:** replace real GP/Credits/total-image-limit counts with clean synthetic fixture numbers (preserving exact site formatting like commas and `.3f kGP`).
4. **Verify no cookies or headers leak:** run `Scripts/lint/fast_check.sh` (which runs the cookie audit) and inspect every line of the committed HTML fixture diff.

---

## 6. Required Design Pass Items (`../ehpanda-design`)

`../ehpanda-design/app/STATUS.md` (`Updated: 2026-12-31`) currently has **no Image Limit boards or behavior specs**. Before UI planning (`UI-SPEC.md`), a design pass in `../ehpanda-design` must produce:

### 6.1 New / Updated Boards in `ehpanda-app.pen`

1. **Account Settings (`18. Settings`):**
   - `Account-iPhone` (update signed-in board) & `Account-ImageLimit-States` (or dedicated component/state boards):
     - Account-based mode: normal usage (`used < limit`), over-limit (`used > limit`, clamped progress bar + non-color signal + real numbers), plus GP and Credits display (`LIMIT-01`, `LIMIT-02`).
     - IP-based unrestricted mode (mode text, no numbers, no progress bar, `LIMIT-03`).
     - IP-based restricted mode (mode text, no numbers, `24-hour Unlock` available, `LIMIT-03`, `LIMIT-06`).
     - Unlimited account mode (no progress bar, no purchase button, `LIMIT-03`).
     - Insufficient GP + Credits state (disabled Reset / Unlock button with visible reason, `LIMIT-07`).
     - Loading state & Failed fetch error row with Retry (never zeros, `LIMIT-08`).
     - Signed-out `Account-SignedOut-iPhone` (confirm section absent, `LIMIT-11`).
   - `Account-ImageLimit-Confirmation-iPhone` (Reset / 24-hour Unlock confirmation dialog showing GP cost and Credit conversion notice, `LIMIT-05`, `LIMIT-06`, plus failed-purchase toast/message state, `LIMIT-07`).
   - `Account-iPad` / `Settings-iPad` (modal form sheet `580 x 640` with Account Image Limit section + anchored popover confirmation).
   - `Settings-Account-Mac` (update signed-in Mac Settings `MacForm` board with Image Limit, GP, Credits, Reset/Unlock button & confirmation).
   - `Settings-Vision` (update visionOS Settings `VisionForm` board with Image Limit section).
2. **Reader Limit Error (`17. Reader`):**
   - `Reader-ImageLimit-iPhone` & `Reader-ImageLimit-iPad` (and `Reader-ImageLimit-States`):
     - `UnloadedPage` when `.failed(.imageLimitReached)` occurs: signed-in with Reset or 24-hour Unlock button (plus single Reload option if appropriate), signed-in with insufficient funds (disabled with reason) / unlimited mode, and signed-out state (`LIMIT-09`).
     - Confirmation dialog anchored cleanly in the reader (`LIMIT-05`, `LIMIT-06`).
   - `Reader-Mac` / `Reader-InWindow-Mac`: update `UnloadedPage` failure cluster specification for `.imageLimitReached` (compact inline/centered cluster on `--reader-background` with Reset / Unlock trigger when signed in and mode allows).
   - `Comments-Vision` (Reader section): visionOS reader `.imageLimitReached` state.

### 6.2 Behavior & Accessibility Specs (`18-settings.md`, `17-reader.md`)

- **Component & Section placement:** Exact section header/footer (if any), order relative to `AccountSection` and `BlockedUsersRow`, symbol choices (if any, e.g. matching `ArchivesView`'s `.gCircleFill` / `.cCircleFill` or text labels), and over-limit non-color indicator (`LIMIT-01`).
- **Dynamic Type (`xSmall`..`AX5`) & RTL:** Exact stacking layout for `used / limit`, GP, Credits, and button/reason text above `.large` so nothing clips at AX5; RTL leading-edge progress bar direction.
- **VoiceOver / Voice Control:** Exact accessibility labels/values (`"used of limit"` on progress bar, combined row vs separate controls, button labels for Voice Control, focus behavior after purchase/reload).
- **Pointer & Keyboard:** `.cellRowHover()` / button hover shapes on iPad/macOS/visionOS, `Escape` / `Return` behavior on Reset/Unlock confirmation (ensuring `Escape` dismisses the confirmation without closing the Mac reader window).
- **Reduce Motion:** Crossfade/instant progress updates instead of animated transitions when Reduce Motion is enabled.

---

## 7. Required 6-Language Copy List (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`)

**Status:** Approved by product (all Phase 30 keys with named `%#@variable@` substitutions and valid CLDR plural categories are ready for Phase 30 planning once the `.pen` boards land from the design pass).

Every new user-facing and accessibility string is localized across all 6 currently shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), with named `%#@...@` substitutions for numeric parameters and matching CLDR plural categories (`one`/`other` for `en`/`de`; `other` only for `ja`/`ko`/`zh-Hans`/`zh-Hant`, verified by `Scripts/catalog/check_catalogs.py`).

### Existing Reusable Keys (Do Not Duplicate)
- `AppModels`: `app_error.image_limit_reached` (`"Image Limit Reached"`), `app_error.image_limit_reached_description` (`"You’ve reached your image viewing limit."`), `app_error.image_limit_reached_solution` (note: currently `"Wait for your limit to reset, then try again."` - keep or verify whether solution text needs updating).
- `GalleryFeature`: `accessibility.gallery_points_balance` (`"Gallery points balance: %#@balance@"`), `accessibility.credits_balance` (`"Credits balance: %#@balance@"`). (Consider moving shared GP/Credits accessibility keys to `Resources` or `ImageLimitFeature` if reused in Account settings.)
- `Resources`: `cancel`, `retry`, `loading`, `reload`, `error`, `login`.

### New Copy Keys Required for Phase 30

Suggested module home: `ImageLimitFeature/Resources/Localizable.xcstrings` (or `Resources/Localizable.xcstrings` + `ResourceStringSymbols.swift` for strings shared with `SettingFeature` / `ReadingFeature`).

| Key ID | Purpose & UI Surface | Arguments / Plurals | Copy Notes / Constraints |
| :--- | :--- | :--- | :--- |
| `image_limit.section_title` | Account settings section header (if headered) / row title | None | E.g., `"Image Limit"` |
| `image_limit.usage_numbers` | Account-based usage readout (`used / limit`) | `%1$@` (`used` formatted), `%2$@` (`limit` formatted) or `%#@used@`, `%#@limit@` | Numeric text showing real `used` and `limit` even when `used > limit` (`LIMIT-01`). |
| `image_limit.over_limit_badge` | Non-color over-limit indicator / status text | None | Shown when `used > limit` so color is not the only signal (`LIMIT-01`). |
| `image_limit.accessibility_progress` | VoiceOver value/label for progress bar | `%1$@` (`used`), `%2$@` (`limit`) or `%#@used@` / `%#@limit@` | Must read `"<used> of <limit>"` (`LIMIT-01`). |
| `image_limit.mode.ip_unrestricted` | IP-based unrestricted mode label | None | No numbers shown (`LIMIT-03`). |
| `image_limit.mode.ip_restricted` | IP-based restricted mode label | None | No numbers shown (`LIMIT-03`). |
| `image_limit.mode.unlimited` | Unlimited / donator account label | None | No bar shown (`LIMIT-03`). |
| `image_limit.gallery_points` | GP label in Account section (`GP`) | None (or `%@ GP`) | Distinguish clearly from Credits (`LIMIT-02`, Pitfall 5). |
| `image_limit.credits` | Credits label in Account section | None | Paired with formatted integer count (`LIMIT-02`). |
| `image_limit.accessibility_gp_balance` | VoiceOver label for GP balance | `%#@balance@` (`Int`) | Reuse/align with `accessibility.gallery_points_balance`. |
| `image_limit.accessibility_credits_balance` | VoiceOver label for Credits balance | `%#@balance@` (`Int`) | Reuse/align with `accessibility.credits_balance`. |
| `image_limit.reset.button` | Action button for account-based reset | None | `"Reset Image Limit"` / `"Reset"` (`LIMIT-05`, `LIMIT-09`). |
| `image_limit.unlock.button` | Action button for IP-based 24-hour unlock | None | `"24-Hour Unlock"` (`LIMIT-06`, `LIMIT-09`). |
| `image_limit.reset.confirm_title` | Confirmation dialog title for Reset | None | Used in `.confirmationDialog` (`LIMIT-05`). |
| `image_limit.reset.confirm_message` | Confirmation message for Reset | `%#@cost@` (`costGP` formatted, or `%@` formatted GP string) | Must state exact cost in GP AND state that Credits may be converted when GP is short (`LIMIT-05`). |
| `image_limit.reset.confirm_action` | Destructive confirm button title for Reset | None (or with cost `%@`) | Must clearly confirm spending GP (`LIMIT-05`). |
| `image_limit.unlock.confirm_title` | Confirmation dialog title for 24-hour Unlock | None | Used in `.confirmationDialog` (`LIMIT-06`). |
| `image_limit.unlock.confirm_message` | Confirmation message for 24-hour Unlock | `%#@cost@` (`costGP` formatted, or `%@` formatted GP string) | Must state exact cost in GP AND state that Credits may be converted when GP is short (`LIMIT-06`). |
| `image_limit.unlock.confirm_action` | Destructive confirm button title for 24-hour Unlock | None | Must clearly confirm spending GP (`LIMIT-06`). |
| `image_limit.insufficient_funds` | Disabled reason when GP + Credits < cost | None (or `%@` cost) | Shown when purchase button is disabled due to too little GP and Credits (`LIMIT-07`). |
| `image_limit.fetch_failed` | Account section error row message when fetch fails | None | Paired with Retry button; never shows zeros (`LIMIT-08`). |
| `image_limit.purchase_succeeded` | Confirmation toast after Reset or Unlock succeeds | None (or split `reset_succeeded` / `unlock_succeeded`) | Shown after purchase + refresh (`LIMIT-08`). |
| `image_limit.purchase_failed` | Toast/alert title when Reset or Unlock fails | None | Paired with site refusal reason verbatim or `AppError` description (`LIMIT-07`). |
| `image_limit.reader.error_title` | Reader page error headline when limit reached | None (may reuse `app_error.image_limit_reached`) | Shown inside `UnloadedPage` (`LIMIT-09`, `LIMIT-10`). |
| `image_limit.reader.signed_out_note` | Reader page note when signed out and limit reached | None | Explains Reset/Unlock requires sign-in (or reload later) (`LIMIT-09`). |
| `image_limit.reader.unlimited_note` / `unavailable_note` | Reader note if mode does not permit Reset/Unlock | None | Covers edge case where limit hit while mode disallows purchase (`LIMIT-09`). |

*(Note: Keep zero regeneration rate or countdown strings anywhere in the copy list per `LIMIT-04`.)*

---

## 8. Validation & Test Architecture

### Test Framework & Gates
- **Unit & Reducer Tests:** Swift Testing (`Testing`) + TCA `TestStore` (`AppPackage/Tests/`).
- **Parallelism:** Every test suite runs in parallel (`no_serialized_test` rule). Any suite reaching `@Shared(.user)` or `@Shared(.setting)` MUST carry `@Suite(.isolatedAppStorage)` (`Scripts/lint/app_storage_isolation.py`).
- **Network Safety:** Every test target (except `LiveCheckTests`) links `TestNetworkGuard` and must stub HTTP via `SharedSessionStubURLProtocol` (`URLSessionConfiguration.ephemeral`).
- **Gates:**
  - `Scripts/lint/fast_check.sh` (`check_catalogs.py`, `check_repo.py`, `app_storage_isolation.py`, script unit tests, cookie audit, Ruff, ShellCheck, shfmt, actionlint)
  - `python3 Scripts/lint/lint_check.py --swiftlint all` and full `lint_check.py`
  - `python3 Scripts/lint/platform_build_check.py --platform macos` and `--platform visionos`
  - `xcodebuild test` for `FeatureTests` (iOS & iPadOS), `FeatureTests-macOS`, `UITests`, `UITests-iPad`, `UITests-macOS`
  - `Scripts/visual/snapshot_advisory.py` for Account Settings and Reader scenarios

### Requirement -> Verification Map

| Req ID | Test Focus | Target Suite |
| :--- | :--- | :--- |
| `LIMIT-01`, `LIMIT-02`, `LIMIT-03`, `LIMIT-04` | Parse account-based (normal & `used > limit`), IP-based unrestricted, IP-based restricted, and unlimited `home.php` fixtures; parse `kGP` / `GP` / `Credits` with commas and decimals; verify clamped bar fraction, real text, VoiceOver `"used of limit"`, and zero regeneration/countdown strings. | `ParserFeatureTests`, `ImageLimitFeatureTests`, `VisualSnapshotTests` |
| `LIMIT-05`, `LIMIT-06` | `ImageLimitPurchaseRequest` passes `attempts: 1`, validates 2xx wrong-page responses; `ImageLimitReducer` re-reads cost before showing confirmation dialog; GP spend action fires ONLY from confirmation's destructive confirm; no automated/retry spend. | `NetworkingFeatureTests`, `ImageLimitFeatureTests` |
| `LIMIT-07` | Insufficient GP + Credits disables purchase with reason; short GP + sufficient Credits stays enabled with Credit conversion notice; failed purchase preserves prior balances and surfaces site refusal reason. | `ParserFeatureTests`, `ImageLimitFeatureTests` |
| `LIMIT-08` | Appear triggers refresh on iOS push, post-login return, and macOS `selectMacScreen(.account)`; post-purchase refreshes numbers; failed fetch shows error row with Retry and never zeros. | `SettingFeatureTests`, `ImageLimitFeatureTests` |
| `LIMIT-09` | `ImageClient` propagates `AppError.imageLimitReached` instead of returning `nil`; `ReadingReducer` shows limit error UI with Reset/Unlock when signed in and mode allows; single page reloads once after purchase (no `reloadAllWebImages`, no retry loop). | `ImageClientTests`, `ReadingFeatureTests` |
| `LIMIT-10` | `509s.gif` (1,009 bytes, SHA-1 `6a0379...`) and `509.gif` (28,658 bytes, SHA-1 `f54b88...`) rejected on `ehgt.org/g/` and `exhentai.org/img/` in `ImagePlaceholderFingerprint`, `ImageClient`, `DownloadClient` (URL + file + byte + cache), `Parser.parseGalleryNormalImageURL`, `GalleryMPVImageURLRequest`, and `Parser.parseResponseError`. | `AppModelsTests`, `ImageClientTests`, `DownloadsFeatureTests`, `ParserFeatureTests`, `NetworkingFeatureTests` |
| `LIMIT-11` | Signed-out `AccountSettingReducer` / `AccountSettingView` omits row/section and triggers zero `ImageLimitClient` requests (`ImageLimitClient.unimplemented`). | `SettingFeatureTests`, `HostedViewTests` / `UITests` |

---

## 9. Open Questions (Resolved by Signed-In Capture & Design Pass)

1. **Remaining uncaptured `home.php` / POST variants:** Account-based `home.php` and `exchange.php?t=gp` markup are now verified. Still to confirm via signed-in capture: IP-based unrestricted/restricted `home.php` (including 24-hour Unlock form input name/value and whether unrestricted mode exposes Unlock), unlimited `home.php`, Reset/Unlock POST response & refusal HTML, and `exhentai.org` parity for `home.php` / `exchange.php?t=gp`.
2. **Where `509s.gif` appears on live site:** Confirmed served at `ehgt.org/g/509s.gif` and `exhentai.org/img/509s.gif` (1,009 bytes); verify during capture whether it appears in `/s/` page HTML, previews, thumbnails, or MPV responses.
3. **Reader dual-page spread behavior on purchase (`LIMIT-09`):** When two pages are visible side by side in landscape Dual-Page Mode and both fail with `.imageLimitReached`, confirm whether purchasing from one page reloads only that page or both currently displayed pages in the spread.
4. **UI design decisions (design pass gate):** Exact section placement and visual layout in `AccountSettingView` (iOS, iPad, Mac, Vision), non-color over-limit indicator style, and reader `UnloadedPage` limit-error layout.

---

## Sources

### In-Repo Files Inspected
- `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`
- `AppPackage/Sources/AppModels/Support/AppError.swift`
- `AppPackage/Sources/AppModels/Support/AppError+Context.swift`
- `AppPackage/Sources/AppModels/Support/Misc.swift`
- `AppPackage/Sources/AppModels/Persistent/User.swift`
- `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift`
- `AppPackage/Sources/AppModels/Utilities/URLUtil.swift`
- `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift`
- `AppPackage/Sources/AppModels/Download/DownloadFailure.swift`
- `AppPackage/Sources/AppModels/Resources/Localizable.xcstrings`
- `AppPackage/Sources/AppTools/Defaults.swift`
- `AppPackage/Sources/ImageClient/ImageClient.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Cache.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+PageDownload.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+PageDownloadHelpers.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Networking.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidation.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ResponseValidationHelpers.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ExecutionFetch.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+ExecutionSupport.swift`
- `AppPackage/Sources/ParserFeature/Parser+User.swift`
- `AppPackage/Sources/ParserFeature/Parser+ResponseError.swift`
- `AppPackage/Sources/ParserFeature/Parser+Image.swift`
- `AppPackage/Sources/ParserFeature/Parser+Archive.swift`
- `AppPackage/Sources/ParserFeature/Parser+Greeting.swift`
- `AppPackage/Sources/ParserFeature/Parser+Preview.swift`
- `AppPackage/Sources/ParserFeature/Parser+Misc.swift`
- `AppPackage/Sources/NetworkingFeature/Request.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Account.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Image.swift`
- `AppPackage/Sources/NetworkingFeature/Request+Detail.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift`
- `AppPackage/Sources/SettingFeature/SettingView.swift`
- `AppPackage/Sources/SettingFeature/SettingPath.swift`
- `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift`
- `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift`
- `AppPackage/Sources/ReadingFeature/ReadingReducer.swift`
- `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift`
- `AppPackage/Sources/ReadingFeature/ReadingReducer+ImageFetch.swift`
- `AppPackage/Sources/ReadingFeature/ReadingView.swift`
- `AppPackage/Sources/ReadingFeature/ReadingView+Mac.swift`
- `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift`
- `AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift`
- `AppPackage/Sources/AppComponents/ErrorInfoView.swift`
- `AppPackage/Sources/AppComponents/StateViews.swift`
- `AppPackage/Sources/Resources/ResourceStringSymbols.swift`
- `AppPackage/Package.swift`
- `AppPackage/Sources/TestingSupport/Resources/Parser/Other/BandwidthExceeded.html`
- `AppPackage/Tests/ImageClientTests/ImageClientTests.swift`
- `AppPackage/Tests/DownloadsFeatureTests/DownloadImageParsingTests.swift`
- `AppPackage/Tests/SettingFeatureTests/AccountSettingReducerTests.swift`
- `AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift`
- `AppPackage/Tests/ReadingFeatureTests/ReadingReducerImageFetchTests.swift`
- `.swiftlint.yml`
- `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md`, `.planning/STATE.md`
- `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`
- `.planning/research/ARCHITECTURE.md`, `.planning/research/FEATURES.md`, `.planning/research/PITFALLS.md`, `.planning/research/STACK.md`
- `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/behavior/17-reader.md`, `../ehpanda-design/app/behavior/18-settings.md`, `../ehpanda-design/app/behavior/22-empty-loading-error-states.md`
