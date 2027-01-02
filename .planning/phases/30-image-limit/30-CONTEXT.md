# Phase 30: Image Limit - Context

**Gathered:** 2027-01-01
**Status:** Ready for design pass, copy pass, and signed-in capture before UI planning.

<domain>
## Phase Boundary

Show signed-in users their image viewing limit, Gallery Points (`GP`), and Credits in Account settings, let them confirm and purchase Reset or 24-Hour Unlock from Account settings and from the reader's limit error, and detect `509s.gif` alongside `509.gif` across the reader, downloader, and page detection.

- Account settings: one signed-in section showing the image limit row (mode, usage numbers and clamped progress bar for account-based tracking, IP-based unrestricted/restricted modes without numbers, unlimited mode without a bar), `GP` and `Credits` in the same section, Reset or 24-Hour Unlock after a live-cost confirmation, error row with Retry when fetching fails, and complete absence when signed out.
- Reader: propagate `.imageLimitReached` cleanly from page detection and `ImageClient` to `ImageContainer` (`UnloadedPage`) on iOS, iPadOS, macOS, and visionOS, offer Reset or 24-Hour Unlock when signed in and the mode allows, and reload only the target page once after a purchase.
- Placeholder detection: centralize `509.gif` and `509s.gif` byte/SHA-1 fingerprints and URL suffix matching across `ImageClient`, `DownloadClient`, and `ParserFeature`.
- Not in this phase: any regeneration rate or countdown timer, background polling of `home.php`, automated GP spending, Reset/Unlock controls inside Downloads, or pixel baselines on macOS/visionOS.

Requirements: LIMIT-01 to LIMIT-11.
</domain>

<decisions>
## Implementation Decisions

### Centralized 509 / 509s Detection & Error Propagation

- **D-01:** `ImagePlaceholderFingerprint` (`AppModels`) is the single source of truth for both placeholder byte/SHA-1 fingerprints (`509.gif` at `28,658` bytes / `f54b887b017694dc25eb1a1404f71981885f8ed9`, and `509s.gif` at `1,009` bytes / `6a0379fb64e30cc810f1ef368f586d714beddb04`) and known limit placeholder URL suffixes (`ehgt.org/g/509.gif`, `exhentai.org/img/509.gif`, `ehgt.org/g/509s.gif`, `exhentai.org/img/509s.gif`).
- **D-02:** `DownloadClient` (`DownloadClient+Manager`, `DownloadClient+ResponseValidationHelpers`, `DownloadClient+ResponseValidation`, `DownloadClient+Cache`) derives its URL suffix list and byte-count pre-gates directly from `ImagePlaceholderFingerprint` with no duplicated constants.
- **D-03:** Page detection (`Parser.parseGalleryNormalImageURL`, `GalleryMPVImageURLRequest`, and `Parser.parseResponseError(doc:)` where limit markup/image URLs appear) rejects `509.gif` and `509s.gif` URLs as `AppError.imageLimitReached` instead of returning them as valid page image URLs.
- **D-04:** `ImageClient` exposes `Result<ImageAsset, AppError>` for reader page loading so `AppError.imageLimitReached` is never swallowed into `nil` / `.webImageFailed`. `ByteRoutedReaderImage` forwards that `AppError` to `ReadingReducer`, which stores `.failed(.imageLimitReached)` in `imageURLLoadingStates[page]` and renders the limit-error UI in `ImageContainer` (`UnloadedPage`) on both non-macOS (`iOS`, `iPadOS`, `visionOS`) and `#if os(macOS)` paths.

### Shared Architecture & Module Boundaries

- **D-05:** `ImageLimitClient` (new dependency module) wraps `home.php` and `exchange.php` reads and Reset / 24-Hour Unlock writes behind `.liveValue`, `.noop`, and `.unimplemented`, keeping `NetworkingFeature` (`Request+ImageLimit`) and `ParserFeature` (`Parser+ImageLimit` using `Kanna`) decoupled from feature reducers.
- **D-06:** `ImageLimitFeature` (`ImageLimitReducer` plus shared UI and confirmation dialog handling) is a standalone module imported by both `SettingFeature` (`AccountSettingView` / `AccountSettingReducer`) and `ReadingFeature` (`ReadingReducer` / `ImageContainer`), preserving zero dependency cycles between `SettingFeature` and `ReadingFeature`.
- **D-07:** Shared modules use only `SwiftUI` and `AppTools` neutral vocabulary (`PLAT-03`, `uikit_boundary`), with zero `UIKit` or `AppKit` imports or public type references outside `Platform/`.
- **D-08:** `GP` and `Credits` values for Image Limit use typed integer models in `AppModels` with explicit `GP` vs `kGP` parsing (converting decimal/comma `kGP` strings from `exchange.php` via exact decimal string math, never floating-point `Double` and never reusing `User.galleryPoints` / `User.credits` archive display strings).

### Account Settings Row & Lifecycle

- **D-09:** When signed in (`didLogin == true`), `AccountSettingView` shows the Image Limit section containing the quota row (`LIMIT-01`), `GP` and `Credits` balances (`LIMIT-02`), and the applicable Reset or 24-Hour Unlock control (`LIMIT-05`, `LIMIT-06`). When signed out (`didLogin == false`), the section is completely absent (`LIMIT-11`) and triggers zero `home.php` / `exchange.php` requests.
- **D-10:** Modes map strictly from `home.php`:
  - Account-based: displays real `used` and `limit` integers formatted via `.formatted(.number)`, a progress bar clamped to `0...1` when `used > limit`, a non-color over-limit indicator alongside the bar and numbers, VoiceOver progress text reading `"<used> of <limit>"`, and Reset when applicable.
  - IP-based unrestricted: displays mode label with no usage numbers and no progress bar.
  - IP-based restricted: displays mode label with no usage numbers and no progress bar, offering 24-Hour Unlock.
  - Unlimited (donator): displays mode label with no progress bar and no Reset/Unlock purchase action.
- **D-11:** No regeneration rate, recovery estimate, or countdown timer appears anywhere in Account settings or the reader (`LIMIT-04`).
- **D-12:** Account image limit status refreshes when Account settings appears (`AccountSettingReducer.onPresented`, macOS `selectMacScreen(.account)`), when returning to Account after signing in (`didLogin` false -> true, including macOS standalone login), and immediately after a Reset / 24-Hour Unlock purchase (`LIMIT-08`). Logout resets the Image Limit state and cancels in-flight fetches.
- **D-13:** A failed fetch displays an error row with a Retry button and never displays placeholder zeros (`LIMIT-08`).

### GP / Credits Spend Safety & Reader Recovery

- **D-14:** Tapping Reset or 24-Hour Unlock always re-reads the live cost and balances from the site before presenting `.confirmationDialog`. The dialog states the exact GP cost and explicitly states that Credits may be converted when GP is short (`LIMIT-05`, `LIMIT-06`). Confirming runs exclusively from the dialog's destructive button action; GP is never spent from retries, `onAppear`, launch automation, deep links, or background paths.
- **D-15:** Every Reset / 24-Hour Unlock `POST` uses `attempts: 1`, validates HTTP 2xx via `requireSuccessStatus`, and parses the returned `home.php` HTML to confirm success or extract the site's refusal reason (treating a 2xx wrong-page response as a failure).
- **D-16:** When combined `GP` and convertible `Credits` are less than the quoted cost (or the site marks the action unavailable), the purchase control is disabled with a visible reason (`LIMIT-07`). When a purchase fails, existing `GP`, `Credits`, and usage numbers remain unchanged and the site's reason is displayed (`LIMIT-07`).
- **D-17:** `.confirmationDialog` is attached directly to its stable trigger `Button` (never hoisted onto a `Form`, `List`, or transient container, per `AGENTS.md`). On macOS reader, `Escape` while the confirmation dialog is presented dismisses only the dialog without closing the reader window.
- **D-18:** In the reader (`LIMIT-09`), when a page hits `.imageLimitReached`, `ImageContainer` offers Reset or 24-Hour Unlock only when signed in and the account mode allows it; after a confirmed purchase succeeds, only that target page reloads once (never `reloadAllWebImages`, never a retry loop, and clearing/refetching the URL if the URL itself was absent or a `509` placeholder).

### Gates Before UI Implementation

- **D-19:** Because `../ehpanda-design/app/STATUS.md` (`Updated: 2026-12-31`) has no Image Limit boards or specs yet, a design pass updating `ehpanda-app.pen`, `18-settings.md`, and `17-reader.md` and a 6-language copy pass (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant` with named `%#@...@` substitutions and valid CLDR plural categories) must complete before UI implementation plans execute.
- **D-20:** Signed-in HTML captures (`home.php` across modes, `exchange.php`, Reset/Unlock POST responses including refusal/error markup, host parity on `e-hentai.org` vs `exhentai.org`, and live `509s.gif` placement) must be captured and scrubbed of all session cookies, member IDs, usernames, IP addresses, and personal balances before committing parser fixtures to `TestingSupport`.

### Discretion Boundaries

- Exact internal type names inside `ImageLimitClient` and `ImageLimitFeature` (preserving `Reducer` suffix per `AGENTS.md`), file split across `Parser+ImageLimit.swift` and `Request+ImageLimit.swift`, and unit test helper layout are left to planning.
</decisions>

<specifics>
## Specific Ideas

- When `didLogin` is true in `ReadingReducer` and a page first reports `.failed(.imageLimitReached)`, fetch `ImageLimitStatus` once (read-only, never spending GP) so the reader error view knows whether Account-based Reset, IP-based 24-Hour Unlock, or neither applies.
- When `ReadingReducer` reloads the target page once after a purchase, increment a per-page reload token (or reset `imageURLLoadingStates[page] = .idle` + `.fetchImageURLs(page)` when no valid image URL is present) so `ByteRoutedReaderImage` executes one deterministic single fetch.
- Keep `ArchivesView`'s existing `User.galleryPoints` / `User.credits` string path intact while optionally keeping those strings in sync with integer balances parsed from `exchange.php` / `home.php`.
</specifics>

<canonical_refs>
## Canonical References

Read these before planning or building.

- `.planning/phases/30-image-limit/30-RESEARCH.md`: full requirement map, codebase audit, module graph, signed-in capture checklist, design gap list, and 6-language copy key inventory.
- `.planning/REQUIREMENTS.md`: `LIMIT-01`..`LIMIT-11`, global write-once / 2xx-validation / optional-settings rules, and Out of Scope exclusions.
- `.planning/ROADMAP.md`: Phase 30 goal, success criteria, and dependencies.
- `.planning/research/PITFALLS.md`: Pitfalls 1, 2, 5, and 6 (single-attempt writes, 2xx wrong-page checks, GP/Credits informed consent, centralized `509`/`509s` detection).
- `AGENTS.md`: reducer naming (`Reducer` suffix), `.swiftlint.yml` coverage, `Platform` boundary (`PLAT-03`), labeled `%#@...@` catalog substitutions, confirmation dialog anchoring, test parallelism, and scroll-edge policy.
- `../ehpanda-design/app/STATUS.md`, `../ehpanda-design/app/behavior/17-reader.md`, `../ehpanda-design/app/behavior/18-settings.md`, and `../ehpanda-design/app/behavior/22-empty-loading-error-states.md`.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets

- `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift`: existing `509.gif` and `kokomade.jpg` SHA-1 + byte-count matcher.
- `AppPackage/Sources/AppModels/Support/AppError.swift`: existing `.imageLimitReached` error case (`isRetryable == false`).
- `AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift`: existing `GP` / `Credits` display precedent (`gCircleFill`, `cCircleFill`, `.formatted(.number)`, accessible labels).
- `AppPackage/Sources/NetworkingFeature/Request.swift`: `fetch(_:in:attempts:)` (`attempts: 1`) and `requireSuccessStatus(_:)`.
- `AppPackage/Sources/TestingSupport/Resources/Parser/Other/BandwidthExceeded.html`: existing `509.gif` fixture (`28,658` bytes, SHA-1 `f54b887b017694dc25eb1a1404f71981885f8ed9`).

### Established Patterns

- Embedded TCA child reducers via `Scope` (`AccountSettingReducer` in `SettingReducer`, `GalleryReadingReducer` / `ImageLimitReducer`) and `@Dependency` clients (`EhSettingClient`, `MyTagsClient`, `FavoritesClient`).
- Module-level `.swiftlint.yml` (`parent_config: ../../../.swiftlint.yml`) and `@Suite(.isolatedAppStorage)` when touching `@Shared(.appStorage(...))` models.

### Integration Points

- `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift` & `AccountSettingView.swift`
- `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift` (macOS `selectMacScreen(.account)` & `standaloneLogin`)
- `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift`, `ReadingReducer+ImageFetch.swift`, `ReadingViewComponents.swift` (`ImageContainer`, `ByteRoutedReaderImage`)
- `AppPackage/Sources/ImageClient/ImageClient.swift`
- `AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift`, `DownloadClient+ResponseValidationHelpers.swift`, `DownloadClient+ResponseValidation.swift`
- `AppPackage/Sources/ParserFeature/Parser+Image.swift`, `Parser+ResponseError.swift`, and `AppPackage/Sources/NetworkingFeature/Request+Image.swift`
</code_context>

<deferred>
## Deferred Ideas

- Regeneration rate estimation or countdown timer (`LIMIT-04`).
- Background polling of `home.php`.
- Reset or 24-Hour Unlock actions directly inside Downloads (`DownloadsView`).
</deferred>
