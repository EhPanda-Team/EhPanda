---
phase: 25
slug: in-app-filters-for-site-lists
status: complete
researched: 2026-12-20
head: "6d2aaddaf"
design_updated: "2026-12-19"
design_gate: blocked-ui-spec
---

# Phase 25: In-App Filters for Site Lists - Research

> **Requirements:** `FILTER-01` through `FILTER-12` (`.planning/REQUIREMENTS.md`), with reuse seam for Phase 29 (`ISEARCH-07`)
> **Roadmap:** `.planning/ROADMAP.md` (Phase 25, `UI hint: yes`)
> **Candidate Note:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (#321)
> **Prior Milestone Research:** `.planning/research/ARCHITECTURE.md`, `FEATURES.md`, `PITFALLS.md`
> **UI Spec Status:** `.planning/phases/25-in-app-filters-for-site-lists/25-UI-SPEC.md` (`status: blocked` on `../ehpanda-design/app/ehpanda-app.pen`, Updated `2026-12-19`)

All findings below are verified against `develop` at `6d2aaddaf`. No source code was modified and no `xcodebuild` was run.

---

## 1. Existing Architecture & Gap Analysis

### 1.1 Server-Side Search Filters (`FiltersFeature`) vs New In-App Filter Rules

EhPanda already has a `FiltersFeature` module (`AppPackage/Sources/FiltersFeature/`), which must stay clearly separated from Phase 25's in-app filter rules:

| Aspect | Existing `FiltersFeature` (`Filter`) | New In-App Filter Rules (Phase 25) |
|---|---|---|
| Storage | `@Shared(.searchFilter)`, `@Shared(.globalFilter)`, `@Shared(.watchedFilter)` (`AppModels/Persistence/AppSharedKeys.swift:106-116`) | New dedicated versioned `@Shared` store (recommended: `@Shared(.siteFilterRules)`, see Section 2) |
| Entry point | Toolbar `FiltersButton` sheet on Front Page, Popular, Watched, Search Root, Search, Detail Search | Settings > Account, in the local-to-device section directly below Blocked Users (`AccountSettingView.swift:41-44`), visible both signed in and signed out |
| Enforcement | Encoded into site URL query parameters (`URLUtil.swift:160-231`): `f_cats`, `advsearch`, `f_sto`, `f_sh`, `f_srdd`, `f_spf`, `f_spt`, `f_sfl`, `f_sfu`, `f_sft` | Applied on-device in memory across all site lists (`FILTER-06` to `FILTER-12`) |
| Site coverage gap | `toplistsList` sends no `Filter` params at all (`URLUtil.swift:104-119`); `popularList` sends `globalFilter` (`URLUtil.swift:32-34`), but the site honors `f_cats` only and ignores `f_srdd` (min rating) and `f_spf`/`f_spt` (page range) | Applies My Tags Hidden flags (signed in), own 4 rule kinds on every site list, and Popular's `globalFilter` min rating + page range on-device (`FILTER-08`) |
| Naming guard | Uses `disableLanguage`, `disableUploader`, `disableTags` (site query flags) | Must never reuse those field names or collide with `"Filters"` / `"Blocked Users"` copy |

### 1.2 Blocked Users Precedent (`SettingFeature`)

Blocked Users is the direct architectural and UI peer for the new rules page (`FILTER-01`):

| File | Pattern to Mirror |
|---|---|
| `AppPackage/Sources/AppModels/Moderation/BlockedCommentUser.swift` | Standalone `SchemaVersioned` model kept out of `Setting`; strict throwing `init(from:)` rejects unusable entries; array mutation helpers enforce invariants |
| `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift:154-161` | Dedicated `AppStorageKey` (`"blockedCommentUsers"`); never touches `Setting` |
| `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift:41-44, 130-156` | Local-to-device `Section` shown signed in and signed out; `BlockedUsersRow` is a single combined `Button` with trailing monospaced-digit count (`0` included), `.withArrow()`, `.cellRowHover()`, `.accessibilityLabel` + `.accessibilityValue` |
| `AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingReducer.swift:17-25` | `Delegate` case (`pushBlockedUsers`) handled by `SettingReducer+Body.swift:38-39` -> `present(&state, .blockedUsers(.init()))` |
| `AppPackage/Sources/SettingFeature/SettingPath.swift:12-30, 54-71, 100-118` | Flat `SettingPath` enum, `routeKey`, `onPresentedAction` (`nil` for `@Shared`-backed local screens) |
| `AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersReducer.swift` | Reads `@Shared` directly (no working copy), sorts for display using `localizedStandardCompare`, mutates via `$shared.withLock` |
| `AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift` | Inset-grouped `List` with `.overlay { ContentUnavailableView { Label { TitleWidowGuard } icon: ... } }`, `.scrollContentBackground(.hidden)`, `.background(Color(system: .groupedBackground))` so deleting the last item keeps the grouped background intact, `.platformScrollEdgeEffect(.soft, for: .top)`, immediate destructive trailing swipe + context menu delete |
| `AppPackage/Tests/SettingFeatureTests/BlockedUsersReducerTests.swift` | `@Suite(.isolatedAppStorage)`, `@MainActor` on test methods (not type), `TestStore` assertions on `@Shared` persistence |

### 1.3 My Tags Cache & Hidden Flags (`FILTER-07`, `FILTER-11`)

Verified in `AppModels/Tags/MyTags.swift`, `ParserFeature/Parser+MyTags.swift`, `SettingFeature/SettingReducer+Helpers.swift`, `SettingFeature/SettingReducer+Body.swift`, and `SettingFeature/MyTags/MyTagsReducer.swift`:

- **Storage:** `@Shared(.user)` holds `user.myTags: MyTags?` (`User.swift:48`). It is optional, persisted with `User`, and cleared on logout (`SettingReducer+Body.swift:300`: `state.$user.withLock({ $0 = User() })`).
- **Lifecycle:** `SettingReducer` fetches My Tags automatically at launch when `cookieClient.didLogin` (`SettingReducer+Helpers.swift:45`), after login (`SettingReducer+Body.swift:295`), and when switching host in Account (`SettingReducer+Body.swift:43`). Every mutation in `MyTagsReducer` (`MyTagsReducer.swift:320-360`) and `MyTagEditorReducer` (`MyTagEditorReducer.swift:335-375`) writes back immediately to `state.$user.withLock({ $0.myTags = ... })`.
- **Live observation:** Because every update writes straight to `@Shared(.user)`, any list reducer reading `@SharedReader(.user)` and `@SharedReader(.didLogin)` automatically observes My Tags edits (toggling a set's `isEnabled`, toggling a tag's `isHidden`, adding/removing tags, signing out) with zero extra plumbing.
- **Semantics of Hidden flags:**
  - `MyTagSet.isEnabled: Bool` (`MyTags.swift:133`): only tags inside enabled tag sets take effect.
  - `MyTag.isHidden: Bool` (`MyTags.swift:72`) / `MyTag.kind == .hidden` (`MyTags.swift:89-91`): `isHidden` wins if both `isWatched` and `isHidden` are ever set.
  - `MyTag.name: String` (`MyTags.swift:70`): parsed from `div#tagpreview_<id>[title]` (`Parser+MyTags.swift:38`), giving canonical `namespace:tag` (or a bare tag name without a colon for `temp` namespace tags, per `MyTags.swift:100-108`).
  - **Weights / `EhSetting.tagFilteringThreshold`:** `EhSetting` is transient (fetched only while Host Settings is open; never persisted on `User`). Per `FILTER-07`, Phase 25 applies the boolean `isHidden` flag of tags in enabled `MyTagSet`s, not site weight thresholds.
- **Signed-in check on Popular and Toplists (`FILTER-07`):**
  - Confirmed across `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md:199-201`, `.planning/research/PITFALLS.md:625`, and `NetworkingFeature`: forum sign-in is gated by Cloudflare, so automated scripts cannot verify whether E-Hentai/ExHentai already suppresses Hidden-tag galleries on `/popular` and `/toplist.php` when signed in.
  - **Impact on implementation:** Zero architectural risk; hiding a gallery locally that the site already omitted is an idempotent no-op, while hiding one the site returned satisfies `FILTER-07`. Verify once signed in on a simulator/device during Phase 25 verification (without mutating the account's permanent tag sets).

### 1.4 List HTML vs `gdata` Metadata Enrichment (`FILTER-03`, `FILTER-04`, `FILTER-05`, `FILTER-06`)

Verified in `NetworkingFeature/Request+Gallery.swift`, `Request+GalleryTitles.swift`, `Request+GalleriesMetadata.swift`, and `ParserFeature/Parser+List.swift`:

| Site Display Mode (`Parser+List.swift`) | HTML `gallery.tags` | HTML `gallery.uploader` | `gdata` Already Called? |
|---|---|---|---|
| Minimal (`L59-91`) | Always `[]` (`parsesTags: false`) | Parsed (`parseUploader`) | Yes (`galleriesWithTitles`) |
| Minimal+ (`L59-91`) | Partial (curated list tags) | Parsed (`parseUploader`) | Yes (`galleriesWithTitles`) |
| Compact / Toplists (`L93-128`) | Partial (curated list tags) | Parsed (`parseUploader`) | Yes (`galleriesWithTitles`) |
| Extended (`L130-166`) | Partial (curated list tags) | Parsed (`parseThumbnailPanel`) | Yes (`galleriesWithTitles`) |
| Thumbnail (`L168-203`) | Minimal (only a few highlighted/watched tags) | **Always `nil`!** (not passed in `Gallery.init`) | Yes (`galleriesWithTitles`) |

**Key findings:**
1. **Zero extra network calls required:** All 12 gallery-list requests in `Request+Gallery.swift` ALREADY call `galleriesWithTitles(doc:host:in:)` (`Request+GalleryTitles.swift:10-29`), which calls `GalleriesMetadataRequest` (`gdata` API with `namespace: 1` in chunks of 25) and receives the complete `source.tags` and `source.uploader` for every gallery on the page. Today `galleriesWithTitles` copies only `source.title` and `source.jpnTitle` and discards `source.tags` and `source.uploader`.
2. **Do NOT overwrite HTML `gallery.tags` blindly:**
   - `GalleryDetailCell.swift:239` and `GalleryThumbnailCell.swift:67` display `gallery.tagContents(maximum: setting.listTagsNumberMaximum)`.
   - HTML `gallery.tags` preserves site display ordering, `backgroundColor` (My Tags color fallback before cache loads), and `voteStrength` (`gt` vs `gtl`), and respects Minimal mode's empty list tags.
   - Overwriting `gallery.tags` with `source.tags` would strip `backgroundColor`/`voteStrength`, change displayed tag order across list cells, and risk visual snapshot drift.
   - **Recommended approach:** Add an optional/default-empty field on `Gallery`, e.g. `public var metadataTags: [GalleryTag]? = nil` (decoded via `decodeIfPresent` so existing `Codable` payloads stay valid, and ignored by `Gallery.==` which compares `gid`). In `galleriesWithTitles`, set:
     - `result.metadataTags = source.tags`
     - `if result.uploader == nil || result.uploader?.isEmpty == true { result.uploader = source.uploader }` (fixes Thumbnail mode missing uploader for `FILTER-03`!)
   - Provide a pure helper on `Gallery` (e.g. `var allTagsForFiltering: [GalleryTag]`) that merges `tags` and `metadataTags ?? []` (or prefers `metadataTags` when non-empty, unioned with `tags`). This guarantees:
     - Full `gdata` tag coverage in Minimal, Minimal+, Compact, Extended, Thumbnail, and Toplists (`FILTER-06`).
     - Zero change to rendered list cell tags or existing visual baselines.
     - Seamless unit testing where test fixtures construct `Gallery(tags: ...)` directly without having to populate `metadataTags`.
3. **`gdata` bare-tag namespace mismatch (`"misc"` vs `"temp"`):**
   - **Concrete bug found in `Request+GalleriesMetadata.swift:82`:** `GalleryMetadata.parseTags(_:)` assigns `namespace = "misc"` to colon-less tags returned by `gdata`.
   - However, `TagNamespace` (`AppModels/Tags/TagNamespace.swift:4-18`) has 13 cases and does **not** include `"misc"`; E-Hentai's modern namespace for bare tags is `.temp` (`"temp"`), which `MyTag.searchKeyword` (`MyTags.swift:104`), `GalleryTag.originalName` (`GalleryState.swift:132`), and `SiteTagSuggestion` (`SiteTagSuggestion.swift:60`: `("mis", .temp)`) already use.
   - **Fix:** Normalize bare tags and legacy `"misc"` namespace to `TagNamespace.temp.rawValue` (`"temp"`) in `GalleryMetadata.parseTags` (or both there and inside the filter engine's canonical tag normalizer) so `temp:<tag>` rules, `temp` namespace rules, and bare My Tags Hidden entries all match reliably.

### 1.5 Complete Surface Inventory (`FILTER-06`, `FILTER-08`, `FILTER-09`)

Every gallery-displaying reducer and view in `AppPackage/Sources/` was audited:

#### Filtered Site Lists (7 Reducers + Split-Pane Hosts)

| # | Reducer / Surface | File(s) | Paging Model | Filter Scope | Special Notes |
|---|---|---|---|---|---|
| 1 | `FrontPageReducer` | `HomeFeature/FrontPage/FrontPageReducer.swift`, `FrontPageView.swift` | Cursor (`nextCursor`), plus DateSeek | My Tags Hidden + Own rules | Also has local `.searchable` title keyword (`state.keyword`) that must stay downstream of rule filtering. Mounted both on `HomePath` and `HomeSheetReducer` |
| 2 | `PopularReducer` | `HomeFeature/Popular/PopularReducer.swift`, `PopularView.swift` | Single page (`pageNumber == nil`) | My Tags Hidden + Own rules + **`globalFilter` min rating & page range (`FILTER-08`)** | Reuses existing Global Filters sheet unchanged. Has local `.searchable` title keyword. Mounted on `HomePath` and `HomeSheetReducer` |
| 3 | `WatchedReducer` | `HomeFeature/Watched/WatchedReducer.swift`, `WatchedView.swift` | Cursor (`nextCursor`), plus DateSeek | My Tags Hidden + Own rules | Login-gated. Server keyword search (`state.keyword`). Mounted on `HomePath` and `HomeSheetReducer` |
| 4 | `ToplistsReducer` | `HomeFeature/Toplists/ToplistsReducer.swift`, `ToplistsView.swift` | Page index (`current < maximum`), plus Jump Page | My Tags Hidden + Own rules | 4 independent buckets keyed by `ToplistsType` (`.yesterday`, `.pastMonth`, `.pastYear`, `.allTime`). Auto-skip counters/flags must be per-`ToplistsType`. Has local `.searchable` title keyword. Mounted on `HomePath` and `HomeSheetReducer` |
| 5 | `SearchReducer` | `SearchFeature/SearchReducer.swift`, `SearchView.swift` | Cursor (`nextCursor`), plus DateSeek | My Tags Hidden + Own rules | Handles search results (`SearchRootReducer` -> `SearchPath.search`) |
| 6 | `GallerySearchReducer` | `GalleryFeature/GallerySearch/GallerySearchReducer.swift`, `GallerySearchView.swift` | Cursor (`nextCursor`) | My Tags Hidden + Own rules | Handles ALL tag lists (Detail tag tap, My Tags Show Galleries) and uploader lists (`GalleryView.swift:124`: `uploader:"<name>"`) across Home, Search, Favorites, Setting, and GallerySheet stacks |
| 7 | `HomeReducer` (Home root sections) | `HomeFeature/HomeReducer.swift`, `HomeReducer+Body.swift`, `HomeClient.swift`, `HomeSectionsView.swift`, `HomeView+Sections.swift` | Single page per section | Popular carousel: My Tags Hidden + Own rules + **`globalFilter` (`FILTER-08`)**; Front Page cover wall & Toplists stacks: My Tags Hidden + Own rules | See Section 5 for 6 Home-specific invariants and crash guards |

*(Future seam: Phase 29 Image Search results will pass through the exact same pure filter engine and pagination continuation helper.)*

#### Strictly Excluded Surfaces (`FILTER-09`)

| Surface | File(s) | Verification |
|---|---|---|
| Favorites | `FavoritesFeature/FavoritesReducer.swift`, `FavoritesView.swift` | Never filtered. Note: drilling into a gallery detail and tapping a tag/uploader pushes `GallerySearchReducer`, which IS a site list and IS filtered |
| History | `HomeFeature/History/HistoryReducer.swift`, `HistoryView.swift` | Never filtered |
| Search Root Recently Viewed | `SearchFeature/SearchRootReducer.swift` (`historyGalleries`), `SearchRootView.swift` | Backed by `@Shared(.galleryHistory)` (History); never filtered |
| Downloads | `DownloadsFeature/DownloadsReducer.swift`, `DownloadsView.swift` | Never filtered |

---

## 2. Storage Architecture Decision (`ROADMAP.md` Open Decision)

`ROADMAP.md` and `REQUIREMENTS.md` leave one storage decision for Phase 25 planning:
> Whether block/filter rules are stored through the shared app storage keys or as their own versioned shared model (either keeps them out of `Setting`).

### Comparison Against Repo Persistence Conventions (`AppSharedKeys.swift`, `SchemaMigrator.swift`)

`AppSharedKeys.swift` establishes three clear rules:
1. All persisted app data uses Sharing's `.appStorage("<key>")` (never `fileStorage`), kept whole as a `Codable` value.
2. Every persisted model conforms to `SchemaVersioned` with `SchemaVersion<Self>` (`schemas = [SchemaV1.self]`) so downgrades reject cleanly rather than half-reading unknown shapes.
3. `SchemaMigrator.migrate(_:from:)` (`SchemaMigrator.swift:32`) decodes a top-level JSON **object** (`[String: JSONValue]`), not a bare top-level JSON array.

| Option | Shape in `UserDefaults` | Tradeoffs |
|---|---|---|
| A. Multiple per-kind `@Shared(.appStorage(...))` keys (e.g., 4 keys) | 4 separate JSON arrays | Splits one feature across 4 keys; cross-kind edits and deduplication are non-atomic; no shared schema version; awkward to observe in every list reducer (4 `@SharedReader`s instead of 1) |
| B. Single `@Shared(.appStorage("siteFilterRules"))` bare `[SiteFilterRule]` (like `blockedCommentUsers`) | Top-level JSON array `[{"schemaVersion":1, ...}]` | Works for element-level optional additions, mirrors `BlockedCommentUser`, **but** repeats `schemaVersion` per element and cannot add collection-level metadata (e.g., sync timestamps or global pause) later without a breaking key rename, because `SchemaMigrator` requires a top-level JSON object |
| **C. Single versioned wrapper struct `@Shared(.siteFilterRules)` holding `SiteFilterRules` (Recommended)** | Top-level JSON object `{"schemaVersion":1,"rules":[...]}` under `.appStorage("siteFilterRules")` | **Best of both worlds:** single atomic `@Shared(.siteFilterRules)` key (1 `@SharedReader` in list reducers); 100% outside `Setting`; first-class `SchemaVersioned` / `SchemaMigrator` compatibility (`[String: JSONValue]`); additive optional fields at both collection and rule levels need zero migration; works out-of-the-box with `.isolatedAppStorage` in tests and `UITestAutomation.StoragePreset` |

### Recommended Model Shape (`AppModels/Filters/SiteFilterRule.swift` & `SiteFilterRules.swift`)

```swift
public enum SiteFilterRuleKind: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case titleKeyword
    case uploader
    case tag
    case namespace
    public var id: String { rawValue }
}

public struct SiteFilterRule: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var kind: SiteFilterRuleKind
    /// Stored in canonical trimmed form:
    /// - titleKeyword: trimmed display text (matched case-insensitively against title & jpnTitle)
    /// - uploader: trimmed display text (matched case-insensitively against gallery.uploader)
    /// - tag: canonical lowercase "namespace:tag" (e.g. "female:sole female", "temp:foo")
    /// - namespace: TagNamespace.rawValue (one of the 13 valid TagNamespace cases)
    public var value: String
    // Strict throwing init(from:): rejects empty/whitespace value, invalid namespace,
    // or malformed tag (missing colon / unknown namespace / empty tag part), mirroring
    // SavedSearch and BlockedCommentUser strict decoding guarantees.
}

public struct SiteFilterRules: Codable, Equatable, Sendable, SchemaVersioned {
    public static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    enum SchemaV1: VersionedSchema {
        static let version = 1
        static func migrate(_ object: inout [String: JSONValue]) throws {}
    }
    public var schemaVersion: SchemaVersion<SiteFilterRules> = 1
    public var rules: [SiteFilterRule] = []
}
```

- **SharedKey registration (`AppSharedKeys.swift`):**
  ```swift
  extension SharedKey where Self == AppStorageKey<SiteFilterRules>.Default {
      public static var siteFilterRules: Self {
          Self[.appStorage("siteFilterRules"), default: SiteFilterRules()]
      }
  }
  ```
- **Schema invariant test:** Add `SiteFilterRules.hasWellFormedSchemas` + round-trip + strict-decode rejection cases in `AppModelsTests` (`StrictDecodingTests.swift` / `SiteFilterRulesTests.swift`).
- **UI test isolation:** Add `siteFilterRules` reset/seeding support to `UITestAutomation.StoragePreset` (`AppFeature/UITestSupport/UITestAutomation.swift`) right beside `blockedCommentUsers`.
- **Cap policy:** Follow `BlockedCommentUser` (authored user rules are never silently evicted; `AppSharedKeys.swift:26-28`).

---

## 3. Pure Filter Engine Design & Matching Semantics

Place the pure engine in `AppModels` (e.g. `AppModels/Filters/SiteListFilterEngine.swift`) so `HomeFeature`, `SearchFeature`, `GalleryFeature`, `SettingFeature`, and future Phase 29 image search all share one zero-dependency pure module without adding any new SwiftPM target edges.

### 3.1 Evaluation Order (`FILTER-07`, `FILTER-08`, `FILTER-11`)

For a gallery `g` on a site list, evaluate in strict short-circuit order:

1. **My Tags Hidden flags (signed-in only, `FILTER-07`, `FILTER-11`):**
   - Active iff `isSignedIn == true` and `let myTags = user.myTags`.
   - Build a pre-normalized `Set<String>` of hidden tag keys from `myTags.tagSets.filter(\.isEnabled)` where `tag.isHidden == true`.
   - Normalize each `MyTag.name` to canonical lowercase `"namespace:tag"` (colon-less bare names normalize to `"temp:<name>"`).
   - If any normalized tag in `g.allTagsForFiltering` is in this set -> **hide**.
2. **App's own filter rules (`FILTER-02` to `FILTER-05`, `FILTER-11`):**
   - Active both signed in and signed out.
   - Pre-index `SiteFilterRules.rules` once per pass (O(R) build, O(T) lookup per gallery):
     - **Title keywords (`FILTER-02`):** Hide if any keyword matches `g.titleMatches(keyword)` (`Gallery.swift:80-82`: checks `title.caseInsensitiveContains(keyword) || jpnTitle?.caseInsensitiveContains(keyword) == true`).
     - **Uploaders (`FILTER-03`):** Hide if `g.uploader` (trimmed, lowercased) is in the normalized uploader set.
     - **Single tags (`FILTER-04`):** Hide if any canonical `"namespace:tag"` in `g.allTagsForFiltering` is in the normalized tag set.
     - **Namespaces (`FILTER-05`):** Hide if any tag's canonical namespace in `g.allTagsForFiltering` is in the normalized namespace set.
3. **Popular on-device `globalFilter` checks (`FILTER-08`, Popular & Home Popular only):**
   - Active iff `popularFilter != nil` and `popularFilter.advanced == true` (mirroring `URLUtil.applyingFilter`, `URLUtil.swift:166`).
   - **Minimum rating:** If `popularFilter.minRatingActivated`, `(2...5).contains(popularFilter.minRating)`, hide if `g.rating < Float(popularFilter.minRating)`. (HTML list ratings are already 0.5-stepped from `ir` sprite positions.)
   - **Page range:** If `popularFilter.pageRangeActivated`, parse `minPages = Int(popularFilter.pageLowerBound)` and `maxPages = Int(popularFilter.pageUpperBound)` using the exact validity rule of `URLUtil.applyingPageRangeFilter` (`URLUtil.swift:204-222`):
     - Both present: apply only when `minPages > 0 && maxPages > 0 && minPages <= maxPages`; hide if `g.pageCount < minPages || g.pageCount > maxPages`.
     - Lower only (`minPages > 0`): hide if `g.pageCount < minPages`.
     - Upper only (`maxPages > 0`): hide if `g.pageCount > maxPages`.

### 3.2 Tag Canonicalization & Validation Rules

| Input / Source | Canonical Form | Validation / Edge Cases |
|---|---|---|
| `GalleryTag` from HTML or `gdata` | `"\(canonicalNamespace):\(text.lowercased())"` | Map empty rawNamespace or `"misc"` -> `"temp"`; trim whitespace around components |
| `MyTag.name` from My Tags | `"\(canonicalNamespace):\(tag.lowercased())"` | Bare name without `:` -> `"temp:\(name.lowercased())"` |
| User input for `Tag` rule (`FILTER-04`) | `"\(namespace.rawValue):\(tag)"` (lowercase) | Trim whitespace; convert full-width `：` to `:`; split on first `:`; resolve namespace by exact `TagNamespace.rawValue` OR case-insensitive `TagNamespace.abbreviation` (`f`->`female`, `m`->`male`, `l`->`language`, `a`->`artist`, `g`->`group`, `c`->`character`, `p`->`parody`, `r`->`reclass`, `x`->`mixed`, `cos`->`cosplayer`, `o`->`other`) plus `"t"`/`"mis"`->`temp`; reject missing `:`, unknown namespace, or empty tag name with inline validation footer |
| User input for `Namespace` rule (`FILTER-05`) | `TagNamespace.rawValue` | Chosen directly from menu picker over all 13 `TagNamespace.allCases` (using `TagNamespace.value` localized names) |
| User input for `Title Keyword` (`FILTER-02`) | Trimmed string (preserve user's display casing; match case-insensitively) | Reject empty/whitespace-only; duplicate check is case-insensitive |
| User input for `Uploader` (`FILTER-03`) | Trimmed string (preserve user's display casing; match case-insensitively) | Reject empty/whitespace-only; duplicate check is case-insensitive |
| Duplicate detection | Same `kind` + same normalized key (`value.lowercased()`) | Reject on Add; on Edit, ignore the rule being edited (`other.id != editingID`) so saving unchanged or changing only casing succeeds |

### 3.3 Sorting Order for Rules List

Locked product decision: **unified alphabetically-sorted rules section** (no per-kind sections).
- Mirror `BlockedUsersReducer.swift:26-36`: keep stored order in `SiteFilterRules.rules` (or sort only for display) using `localizedStandardCompare` on `value`, with deterministic tie-breakers on `kind.rawValue` and `id.uuidString` so two rules with the same value under different kinds (e.g., Title Keyword `"foo"` and Uploader `"foo"`) have a stable order.

---

## 4. Tag Suggestions Verification for Add/Edit Tag Rule Sheet

**Product question verified:** Does reusing the existing local `TagSuggestionView` / local tag database fit cleanly inside the Add/Edit Tag rule sheet?

**Answer: Yes, cleanly, with zero new module dependencies and one small UX polish guard.**

### Verified Code Evidence

1. **Module dependencies already exist (`AppPackage/Package.swift:757-788`):**
   - `SettingFeature` ALREADY depends on `.module(.appComponents)` (where `TagSuggestionView` lives), `.module(.appModels)` (where `TagTranslator` and `@SharedReader(.tagTranslator)` live), and `.targetDependency(.sharing)`.
2. **Form-embedded initializer already exists (`AppComponents/TagSuggestionView.swift:59-70`):**
   - `MyTagEditorView.swift:89-95` ALREADY embeds `TagSuggestionView` directly inside a `Form` `Section` right below its tag `TextField`:
     ```swift
     TagSuggestionView(
         tag: store.value,
         siteSuggestions: [],
         translations: tagTranslator.translations,
         showsImages: setting.showImagesInTags,
         choose: { store.send(.tagSuggestionChosen($0)) }
     )
     ```
   - `TagSuggestionView` in `.tag` mode:
     - Never mutates the bound text while typing (safe for CJK IME marked-text composition).
     - Handles full-width `：`, namespace prefixes, abbreviations (`f:`, `l:`, etc.), English tag keys, and translated tag values.
     - Renders an inline `"N matches"` caption + up to 10 `SuggestionCell` buttons directly as Form rows.
     - Passes canonical `"namespace:tag"` (`row.insertedName`) to `choose`, matching `FILTER-04`'s required format.
3. **Why local-only (`siteSuggestions: []`) is recommended over calling `myTagsClient.suggestTags`:**
   - Even though `TagSuggestRequest` (`Request+TagSuggest.swift:7`) works signed out, in-app filter rules are strictly local-to-device preferences. Keeping suggestions purely local (`siteSuggestions: []`) avoids sending private local filter terms over the network, works offline, needs zero debounce/cancellation state, and needs zero network failure handling.
4. **Availability & graceful fallback (`TranslatableLanguage.swift`, `SettingReducer+Helpers.swift:48-51`):**
   - `@SharedReader(.tagTranslator)` is populated when `setting.enableTagsExtension == true` for the 5 supported database languages (`en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) or whenever a custom translation file is imported. Note: `de` (German) has no remote tag database asset unless custom translations are imported.
   - When `tagTranslator.translations` is empty (Enhanced Tags off, unsupported language, or not yet downloaded), `TagSuggestionView` renders **0 rows** automatically, falling back cleanly to plain manual `namespace:tag` typing.
   - Pass `tagTranslator.translations` directly (not gated on `setting.translateTags`) so English users with Enhanced Tags enabled still get tag autocomplete even if they leave "Translate Tags" off.
5. **Two small behavioral details to handle cleanly in the sheet:**
   - **Suppress re-opening suggestions immediately after choosing a row:** In `TagSuggestionView.swift:127-130`, `.onChange(of: tag)` fires when `choose` writes the canonical `"namespace:tag"` into `store.value`, which re-matches that exact tag and leaves 1+ suggestion rows visible beneath the field. Fix cleanly by tracking `lastChosenSuggestion: String?` (or hiding `TagSuggestionView` while `store.value == store.lastChosenSuggestion`, clearing it on any subsequent edit) so picking a suggestion collapses the list immediately.
   - **Edit mode initial state:** `TagSuggestionView.tagRows` uses `.onChange(of: tag)` without `initial: true`, so opening Edit on an existing tag rule shows 0 suggestion rows until the user edits the text (the exact desirable behavior).
   - **Only render for `.tag` kind:** Hide `TagSuggestionView` whenever `store.kind != .tag` (and clear any stale state when switching `kind` via the menu picker).

---

## 5. Live Filtering (`FILTER-12`), Pagination Continuation (`FILTER-10`), & Home Edge Cases

### 5.1 Why Raw Galleries Must Stay in Reducer State (Not Discarded in `GalleryClient.live`)

Prior milestone architecture notes suggested filtering inside `GalleryClient.live`. That design **cannot satisfy `FILTER-12`** ("edited rules apply to lists already on screen without a reload and without the list jumping"):
- If hidden rows are discarded in `GalleryClient.live`, deleting or editing a rule cannot restore hidden rows on an already-mounted tab/sheet without a network reload, and adding a rule cannot hide already-loaded rows.

**Recommended two-layer design:**
1. **Store unfiltered (raw) galleries in each site list reducer's `State`** (as today: `galleries` or `rawGalleries`), and attach `@SharedReader(.siteFilterRules)`, `@SharedReader(.user)`, `@SharedReader(.didLogin)` (plus `@SharedReader(.globalFilter)` on `PopularReducer` and `HomeReducer`).
2. **Compute `visibleGalleries` reactively on `State`** through `SiteListFilterEngine.filter(...)`. Because `@SharedReader` participates in Swift Observation, any edit on Settings > Account > Filter Rules (or My Tags, or Popular's Global Filters) immediately re-evaluates `visibleGalleries` on every mounted tab, sheet, and Home section with **zero network reload** and **zero manual `AsyncStream` subscriptions**.
3. **Keep the local search bar downstream:** On `FrontPageReducer`, `PopularReducer`, and `ToplistsReducer`, compute:
   - `ruleFilteredGalleries` = `SiteListFilterEngine.filter(rawGalleries, ...)`
   - `displayedGalleries` = `keyword.isEmpty ? ruleFilteredGalleries : ruleFilteredGalleries.filter({ $0.titleMatches(keyword) })`
   This guarantees local keyword typing never interacts with auto-skip pagination or filtered-empty states.

### 5.2 Pagination Auto-Skip & Filtered-Empty State (`FILTER-10`)

Verified against `FrontPageReducer`, `WatchedReducer`, `ToplistsReducer`, `SearchReducer`, `GallerySearchReducer`, and `PaginationContinuationTests.swift`:

- **Existing behavior today:** Every paginated reducer already continues automatically when `appendNew` adds 0 rows and `pageNumber.advances(from: previous)` holds, and sets `loadingState = .failed(.notFound)` when the first page is empty (even if `hasNextPage()` is true!).
- **Why that breaks with in-app filters:**
  1. `appendNew` checks **raw** galleries, not **visible** galleries. If a fetched page adds 25 new raw galleries that are ALL hidden by rules, `appendNew` returns `25 > 0`, so the reducer stops, no new visible row appears, `onScrollVisibilityChange` on the last visible row never fires again, and the list stalls.
  2. If the first page returns 25 raw galleries that are ALL hidden, `visibleGalleries.isEmpty` would either show a blank screen or `.failed(.notFound)` (explicitly forbidden by `FILTER-10`).
  3. Without a cap, a broad rule (e.g., hiding `language:japanese` on Front Page) would trigger an unbounded chain of page fetches and risk site rate-limiting / IP ban.
  4. `performDateSeekDone` in `FrontPageReducer`, `WatchedReducer`, and `SearchReducer` currently never continues when a seeked page is empty; it must use the same continuation helper.

**Shared pagination helper (one pure helper in `AppModels` or `GalleryClient`, used by all 5 paginated site-list reducers):**
- Track two small fields per list (and per `ToplistsType` in `ToplistsReducer`):
  - `consecutiveHiddenPages: Int = 0` (reset to `0` on fresh `fetchGalleries`, `performDateSeek`, manual "Load More" tap, or whenever a page yields >= 1 newly visible gallery)
  - `isSkipCapped: Bool = false` (set `true` when `consecutiveHiddenPages >= maxAutoSkipPages` and `pageNumber.hasNextPage()`)
- Recommended cap: **`maxAutoSkipPages = 5`** (5 consecutive fully-hidden pages = up to 125–250 galleries scanned per gesture/tap; keeps within E-Hentai's polite gdata rate budget while seamlessly skipping dense filtered runs).
- **Exact decision table on every `fetchGalleriesDone` / `performDateSeekDone` (first page):**
  1. If `rawGalleries.isEmpty` (site itself returned 0 rows): keep existing behavior (`loadingState = .failed(.notFound)`, plus existing `hasNextPage()` continuation if cursor present).
  2. If `rawGalleries` is non-empty AND `visibleCount > 0`: `loadingState = .idle`, `consecutiveHiddenPages = 0`, `isSkipCapped = false`.
  3. If `rawGalleries` is non-empty AND `visibleCount == 0`:
     - Keep `pageNumber` and `dateSeekNavigation` from the response!
     - If `pageNumber.hasNextPage()` and `consecutiveHiddenPages < maxAutoSkipPages`: increment `consecutiveHiddenPages`, keep `loadingState = .loading` (never flash `.failed(.notFound)`!), and return `.send(.fetchMoreGalleries)`.
     - Else if `pageNumber.hasNextPage()` (skip cap reached): `loadingState = .idle`, `isSkipCapped = true` -> view displays **Filtered-Empty state with Load More** button.
     - Else (end of list, `!pageNumber.hasNextPage()`): `loadingState = .idle`, `isSkipCapped = false` -> view displays **Filtered-Empty state with Reload** button.
- **Exact decision table on every `fetchMoreGalleriesDone` (subsequent page):**
  1. Compute `addedVisibleCount` = count of newly appended raw galleries (`!existingGIDs.contains(g.gid)`) that pass `SiteListFilterEngine`.
  2. Update `pageNumber` (and `dateSeekNavigation`).
  3. If `addedVisibleCount > 0`: `loadingState = .idle`, `footerLoadingState = .idle`, `consecutiveHiddenPages = 0`, `isSkipCapped = false`.
  4. If `addedVisibleCount == 0`:
     - If `pageNumber.advances(from: previous)` and `consecutiveHiddenPages < maxAutoSkipPages`: increment `consecutiveHiddenPages`, keep `loadingState` (if still empty first-page burst) or `footerLoadingState`, and return `.send(.fetchMoreGalleries)`.
     - Else if `pageNumber.advances(from: previous)` (skip cap reached): `loadingState = .idle`, `footerLoadingState = .idle`, `isSkipCapped = true`:
       - If `visibleGalleries.isEmpty`: view shows **Filtered-Empty state with Load More**.
       - If `!visibleGalleries.isEmpty`: view shows **mid-list manual Load More footer** (tapping it resets `consecutiveHiddenPages = 0`, `isSkipCapped = false`, and sends `.fetchMoreGalleries`).
     - Else (end of list or cursor stalled): `loadingState = .idle`, `footerLoadingState = .idle`, `isSkipCapped = false`.
- **Single-page `PopularReducer`:**
  - If `rawGalleries` is non-empty and `ruleFilteredGalleries.isEmpty`: `loadingState` stays `.idle` (NOT `.failed(.notFound)`), and `GalleryList` shows **Filtered-Empty state with Reload** (no `Load More`, since Popular has no next page).
- **Live edit empties an already-loaded list (`FILTER-12`):**
  - If `rawGalleries` is non-empty, `ruleFilteredGalleries.isEmpty`, and `loadingState == .idle`:
    - `GalleryList` automatically transitions to the **Filtered-Empty state**!
    - If `pageNumber?.hasNextPage() == true`: shows **Load More** (user can fetch more without surprise background fetches on every keystroke).
    - If `pageNumber?.hasNextPage() != true`: shows **Reload**.
    - If the user deletes/relaxes the rule, `ruleFilteredGalleries` becomes non-empty and the list immediately reappears without reloading!

### 5.3 Scroll Position Stability Without Jumping (`FILTER-12`)

Verified in `GalleryListComponents/GalleryList.swift`, `GalleryAnchoredList.swift`, and `GalleryScrollAnchor.swift`:

- **Grid mode (`GridList`, `GalleryList.swift:440-499`):** Uses `ScrollView` + `.scrollPosition(id: $scrollPositionID, anchor: .top)` combined with `GalleryList`'s `.onChange(of: galleries.map(\.id))` -> `GalleryScrollAnchor.retaining(...)`. When rules hide/unhide tiles above the viewport, `scrollPositionID` stays pinned to the current top visible tile (or nearest surviving neighbor).
- **Row mode (`DetailList` -> `GalleryAnchoredList.swift:20-52`):**
  - **Gap discovered:** `GalleryAnchoredList` currently triggers `proxy.scrollTo(id, anchor: .top)` ONLY inside `.onChange(of: ids.isEmpty, initial: true)` (built for row <-> grid layout switches). It does **not** re-anchor when `ids` changes while remaining non-empty. Removing or re-inserting rows above the viewport in SwiftUI `List` therefore shifts the viewport upward/downward (jumping the list!).
  - **Fix:** Add an `.onChange(of: ids)` handler in `GalleryAnchoredList` that:
    1. Ignores pure tail appends (`currentIDs.starts(with: previousIDs)`) so infinite-scroll pagination never triggers `scrollTo`.
    2. When non-tail insertions/removals occur while `anchorID` is non-nil (such as live filter edits), computes `retained = GalleryScrollAnchor.retaining(anchorID, previousIDs: previousIDs, currentIDs: currentIDs)` and scrolls to `retained` without animation (`withTransaction(Transaction(animation: nil))`) so the reader's current visible row stays pinned in place!
- **Row mode footer gap (`GalleryList.swift:326-333`):**
  - `DetailList.shouldShowFooter(gallery:)` currently returns `false` when `footerLoadingState == .idle`.
  - When `isSkipCapped == true && pageNumber?.hasNextPage() == true`, `DetailList` and `GridList` must render the **mid-list manual Load More footer** (a dedicated button calling `fetchMoreAction`, distinct from `FetchMoreFooter`'s red error-retry icon!).

### 5.4 Home Root Sections Edge Cases (`HomeReducer`, `HomeClient`, `HomeSectionsView`, `HomeView+Sections`)

Audit of `HomeFeature` uncovered **six concrete edge cases** that must be handled in Phase 25:

1. **Empty Popular crash (`HomeReducer.swift:57-61`):** `setPopularGalleries(_:)` executes `cardPageIndex = min(cardPageIndex, galleries.count - 1); currentCardID = galleries[cardPageIndex].gid`. If filtering leaves 0 popular galleries, `galleries.count - 1` is `-1` -> fatal index-out-of-range crash. Guard empty arrays and compute `visiblePopularGalleries` + safe `effectiveCardPageIndex` / `effectiveCurrentCardID`.
2. **Popular carousel starvation (`HomeClient.swift:59-72`):** `HomeClient.live` currently runs `arrangedCarousel` (capping Popular at 6 galleries) BEFORE returning to `HomeReducer`. If 4–6 of those 6 are hidden by filter rules or `globalFilter` (`FILTER-08`), the carousel shrinks or empties even though Popular returned 50 galleries!
   - **Recommended fix:** Keep the full shuffled/ordered Popular candidate list (or arrange deterministically in `HomeClient.live` by returning the ordered deduplicated pool, then slicing `.prefix(6)` AFTER filtering in `HomeReducer.State.visiblePopularGalleries`). Verify `HomeClientTests` (`HomeClientTests.swift`) and capture scenes (`CaptureScenePreparation.swift`) remain intact (when 6 galleries are supplied by a test/capture scene, `.prefix(6)` preserves exact order!).
3. **Front Page dedup ordering (`HomeReducer.swift:63-66`):** `setFrontPageGalleries` currently runs `.prefix(25).removeDuplicates(by: \.trimmedTitle)` at fetch time. Filter rules MUST run on the raw fetched Front Page galleries **before** `removeDuplicates(by: \.trimmedTitle)` and `.prefix(25)` so a hidden gallery cannot suppress an unhidden gallery with the same `trimmedTitle`, and so live un-hiding restores the full wall.
4. **Toplists skeleton fallback bug (`HomeView+Sections.swift:489-504`):** `ToplistsSection.dataSource` falls back to `"......"` loading skeletons whenever `galleries.isEmpty`. If live filtering hides every toplist gallery after loading succeeded, `HomeSectionsView` must **omit** `ToplistsSection` (per locked decision: Home omits empty sections) rather than showing infinite `"......"` skeleton rows!
5. **Toplists compact `< 3` items bug (`HomeView+Sections.swift:505-509`):** `ToplistsSection.galleries(type:range:)` checks `guard galleries.count > range.upperBound else { return [] }`. On compact iPhone (`range = 0...2`), if filtering leaves 1 or 2 galleries in a toplist category, `count > 2` fails and hides ALL of them! Replace with safe `Array(galleries.prefix(3))` (and omit any individual `ToplistsType` column whose filtered list is empty).
6. **Home all-sections-empty state (locked decision):**
   - Home omits individual empty sections (`visiblePopularGalleries.isEmpty` omits slideshow; `visibleFrontPageGalleries.count <= 1` or `.isEmpty` omits cover wall; `visibleToplistsGalleries.values.allSatisfy(\.isEmpty)` omits toplists).
   - If ALL three gallery sections have finished loading with raw data present and ALL end up empty after filtering, show the Home filtered-empty state (with Reload), while keeping `MiscGridSection` (Popular/Watched/History navigation shortcuts) or following the updated Home design board once the designer pass lands.

---

## 6. Locked Decisions vs Open Items

### Locked Decisions (Do Not Reopen)

- **Settings placement & visibility (`FILTER-01`, `FILTER-11`):** Unified section under `Settings > Account` directly below `Blocked Users`, visible both signed in and signed out.
- **Rules list organization:** Single unified alphabetically-sorted rules section (not split into 4 sections by kind).
- **Add/Edit editor controls:** Menu picker for the 4 rule kinds (`Title Keyword`, `Uploader`, `Tag`, `Namespace`) and menu picker for the 13 `TagNamespace` cases; inline footer validation; immediate Delete (swipe + context menu, no confirmation, mirroring Blocked Users).
- **Tag suggestions in editor:** Verified clean to reuse local `TagSuggestionView` + `@SharedReader(.tagTranslator)` (`siteSuggestions: []`) for `.tag` rules; silently degrades to manual entry when local tag database is absent (see Section 4).
- **Filtered-empty state (`FILTER-10`):** Never shows `.failed(.notFound)`; shows `Load More` when skip-capped (`hasNextPage()`) or `Reload` when at end of list / single page.
- **Mid-list skip-cap footer (`FILTER-10`):** Dedicated manual `Load More` footer when consecutive hidden-page auto-skip hits its cap mid-list.
- **Home root sections (`FILTER-06`):** Omit individual empty sections; show filtered-empty state only if all gallery sections end up empty.
- **Popular filters (`FILTER-08`):** Reuse existing Global Filters sheet unchanged; apply `globalFilter`'s minimum rating and page range on-device for Popular (and Home Popular).
- **Exclusions (`FILTER-09`):** Favorites, History (including Search Root Recently Viewed), and Downloads are never filtered.
- **Out of scope:** Hidden-count badge/reveal toggle, commenter hiding, regex rules, cross-device sync, Gallery Detail tag-menu Block/Hide action.

### Remaining Open Decisions / Gates Before Planning

1. **Design gate (`25-UI-SPEC.md` `status: blocked`):** Requires a designer session in `../ehpanda-design` to settle exact screen title/copy (avoiding `"Filters"` / `"Blocked Users"` collision), boards (iPhone/iPad/macOS/visionOS, Light/Dark, live `textSize`), pointer/keyboard/VoiceOver/Voice Control lines, and bump `../ehpanda-design/app/STATUS.md`, then re-run UI researcher to unblock `25-UI-SPEC.md`.
2. **Storage wrapper confirmation (Section 2):** Confirm recommended Option C (`@Shared(.siteFilterRules)` with versioned `SiteFilterRules` wrapper struct) over Option B (bare `[SiteFilterRule]` array).
3. **Explicit-search bypass (optional product fork):** Should searching explicitly for a blocked tag or uploader in `GallerySearchReducer` / `SearchReducer` (e.g., tapping a tag on a gallery detail or typing `uploader:"foo"`) still filter matching galleries, or exempt a rule that matches the query itself? (`REQUIREMENTS.md` does not mandate bypass, and `FILTER-06` says "no longer sees hidden galleries on ... search results and tag or uploader lists"; default is strict application with no bypass unless product requests one.)
4. **Signed-in Popular & Toplists check (`FILTER-07`):** Confirm once on a signed-in simulator/device during Phase 25 verification whether E-Hentai/ExHentai already suppresses My Tags Hidden galleries on `/popular` and `/toplist.php` (does not block implementation; hiding twice is harmless).

---

## 7. Compliance, Lint & Verification Checklist

- **SwiftLint & Platform Boundary (`AGENTS.md`, `.swiftlint.yml`):**
  - Zero UIKit/AppKit imports or symbols in shared modules (`uikit_boundary`); must pass `Build macOS` and `Build visionOS`.
  - No `systemName:` / `systemImage:` (use `systemSymbol:`), no `Binding(get:set:)`, no force unwrap / force try, no hardcoded accessibility strings (`.accessibilityLabel` / `.accessibilityValue` must use catalog `LocalizedStringResource`), 120-char line limit, sorted imports, `Reducer` suffix (never `Feature` suffix).
  - Add any new settings page and Add/Edit sheet presentation root to `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md` with `.platformScrollEdgeEffect(.soft, for: .top)`.
- **Localization (6 shipped locales):**
  - Add every new key across all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), including `shouldTranslate: false` keys (e.g. `namespace:tag` prompt if non-translated) with verbatim entries in all 6 locales.
  - Numeric format arguments must use named `%#@variable@` substitutions (`en`/`de` matching plural categories; `ja`/`ko`/`zh-Hans`/`zh-Hant` `other`-only).
  - Verify `Scripts/catalog/check_catalogs.py` and `CatalogTextTests`.
- **Testing (parallel Swift Testing, zero `.serialized`):**
  - `AppModelsTests`: `SiteFilterRules` strict decoding, schema version rejection, normalization/validation, duplicate checks, `SiteListFilterEngine` (all 4 rule kinds, My Tags Hidden priority, signed-out gating, Popular `globalFilter` min rating + page range, `temp`/`misc` normalization).
  - `NetworkingFeatureTests`: `galleriesWithTitles` merging `metadataTags` and backfilling missing Thumbnail-mode `uploader` without mutating HTML `tags`, plus `GalleryMetadata.parseTags` normalizing bare tags to `temp`.
  - `SettingFeatureTests`: Filter Rules list reducer (sorting, add, edit, delete, empty state, validation, `@Shared` persistence) and `AccountSettingReducer` / `SettingReducer` navigation wiring.
  - `HomeFeatureTests`, `SearchFeatureTests`, `GalleryFeatureTests`: every site list reducer filtering live on rule/My Tags/`globalFilter` changes, auto-skip pagination across hidden pages, skip cap + manual Load More reset, filtered-empty state (never `.failed(.notFound)`), DateSeek / Toplists per-bucket behavior, Home empty-section omission + no Popular empty crash, and explicit negative tests verifying Favorites, History, Search Root Recently Viewed, and Downloads are NOT filtered.
  - `GalleryListComponentsTests`: `GalleryAnchoredList` non-tail anchor retention (no jump on live hide/unhide, no interference on tail pagination) and `GalleryList` filtered-empty / mid-list Load More footer rendering.
  - Visual advisory report (`Scripts/visual/snapshot_advisory.py`) over touched UI groups before closing the phase.

---

## 8. Suggested Plan Split (After Design Gate Clears)

| Plan | Requirements | Scope | Primary Files |
|---|---|---|---|
| 25-01 | `FILTER-02`–`FILTER-05`, `FILTER-07`, `FILTER-08`, `FILTER-11` | `SiteFilterRule` / `SiteFilterRules` versioned model, `@Shared(.siteFilterRules)`, pure `SiteListFilterEngine`, `Gallery.metadataTags` + `galleriesWithTitles` enrichment + `temp` bare-tag fix, shared pagination helper | `AppModels/Filters/*`, `AppModels/Persistence/AppSharedKeys.swift`, `AppModels/Gallery/Gallery.swift`, `NetworkingFeature/Request+GalleryTitles.swift`, `NetworkingFeature/Request+GalleriesMetadata.swift`, `AppModelsTests`, `NetworkingFeatureTests` |
| 25-02 | `FILTER-01`–`FILTER-05`, `FILTER-11` | Settings > Account entry row below Blocked Users, Filter Rules list screen + empty state, Add/Edit rule sheet with kind/namespace menu pickers, inline footer validation, local `TagSuggestionView` integration, 6-locale strings, scroll-edge inventory | `SettingFeature/AccountSetting/*`, `SettingFeature/FilterRules/*`, `SettingFeature/SettingPath.swift`, `SettingFeature/SettingView.swift`, `SettingFeature/SettingReducer+Body.swift`, `AutomationIdentifiers`, `SettingFeatureTests` |
| 25-03 | `FILTER-06`, `FILTER-08`, `FILTER-10`, `FILTER-12` | `GalleryList` filtered-empty state & mid-list manual Load More footer, `GalleryAnchoredList` live non-tail anchor retention (no list jump) | `GalleryListComponents/GalleryList.swift`, `GalleryListComponents/GalleryAnchoredList.swift`, `AppComponents/StateViews.swift`, `GalleryListComponentsTests` |
| 25-04 | `FILTER-06`–`FILTER-12` | Wire all 6 paginated/single-page site list reducers (`FrontPage`, `Popular`, `Watched`, `Toplists`, `Search`, `GallerySearch`) + `HomeReducer` / `HomeClient` / `HomeSectionsView` / `HomeView+Sections` + `UITestAutomation.StoragePreset` + full reducer & negative-exclusion tests | `HomeFeature/**`, `SearchFeature/SearchReducer.swift`, `GalleryFeature/GallerySearch/GallerySearchReducer.swift`, `AppFeature/UITestSupport/UITestAutomation.swift`, feature test suites |
| 25-05 | `FILTER-01`–`FILTER-12` | Full verification pass: `Build macOS`, `Build visionOS`, catalog/lint checks, parallel unit/UI tests, signed-in simulator check on Popular & Toplists My Tags Hidden behavior, visual advisory report | Verification & docs |
