---
phase: "25"
slug: "in-app-filters-for-site-lists"
status: verified
# threats_open = count of OPEN threats at or above block_on severity (the blocking gate)
threats_open: 0
open_total: 0
below_threshold_open: 0
accepted: 14
accepted_deferred: 0
asvs_level: 1
block_on: high
created: "2026-12-25"
audited_head: c3fc62757
closed_at: "2026-12-25"
updated: "2026-12-25"
---

# Phase 25 - Security

> Per-phase security contract: threat register, accepted risks, and audit trail.
> Audited on branch `develop` at HEAD `c3fc62757` (including Phase 25 verification fix `d483bc74d`).
> Config: `security_enforcement` true, ASVS level 1 (a mitigation counts when it is present in the cited source and tests), block on `high`.
> Read-only audit: no application code or test file was changed; no xcodebuild run was repeated (latest recorded gate and test evidence is in `25-VERIFICATION.md`).

**Verdict: SECURED, 0 open threats, 0 accepted-deferred threats.** All 42 threats extracted from `25-01-PLAN.md` through `25-15-PLAN.md` (28 mitigated threats `T-25-01` to `T-25-28`, 14 accepted low-severity threats `T-25-SEC-01` to `T-25-SEC-14`) are closed. Summary files `25-01-SUMMARY.md` through `25-15-SUMMARY.md` carry no `## Threat Flags` sections. Six non-blocking informational/low unregistered observations (`UF-1` to `UF-6`) are recorded below.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| App storage to model | `siteFilterRules` JSON in `UserDefaults` is decoded into `SiteFilterRules` at launch and on change | persisted rule objects, `schemaVersion` |
| Site HTML & gdata to engine | Titles, uploaders, HTML tags, and gdata `tags`/`uploader` cross into `Gallery` and `SiteListFilter` | untrusted strings, tag arrays, ratings, page counts |
| Signed-in cookies to My Tags filter | `cookieClient.didLogin` gates whether cached `user.myTags` Hidden sets participate in filtering | login boolean, cached `MyTags` |
| Typed input to stored rules | Free text, tag keys, and namespace picks typed in `FilterRuleEditorView` become stored rules | user-authored strings, `UUID` |
| Tag database to suggestions | Local in-memory `tagTranslator.translations` feeds `TagSuggestionView` with `siteSuggestions: []` | local translation entries (no site suggestion requests) |
| Search & pagination to site | Search queries and auto-skip continuation send requests through existing site clients | query text, pagination cursors/page indices |
| Site lists to excluded library views | Favorites, History, Recently Viewed, and Downloads must never read site list filters | isolation boundary (`FILTER-09`) |
| Global filter to Popular on-device criteria | Persisted `globalFilter` rating and page range apply client-side to Popular | rating integer, page bound strings |
| Reducer state to UI & accessibility | Filtered-empty views, skip-cap footers, and Home sections expose state without leaking rules or hidden counts | generic copy, `Load More` / `Reload` actions |
| Hardware keyboard focus to deletion | iPad Full Keyboard Access `Command-Delete` resolves focused rule ID via `UIFocusSystem` | `filter-rule-row-<UUID>` identifier |
| Launch environment to storage (`DEBUG` only) | `EHPANDA_UITEST_FILTER_RULES` seeds rules on stubbed non-visual-host launches | JSON rule preset |
| Snapshot factories & height tool to source | Snapshot factories seed isolated suites; `snapshot_heights.py` writes committed heights | synthetic fixtures, integer heights |
| Live signed-in check to verification docs | Temporary live account state for `FILTER-07` must stay out of tracked reports and logs | outcomes, kinds, namespaces |

Note on unmodified boundaries: Phase 25 made zero changes to `AppPackage/Sources/ParserFeature/` or `AppPackage/Sources/CookieClient/` (`git diff --name-only a79226043..c3fc62757` is empty for both), and added no third-party dependencies in `AppPackage/Package.swift` (the four dependency bumps `da183e79e`, `7d5b00af3`, `6d7605826`, `484bf3d16` are separate `chore(deps)` commits).

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation / evidence | Status |
|-----------|----------|-----------|----------|-------------|-----------------------|--------|
| T-25-01 | Tampering | `SiteFilterRules` decoding | medium | mitigate | `AppPackage/Sources/AppModels/Filters/SiteFilterRules.swift:3-11` declares `SchemaVersion<SiteFilterRules> = 1` with `SchemaV1.version = 1`; `AppPackage/Sources/AppModels/Persistence/SchemaVersion.swift:56-68` throws `DecodingError.dataCorrupted` outside `1...Model.currentSchemaVersion` so `Sharing` resets to the default `SiteFilterRules()`. `AppPackage/Sources/AppModels/Filters/SiteFilterRule.swift:52-65` rejects blank values, unknown kinds, and non-canonical values (`rule.value == value`). Tested in `AppPackage/Tests/AppModelsTests/SiteFilterRulesTests.swift:54-66` and `AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift:65-74`. | closed |
| T-25-02 | Denial of Service | `SiteListFilter.hides` | medium | mitigate | `AppPackage/Sources/AppModels/Filters/SiteListFilter.swift:49-69` uses `Set<String>` lookups (`hiddenTagKeys`, `uploaders`, `tagKeys`, `namespaces`) and `Gallery.titleMatches(_:)` (`AppPackage/Sources/AppModels/Gallery/Gallery.swift:77-79`), which delegates to `String.caseInsensitiveContains(_:)` (`AppPackage/Sources/AppTools/Extensions.swift:92-94`: `range(of: other, options: .caseInsensitive) != nil`). No regular expressions or user-supplied patterns are evaluated. Tested in `SiteFilterRulesTests.swift:127-140` and `SiteListFilterTests.swift:77-156`. | closed |
| T-25-03 | Denial of Service | `SiteListSkip` | medium | mitigate | `AppPackage/Sources/AppModels/Filters/SiteListSkip.swift:16,59-69` caps automatic continuation at `maximumHiddenPages = 5`, setting `isCapped = true` and returning `.capped` once reached. Tested in `AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift:296-312` (see `UF-1` for zero-addition advancing cursors). | closed |
| T-25-SEC-01 | Information Disclosure | Rule values | low | accept | `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift:163-167` persists `siteFilterRules` locally via `.appStorage("siteFilterRules")`. Repository grep across `AppPackage/Sources/` confirms zero logging, analytics, or network references to `siteFilterRules`, `SiteFilterRule`, or `SiteListFilter`. | closed (accepted, AR-25-01) |
| T-25-04 | Tampering | `galleriesWithTitles` enrichment | medium | mitigate | `AppPackage/Sources/NetworkingFeature/Request+GalleryTitles.swift:21-31` keeps HTML rows intact when a gdata entry is absent, stores gdata tags in `result.metadataTags` without replacing rendered `result.tags`, and fills `result.uploader` only when the HTML uploader is nil or whitespace-empty. Tested in `AppPackage/Tests/NetworkingFeatureTests/GalleryTitlesEnrichmentTests.swift:9-58` (5 tests). | closed |
| T-25-05 | Spoofing | `EHPANDA_UITEST_FILTER_RULES` preset | medium | mitigate | `AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift:23-39,122-160,325-334,500-502` reads the key only inside `#if DEBUG`, only when `shouldStubNetwork && !shouldUseVisualTestHost`, and routes every decoded item through `SiteFilterRuleKind(rawValue:)` and `SiteFilterRule(kind:value:)` (malformed JSON returns `[]`; invalid entries are dropped via `compactMap`, see `UF-6`; duplicates are rejected by `rules.insert`). Tested in `AppPackage/Tests/AppFeatureTests/UITestStubTests.swift:179-227`. | closed |
| T-25-SEC-02 | Information Disclosure | Preset reader | low | accept | Zero logger, `OSLog`, or `print` calls in `AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift`; `#if DEBUG` only. | closed (accepted, AR-25-02) |
| T-25-06 | Tampering | `FilterRulesReducer.deleteTapped` (and keyboard delete) | medium | mitigate | `AppPackage/Sources/SettingFeature/FilterRules/FilterRulesReducer.swift:66-68` deletes by `UUID` under `withLock` via `SiteFilterRules.remove(id:)` (`SiteFilterRules.swift:40-42`), making an unknown ID a no-op. Commit `d483bc74d` added `FocusedRuleObserver` (`AppPackage/Sources/SettingFeature/Platform/FocusedRuleObserver.swift:97-102,139-151`) and a hidden `Command-Delete` shortcut (`AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift:84-124`) gated by `store.editor == nil && !store.isEmpty` and strict `filter-rule-row-<UUID>` validation (`FilterRulesReducer.swift:109-118`). Tested in `AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift:61-75,117-142` and `AppPackage/Tests/HostedViewTests/FilterRulesKeyboardDeleteTests.swift:13-43`. | closed |
| T-25-07 | Information Disclosure | Rule values in `FilterRules` UI | medium | mitigate | Zero `analyticsClient`, logger, `OSLog`, or `print` references in `AppPackage/Sources/SettingFeature/FilterRules/`; rules remain solely in local `@Shared(.siteFilterRules)` storage. | closed |
| T-25-SEC-03 | Denial of Service | Long or many rules | low | accept | `AppPackage/Sources/SettingFeature/FilterRules/FilterRulesView.swift:22-37,140-147` renders rows inside a lazy `List` with `.lineLimit(nil)` wrapping for user-authored rule sets. | closed (accepted, AR-25-03) |
| T-25-08 | Denial of Service | Load More in filtered-empty view and footer | medium | mitigate | `AppPackage/Sources/AppComponents/StateViews.swift:82-185` (`SkipCapFooter`, `FilteredEmptyView`) triggers `loadMoreAction` once per tap; `FrontPageReducer.swift:234-240`, `WatchedReducer.swift:272-278`, `ToplistsReducer.swift:287-295`, `SearchReducer.swift:297-303`, and `GallerySearchReducer.swift:262-268` each reset `skip` on explicit tap and dispatch one `.fetchMoreGalleries`, keeping auto-skip bounded at 5 pages per gesture. Tested in `AppPackage/Tests/HostedViewTests/FilteredEmptyStateTests.swift:83-97,124-140`. | closed |
| T-25-09 | Information Disclosure | Filtered-empty copy | medium | mitigate | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` (`gallery_list.filtered_empty.{title,more_available,end_of_list}`, `gallery_list.skip_cap.footer_note`) uses fixed sentences containing no hidden count, rule kind, or rule value. Tested in `AppPackage/Tests/HostedViewTests/FilteredEmptyStateTests.swift:62-122`. | closed |
| T-25-SEC-04 | Spoofing | Not Found versus filtered-empty | low | accept | `AppPackage/Sources/GalleryListComponents/GalleryList.swift:180-191` renders `errorView` when `loadingState.failed != nil` and `FilteredEmptyView` only when `filteredEmptyState != nil && loadingState == .idle`; `SiteListSkip.swift:27-32` returns `.siteEmpty` when `rawCount == 0`. Tested in `FilteredEmptyStateTests.swift:99-107` and `SiteListFilterTests.swift:247-253`. | closed (accepted, AR-25-04) |
| T-25-10 | Tampering | Editor save | medium | mitigate | `AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorReducer.swift:77-84,196-203` constructs `candidate` through `SiteFilterRule(id:kind:value:)`, checks `canConfirm` (`!siteFilterRules.containsDuplicate(...)`), and persists only via `insert(_:)` / `replace(_:)` under `withLock`, rejecting blank, malformed, unknown-namespace, and duplicate entries. Tested in `AppPackage/Tests/SettingFeatureTests/FilterRuleEditorReducerTests.swift:252-277,375-388`. | closed |
| T-25-11 | Information Disclosure | Tag suggestions | high | mitigate | `AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorView.swift:83-91` passes `siteSuggestions: []` and local in-memory `tagTranslator.translations` into `TagSuggestionView`, with zero client or network requests in `FilterRuleEditorReducer` or `TagSuggestionView.swift:115-145`. Typed rule text never leaves the device. | closed |
| T-25-12 | Denial of Service | Live validation | low | mitigate | `AppPackage/Sources/SettingFeature/FilterRules/FilterRuleEditorReducer.swift:142,225-235` debounces validation and accessibility announcements by `validationPause` (500 ms) using `.cancellable(id: CancelID.liveCheck, cancelInFlight: true)`. Duplicate checks use normalized equality comparisons with no regex. Tested in `FilterRuleEditorReducerTests.swift:192-227,351-373`. | closed |
| T-25-13 | Denial of Service | Automatic continuation across site lists | medium | mitigate | `FrontPageReducer.swift:165,200,206-220`, `WatchedReducer.swift:203,238,244-262`, `ToplistsReducer.swift:216,252,259-277`, `SearchReducer.swift:228,263,269-287`, and `GallerySearchReducer.swift:187,229,234-252` all gate auto-continuation with `SiteListSkip` (`maximumHiddenPages = 5`). Tested in `SiteListFilterTests.swift:281-312`, `FrontPageFilteringTests.swift:82-120`, `WatchedFilteringTests.swift:62-96`, `ToplistsFilteringTests.swift:129-166`, `SearchFilteringTests.swift:92-122`, and `GallerySearchFilteringTests.swift:100-129` (see `UF-1`). | closed |
| T-25-14 | Tampering | Live re-filtering | medium | mitigate | All six site-list reducers compute `siteListFilter` and `visibleGalleries` dynamically from `@SharedReader(.siteFilterRules)` with no fetch effect triggered by rule changes; `GalleryList.swift:165` only drives animation on `refilterValue`. Tested in `PopularFilteringTests.swift:129`, `ToplistsFilteringTests.swift:168`, `WatchedFilteringTests.swift:124`, `SearchFilteringTests.swift:144`, and `GallerySearchFilteringTests.swift:131`. | closed |
| T-25-SEC-05 | Information Disclosure | Analytics | low | accept | Every `analyticsClient.send` call in `HomeFeature`, `SearchFeature`, and `GallerySearch` sends only existing enum/shape payloads; `SearchReducer.swift:209-221` buckets raw `response.galleries.count` (not filtered or hidden counts) and transmits no rule values. | closed (accepted, AR-25-05) |
| T-25-15 | Denial of Service | Search continuation | medium | mitigate | `AppPackage/Sources/SearchFeature/SearchReducer.swift:269-287` and `AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift:234-252` bound automatic continuation via `SiteListSkip` (`maximumHiddenPages = 5`). Tested in `AppPackage/Tests/SearchFeatureTests/SearchFilteringTests.swift:58-74,92-122` and `AppPackage/Tests/GalleryFeatureTests/GallerySearchFilteringTests.swift:63-79,100-129`. | closed |
| T-25-16 | Elevation of Privilege | Excluded lists (`FILTER-09`) | high | mitigate | `AppPackage/Tests/AppToolsTests/SiteFilterExclusionSourceTests.swift:4-49` scans `FavoritesFeature`, `HomeFeature/History`, `DownloadsFeature`, and `SearchFeature/SearchRootReducer.swift` and fails on any mention of `siteFilterRules` or `SiteListFilter`. Independent grep confirms zero matches; `GalleryList.swift:93` defaults `refilterValue` to `.inactive`. Live `FILTER-07` check confirmed Favorites remained unfiltered (`25-VERIFICATION.md:184,325`). | closed |
| T-25-SEC-06 | Information Disclosure | Queries and rules | low | accept | Search queries follow existing site requests unchanged; local rule values are never transmitted. | closed (accepted, AR-25-06) |
| T-25-17 | Tampering | Popular rating and page range | medium | mitigate | `AppPackage/Sources/AppModels/Filters/SiteListFilter.swift:113-133` mirrors `AppPackage/Sources/AppModels/Utilities/URLUtil.swift:257-278`: requires `advanced`, activation flag, `2...5` minimum rating, and positive integer page bounds with `minimum <= maximum`. Tested in `AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift:158-194`. | closed |
| T-25-18 | Denial of Service | Toplists continuation | medium | mitigate | `AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift:50,65-67,197,259,291,305` keeps an independent `SiteListSkip` per `ToplistsType` in `rawSkip`, capping automatic requests at 5 per period per gesture. Tested in `AppPackage/Tests/HomeFeatureTests/ToplistsFilteringTests.swift:73-166`. | closed |
| T-25-SEC-07 | Information Disclosure | Popular filter values | low | accept | Popular criteria are evaluated locally in `SiteListFilter` and sent nowhere new. | closed (accepted, AR-25-07) |
| T-25-19 | Denial of Service | `setPopularGalleries` / `syncCard` | medium | mitigate | `AppPackage/Sources/HomeFeature/HomeReducer.swift:117-134` clears `currentCardID = ""` and returns early when `visiblePopularGalleries` is empty, and clamps `cardPageIndex` to `0...lastIndex` otherwise, preventing out-of-bounds crashes. Tested in `AppPackage/Tests/HomeFeatureTests/HomeFilteringTests.swift:87-131`. | closed |
| T-25-20 | Tampering | Home live filter changes | low | mitigate | `AppPackage/Sources/HomeFeature/HomeReducer+Body.swift:312-314` handles `.filtersChanged` solely with `state.syncCard()` and returns `.none` (no network fetch). Tested in `HomeFilteringTests.swift:106-131` (see `UF-2`). | closed |
| T-25-SEC-08 | Information Disclosure | Home analytics | low | accept | `AppPackage/Sources/HomeFeature/HomeReducer+Body.swift:78-82,103,136` and `HomeSheetReducer.swift:100` send unchanged payloads containing no rule data. | closed (accepted, AR-25-08) |
| T-25-21 | Denial of Service | Home loading overlay | low | mitigate | `AppPackage/Sources/HomeFeature/HomeNavigationView.swift:32-36` shows `LoadingView` only while `store.popularLoadingState == .loading && store.popularGalleries.isEmpty`; `HomeReducer+Body.swift:229-242` sets `popularLoadingState = .idle` before `setPopularGalleries(galleries)` even when all galleries are hidden. Tested in `AppPackage/Tests/HostedViewTests/HomeFilteredEmptyLayoutTests.swift:95` and `HomeFilteringTests.swift:87-103`. | closed |
| T-25-22 | Information Disclosure | Home filtered-empty view | medium | mitigate | `AppPackage/Sources/HomeFeature/HomeSectionsView.swift:52-59` renders `FilteredEmptyView(kind: nil, description: .homeFilteredEmptyDescription, action: nil)` and `hiddenToplists` with `action: nil`: fixed copy (`HomeFeature/Resources/Localizable.xcstrings`), no hidden count, and no link to rules. Tested in `HomeFilteredEmptyLayoutTests.swift:65-93`. | closed |
| T-25-SEC-09 | Tampering | Home placeholder rows | low | accept | Section visibility logic in `HomeReducer.swift:97-109` and `HomeSectionsView.swift:108-118` affects presentation only with no data integrity impact. | closed (accepted, AR-25-09) |
| T-25-23 | Denial of Service | Ranking rows and More cards | low | mitigate | `AppPackage/Sources/HomeFeature/GalleryRankingCell.swift:93` and `HomeView+Sections.swift:774` apply `.lineLimit(2)` alongside fit-based stacking. Tested in `AppPackage/Tests/HostedViewTests/HomeAccessibilitySizeLayoutTests.swift:74-305` (17 tests). | closed |
| T-25-24 | Denial of Service | Carousel card | low | mitigate | `AppPackage/Sources/HomeFeature/HomeSlideshowSizing.swift:23-32` caps width with `min(preferredWidth, minimumHeight * maximumAspectRatio)` and `fittingWidth(availableWidth:)`; `GalleryCardCell.swift:85,168` and `HomeGalleryInformation.swift:203` enforce `.lineLimit(2)`. Tested in `AppPackage/Tests/HostedViewTests/HomeCarouselCardLayoutTests.swift:77-125` (6 tests). | closed |
| T-25-SEC-10 | Information Disclosure | Ranking/More layout | low | accept | Layout-only changes in Plan `25-11`; no data flow changes. | closed (accepted, AR-25-10) |
| T-25-SEC-11 | Information Disclosure | Carousel layout | low | accept | Layout-only changes in Plan `25-12`; no data flow changes. | closed (accepted, AR-25-11) |
| T-25-25 | Tampering | Seeded snapshot rules | low | mitigate | `AppPackage/Tests/VisualSnapshotTests/Matrix/BrowsingScenarios.swift:104-143` and `SettingsScenarios.swift:100-115` write `@Shared(.siteFilterRules)` only inside factory functions; `AppPackage/Tests/VisualSnapshotTests/Matrix/SnapshotMatrixCase.swift:198-229,293` isolates each coordinate via `makeIsolatedAppStorage()`. `Scripts/lint/app_storage_isolation.py:39-44` documents `VisualSnapshotTests` as out of scope of the trait check because it uses `makeIsolatedAppStorage()`, while enforcing `.isolatedAppStorage` across all Swift Testing suites (`fast_check.sh` passed in `25-VERIFICATION.md:239,273`). | closed |
| T-25-SEC-12 | Information Disclosure | Snapshot fixture values | low | accept | Factories seed only committed public synthetic fixture strings (`"Visual Fixture"`, `"Hidden Visual Fixture"`, `"female:catgirl"`, `"Kudo Eru"`, `"reclass"`, `"sample"`). | closed (accepted, AR-25-12) |
| T-25-26 | Tampering | Committed snapshot heights | low | mitigate | `Scripts/visual/snapshot_heights.py:252-261,283-329` (`apply`) refuses `.viewport` states, incomplete proposals, non-integer values, and values below device height before writing any file; `check-sources` verified `148 states, heights read back` (`25-VERIFICATION.md:236`). | closed |
| T-25-SEC-13 | Denial of Service | Long captures | low | accept | Plan `25-14` serialized long capture commands through the local `/tmp/br-73/fairlock.sh` queue script (not tracked in `Scripts/`); accepted as local developer/CI tooling only. | closed (accepted, AR-25-13) |
| T-25-27 | Information Disclosure | Signed-in `FILTER-07` check | high | mitigate | `.capture/` and `.airbuild/` are gitignored (`.gitignore:20`, `.git/info/exclude:14`) and `git ls-files .capture .airbuild` is empty. Grep across all Phase 25 planning docs finds zero cookies, `ipb_member_id`, `ipb_pass_hash`, `igneous`, `cf_clearance`, account names, member IDs, or personal tag lists (see `UF-4` for the temporary test rule strings and public gallery IDs recorded in `25-VERIFICATION.md`). | closed |
| T-25-28 | Repudiation | Gate results | medium | mitigate | `25-VERIFICATION.md` records each gate command, exit code, count, log path, isolated rerun result, advisory attribution, 42-screenshot matrix, live `FILTER-07` check, VoiceOver, and DeviceHub result following the verification status rule. | closed |
| T-25-SEC-14 | Tampering | Advisory base | low | accept | `25-VERIFICATION.md:283` records the exact advisory base and head (`e81dade6a037` -> `51d5ae09bd1e`) and notes `e81dade6a` precedes Phase 25 planning (`a79226043`). | closed (accepted, AR-25-14) |

*Note on My Tags cookie isolation (`FILTER-07`, `FILTER-11`):* All seven filtering reducers (`HomeReducer+Body.swift:236,264,291`, `FrontPageReducer.swift:165,200,271`, `PopularReducer.swift:152`, `ToplistsReducer.swift:216,252`, `WatchedReducer.swift:203,238,323`, `SearchReducer.swift:228,263,348`, `GallerySearchReducer.swift:187,229`) refresh `state.isSignedIn = cookieClient.didLogin` on every response and gate `myTags` in `siteListFilter` / `popularListFilter` on `isSignedIn ? user.myTags : nil`. Tested in `SiteListFilterTests.swift:127-156` and `PopularFilteringTests.swift:97`.

*Counts (2026-12-25): 42 threats; 28 mitigated (closed), 14 accepted low (closed), 0 accepted-deferred, 0 open.*

### Accepted-deferred threats

None.

---

## Unregistered Flags (observations with no threat in any plan; none blocking)

`25-01-SUMMARY.md` through `25-15-SUMMARY.md` carry no `## Threat Flags` sections. These observations came from auditing the source code and verification docs directly.

| Flag | Severity | File:line | Note and suggested follow-up |
|------|----------|-----------|------------------------------|
| UF-1 | low | `AppPackage/Sources/AppModels/Filters/SiteListSkip.swift:38-40` | When `addedRawCount == 0` and `pageNumber.advances(from: previous)`, `nextPage` returns `.fetchNext` without incrementing `consecutiveHiddenPages` (intentional per `25-06-PLAN.md` T-25-13 and `SiteListFilterTests.swift:281-294` so overlapping shifted pages still advance). A misbehaving or malicious server emitting endless duplicate pages with advancing cursors could bypass the 5-page cap until cursors stop advancing. Consider adding a higher absolute zero-addition ceiling per gesture if upstream pagination ever loops. |
| UF-2 | info | `AppPackage/Sources/HomeFeature/HomeReducer.swift:69-71` | `homeFilterValue` passes `user.myTags` without gating on `isSignedIn`, unlike `siteListFilter` and `popularListFilter` (`HomeReducer.swift:61-67`). It is used only as a SwiftUI `.onChange` / `.animation` trigger (`HomeNavigationView.swift:47,108`), and `.filtersChanged` only runs `state.syncCard()` with zero fetch, so signed-out Home filtering still ignores cached `My Tags`. Gating `homeFilterValue` on `isSignedIn` would avoid redundant `syncCard()` calls if `user.myTags` changed while signed out. |
| UF-3 | info | `AppPackage/Sources/SettingFeature/Platform/FocusedRuleObserver.swift:139-151` | For `UIFocusItem` instances that do not conform to `UIAccessibilityIdentification` (such as `SwiftUI.AccessibilityNode`), `ruleID(for:)` falls back to `object.value(forKey: "accessibilityIdentifier")` after checking `object.responds(to: NSSelectorFromString("accessibilityIdentifier"))`. Read-only lookup, active only while `store.editor == nil && !store.isEmpty`, and constrained to the strict `filter-rule-row-<UUID>` prefix (`FilterRulesReducer.swift:109-118`). |
| UF-4 | info | `.planning/phases/25-in-app-filters-for-site-lists/25-VERIFICATION.md:325`, `25-15-SUMMARY.md:60` | Both docs record the temporary test tag (`other:ai generated`), temporary uploader rule (`TMDlixin250`), and four public gallery IDs (`3861952`, `3861951`, `3861917`, `4428135`) used in the `FILTER-07` check, whereas `T-25-27`'s plan text specified outcomes, kinds, and namespaces only. No account names, cookies, member IDs, or personal tag lists appear anywhere in tracked files, and raw `filter07-verify.log` stays ignored under `.capture/`. |
| UF-5 | info | `AppPackage/Sources/AppComponents/TagSuggestionView.swift:341` | Pre-existing `TagTranslationHandler.analyze(readingText:translations:)` (reused by `FilterRuleEditorView`) runs a fixed literal regex (`/\S+:".+?"|".+?"|\S+:\S+|\S+/`) against typed tag text for local tokenization. Not user-supplied regex; `SiteListFilter` itself evaluates zero regex. |
| UF-6 | info | `AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift:325-334` | `filterRules(_:)` uses `compactMap` when decoding `EHPANDA_UITEST_FILTER_RULES`: malformed JSON yields `[]`, while a single invalid rule entry in an otherwise valid JSON array is dropped without discarding valid sibling entries. Safe (`#if DEBUG`, stubbed non-visual-host launches only); noted for accuracy alongside `T-25-05`. |

Checked and clean: no `user.myTags` leak into signed-out filtering in `siteListFilter` / `popularListFilter`; no `siteFilterRules` or `SiteListFilter` reference in `FavoritesFeature`, `HomeFeature/History`, `DownloadsFeature`, or `SearchRootReducer.swift`; no analytics, OSLog, or network emission of rule values or hidden counts; no committed `.capture/` or `.airbuild/` artifacts; no cookies or credentials in Phase 25 planning or verification docs; no new third-party dependencies added by Phase 25.

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-25-01 | T-25-SEC-01 | Rule values stay in local `UserDefaults` (`siteFilterRules`) with no logging, analytics, or network transmission (low) | Plan `25-01` | 2026-12-25 (audit) |
| AR-25-02 | T-25-SEC-02 | `EHPANDA_UITEST_FILTER_RULES` preset reader is `#if DEBUG` only and logs nothing (low) | Plan `25-02` | 2026-12-25 (audit) |
| AR-25-03 | T-25-SEC-03 | `FilterRulesView` uses a lazy `List` with unwrapped rows; rule sets are user-authored and small (low) | Plan `25-03` | 2026-12-25 (audit) |
| AR-25-04 | T-25-SEC-04 | Filtered-empty vs Not Found follows reducer state strictly (`loadingState.failed` vs `filteredEmptyState`) (low) | Plan `25-04` | 2026-12-25 (audit) |
| AR-25-05 | T-25-SEC-05 | Analytics payloads are unchanged and emit no rule values or hidden counts (low) | Plan `25-06` | 2026-12-25 (audit) |
| AR-25-06 | T-25-SEC-06 | Search queries follow existing site requests; rule values never leave the device (low) | Plan `25-07` | 2026-12-25 (audit) |
| AR-25-07 | T-25-SEC-07 | Popular criteria are evaluated locally and sent nowhere new (low) | Plan `25-08` | 2026-12-25 (audit) |
| AR-25-08 | T-25-SEC-08 | Home analytics payloads are unchanged and carry no rule data (low) | Plan `25-09` | 2026-12-25 (audit) |
| AR-25-09 | T-25-SEC-09 | Home section/placeholder visibility has no data integrity impact (low) | Plan `25-10` | 2026-12-25 (audit) |
| AR-25-10 | T-25-SEC-10 | Ranking/More accessibility layout changes introduce no data flow (low) | Plan `25-11` | 2026-12-25 (audit) |
| AR-25-11 | T-25-SEC-11 | Carousel accessibility layout changes introduce no data flow (low) | Plan `25-12` | 2026-12-25 (audit) |
| AR-25-12 | T-25-SEC-12 | Snapshot factories use only committed public synthetic fixtures (low) | Plan `25-13` | 2026-12-25 (audit) |
| AR-25-13 | T-25-SEC-13 | Long captures were serialized through local `/tmp/br-73/fairlock.sh` tooling (low) | Plan `25-14` | 2026-12-25 (audit) |
| AR-25-14 | T-25-SEC-14 | Advisory base/head commits (`e81dade6a037` -> `51d5ae09bd1e`) are recorded in `25-VERIFICATION.md` (low) | Plan `25-15` | 2026-12-25 (audit) |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-25 | 42 | 42 (28 mitigated, 14 accepted low) | 0 | gsd-security-auditor (read-only code/test/config audit at `c3fc62757`) |

---

## Sign-Off

- [x] All 42 threats across `25-01-PLAN.md` to `25-15-PLAN.md` have a disposition (`mitigate` / `accept`)
- [x] All 28 mitigations verified directly against current repository source lines and tests at `c3fc62757`
- [x] All 14 accepted low-severity risks documented in Accepted Risks Log (`AR-25-01` to `AR-25-14`)
- [x] `threats_open: 0` confirmed (`0` open at any severity; `0` accepted-deferred)
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-25 at `c3fc62757`.
