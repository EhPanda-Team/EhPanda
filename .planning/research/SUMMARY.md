# Project Research Summary

**Project:** EhPanda
**Domain:** Native SwiftUI + TCA client for an E-Hentai / ExHentai gallery site: two new native platforms (macOS, visionOS) plus 15 requested features on the existing iOS and iPadOS app
**Researched:** 2026-12-13
**Confidence:** HIGH for codebase facts and SDK availability (read from the code and the 27.2 SDKs); MEDIUM for site behaviour (taken from fixtures and public clients, not run against a signed-in account); LOW where marked UNVERIFIED in the sections below

## Executive Summary

EhPanda is a single-store TCA app with a local `AppPackage/` and a thin `App/` shell. The milestone adds 16 targets. Research finds that none of them needs a new third-party package for the features (system frameworks and existing modules cover them), and that the only new dependency is Sparkle, and only for a Mac distribution build. Every feature is an extension of an existing seam: the list pipeline in `GalleryClient`, the reader in `ReadingView`/`AdvancedList`/`ReadingReducer`, the `Setting` model with optional fields, and the `Request`/`Parser` pair for site writes.

The recommended approach has three parts. First, build the platform seams before any platform UI: the package compiles only for iOS today, and the UIKit uses (haptics, pasteboard, image types, background processing, sheet and web views) must sit behind a small neutral vocabulary and a CI build gate for macOS and visionOS. Second, treat the 15 features as they were ordered by dependencies: small detail items first, then the reader as one sequence, then favorites with a shared batch request, then account writes, then the list filter pipeline, with the 41 new languages last. Third, deliver macOS before visionOS, as a single multiplatform target with a sandboxed Developer ID build, Sparkle updates and a sheet-to-window reader.

The main risks are write safety and private API. Site writes (favorite moves, profile clone, GP-spending limit reset, image upload) currently go through a request layer that retries failed POSTs up to four times and does not verify the response; each new write needs one attempt, a response check and a re-read of site state. Move must use the site's favorites form, never the add call, because the add call wipes the favorite note. The volume-button feature relies on private API that cannot be tested in CI and whose compatibility with the marketplace build is unknown. The other risks are the `Setting` model (a non-optional field resets every user's preferences), the filter pipeline (a fully hidden page can stall pagination), and the locale checker (it is written for six locales and does not check plural categories).

## Key Findings

### Recommended Stack

No new package for the 15 features. Use SwiftUI scroll APIs (`onScrollGeometryChange`, `onScrollTargetVisibilityChange`, `ScrollPosition`) for the reader, a small `UISheetPresentationController` bridge for the iPad tag-search sheet (SwiftUI detents do not cover this case), `GlassEffectContainer`/`glassEffect` (with a `Canvas` fallback) for the swipe-close bubble, `PhotosPicker` plus ImageIO for image search, `Kanna` for the new `home.php` and `exchange.php` pages, and string catalogs for the 47 languages. A hand-written multipart builder (about 40 lines, with an injectable boundary) replaces any multipart library. For the platforms: `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)]` resolves and builds; Sparkle 2.10.1 is added only through a macOS-conditional module (`UpdaterClient`); `WebView(WebPage)` is a candidate to replace three `WKWebView` representables on both new platforms, pending a spike.

**Core technologies:**
- SwiftUI scroll and visibility APIs: current-page detection at the reader edges (O-2), already used in the reader, so house style.
- `UISheetPresentationController` bridge: grows the iPad gallery sheet for tag search (#434), since SwiftUI sheets cannot do it.
- `GlassEffectContainer` / `Canvas` metaball: the swipe-close bubble (#479); Canvas is the only variant that also works where Liquid Glass is unavailable.
- `PhotosPicker` + ImageIO: the image-search picker and downscaled JPEG upload (#254); no photo-library permission is needed.
- Private hardware-button hook behind a `VolumeButtonClient` with a `noop` value and runtime-resolved symbols (#467): the one private-API item; the only route that works in the spike.
- Sparkle 2.10.1 behind `.when(platforms: [.macOS])` (macOS updates): the only new package.
- `WebView(WebPage)` (SwiftUI, macOS 26+ and visionOS 26+): proposed replacement for the `WKWebView` wrappers on the new platforms, after a spike.

**Version and toolchain facts:** Xcode 27.2, Swift tools 6.4, language mode 6, iOS 27 minimum today. Pinned packages are current except Kingfisher, Sentry and ColorfulX, which need no bump for this milestone.

### Expected Features

**Must have (table stakes):**
- O-1 READ-FLAG-THUMB: a reader opened from a thumbnail must leave the gallery in History. The code already records on Detail; the failing path is not reproduced (trace first).
- O-2 READER-CURRENT-PAGE: a short first or last page must play its animation at the scroll edges.
- #466 TAG-COPY and #341 TITLE-COPY: a Copy submenu with three items on tags; two Copy items on the title, disabled when the Japanese title is missing.
- #434 TAG-SEARCH-IPAD: the iPad sheet grows while tag search is pushed and shrinks after Back.
- #479 READER-SWIPE-CLOSE: threshold, cancel, no trigger while zoomed, the X button kept, an escape action for VoiceOver.
- #305 FAVORITES-ACTIONS: Move through the site's favorites form (keeps the note), Remove from any row, signed-in only.
- #338 LANDSCAPE-WIDTH: width limit for the vertical reader in landscape, not for horizontal modes.
- #350 PROFILE-CLONE: copy the one existing profile into the new EhPanda profile; skip when there is more than one.
- #467 VOLUME-PAGING: reader-only setting, off by default, silent failure, volume restored.
- #321 LOCAL-BLOCK-RULES: My Tags hidden flags first, then own rules (title, uploader, tag, namespace) on every site list.
- #254 IMAGE-SEARCH: pick a photo, upload, show the result list, with no-hits and rate-limit states.
- R-2 IMAGE-LIMIT: quota bar, GP and Credits, Reset or 24-hour Unlock with a confirmation that states the cost.
- R-4 MULTI-SELECT: Favorites (Move, Remove) and Downloads (Delete, Pause, Resume) only.
- MORE-LANGUAGES: 47 locales (41 new), RTL checks for ar, he and ur, persian declined.

**Should have (differentiators):**
- Hidden-galleries count with reveal (block rules); explicit-search exemption for a blocked tag.
- Reset from the reader's limit error; one favorites request for many galleries.
- Neutral file name and EXIF-free JPEG for image search; ExHentai support; similarity toggle.
- Reduce Motion variant of the bubble (keeps the size cue, drops the morph).

**Defer or decline:**
- Search, Block and header items on the tag menu (#466, decided).
- Notes editing on favorites, commenter hiding, regex rules, filtering of Favorites, History or Downloads (decided).
- Image-limit regeneration timer (the site shows none; the wiki rate varies with load).
- Sync of block rules or filters (waits for a device spike); inverted volume mapping.

### Architecture Approach

The 15 features attach to existing seams and add a few modules. Site calls go through clients (`FavoritesClient`, `ImageLimitClient`, a bulk-capable request); cross-screen state goes through one in-memory `favoriteMarks` overlay read at render time, so eight list hosts update together. Filtering happens in the client layer, so pagination and "no more results" stay correct. The reader keeps its one position source (`ReaderPosition`), and the swipe-close state machine stays view-local and sends only the dismiss action at the end of a drag. Settings get optional fields with `decodeIfPresent`, so no schema bump. The volume hook is isolated in its own iOS-only module.

**Major components:**
1. `GalleryList` row-action seam (`GalleryRowActions`): one context-menu builder plus an optional selection binding, used by items 7 and 15, replacing the ad hoc Read menu in both layouts.
2. `FavoritesClient` plus `favoriteMarks` overlay: one bulk-capable add, move and remove path for single rows, the heart menu and multi-select.
3. Block-rules engine in `AppModels` (pure matcher, `.blockRules` key, screen beside Blocked Users), applied by `GalleryClient` and `HomeClient`, with `hiddenCount` on results.
4. `ImageLimitFeature` / `ImageLimitClient`: shared by the Account settings row and the reader's limit error, so the reader and Settings do not depend on each other.
5. `VolumeButtonClient`, `SheetDetentBridge` (UIKit, iOS-only), `CloseSwipe` state machine: the three isolated pieces that need platform guards.
6. Platform seams (`PlatformImage`, colour, haptic style, interface style, pasteboard, `UpdaterClient`) and the `ApplicationClient`/`DeviceClient`/`HapticsClient` platform values.

### Critical Pitfalls

1. **Write retries and unverified success** (site writes): give every new write `attempts: 1`, parse the response (a 2xx with the wrong page is a failure), and re-read site state before offering a retry. Applies to Favorites, profile, limit reset and image upload.
2. **Move through the add call wipes the favorite note**: use the favorites form (`ddact=fav0..fav9`, repeated `modifygids[]`) for Move and Remove; build it from `[URLQueryItem]`. The date-keeping check is UNVERIFIED and must run on a simulator before Move ships.
3. **GP and Credits spent without informed consent**: re-read the cost before the confirmation, state Credits conversion, never reach the spend path from automation or a retry loop, use typed units (GP and kGP).
4. **`Setting` reset on a non-optional field**: `Setting.init(currentFrom:)` decodes most fields strictly; every new field uses `decodeIfPresent`; add a test that decodes a captured v2 blob.
5. **Filtered pages stall pagination**: filter in one pure function before storing; treat a fully hidden page with a next page as a continue, capped; keep the first-page empty case out of "not found".
6. **Volume hook breaks silently or changes audio**: runtime-checked private symbols, teardown on every exit path, a device checklist (silent switch, headphones, battery, call, Stage Manager).
7. **509 placeholder has three copies**: `509s.gif` (1,009 bytes, SHA-1 `6a0379fb64e30cc810f1ef368f586d714beddb04`) must be added to the enum, the downloader's suffix list and size gates together.
8. **Account data in public fixtures**: capture signed-in pages once, scrub identifiers, diff before commit; label synthetic fixtures.

### Platform findings

- Build a single multiplatform app target (iOS, iPadOS, macOS, visionOS) with per-SDK plist, entitlements and signing settings; Mac Catalyst and "Designed for iPad" are out.
- About 20 modules compile on visionOS unchanged; UIKit leaks sit at the bottom of the graph (`AppTools`, `AppModels`, `ApplicationClient`, `DeviceClient`, `HapticsClient`, `BackgroundProcessingClient`, `ClipboardClient`, `ImageClient`, `LibraryClient`). The visionOS compile stopped at `ReadingFeature` and `HomeFeature`; `GalleryFeature`, `SearchFeature`, `FavoritesFeature` and `DownloadsFeature` were not reached. macOS compile was blocked behind `AppTools`/`AppModels`; the upper layers are estimated from a source scan (about 95 UIKit-family tokens and about 120 macOS-missing SwiftUI symbols).
- Sandbox on for the Mac app (downloads and caches land in the container; unsandboxed, they would land in the user's real folders). Fallback: unsandboxed with one file-location seam. The Sparkle sandbox path is unverified.
- Mac reader: sheet first, then a `WindowGroup(for:)` window that needs a per-gallery store; the modal gallery route becomes a push on Mac (largest navigation change).
- Mac has no share extension in this milestone; `ShareLink` replaces `UIActivityViewController`.
- visionOS: no volume paging, no haptics, no background processing, no Live Text translation, no alternate icons; the `.ipa` is packaged like the iOS release and published in a separate AltStore-format source file.
- Distribution: Developer ID notarization via `notarytool`, Sparkle EdDSA keys, a new protected release job; no new Apple records created by research.

## Implications for Roadmap

The 15 features (A to F from the feature research) and the two platforms (P1 to P5 from the platform research) are interleaved below. Phase numbering continues from 21. The order respects three hard constraints: P1 (platform seams and compile gates) first; reader items before the account phase that shares the reader's limit UI; MORE-LANGUAGES last, because the catalog checker fails any key missing in any shipped locale.

Suggested phase order:

### Phase 21: Platform seams and compile gates (P1)
**Rationale:** Both platforms and several features add UIKit or private-API uses; the seams and CI gates must exist first so that later features do not add more platform debt.
**Delivers:** `Package.swift` platforms list; neutral types for image, colour, haptic style, interface style and pasteboard; platform values for `ClipboardClient`, `HapticsClient` (with the additive intensity and selection closures for #479), `BackgroundProcessingClient`, `ImageClient`, `DeviceClient`, `ApplicationClient`; modifier wrappers (`scrollEdgeEffect`, glass, toolbar placements, keyboard types); macOS and visionOS build jobs in CI; iOS parity checks.
**Addresses:** Enables all platform phases; keeps features off the UIKit bill.
**Avoids:** Parallel UIKit growth in feature code (Pitfall 24 and the platform research's "platform-shaped" features).
**Research flag:** Standard patterns for the seams; the macOS compile for upper modules needs a real build (not yet done).

### Phase 22: Detail copy and iPad tag-search sheet (A)
**Rationale:** Small, no site risk; lands the shared copy helper and the sheet bridge that later phases reuse.
**Delivers:** #466 Copy submenu (flattened into accessibility actions); #341 title Copy items; #434 sheet bridge (iOS-only, driven by path state, shrink after the pop transition).
**Uses:** `ClipboardClient`, `URLUtil` tag-search builder, `SheetDetentBridge` (sibling of `HomePaneSheet`).
**Avoids:** Pitfall 20 (sheet flicker: no `asyncAfter`), Pitfall 22 (copy accessibility, locale without tag translation).
**Research flag:** Needs iPad verification on simulator and a device for the sheet; the landscape width limit is a known system limit.

### Phase 23: Reader (B)
**Rationale:** Items share `ReadingView`, `AdvancedList` and `ReadingReducer`, so they are serialized as one sequence.
**Delivers, in order:** O-1 trace and fix (record the open in one place, `ReadingReducer` `.onPresented`); O-2 edge rule or a separate "animate-visible" set (not a change to the current-page meaning); #338 width limit applied as an inset inside rows, with a `Setting` optional field; #479 swipe-close state machine and bubble; #467 volume paging last, behind `VolumeButtonClient`.
**Uses:** scroll geometry APIs, `GlassEffectContainer` or Canvas bubble, the extended `HapticsClient`, runtime-resolved private hook.
**Avoids:** Pitfalls 8, 10, 11, 12, 13, 23.
**Research flag:** Needs device testing (haptics, glass over images, the volume hook matrix). Resolve the O-2 design choice first (see open questions).

### Phase 24: Favorites and multi-select (C)
**Rationale:** Foundations 1 and 2 (row-action seam, `FavoritesClient` plus overlay) are shared by #305 and R-4, so they must land together.
**Delivers:** `GalleryRowActions` in `GalleryList`; `favoriteMarks` overlay; batch favorites request (`ddact`, repeated `modifygids[]`, `attempts: 1`, response check); #305 heart menu, row and grid menus; R-4 selection on Favorites (reducer-owned `Set`) and Downloads (pause only `.active`, resume only `.inactive`, one confirmation).
**Uses:** `FavoritesClient`, `Request+Favorites.swift`, `SelectionToolbar`.
**Avoids:** Pitfalls 2, 3, 4, 21.
**Research flag:** Verify on a simulator that Move keeps the favorited date and note before Move ships (UNVERIFIED).

### Phase 25: macOS app shell (P2)
**Rationale:** Mac is the larger platform and the navigation change touches the shared reducers, so it lands while the feature work is fresh and before the Mac-specific feature columns.
**Delivers:** multiplatform target settings; `Window` scene; `NSApplicationDelegateAdaptor` twin; sidebar `TabView`; gallery detail as a pushed destination on Mac; Settings scene; file locations and sandbox entitlements; `WebView(WebPage)` spike and adoption; download keep-awake without `BGContinuedProcessingTask`.
**Uses:** Phase 21 seams.
**Research flag:** Needs designer review where the proposal (a sheet on Mac) and the code plan (push) differ; `WebPage` cookie seeding and the challenge flow need a spike.

### Phase 26: macOS reader, commands and polish (P3)
**Rationale:** Adopts the feature columns for Mac (keyboard page turning, selection idioms, context menus) once the shell exists.
**Delivers:** reader window (sheet first, then window); keyboard and menu commands; pointer and hover; swipe-action and context-menu equivalents; drag and drop; Live Text on AppKit; Mac UI test plan.
**Research flag:** Reader-in-a-window with one app store needs a design spike; the sheet fallback is safe.

### Phase 27: Account: profile clone and image limit (D)
**Rationale:** Both extend `SettingFeature` and the site account pages; the reader part of R-2 needs Phase 23's reader to be stable.
**Delivers:** #350 profile clone (fetch, create, select the new profile by cookie, submit, diff; a pending marker so a partial failure is retried); R-2 `home.php` and `exchange.php` parsers, `ImageLimitClient`, quota row with clamp and no countdown, confirmation with cost re-read, `509s.gif` in all three detectors, reader error action.
**Uses:** `EhSettingClient`, `ImageLimitFeature`, `ImagePlaceholderFingerprint`.
**Avoids:** Pitfalls 1, 5, 6, 7, 8, 19.
**Research flag:** Needs signed-in fixture capture on a device (not possible by script); reset and unlock form fields are UNVERIFIED.

### Phase 28: Mac distribution (P4)
**Rationale:** Depends on the Mac app existing; end-to-end blocked until a Developer ID certificate is created by the account holder.
**Delivers:** `UpdaterClient` with Sparkle 2.10.1 (macOS-conditional); `Config/Mac.xcconfig`; signing, notarization, DMG and appcast job in a protected environment; first real update test.
**Research flag:** Sparkle through a transitive binary framework in a sandbox, and whether the individual App Store Connect key can call the notary service, are UNVERIFIED; prepare with ad-hoc signing and a dry run.

### Phase 29: Block rules and image search (E)
**Rationale:** Blocking changes list results; image search results are a list and inherit the pass.
**Delivers:** shared pure filter (`kept`, `hiddenCount`) used by all list reducers and Home sections; gdata tag fill in chunks of 25 with pauses; rules model (`.blockRules`), screen beside Blocked Users; image-search request (multipart, one attempt, `upld` host constant), `SearchSource` for keyword or image, next-page cursor from the final URL, `PhotosPicker` entry.
**Avoids:** Pitfalls 9, 14.
**Research flag:** Image-search wire facts (throttle text, size and format limits, ExHentai host) need a signed-in check; verify whether the site already hides Hidden tags on Popular and Toplists.

### Phase 30: visionOS app (P5)
**Rationale:** Cheapest platform after P1 but smallest audience; can move ahead of Phase 26 if headset demand rises.
**Delivers:** `xros` destination with wrappers filled in; `HomePaneSheet` and reader variants; ornaments where useful; translation, alternate icons and volume paging off; visionOS UI test plan; `.ipa` packaging; separate AltStore-format source; deploy step.
**Research flag:** The compiler did not reach the upper feature modules on visionOS; expect about a dozen more symbols. The visionOS simulator runtime was not installed on the research machine.

### Phase 31: Languages (F)
**Rationale:** Last, so that all strings exist first; the checker and the six-locale constants must be extended before locales are added.
**Delivers:** 41 new locales in `knownRegions`, all catalogs, `App/InfoPlist.xcstrings`; plural category table in `check_catalogs.py` (CLDR-based); `CatalogTextTests` and visual and UI-launch locale lists extended; RTL pass (ar, he, ur) on the reader, control panel and Front Page cell; a sampled acceptance pass.
**Avoids:** Pitfalls 15, 16, 17.
**Research flag:** Each locale's iOS selectability is UNVERIFIED (Persian was declined for this reason); exact CLDR categories must come from the Xcode version in use.

### Phase Ordering Rationale

- P1 first: both platforms and the UIKit-using features depend on its seams and CI gates.
- Features A and B before the platform shells: they are iOS-only in their current form and cheap to finish; their UIKit parts go through the P1 seams.
- C before P2: the Mac multi-select and row-action idioms reuse the shared seam built in C.
- D after the Mac shell: the account and limit surfaces are shared with Mac settings; the reader part of R-2 needs B stable.
- E after D and before P5: list filtering is the most cross-cutting change; the visionOS shell should not have to chase it.
- F strictly last: any string added after it blocks the checker for all locales.

### Research Flags

Phases needing deeper research or device work during planning:
- **Phase 23 (Reader):** gesture conflicts, glass and haptics on device, volume hook matrix (silent switch, headphones, battery), O-2 design choice.
- **Phase 24 (Favorites):** the Move date and note behaviour must be checked on a simulator (UNVERIFIED).
- **Phase 25 (Mac shell):** reader window model, `WebPage` cookie seeding and challenge flow, designer review of sheet versus push.
- **Phase 27 (Account):** signed-in captures of `home.php`, `exchange.php`, the profile create response and the full uconfig form (none can be captured by script).
- **Phase 28 (Mac distribution):** Sparkle sandbox and embedding, notary key access, certificate creation.
- **Phase 29 (Filters and image search):** image-search throttle and limits, ExHentai host, site handling of hidden tags in explicit searches.
- **Phase 30 (visionOS):** unreached upper modules; runtime on the runner.
- **Phase 31 (Languages):** iOS selectability per locale, CLDR categories.

Phases with standard patterns (research can be skipped):
- **Phase 21 (Seams):** pattern-based; the list of root errors is already known.
- **Phase 22 (Detail copy):** existing toast, clipboard and menu patterns; only the sheet bridge needs iPad checks.
- **Phase 24 (Favorites, the non-Move parts):** the existing `UnfavorGalleryRequest` pattern and `GalleryList` structure.

## Open Questions and Conflicts Between Research Files

- **O-2 approach:** architecture proposes an edge rule on the current page; pitfalls warn that changing the current-page meaning breaks resume and progress and propose a separate "visible enough to animate" set. Recommendation: the separate set, with the current-page rule unchanged.
- **Multi-select mechanism:** features suggest `List(selection:)` for the list layout; stack research and pitfalls prefer a reducer-owned `Set` in both layouts (the grid has no selection API, and row taps conflict with high-priority gestures). Recommendation: reducer-owned selection; a `List(selection:)` spike is optional.
- **Image-search fields:** stack and architecture list `fs_exp`; features say the current live form has no `fs_exp` field, and pitfalls list it from a public client. Recommendation: send the fields the live form shows (`sfile`, `f_sfile`, `fs_similar`, `fs_covers`) and verify.
- **Image-search host:** `upld.e-hentai.org` (stack, features), `upload.e-hentai.org` (architecture; both answered). Recommendation: `upld` as primary, one constant, `upload` as the older alias.
- **ExHentai image-search endpoint:** two different hosts in public clients; both answered only for a guest. UNVERIFIED for signed-in use.
- **Block rules storage:** architecture proposes `appStorage` through `AppSharedKeys`; pitfalls propose a separate `@Shared` key with its own versioned model. Both keep the rules out of `Setting`; choose one in planning.
- **Profile clone source:** features and pitfalls agree on the one-profile rule; the parse path differs (`parseEhSetting` lists profiles, `parseProfileIndex` does not).
- **Catalog count:** sources give 25, 26 or 27 catalogs; roughly 1,150 keys across six locales. Re-count in planning.
- **Locale count:** six languages ship (plus `Base`) in `knownRegions`; 47 target means 41 added.
- **Remove confirmation:** heart tap stays without confirmation (decided); row and multi-select Remove need an explicit decision (features recommend confirmation for bulk).
- **Marketplace build and private API:** the volume hook may or may not survive marketplace review; the stack research suggests compiling the live hook out of the marketplace flavour if review objects. This reverses the "same features everywhere" rule and needs an explicit owner decision before Phase 23 closes.
- **Mac sheet versus push:** the design proposal and the code plan differ for the gallery detail route; needs a design decision in Phase 25.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | SDK facts read from the 27.2 interfaces; no new package needed; site wire facts MEDIUM |
| Features | MEDIUM | Code behaviour HIGH; signed-in site behaviour (home.php, exchange.php, Move, profile create) UNVERIFIED |
| Architecture | HIGH | Integration points read from the current tree; site requests MEDIUM |
| Pitfalls | HIGH for code-grounded items; MEDIUM for site items | Several site items marked UNVERIFIED and need device or signed-in checks |
| Platforms | HIGH for iOS-side seams and API availability (compiled); MEDIUM for macOS upper layers (estimated); LOW for distribution and sandbox | visionOS runtime and Mac runtime not tested |

**Overall confidence:** MEDIUM. The codebase and SDK facts are solid; the site-side behaviour, the signed-in pages, the private-API policy and the Mac distribution path each need a verification step inside their phase.

### Gaps to Address

- **READ-FLAG-THUMB cause:** not reproduced by reading the code. Trace on a device in Phase 23 before writing the fix.
- **Move keeps the favorited date and note:** UNVERIFIED; check on a simulator in Phase 24 before Move ships.
- **Signed-in site pages:** `home.php`, `exchange.php`, Reset and Unlock forms, the profile create response, full uconfig form. Capture once in Phase 27 with identifiers stripped.
- **Image search wire facts:** size and format limits, throttle wait, ExHentai host. Check signed in during Phase 29.
- **Volume hook and marketplace review:** whether notarization or review rejects private selectors (UNVERIFIED); device checklist in Phase 23.
- **Sparkle in a sandbox and notary access:** spike in Phase 28 with the certificate; keep the unsandboxed fallback in mind.
- **`WebView(WebPage)` for cookie seeding and the challenge flow:** spike in Phase 25.
- **visionOS and macOS compile for upper modules:** build gates in Phase 21 must cover `GalleryFeature`, `SearchFeature`, `FavoritesFeature` and `DownloadsFeature`.
- **iOS selectability of each new locale:** check each against the iOS 27 language list before translation (Phase 31).
- **Design coverage:** every new UI surface (bubble, folder picker, selection mode, limit row, filter rules editor, Mac sidebar and reader window) needs a design snapshot before its phase is planned.
- **Account-data scrubbing:** every captured fixture needs a scrub and diff step in its plan.

## Sources

### Primary (HIGH confidence)
- Repository code at the paths cited in the research files (`AppPackage/Package.swift`, `ReadingFeature/*`, `GalleryFeature/*`, `NetworkingFeature/Request*.swift`, `AppModels/Persistent/Setting.swift`, `AppModels/Persistence/AppSharedKeys.swift`, `Scripts/catalog/check_catalogs.py`, `.github/workflows/*`).
- Xcode 27.2 / iPhoneOS and visionOS 27.2 SDK interfaces; macOS 27.2 SDK; `xcodebuild` probe builds for visionOS Simulator and macOS (compiler output, not runtime).
- Bundled fixtures under `AppPackage/Sources/TestingSupport/Resources/Parser/` (favorites form, settings page).
- Live public checks, guest only (image-search form and redirect, rate-limit text, `509.gif` and `509s.gif` size and hash on both hosts, `/tag/` URL responses).
- Repository planning notes: `.planning/PROJECT.md`, `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`.

### Secondary (MEDIUM confidence)
- Community wiki pages on image limits, gdata API limits and gallery points (fetched 2026-12-13; may change).
- Public source of other E-Hentai clients for favorites bulk fields and image lookup fields (not run against a signed-in account).
- Apple developer documentation for Sparkle integration, notarization, App Sandbox and SwiftUI scene APIs (API availability checked against the SDKs).

### Tertiary (LOW confidence, needs validation)
- Site behaviour for signed-in home and exchange pages, Move date keeping, profile create side effects, ExHentai upload host, image-search size and format limits, PAL and notarization treatment of private selectors, runtime behaviour of the volume hook, visionOS runtime on the CI runner, iOS selectability of candidate locales.

---
*Research completed: 2026-12-13*
*Ready for roadmap: yes*
