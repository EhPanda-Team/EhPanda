# EhPanda

## What This Is

EhPanda is an open-source iOS / iPadOS client for E-Hentai / ExHentai (browsing, searching, favorites, gallery detail, reading, and downloading), built in SwiftUI on The Composable Architecture and modularized into a thin app shell (`App/`) plus a local Swift package (`AppPackage/`). The v3.0.0 milestone, **Dependency Reduction & Modernization**, closed on 2026-12-09 after 21 phases. It shrank the third-party surface to a minimal, justified set; moved networking to async/await and TCA toward 2.0; retired legacy UI and architecture patterns (screen-metric math, global helpers, parameter drilling); and ratcheted lint, all at behavior parity. Its 3.0 release readiness phases (18 to 20, split on 2026-11-05 by an owner decision) added a first-launch age wall and analytics choice, comment moderation with a native report form, the reader page-tracking rework, visual-regression checks with a daily live-parsing check, and AltStore PAL marketplace distribution with its notarization pipeline and the final analytics revision.

## Current Milestone: New Platforms & Requested Features

**Goal:** Bring EhPanda to Mac and Apple Vision Pro, and ship the reader, tag, favorites, list and language improvements chosen from the open GitHub issues, owner reports and other clients (`notes/2026-12-11-github-issues-next-milestone-candidates.md`).

**Target features:**
- macOS and visionOS support (build approach and distribution decided before their phases are planned)
- Opening the reader from a page thumbnail records the gallery as read (O-1)
- Current-page detection at the reader's top and bottom edges, so animated pages play (O-2)
- A Copy submenu on the tag menu: original name, translation, search URL (#466)
- Copy the gallery title from a long press (#341)
- Roomier tag search on iPad (#434, option A)
- Swipe to leave the reader, with the bubble (#479)
- Favorites actions in place (#305)
- Page width in landscape with vertical reading (#338)
- Copy the site profile into EhPanda's profile (#350)
- Volume buttons turn pages, spike first (#467)
- In-app filters for site lists (#321)
- Image search (#254)
- More languages, 47 in all, with right-to-left checks (#442 asked for Persian, which is declined)
- The image limit row with Reset and 24-hour Unlock (R-2)
- Selecting several galleries at once in Favorites and Downloads (R-4)

**Not in this milestone:** sync between devices (waits for a device spike), loading skeletons (LOAD-01).

## Core Value

The load-bearing paths must keep working: reliably **fetch, parse, read, and download** galleries from E-Hentai / ExHentai. Foundation changes are held to parity with today's behavior: a modernization that regresses browsing, reading, or downloading has failed.

## Requirements

### Validated

<!-- Inferred from the existing codebase (see .planning/codebase/). These already ship and are relied upon. -->

- ✓ Browse & search galleries — Home (Frontpage/Popular/Watched/Toplists/History), Search, Favorites — existing
- ✓ Gallery detail — comments, torrents, archives, previews, tag detail — existing
- ✓ Reading — paged & vertical, dual-page, zoom/pan gestures, reading settings — existing
- ✓ Downloads — concurrent page downloads + background processing task — existing
- ✓ Auth — E-Hentai/ExHentai session cookies via `WKWebView` login — existing
- ✓ Tag translation — EhTagTranslation database + OpenCC Simplified/Traditional conversion — existing
- ✓ Persistence — swift-sharing `@Shared` (no Core Data) + progressive schema-migration engine (all models at v1) — existing
- ✓ Modular architecture — App-shell + `AppPackage` local package; deps centralized in `Package.swift` — existing
- ✓ Fork/modernize SwiftyOpenCC (DEP-01) — de-vendored to the EhPanda-Team fork (`OpenCC`), Simp/Trad parity — Phase 1
- ✓ Fork/modernize UIImageColors (DEP-02) — local `ImageColors` module (renamed; CGImage-in / SwiftUI-Color-out), extraction parity — Phase 1
- ✓ SwiftCommonMark → Apple swift-markdown (DEP-03) — local `MarkdownExt`; parse-only parity — Phase 1
- ✓ Investigate inlining DeprecatedAPI (DEP-06) — inlined as local warning-suppressed `LegacyCFReadStream`; DF request path byte-identical — Phase 1
- ✓ Migrate to latest Colorful (DEP-07) — migrated to ColorfulX 6.1.0 (Metal); gradient behavior parity restored after regression gap G-01-1 — Phase 1
- ✓ Migrate Combine-based requests to async/await (CONC-01) — 44 typed-throws requests, 64 migrated consumers, frozen transport/parse/error parity, and a Combine-free source tree — Phase 4
- ✓ Pin TCA with 2.0 deprecation traits (CONC-02) — TCA 1.25.3 floor resolving 1.26.0, both traits active, all 66 surfaced deprecations migrated with zero warnings — Phase 4
- ✓ Root-level privacy mask (UIARCH-04) — shared scene-driven blur state, one mask per each of 39 runtime presentation roots, and exhaustive foreground/background regression coverage — Phase 7
- ✓ Remove the custom auto-lock feature (UIARCH-05) — deleted biometric re-auth and `AuthorizationClient`, removed dead settings/localizations, and deferred app locking to iOS — Phase 7
- ✓ De-globalize `*Util` → injected clients, kill singletons (HYG-01) — side-effecting AppTools Utils (Device/Haptics/UserDefaults/Cookie) folded into injected clients; `URLUtil`/`FileUtil`/`AppInfo` kept as pure namespaces (D-06); `AppUtil`, `TouchHandler.shared`, and `DataCache.shared` removed; galleryHost threaded explicitly through every request seam — Phase 8
- ✓ Cookie-logging audit (QUAL-01) — no cookie value is emitted to logs at `.public` privacy, enforced by a static gate hardened against aliased-value/renamed-Logger evasion with an executable negative-fixture harness — Phase 8
- ✓ Client-layer test coverage (QUAL-02) — deterministic, green tests for the async `NetworkingFeature`, `CookieClient`, and `ImageClient` (per-test `DataCache`, pixel-dimension assertions) — Phase 8
- ✓ Fix `Category.private.filterValue` (QUAL-03) — the `fatalError` landmine is gone; `.private` reports filter-math misuse and contributes zero, while the ten searchable cases still sum to all 1023 filter bits — Phase 9
- ✓ Structured error handling + user-facing error surface (QUAL-04) — silent `try?` sites classified so genuine failures propagate through typed `throws(AppError)` while intentional fallbacks stay documented; a privacy-safe diagnostic surface (Description / Suggested Solution / Context / Environment) is reached through a persistent, accessible error toast, runtime-verified by simulator UAT — Phase 9
- ✓ Lint hardening capstone + refactor-gated rules (LINT-01) — 8 custom/opt-in SwiftLint rules live at **error** (`sorted_imports`, `multiline_function_chains`, `single_line_trailing_closure`, `labeled_tuple_elements`, `optional_try`, `binding_initializer`, `lifecycle_modifiers`, `unchecked_subscript_index_access`), all violations root-fixed with only 8 owner-reviewed exceptions; test-isolation cleanup removed all 41 `.serialized` traits (suite runs in parallel across 18 targets). Two UAT-caught regressions (detail-mode pagination, page-count icon size) fixed and confirmed — Phase 11
- ✓ Cloudflare login restoration — username/password login restored behind the Cloudflare wall: response-driven challenge detection (403 + `cf-mitigated`), an in-app auto-dismissing `WKWebView` challenge surface, memory-only `(cf_clearance, User-Agent)` capture replayed on the retried POST, bounded retries into a structured error; owner-verified live pass. A forum-side Turnstile CAPTCHA gate (appeared during UAT) is detected and routed to web login as fallback — Phase 12
- ✓ Deep-link hardening — every entry path (custom scheme, clipboard, in-comment link, ShareExtension, iPad tab modal) routes through one `GalleryURLParser` that normalizes and rejects spoofed input; `URLClient` deleted; unsupported links get a distinct non-retryable error whose context drops access-bearing URL components; modal replacement awaits real sheet dismissal instead of a fixed 1s delay, and the routing path no longer sleeps 500ms before swapping a loading toast for an error toast. Backed by a new UI-test target on a non-default retrying `UITests` plan with hermetic fixtures — 9 UI tests covering cold and warm lifecycles on iPhone plus the iPad class — Phase 13

- ✓ Dynamic Type and assistive-technology accessibility (A11Y-01/A11Y-02) — 26 plans, owner-signed sampled visual/runtime evidence, retained semantics and motion gates, and current iOS 27 regression gates; best-effort scope with explicit accepted/deferred/unmeasured limits — Phase 16
- ✓ Screenshot capture foundation, website screenshots, Release isolation and the landed size-class layout (CAP-17-01 fixture part, CAP-17-04 amended, CAP-17-06 bounded part, CAP-17-07 amended): checksummed offline real-gallery fixtures, the owner-approved website image set (192 coordinates, 2026-11-04 recapture), a Release build with no capture code, and the size-class migration verified with the owner's idiom census. Reduced scope; moved parts go to Phase 18 (now Phases 19 and 20) — Phase 17

<!-- Added at the v3.0.0 close (2026-12-09). -->

- ✓ Replace WaterfallGrid with a custom SwiftUI `Layout` (DEP-04): the spike closed GO, `MasonryLayout` shipped and WaterfallGrid was removed; quick task 261015-tx1 later replaced masonry with an aligned `LazyVGrid` (Phase 2, v3.0.0)
- ✓ Replace SwiftUIPager with a native paging `ScrollView` (DEP-05): a paging `ScrollView` rather than a page-style `TabView` (D-04), so it can freeze its swipe while zoomed; the owner passed all 16 parity rows on device and SwiftUIPager was removed (Phase 3, v3.0.0)
- ✓ Modernize adaptive layout (UIARCH-01): no screen-metric reads, `DeviceUtil` gone, the AppPackage source tree free of `GeometryReader`, and `TouchHandler` retired for native gestures (Phase 5, v3.0.0)
- ✓ Universal device orientation (UIARCH-03): the custom orientation client, mask, reader preference and portrait-forcing effects are gone and rotation is left to iOS (Phase 5, v3.0.0)
- ✓ Rename `GenericList` to `GalleryList` (UIARCH-02, rescoped: decomposition rejected by the owner on 2026-07-13) (Phase 6, v3.0.0)
- ✓ Numeric text polish, fewer `ZStack`s and `#Preview` previews (POLISH-01, POLISH-02, POLISH-03) (Phase 10, v3.0.0)
- ✓ Privacy-first analytics through TelemetryDeck (ANALYTICS-01): four flow families on a type-closed, privacy-redacted signal vocabulary; its opt-out was later replaced by the first-launch analytics choice (CONSENT-18-01) (Phase 14, v3.0.0)
- ✓ Continued background downloads: a user-started gallery download keeps running after backgrounding through `BGContinuedProcessingTask`, with the system progress UI (Phase 15, v3.0.0)
- ✓ First-launch age wall and analytics choice (AGE-18-01, CONSENT-18-01): shown once to everyone, upgraders included; Minimal, Basic or Full with nothing pre-selected, no SDK call before the choice, and a Settings picker (Phase 18, v3.0.0)
- ✓ Comment moderation in every build (UGC-18-01): a report action on every comment, a posting warning on a filter match, and blocking by E-Hentai member ID with a Blocked Users list in Settings; the published contact link was dropped (owner decision) (Phase 18, v3.0.0)
- ✓ Native report form (UGC-18-01, native report route): it reads the site's form first, sends only to the gallery's site, is never retried, and never stores or logs the email (Phase 18.1, v3.0.0)
- ✓ Reader page tracking on one reader position source, with committed UI tests for the rebuild paths and RTL page sync; `MKSellsDigitalGoods` is `NO` (DIST-18-01, app part) (Phase 18, v3.0.0)
- ✓ Visual regression in four parts (VIS-18-01, CAP-17-02, CAP-17-03 and the moved parts of CAP-17-01 and CAP-17-06): deterministic PR checks, nightly native visual policy tests, an advisory base-versus-head report and an acceptance pass for a new language; plus a daily, read-only live-parsing check (VIS-19-01) (Phase 19, v3.0.0)
- ✓ 3.0 distribution (REL-18-01, DIST-18-01 marketplace flavor, DIST-18-02, DIST-18-03, CAP-17-05, MKT-18-01, DEV-18-01): an AltStore PAL marketplace build with the same features, the PAL source and listing with the store screenshots, CI notarization and publishing, the release mechanics, and the two real-device checks (Phase 20, v3.0.0)
- ✓ Final analytics revision with install source (ANALYTICS-02): the install signal carries the distribution channel and Minimal sends nothing else (Phase 20, v3.0.0)

### Active

<!-- Current milestone scope; REQ-IDs in REQUIREMENTS.md. -->

- [ ] The target features listed under Current Milestone

Carried candidates: TAG-01 (native tag management page) shipped with the #462 port (the native My Tags page); TAG-02 (tag actions in a context menu) shipped in part with that port and is extended by the #466 Copy submenu; LOAD-01 (loading skeletons) stays a future candidate.

The follow-ups carried from the v3.0.0 close are listed in `.planning/STATE.md` under Deferred Items.

### Out of Scope

<!-- Explicit boundaries to prevent re-adding. -->

- **Accessibility Nutrition Label recommendation or universal conformance guarantee**: owner superseded the original Phase 16 bar on 2026-09-15. Preserve the approved limitations in `milestones/v3.0.0-phases/16-dynamic-type-accessibility/16-VERIFICATION.md`; future work must not describe proxy or unreached evidence as measured passes.

- **ParserFeature complexity refactor** (extract per-field sub-parsers) — real value but rides on nothing else here; deferred to a future milestone
- **DownloadClient decomposition** (555+ line files) — large standalone refactor; deferred
- **Broad client-layer tests beyond networking/cookie/image** (Reading/Home/Search/Favorites features) — deferred; this milestone covers only the seams already being reworked
- **Post-release v2 schema migrations + migration-mock cleanup**: kept out of the v3.0.0 phases. Two models still moved to v2 through quick tasks: `Setting` before the `3.0.0` tag (261015-tx1) and `GalleryHistoryEntry` after it (261126-iq9)
- **Session cookies → Keychain (at-rest migration)** — dropped per D-01 as out of milestone (sideload-distribution reliability tradeoff); QUAL-01 covers cookie-logging privacy only, not at-rest storage
- **Any visual redesign** — the UI-architecture tasks are mechanism swaps, not re-skins; behavior/appearance parity required
- **Re-enabling `function_body_length` / `cyclomatic_complexity` / `type_body_length`** — kept disabled; `ParserFeature` relies on it and it wasn't requested

## Context

- **v3.0.0 closed on 2026-12-09.** 21 phases (1 to 20 and the inserted 18.1), 365 plans and 576 tasks, from the requirements on 2026-07-09 to the last phase on 2026-12-08; the `3.0.0` release tag dates from 2026-11-12. All 45 v1 requirements are Complete and every phase is verified. The open items were acknowledged at the close; the follow-ups are carried in `.planning/STATE.md` (Deferred Items). The planning record is archived in `.planning/milestones/` (`v3.0.0-ROADMAP.md`, `v3.0.0-REQUIREMENTS.md`, `v3.0.0-MILESTONE-AUDIT.md` and `v3.0.0-phases/`).
- **Codebase**: about 92,000 lines of Swift in the app shell, the share extension and `AppPackage/Sources`, and about 108,000 in unit and UI tests.
- **Codebase map** lives at `.planning/codebase/` (STACK, ARCHITECTURE, STRUCTURE, CONVENTIONS, TESTING, INTEGRATIONS, CONCERNS).
- **Both parity-risk spikes closed GO**: the WaterfallGrid swap (Phase 2) and the SwiftUIPager swap to a paging `ScrollView` (Phase 3).

## Constraints

- **Tech stack**: Swift tools 6.4, iOS/iPadOS 27 minimum, SwiftUI + TCA (1.26.2 package floor) + swift-sharing; Xcode-only build/test (bare `swift build` fails); SwiftLint runs as a build-tool plugin.
- **Parity**: Foundation changes cause no user-facing behavior or appearance regressions.
- **Schema**: Persisted `@Shared` models carry a `SchemaVersion` and change through the progressive schema-migration engine; `Setting` and `GalleryHistoryEntry` are at v2, the other models at v1.
- **Lint**: SwiftLint-as-error; never suppress, disable, or add `// swiftlint:disable` without explicit user permission.
- **Reference privacy**: Never record the name of any local project consulted for implementation references in any repository artifact (see AGENTS.md) — absolute and non-waivable.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Combine→async/await stays in this milestone (not split out) | One coherent modernization milestone; sequence it after the isolated dep removals | ✓ Validated in Phase 4 |
| Spike-first for WaterfallGrid→Layout and SwiftUIPager→TabView | "Bet on native parity" items that can genuinely fail; reading is core UX | ✓ Both spikes closed GO: `MasonryLayout` (Phase 2) and a paging `ScrollView` rather than `TabView` (Phase 3, D-04) |
| Avoid `GeometryReader`; prefer size classes / `containerRelativeFrame` / `onGeometryChange` / `ViewThatFits` | Most cases don't need it; it's greedy and layout-disruptive | ✓ Phase 5: the AppPackage source tree has no `GeometryReader` |
| Retire `TouchHandler` via `SpatialTapGesture.location` + `MagnifyGesture.startAnchor` | Native gestures (iOS 17+) cover all three uses; kills a global singleton | ✓ Phase 5 (the reader reads native gesture values); `TouchHandler.shared` removed in Phase 8 |
| Remove auto-lock (use iOS built-in per-app lock); **keep** background blur | OS app-lock supersedes the custom biometric flow; app-switcher blur stays as standalone privacy | ✓ Validated in Phase 7 |
| `@Shared` models edited in place at v1 until v3.0.0 ships | No released data to migrate from pre-release; defers first real v2 to post-release | ⚠️ Revisit: `Setting` moved to v2 before the `3.0.0` tag (quick task 261015-tx1, decision E03); `GalleryHistoryEntry` moved to v2 after it (261126-iq9) |
| De-`Util` package-wide (incl. `URLUtil`, `AppUtil`) | Injected clients over singletons/global helpers; consistent architecture | ✓ Validated in Phase 8 |
| Keep `URLUtil`/`FileUtil`/`AppInfo` as pure namespaces, not thin client wrappers (D-06) | Pure deterministic helpers gain no substitutability from a client wrapper | ✓ Validated in Phase 8 |
| Drop the cookies→Keychain at-rest migration; QUAL-01 audits cookie logging only (D-01) | Sideload-distribution reliability tradeoff; out of milestone rather than deferred | ✓ Validated in Phase 8 |
| Fold in networking/cookie/image tests, `.private.filterValue` fix; defer Parser/Download refactors | Coupled concerns are cheap while their seams are open; standalone refactors are separate scope | ✓ Tests validated in Phase 8; `.private.filterValue` fixed in Phase 9 (QUAL-03) |
| Recommended sequence: small-blast deps → swaps/spikes → migrations (#8/#13) → architecture (#10/#11/#12/#14/#15/#19) → concerns (#16–18,#20) → lint capstone (#9) | Minimize churn; write new code to the new bar; lint ratchets last | ✓ Followed: migrations in Phase 4, architecture in Phases 5 to 8, concerns in Phase 9, lint capstone last in Phase 11 |
| Expand the TCA trait migration to the complete 66-site compiler inventory | D-11 found 45 presentation scopes, 11 Store scopes, and 10 reducer Scope initializers rather than the expected 24 sites | ✓ Owner-approved and validated in Phase 4 |
| Deep-link entry paths converge on one `GalleryURLParser`; `URLClient` is deleted rather than refactored | A single parse/normalize/reject seam is what makes spoofed-input rejection and destination correctness testable; a second URL abstraction only re-splits it | ✓ Validated in Phase 13 |
| Deep-link correctness is proven by a real UI-test target on a second, non-default `UITests` plan | Routing bugs live in the app's actual launch/foreground lifecycle, which TestStore cannot reach; keeping the plan non-default holds the ordinary scheme unit-only and fast | ✓ Validated in Phase 13 |
| Masonry grid columns derive from the `Layout`'s own container width via an adaptive rule (min cell width 185pt, min 2 columns); all cells share one identical flexible width; exact 2/4/5 count parity dropped | Owner requirement is stable, content-independent tiling at any width, not exact counts; kills the deprecated `UIScreen.main` + `isPadWidth` reads at the grid call site | ✓ Phase 2; superseded by quick task 261015-tx1 (an aligned `LazyVGrid` with adaptive columns) |
| Accessibility closes through bounded evidence and explicit owner dispositions | Unreached sites, speech activation and contrast limits cannot be converted into universal guarantees | ✓ Phase 16 signed off; 26/26 consolidated checks passed |
| Keep native iOS 27 title/search behavior and existing reader index synchronization | Owner accepted focus limitations and the native VoiceOver mock page 1-to-41 evidence; withdrawn workarounds are not pending deliverables | ✓ Phase 16; retain page-agreement regressions |
| Current closing gates require zero failures and zero test Repetition nodes | A retried green result does not establish a first-try pass | ✓ Phase 16 FeatureTests and full iPhone/iPad UI gates |
| Reduce Phase 17 and move snapshot regression, the 384 export and AltStore images to Phase 18 (owner decision) | 3.0 needed the capture foundation and website screenshots first; moved work is recorded as moved, never as satisfied | ✓ Phase 17 closed 2026-11-05; the moved parts closed in Phase 19 and the AltStore images in Phase 20; the 384 export was dropped on 2026-11-06 (owner decision) |
| The website image set satisfies the screenshot-export requirement (CAP-17-04, amended) | The communicated website contract is iPhone-only: 192 coordinates, current set from the 2026-11-04 recapture (owner decision) | ✓ Phase 17 |
| Accept the idiom → size-class migration that landed before snapshot coverage, verified by reducer tests, one simulator pass and an owner idiom census | The migration had already landed in quick task `261015-duo-session-record`; the owner kept all five remaining idiom reads | ✓ Phase 17; Phase 19 closed the visual checks (VIS-18-01) |
| Rework reader page tracking to one source of truth instead of more patches (owner decision, product lead decision) | Several copies of "the current page" reconciled by timing rules caused the WR-01 class of bugs | ✓ Phase 18: one reader position source, with UI tests for the rebuild paths and RTL page sync |
| Ask for analytics consent at first launch instead of an opt-out (CONSENT-18-01 replaces ANALYTICS-01's opt-out) | Guideline 5.1.1 needs consent even for anonymous usage data | ✓ Phase 18; install source added in Phase 20 (ANALYTICS-02) |
| Crash reports may start before the age wall is answered (AGE-18-01, clarified 2026-12-08) | Crash reports are not analytics data | ✓ `CrashReporter.start()` runs first in the launch path |
| Report comments to E-Hentai only, warn before posting, and block by member ID (UGC-18-01, owner decisions 2026-11-05) | Guideline 1.2 needs reporting and blocking in every build; a member ID survives a name change | ✓ Phase 18; native report form in Phase 18.1 |
| AltStore PAL is the only marketplace listing for 3.0, with the same features as the GitHub IPA (owner decision) | Something is hidden only if Apple objects | ✓ Phase 20 |
| Plans create no tags and set no release order (REL-18-01, amended 2026-11-05, owner decision) | Tagging stays with the owner | ✓ Phase 20; the v3.0.0 close created no tag (`3.0.0` exists since 2026-11-12) |
| Deliver visual regression as four parts: blocking deterministic PR checks, nightly native policy tests, an advisory screenshot report and an acceptance pass (VIS-18-01, D-29 to D-38) | Owner decision of 2026-11-30, within v3 | ✓ Phase 19 |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-13 at the start of milestone New Platforms & Requested Features*
