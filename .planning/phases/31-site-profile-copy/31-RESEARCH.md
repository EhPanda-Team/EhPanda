---
phase: 31
slug: site-profile-copy
status: ready-for-planning
researched: 2026-12-27
head: "d3f6923a8"
design_gate: none
---

# Phase 31: Site Profile Copy - Research

> **Requirements:** `PROFILE-01`, `PROFILE-02`, `PROFILE-03`, `PROFILE-04` (`.planning/REQUIREMENTS.md`)
> **Roadmap:** `.planning/ROADMAP.md` (Phase 31, no `UI hint`)
> **Candidate Note:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (#350)
> **Prior Milestone Research:** `.planning/research/ARCHITECTURE.md`, `.planning/research/FEATURES.md`, `.planning/research/PITFALLS.md`, `.planning/research/SUMMARY.md`

All code findings below were verified directly against `feat/phase-31-site-profile` (branched from `develop` at `d3f6923a8`) by reading the cited source, test, and fixture files. No live requests were sent to E-Hentai or ExHentai, and no source code was modified.

## Summary

EhPanda already checks for its `"EhPanda"` site profile (`uconfig.php`) at launch and after sign-in, creates the profile when missing, and parses/submits `uconfig.php` settings in `EhSettingReducer`. However, the existing automatic profile flow in `SettingReducer` is a partial, fire-and-forget implementation: `VerifyEhProfileRequest` only checks whether `"EhPanda"` exists (discarding total profile count, selection state, capability flags, and form values), `.createDefaultEhProfile` fires `EhProfileRequest` with default 4-attempt transport retries, discards the response and errors, never sets the `sp` (`Defaults.Cookie.selectedProfile`) cookie, and never copies the single existing profile's settings.

To satisfy `PROFILE-01` through `PROFILE-04` safely without losing user settings or creating duplicate profiles:

1. **Read full page state during the profile check (`GET uconfig.php`):** Inspect all `EhProfile` entries, `isCapableOfCreatingNewProfile`, and the serialized form fields from the single existing profile when `ehProfiles.count == 1` and `ehpandaProfile == nil`.
2. **Persist a narrow retry marker outside `Setting`:** Store per-`(host, memberID)` pending copy state in its own `@Shared` `AppStorageKey` (mirroring `InstallSignalState` and `SiteFilterRules`, never inside `Setting` so settings decoding/resets cannot lose it, and cleared on logout or account mismatch). Record the pending state with the captured source form snapshot before creating `"EhPanda"`, and clear it only after the copy write is verified on the site.
3. **Replay raw form fields with single-attempt writes (`attempts: 1`) and explicit profile selection:** Extract all enabled, named controls from the settings `<form method="post">` (excluding `#profile_form`) into ordered `[URLQueryItem]` pairs, create `"EhPanda"` once (`attempts: 1`), confirm `"EhPanda"` is selected (writing `sp` cookie and switching via `profile_set` if `isSelected` is false), submit the copied form once (`attempts: 1`), and verify the returned `uconfig.php` document reflects the `"EhPanda"` profile and copied settings.
4. **Gate strictly on sign-in and serialize concurrent triggers:** Keep `cookieClient.didLogin` guards at every entry point (`PROFILE-04`), and guard against concurrent profile-sync effects in `SettingReducer` so overlapping launch and login triggers cannot race into duplicate creates (`PROFILE-03`).

**Primary recommendation:** Move `VerifyEhProfileRequest` and raw-form submission behind `EhSettingClient`, model pending copy state in a small `SchemaVersioned` `@Shared` store keyed by `(host, memberID)`, and replay raw `uconfig.php` form pairs rather than `SubmitEhSettingChangesRequest` so unmodeled site fields and empty text values are preserved verbatim.

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PROFILE-01 | User (signed in) whose account has exactly one site profile gets that profile's values copied into the "EhPanda" profile EhPanda creates. *Signed-in check (profile create response and full settings form need a device capture).* | Section 2 (full `uconfig.php` form inventory), Section 3 (raw form replay vs `EhSetting`, profile create + explicit select + `sp` cookie ordering), Section 6 (signed-in capture checklist). |
| PROFILE-02 | User whose account has more than one site profile gets no copy, because the app cannot know which to follow. | Section 1 & Section 3: branch strictly on `ehProfiles.count == 1 && ehpandaProfile == nil`; when `ehProfiles.count > 1 && ehpandaProfile == nil`, still create `"EhPanda"` (if `isCapableOfCreatingNewProfile`) and set `sp`, with zero copy and no pending marker. |
| PROFILE-03 | User whose copy failed after the profile was created gets the copy retried on a later launch of the profile check, and sees no duplicate profiles. | Section 4 (persisted `SiteProfileCopyState` keyed by `(host, memberID)`), single-attempt writes (`attempts: 1`), in-flight sync guard, and retry branch when `ehpandaProfile != nil` while pending state exists. |
| PROFILE-04 | User who is signed out triggers no profile call. | Section 1.2: `handleLoadUserSettings` (`SettingReducer+Helpers.swift:40-48`) and `.fetchEhProfileIndex` (`SettingReducer+Body.swift:236-237`) both guard `cookieClient.didLogin`. Verified by existing and new unit tests using `EhSettingClient.unimplemented`. |
</phase_requirements>

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| `uconfig.php` form parsing & serialization | `ParserFeature` + `NetworkingFeature` | `AppModels` | HTML scraping (`Kanna`) belongs in `ParserFeature`; ordered `[URLQueryItem]` request building, `attempts: 1`, and HTTP status checks belong in `NetworkingFeature`. |
| Profile check, create, select, copy requests | `EhSettingClient` | `NetworkingFeature` | `EhSettingClient` already wraps `fetchSettings`, `submitChanges`, and `performProfileAction`; adding profile check / raw form submit keeps `SettingReducer` 100% testable without network calls. |
| Pending-copy persistence & account scoping | `AppModels` (`AppSharedKeys`) | `SettingFeature` | Small `Codable` `SchemaVersioned` struct in `AppStorage` outside `Setting`, keyed by `(host, memberID)` and cleared on logout. |
| Profile orchestration & cookie sync | `SettingFeature` (`SettingReducer`) | `CookieClient` | `SettingReducer` owns launch/post-login account sync, originating `GalleryHost` capture, in-flight deduplication, and `Defaults.Cookie.selectedProfile` (`sp`) updates. |

---

## 1. Current Profile Handling & Gaps in the Codebase

### 1.1 Existing Files & Responsibilities

| File | Symbol / Lines | Verified Current Behavior | Gap for Phase 31 |
|------|----------------|---------------------------|------------------|
| `AppPackage/Sources/AppModels/Support/VerifyEhProfileResponse.swift` | `VerifyEhProfileResponse` (L1-9) | Holds only `profileValue: Int?` and `isProfileNotFound: Bool`. | Drops profile count, profile list (`[EhProfile]`), `isCapableOfCreatingNewProfile`, and the single profile's form values. |
| `AppPackage/Sources/AppModels/Support/EhSetting.swift` | `EhSetting` (L5-169), `EhProfile` (L172-194), `EhProfileAction` (L195-200) | `EhSetting.verifyEhPandaProfileName(with:)` checks `["EhPanda", "EhPanda (Default)"].contains(name ?? "")` (L109-111). `ehpandaProfile` returns `ehProfiles.filter({ EhSetting.verifyEhPandaProfileName(with: $0.name) }).first` (L106-108). | `EhProfileAction` covers `.create`, `.delete`, `.rename`, `.default`. Selection uses `action: nil, set: <id>`. |
| `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift` | `Defaults.URL.uConfig(host:)` (L29-31) | Returns `host.url.appending(path: "uconfig.php")`. | Ready as-is for both `.ehentai` and `.exhentai`. |
| `AppPackage/Sources/AppTools/Defaults.swift` | `Defaults.Cookie.selectedProfile` (L30) | `"sp"` cookie name. | Must be updated immediately after creating/selecting `"EhPanda"`, not only on `EhSettingView` pop. |
| `AppPackage/Sources/NetworkingFeature/Request.swift` | `fetch(_:in:attempts:)` (L70-85), `requireSuccessStatus(_:)` (L96-106), `[URLQueryItem].formURLEncodedString()` (L253-263), `Dictionary.dictString()` (L269-271) | `fetch` defaults to `attempts: 4`. `dictString()` iterates unordered dictionary keys. `requireSuccessStatus` validates `200..<300`. | Write requests must pass `attempts: 1` and call `requireSuccessStatus(response)`. Form serialization should use `[URLQueryItem].formURLEncodedString()`. |
| `AppPackage/Sources/NetworkingFeature/Request+Account.swift` | `VerifyEhProfileRequest` (L139-158), `EhProfileRequest` (L160-207), `EhSettingRequest` (L209-231), `SubmitEhSettingChangesRequest` (L233-326) | `VerifyEhProfileRequest` runs `GET uconfig.php` -> `Parser.parseProfileIndex`. `EhProfileRequest` runs `POST uconfig.php` -> `Parser.parseEhSetting` (uses default `attempts: 4` and no `requireSuccessStatus`). `SubmitEhSettingChangesRequest` posts 34 typed field groups via `dictString()` (also default `attempts: 4` and no `requireSuccessStatus`). | `EhProfileRequest` and any copy-submit request MUST use `attempts: 1` and `requireSuccessStatus`. `SubmitEhSettingChangesRequest` omits any unmodeled site fields and coerces empty numeric fields to `"0"`. |
| `AppPackage/Sources/ParserFeature/Parser+Profile.swift` | `parseProfileIndex(doc:)` (L5-21), `parseEhSetting(doc:)` (L23-209) | `parseProfileIndex` reads `//select [@name='profile_set']//option` and checks `options.count >= 1`. `parseEhSetting` parses `#profile_outer` and the main `<form method='post'>` (`where link["id"] == nil`). | No raw form-field extractor exists yet; `parseProfileIndex` discards `options.count` and `EhSetting`. |
| `AppPackage/Sources/EhSettingClient/EhSettingClient.swift` | `EhSettingClient` (L12-30) | Wraps `fetchSettings`, `submitChanges`, `performProfileAction` with `.live`, `.noop`, `.unimplemented`, `.failing(_:)`. | Does NOT wrap `VerifyEhProfileRequest` yet (called directly in `SettingReducer+Body.swift:241`), nor raw form fetch/submit. |
| `AppPackage/Sources/SettingFeature/SettingReducer.swift`, `SettingReducer+Body.swift`, `SettingReducer+Helpers.swift` | `loadUserSettings`, `fetchEhProfileIndex`, `fetchEhProfileIndexDone`, `createDefaultEhProfile`, `handleFetchEhProfileIndexDone` | `handleFetchEhProfileIndexDone` writes `sp` cookie when `profileValue != nil`, else sends `.createDefaultEhProfile(host)`. `.createDefaultEhProfile` fires `ehSettingClient.performProfileAction(host, .create, "EhPanda", nil)`, discards return value, swallows errors (`catch { return }`), sets no cookie, and copies nothing. | Needs full 1-profile copy orchestration, retry persistence, in-flight guard, and `sp` cookie write after create/copy. |
| `AppPackage/Sources/SettingFeature/EhSetting/EhSettingReducer.swift` | `EhSettingReducer` (L14-226) | User-facing E-Hentai Settings screen. `performAction` calls `ehSettingClient.performProfileAction`; `BindingReducer().onChange(of: \.ehSetting)` calls `ehSettingClient.submitChanges`. | Out of scope for auto-copy, though `SettingReducer` pops `EhSetting` and writes `sp` cookie (`SettingReducer+Body.swift:99-107`). |
| `AppPackage/Sources/TestingSupport/Resources/Parser/Other/EhSetting.html` | Bundled `uconfig.php` HTML fixture (609 lines) | Contains `#profile_form` (`4` profiles: `Default Profile` selected, `EhPanda`, `Mock Profile 3`, `Mock Profile 4`) and full settings `<form method="post">`. | Useful for parser and form-serializer unit tests; single-profile and `profile_action=create` responses still need a signed-in capture. |

### 1.2 Profile Check Triggers & Signed-Out Invariant (`PROFILE-04`)

Traced across the entire workspace:

1. **Cold / Deferred Launch:** `AppReducer` (`AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift:296, 517`) sends `.setting(.loadUserSettings)` once unlocked. `SettingReducer.handleLoadUserSettings` (`SettingReducer+Helpers.swift:40-48`) appends `.send(.fetchEhProfileIndex)` **only if `cookieClient.didLogin` is true**.
2. **Post-Login Cascade:** `SettingReducer` handles `.path(.element(id: _, action: .login(.loginDone)))` (`SettingReducer+Body.swift:284-301`) by sending `.fetchIgneous`, `.fetchUserInfo`, `.fetchFavoriteCategories`, `.fetchMyTags`, and `.fetchEhProfileIndex`.
3. **Direct Guard inside `.fetchEhProfileIndex`:** `SettingReducer+Body.swift:236-237` begins with `guard cookieClient.didLogin else { return .none }`. Even when `.loginDone` fires after a failed or cancelled login (`didLogin == false`), zero network calls execute (locked by `SettingReducerNavigationTests.loginDoneRunsPostLoginFetchCascade` at `AppPackage/Tests/SettingFeatureTests/SettingReducerNavigationTests.swift:275-291`).
4. **Logout:** `.onLogoutConfirmButtonTapped` (`SettingReducer+Body.swift:303-310`) resets `user`, clears `favoriteMarks`, calls `cookieClient.clearAll()`, and clears cached images.
5. **Host Switch in Account Settings:** `AccountSettingReducer.Delegate.galleryHostChanged` (`SettingReducer+Body.swift:45-46`) currently sends `.fetchMyTags` only (does not send `.fetchEhProfileIndex` until next launch or login). See Open Questions regarding whether host switch should also trigger a profile check.

**Verified `PROFILE-04` guarantee:** As long as both `handleLoadUserSettings` and `.fetchEhProfileIndex` (and any retry trigger) guard `cookieClient.didLogin`, and `SettingReducer.State` / `@Shared` retry state never fires outside `.fetchEhProfileIndex`, signed-out users trigger zero profile requests.

---

## 2. `uconfig.php` Form Contract & Model Coverage

Inspection of `AppPackage/Sources/TestingSupport/Resources/Parser/Other/EhSetting.html` reveals two `<form>` elements on `uconfig.php`:

### 2.1 Profile Selector Form (`#profile_form`)

From `EhSetting.html:35-44` and `do_profile_*()` JS (`EhSetting.html:60-88`):

- `<form id="profile_form" action="" method="post">`
  - `<input type="hidden" id="profile_action" name="profile_action" value="" />` (`"create"`, `"rename"`, `"default"`, `"delete"`, or `""`/omitted to switch profile)
  - `<input type="hidden" id="profile_name" name="profile_name" value="" />` (new profile name for `"create"` or `"rename"`)
  - `<select name="profile_set" onchange="do_profile_post()">` containing `<option value="<id>" [selected="selected"]><name></option>`
  - `<input type="button" onclick="do_profile_create()" value="Create New" />` (presence parsed by `Parser.parseEhSetting` into `isCapableOfCreatingNewProfile`)

**`create` call:** `POST uconfig.php` with `profile_action=create`, `profile_name=EhPanda` (and optionally `profile_set`, omitted in `SettingReducer+Body.swift:132`).
**Switch-profile call:** `POST uconfig.php` with `profile_set=<id>` (and `action: nil`, `name: nil`, matching `EhSettingView+Sections1.swift:52-54`).

### 2.2 Settings Form (`<form action="" method="post">`)

Every named control in `EhSetting.html:92-598` (51 active pairs in the fixture's default state):

| Group / Control | HTML Name(s) | Type | `EhSetting` + `SubmitEhSettingChangesRequest` Coverage |
|---|---|---|---|
| H@H network | `uh` | radio (`0..3`) | `loadThroughHathSetting` (modeled) |
| H@H region | `co` | select (`""`, `NL`, `US`, `BR`, `JP`, `AU`, `CN`) | `hahRegion` (modeled) |
| Image resolution | `xr` | radio (`0, 1, 3, 4, 5`) | `imageResolution` (modeled) |
| Original images | `oi` | radio (`0, 1`) | `useOriginalImages: Bool?` (modeled, optional) |
| Display size | `rx`, `ry` | text (`"0"`) | `imageSizeWidth`, `imageSizeHeight` (modeled as `Float` -> `Int`) |
| Gallery name | `tl` | radio (`0, 1`) | `galleryName` (modeled) |
| Archiver | `ar` | radio (`0..5`) | `archiverBehavior` (modeled) |
| Default categories | `ct_doujinshi` .. `ct_misc` (10) | hidden (`"0"` / `"1"`) | `disabledCategories` (modeled) |
| Display mode | `dm` | radio (`3, 4, 0, 2, 1`) | `displayMode` (modeled) |
| Search range indicator | `pp` | radio (`0, 1`) | `searchRangeIndicatorStyle` (modeled) |
| Optional UI elements | `xn_0` | checkbox (value attribute absent; browser sends `"on"` when checked) | `enableGalleryThumbnailSelector` (modeled; **any newer `xn_*` checkboxes on live accounts are NOT modeled**) |
| Favorites names | `favorite_0` .. `favorite_9` (10) | text | `favoriteCategories` (modeled) |
| Favorites sort | `fs` | radio (`0, 1`) | `favoritesSortOrder` (modeled) |
| Search result count | `rc` | radio (`0, 1, 2`; `EhSetting` also allows `3`) | `searchResultCount` (modeled) |
| Thumbnail load timing | `lt` | radio (`0, 1`) | `thumbnailLoadTiming` (modeled) |
| Thumbnail size & rows | `ts` (`0, 2, 1`), `tr` (`0..3`) | radio | `thumbnailConfigSize`, `thumbnailConfigRows` (modeled) |
| Cover scaling | `tp` | text (`"100"`) | `coverScaleFactor` (modeled as `Float` -> `Int`) |
| Ratings color | `ru` | text (`""`) | `ratingsColor` (modeled) |
| Tag thresholds | `wt`, `ft` | text (`"0"`) | `tagWatchingThreshold`, `tagFilteringThreshold` (modeled as `Float` -> `Int`) |
| Filtered removal count | `tf` | radio (`0, 1`) | `showFilteredRemovalCount` (modeled) |
| Excluded languages | `xl_1024` .. `xl_2303` (50) | checkbox (browser sends `"on"` when checked; helper "All" checkboxes in `#xlasel` have no `name` attribute) | `excludedLanguages` (modeled; **any newer language checkboxes on live accounts are NOT modeled**) |
| Excluded uploaders | `xu` | textarea | `excludedUploaders` (modeled) |
| Viewport override | `vp` | text (`""` in `EhSetting.html:529`) | `viewportVirtualWidth` (parsed as `0` when `""`, **submitted back as `"0"` instead of `""`**) |
| Comments sort & votes | `cs` (`0..2`), `sc` (`0, 1`) | radio | `commentsSortOrder`, `commentVotesShowTiming` (modeled) |
| Tags sort | `tb` | radio (`0, 1`) | `tagsSortOrder` (modeled) |
| Page numbering | `pn` | radio (`0..2`) | `galleryPageNumbering` (modeled) |
| Multi-Page Viewer | `qb` (`0, 1`), `ms` (`0..2`), `mt` (`0, 1`) | radio | `useMultiplePageViewer`, `multiplePageViewerStyle`, `multiplePageViewerShowThumbnailPane` (modeled, optional) |
| Submit button | `apply` | submit (`"Apply"`) | Sent `"Apply"` |

### 2.3 Why Raw Form Extraction + Replay Beats `SubmitEhSettingChangesRequest`

1. **Future / unmodeled field preservation:** As flagged in `.planning/research/PITFALLS.md:133`, `SubmitEhSettingChangesRequest` omits any control not in `EhSetting` (such as additional `xn_*` checkboxes or newer site options). On an HTML form POST, an omitted checkbox is interpreted as **unchecked (off)** and an omitted setting may reset to the site default.
2. **Exact string fidelity:** Empty text fields like `vp=""` (`EhSetting.html:529`) are parsed into `Float` (`0`) by `Parser+Profile.swift:166` and written back as `"0"` by `SubmitEhSettingChangesRequest`. Raw pair extraction preserves `""` verbatim.
3. **HTML5-accurate extraction rules on the settings `<form method="post">` (`id == nil`):**
   - Skip any element carrying a `disabled` attribute (`disabled` controls are neither editable nor submitted by browsers, and prevents submitting capability-gated options the account lacks).
   - Skip `input` without a non-empty `name` (naturally excludes `#xlasel`'s JS-only `"All"` checkboxes).
   - `<input type="radio">` / `<input type="checkbox">`: emit `(name, element["value"] ?? "on")` **only when `element["checked"] != nil`** (matches HTML checkbox/radio submission).
   - `<input type="hidden">`, `text`, etc.: emit `(name, element["value"] ?? "")`.
   - `<input type="submit">`: emit `(name, element["value"] ?? "Apply")` for `name == "apply"` (and skip `button`/`reset`/`image`).
   - `<select name="...">`: emit `(name, selectedOption["value"] ?? firstOption["value"] ?? "")`.
   - `<textarea name="...">`: emit `(name, element.text ?? "")`.
   - Append `apply=Apply` if not already emitted by `<input type="submit" name="apply">`.
   - Submit via `[URLQueryItem].formURLEncodedString()` so field order is preserved.

**Fallback:** None needed if raw extraction runs on the same `HTMLDocument` already parsed by `Parser.parseEhSetting` (verified against `EhSetting.html` to produce all 51 pairs in DOM order). Still verify against a real signed-in capture in case live `uconfig.php` has any nested or dynamically populated hidden fields.

---

## 3. Architecture Patterns for Safe Profile Copy

### 3.1 System Flow Diagram

```
  [Launch (unlocked) / Login Done]
                 |
                 v
       cookieClient.didLogin?
         |-- false --> STOP (PROFILE-04: zero profile requests)
         |-- true
                 v
     isSyncingEhProfile == true?
         |-- true --> STOP (deduplicate concurrent triggers)
         |-- false (capture host, memberID)
                 v
        GET uconfig.php (parse profiles, capability, EhSetting, rawFormFields)
                 |
        +--------+--------+
        |                 |
   ehpandaProfile?     missing (nil)
        |                 |
        |        +--------+--------+
        |        |                 |
        |   count == 1        count > 1 (PROFILE-02)
        |        |                 |
        |   (save pendingCopy      (create "EhPanda" once if
        |    with rawFormFields)    capable, set sp cookie, NO copy)
        |        |
        |   capable? --false--> STOP
        |        | true
        |        v
        |   POST profile_action=create, profile_name=EhPanda (attempts: 1)
        |        |
        |   (if response lacks ehpandaProfile -> fail; pendingCopy stays for retry)
        |        |
        |        v
        +---> [ehpandaProfile exists (value: targetID)]
                 |
         pendingCopy matches (host, memberID, sourceID)?
           |-- false --> set sp=targetID cookie (if changed), DONE
           |-- true  --> set sp=targetID cookie;
                         if !ehpandaProfile.isSelected:
                           POST profile_set=targetID (attempts: 1), verify isSelected
                         POST copied rawFormFields + apply=Apply (attempts: 1)
                         verify returned page is EhSetting, ehpandaProfile.isSelected,
                           and settings match source -> clear pendingCopy, DONE
                         (on any failure: keep pendingCopy for next launch retry, PROFILE-03)
```

### 3.2 Critical Ordering & Safety Invariants

1. **Single-attempt writes (`attempts: 1`):**
   - Both `EhProfileRequest` (`POST uconfig.php` with `profile_action=create` / `profile_set`) and the copy submit (`POST uconfig.php` with `apply=Apply`) mutate server state and MUST pass `attempts: 1` + `requireSuccessStatus(response)` + `Parser.parseResponseError(doc:)`.
   - Note: `Request+Account.swift:199` (`EhProfileRequest`) and `Request+Account.swift:318` (`SubmitEhSettingChangesRequest`) currently default to `attempts: 4` and skip `requireSuccessStatus`. Fixing `EhProfileRequest` (and any new raw submit request) prevents 4x duplicate retries on lost responses.
   - A 200 response that returns a login wall, error box, or unrelated page fails `Parser.parseEhSetting` / `parseResponseError` and counts as a failure.

2. **Never overwrite the source profile (`sp` cookie + `isSelected` verification):**
   - Form 2 (`apply=Apply`) carries no `profile_set` input; the server applies settings to whichever profile the `sp` cookie selects.
   - Therefore, after `create` returns `createdSetting`:
     - Verify `let target = createdSetting.ehpandaProfile` is non-nil. (If nil, abort without submitting, otherwise we would overwrite `Default Profile`!)
     - Write `cookieClient.setOrEditCookie(for: host.url, key: Defaults.Cookie.selectedProfile, value: String(target.value))`.
     - If `target.isSelected == false`, explicitly switch via `POST uconfig.php` (`profile_set=<target.value>`, `action: nil`, `name: nil`, `attempts: 1`) and verify `switchedSetting.ehpandaProfile?.isSelected == true` before submitting the copy!
     - Note on `CookieClient.editCookie`: `CookieClient.swift:222-229` iterates `cookiesForURL(url)` and updates every matching `sp` cookie scope (both `host` and `.host` if the server sent `Set-Cookie: sp=1; domain=.e-hentai.org`).

3. **Retry-without-duplicates (`PROFILE-03`):**
   - Suppose Launch 1 sees `profiles.count == 1` (`sourceProfileValue = 1`), saves `pendingCopy`, runs `create` (which creates `EhPanda` with `value = 2`), and then either `create`'s response was lost on the wire OR `select`/`submit` failed.
   - On Launch 2, `GET uconfig.php` sees **2** profiles: `[1 (source), 2 (EhPanda)]`.
   - Because `ehpandaProfile != nil`, `create` is **never called again** (zero chance of duplicate profiles!).
   - Because `pendingCopy` exists for `(host, memberID)` and `profiles` still has `sourceProfileValue` and `ehpandaProfile` (and `profiles.count == 2`), Launch 2 immediately resumes at the `select` + `submit` step using the stored `sourceFields` (or re-reads `sourceProfileValue` if needed), verifies the copy, and clears `pendingCopy`.
   - If the user created extra profiles on the site in the meantime (`profiles.count > 2`) or deleted `"EhPanda"` and created other profiles, clear `pendingCopy` when `profiles.count > 2` (or when `sourceProfileValue` is no longer present) so the app never overwrites an unrelated multi-profile setup.

4. **Originating host preservation:**
   - Capture `host = state.setting.galleryHost` once at the start of `.fetchEhProfileIndex` and pass `host` through every chained effect/action, matching `SettingReducerTests.selectedProfileWriteUsesOriginatingHostAfterSharedHostChanges` (`SettingReducerTests.swift:21-32`) and `defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges` (`SettingReducerTests.swift:34-55`).

---

## 4. Persistence Design (`SiteProfileCopyState`)

Per `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift:41-55` and `Setting.swift:147-152`, do **NOT** add fields to `Setting` (a settings reset or schema mismatch must not corrupt unrelated settings, and vice versa). Instead, add a dedicated `AppStorageKey` in `AppSharedKeys.swift` (following `InstallSignalState` and `SiteFilterRules`):

```swift
// AppModels/Persistent/SiteProfileCopyState.swift (illustrative shape)
public struct PendingSiteProfileCopy: Codable, Equatable, Sendable {
    public var memberID: String
    public var sourceProfileValue: Int
    public var fields: [SiteProfileFormField]
}

public struct SiteProfileCopyState: Codable, Equatable, Sendable, SchemaVersioned {
    public var schemaVersion: SchemaVersion<SiteProfileCopyState> = 1
    public var pendingByHost: [String: PendingSiteProfileCopy] = [:]
}
```

Key design properties:
- **Account-scoped:** Stores `memberID` (`cookieClient.apiuid(host: host)`). If the user edits cookies in `AccountSettingView` to log into a different account without tapping Logout, a mismatching `memberID` invalidates the stale pending record so Account B's `"EhPanda"` profile is never overwritten by Account A's settings.
- **Cleared on logout:** In `SettingReducer+Body.swift` (`.onLogoutConfirmButtonTapped`), clear `$siteProfileCopy` alongside `$user` and `$favoriteMarks`.
- **Tolerant decoding / schema versioned:** Follows `SchemaVersioned` (or tolerant field decoding like `InstallSignalState.swift:24-39`), so corrupt/downgraded blobs reset cleanly to empty (never triggering a bogus copy because a clean reset has `pendingByHost == [:]`).
- **Test isolation:** Any test suite whose imported modules reference `@Shared(.siteProfileCopy)` or `@SharedReader(.siteProfileCopy)` MUST carry `@Suite(.isolatedAppStorage)` and `import TestingSupport` per `Scripts/lint/app_storage_isolation.py`.

---

## 5. `EhSettingClient` & `SettingReducer` Integration

### 5.1 Extending `EhSettingClient`

Currently `SettingReducer+Body.swift:241` instantiates `VerifyEhProfileRequest(host: host).response()` directly instead of going through `EhSettingClient`. Moving the profile check and raw form submission onto `EhSettingClient` makes every branch of `PROFILE-01` through `PROFILE-04` deterministic in `SettingReducerTests`:

- `fetchProfileSnapshot: (_ host: GalleryHost) async throws(AppError) -> SiteProfileSnapshot` (or reuse `GET uconfig.php` parsed into `ehSetting` + `rawFormFields: [SiteProfileFormField]`)
- `performProfileAction: (_ host: GalleryHost, _ action: EhProfileAction?, _ name: String?, _ set: Int?) async throws(AppError) -> EhSetting` (already exists; underlying `EhProfileRequest` updated to `attempts: 1` and `requireSuccessStatus`)
- `submitRawChanges: (_ host: GalleryHost, _ fields: [SiteProfileFormField]) async throws(AppError) -> SiteProfileSnapshot` (posts ordered `[URLQueryItem]` with `attempts: 1`, `requireSuccessStatus`, `parseResponseError`, and returns parsed `EhSetting` + returned `rawFormFields` for verification)

Keep `EhSettingClient.unimplemented` failing unstubbed closures with `IssueReporting.unimplemented(..., throwing: AppError.unknown)`. Note `MyTagsLaunchFetchTests.theSignedInLaunchFetchesMyTags` (`MyTagsLaunchFetchTests.swift:71-84`): `makeStore` sets `ehSettingClient`? Let's check: `MyTagsLaunchFetchTests.makeStore` leaves `ehSettingClient` at its `testValue` (`EhSettingClient.unimplemented`)! If `.loadUserSettings` calls `ehSettingClient.fetchProfileSnapshot` while `cookieClient` is `.testing(...)` (`didLogin == true`), `IssueReporting.unimplemented` in `EhSettingClient.unimplemented` will report an issue in `MyTagsLaunchFetchTests.theSignedInLaunchFetchesMyTags` unless `MyTagsLaunchFetchTests` stubs `ehSettingClient` (or `SettingReducerNavigationTests` if signed in)! Check all tests calling `.loadUserSettings` or `.fetchEhProfileIndex` when updating `SettingReducer`.

### 5.2 Existing Tests Impacted by Moving Profile Check to `EhSettingClient`

Verified via repo grep:
- `AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift`: tests `selectedProfileWriteUsesOriginatingHostAfterSharedHostChanges` and `defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges` directly via `.fetchEhProfileIndexDone`.
- `AppPackage/Tests/SettingFeatureTests/MyTagsLaunchFetchTests.swift:71-84`: `theSignedInLaunchFetchesMyTags` sends `.loadUserSettings` with `signedIn: true` and `store.exhaustivity = .off` without overriding `ehSettingClient` (today `VerifyEhProfileRequest` hits the offline network stub/failure). Will need `$0.ehSettingClient = .failing(.networkingFailed)` or `.noop` if `fetchEhProfileIndex` switches to `ehSettingClient`.
- `AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift` and `AppPackage/Tests/DownloadsFeatureTests/DownloadAutomationTests.swift`: check what `cookieClient` / `ehSettingClient` they inject when receiving `.setting(.loadUserSettings)`.
- `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift:96-213`: locks `VerifyEhProfileRequest`, `EhProfileRequest`, `EhSettingRequest`, `SubmitEhSettingChangesRequest`. Updating `EhProfileRequest` to `attempts: 1` and `requireSuccessStatus` should be reflected with explicit `attempts` / error-response tests there.

---

## 6. Signed-In Capture & Fixture Verification Checklist (`PROFILE-01`)

Because E-Hentai forum login is behind Cloudflare, automated scripts cannot capture signed-in `uconfig.php` pages. Existing `TestingSupport/Resources/Parser/Other/EhSetting.html` provides the full form layout for a multi-profile account (`Default Profile` + `EhPanda` + 2 mock profiles), **but the following live behaviors remain unverified until a signed-in capture is inspected on simulator/device** (with all account identifiers, country/IP strings, and personal uploader exclusions stripped before committing any fixture):

1. **Live `uconfig.php` form fields (2026):** Confirm whether live E-Hentai / ExHentai `uconfig.php` has any form inputs beyond the 34 field groups in `EhSetting.html`, and verify how empty fields (such as `vp=""`) behave on `Apply` round-trip.
2. **`POST uconfig.php` (`profile_action=create`, `profile_name=EhPanda`) response:** Confirm:
   - Whether the response returns `Set-Cookie: sp=<new_id>` or leaves `sp` unchanged.
   - Whether the response HTML marks the newly created `"EhPanda"` `<option>` with `selected="selected"`, or keeps the previous profile selected.
   - What default settings E-Hentai seeds into a brand-new profile before the copy submit.
3. **`POST uconfig.php` (`profile_set=<new_id>`) switch response:** Confirm that posting `profile_set=<new_id>` (without `profile_action`) selects `<new_id>` in the returned HTML and sets `sp=<new_id>`.
4. **`POST uconfig.php` (`apply=Apply`) copy response:** Confirm the submitted settings echo back on the `"EhPanda"` profile and leave the original profile's settings unmodified.
5. **Cross-host profile sharing (`ehentai.org` vs `exhentai.org`):** Confirm whether profiles created/updated on `e-hentai.org/uconfig.php` appear immediately on `exhentai.org/uconfig.php` (in which case each host's `sp` cookie still needs setting, and a pending copy on one host shouldn't misfire or overwrite on the other).

---

## 7. Common Pitfalls & Mitigations

| Pitfall | Root Cause | Mitigation |
|---|---|---|
| **Silent data loss on partial model copy** | `SubmitEhSettingChangesRequest` omits unmodeled fields (which resets checkboxes to off) and coerces `vp=""` to `"0"`. | Extract and replay all enabled named raw form fields from `<form method="post">` (`id == nil`) in DOM order via `[URLQueryItem].formURLEncodedString()`. |
| **Writing copied settings to the source profile** | `uconfig.php` Form 2 has no `profile_set` input; `apply=Apply` targets whichever profile `sp` selects. | Never assume `create` selected `"EhPanda"`. Write `sp=<ehPandaID>` via `cookieClient`, switch via `profile_set=<ehPandaID>` if `isSelected == false`, and assert `ehpandaProfile?.isSelected == true` before `apply=Apply`. |
| **Duplicate profile creation on retry or race** | Sending `create` with `attempts: 4`, or running two `.fetchEhProfileIndex` flows concurrently, or failing to check `ehpandaProfile != nil` on retry. | Use `attempts: 1` on all writes, guard concurrent syncs in `SettingReducer.State`, and only call `create` when `ehpandaProfile == nil`. |
| **Lost retry after `create` succeeds and `submit` fails** | On next launch `ehProfiles.count` is 2 (`Default` + `EhPanda`), so without persisted pending state, `PROFILE-02` logic would skip copying forever. | Persist `PendingSiteProfileCopy` (keyed by `(host, memberID)`) before `create` and clear it only on verified `submit` success (or when `profiles.count > 2` / logout). |
| **Cross-account leak of pending copy** | User logs out or edits cookies in `AccountSettingView` while a pending copy is stored. | Store `memberID` inside `PendingSiteProfileCopy`, ignore/clear mismatches, and clear `$siteProfileCopy` on logout. |
| **Post-submit verification false mismatch** | Site might normalize an empty field (`vp=""` vs `"0"`) or capability-clamp a value in its echo response. | Verify `Parser.parseEhSetting` succeeds, `ehpandaProfile?.isSelected == true`, and compare normalized raw pairs (excluding `apply`) plus `EhSetting` (ignoring `ehProfiles` and `literal*`). Confirm exact echo behavior during signed-in capture. |
| **Forgetting `.isolatedAppStorage` on tests** | Any test suite touching a module that reads/writes `@Shared(.siteProfileCopy)` triggers `app_storage_isolation.py` failure without `@Suite(.isolatedAppStorage)`. | Add `@Suite(.isolatedAppStorage)` and `import TestingSupport` on affected suites and run `Scripts/lint/fast_check.sh`. |

---

## 8. Validation Architecture

### Test Framework

| Property | Value |
|---|---|
| Framework | Swift Testing (`Testing`), TCA `TestStore` |
| Test Plans | `FeatureTests` (`AppPackage/Tests/`), `Scripts/lint/fast_check.sh`, `Scripts/lint/lint_check.py`, `Scripts/lint/platform_build_check.py` |
| Quick unit run | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "<sim>" -only-testing:ParserFeatureTests -only-testing:NetworkingFeatureTests -only-testing:SettingFeatureTests` (wrapped in `fairlock.sh`) |
| Lint & isolation checks | `Scripts/lint/fast_check.sh` and `Scripts/lint/lint_check.py --swiftlint all` |

### Phase Requirements -> Test Map

| Req ID | Behavior | Test Type | Automated Target | File Exists? |
|---|---|---|---|---|
| `PROFILE-01` | HTML form serializer extracts all enabled controls in DOM order (including `vp=""`, checkboxes, selects, textarea, `apply`) without dropping unmodeled fields | unit | `ParserFeatureTests/EhSettingParserTests` | ✅ (extend) |
| `PROFILE-01` | Profile check parses count, profiles, capability, and source form fields; raw submit request uses `attempts: 1`, `requireSuccessStatus`, `formURLEncodedString`, and rejects wrong 2xx pages | unit | `NetworkingFeatureTests/AccountRequestBaselineTests` | ✅ (extend) |
| `PROFILE-01` | Signed-in user with 1 non-EhPanda profile creates `"EhPanda"`, selects it (`sp` cookie + `profile_set` if needed), submits copied fields, verifies response, and clears pending marker | unit | `SettingFeatureTests/SettingReducerTests` (or `SiteProfileCopyTests`) | ✅ (extend) |
| `PROFILE-02` | Signed-in user with >1 non-EhPanda profiles creates `"EhPanda"` (no copy, no pending marker); user with 1 profile already named `"EhPanda"` neither creates nor copies | unit | `SettingFeatureTests` | ❌ Wave 0 |
| `PROFILE-03` | Failed `submit` (or lost `create` response) leaves pending marker; next launch retries `select` + `submit` into existing `"EhPanda"` with zero duplicate `create` calls; mismatching `memberID` or logout clears pending marker | unit | `SettingFeatureTests` | ❌ Wave 0 |
| `PROFILE-04` | Signed-out launch and failed/cancelled login trigger zero calls on `EhSettingClient` (verified against `EhSettingClient.unimplemented`) | unit | `SettingFeatureTests` | ✅ (extend) |
| `PROFILE-01` | Signed-in simulator/device capture & live verification of `create`, `profile_set`, and `apply` round-trip (scrubbed fixture committed) | manual / signed-in check | Live simulator/device + new fixture test | ❌ Wave 0 (capture) |

---

## 9. Open Questions

1. **Should switching host in Account (`AccountSettingReducer.Delegate.galleryHostChanged`) also run the profile check?**
   - **What we know:** Currently `SettingReducer+Body.swift:45-46` sends only `.fetchMyTags` when the user switches between E-Hentai and ExHentai in Account settings; `.fetchEhProfileIndex` runs on launch (`loadUserSettings`) and login (`loginDone`). `FEATURES.md:231` notes that whether `e-hentai.org` and `exhentai.org` share profiles is unverified.
   - **Recommendation:** Keep launch + `loginDone` as the primary triggers (matching `PROFILE-03`: "retried on a later launch of the profile check"), and verify during the signed-in check whether `e-hentai.org` and `exhentai.org` share the same profile list. If they are independent, triggering `.fetchEhProfileIndex` on `galleryHostChanged` as well can be evaluated cleanly in planning.

2. **What does live `uconfig.php` return on `profile_action=create` and `apply=Apply`?**
   - **What we know:** Cannot be verified without a signed-in capture (`*Signed-in check*` in `REQUIREMENTS.md` and `ROADMAP.md`).
   - **Recommendation:** Plan Wave 0 / Wave 1 with a signed-in capture checkpoint (or proceed with raw-form replay + `sp` + explicit `isSelected` fallback, which handles both "create auto-selects" and "create keeps previous profile selected", then confirm with the signed-in capture before phase verification closes).

---

## Sources

### Primary (In-Repo Files Read)
- `AppPackage/Sources/NetworkingFeature/Request.swift` (L70-106, L253-271, L379-396)
- `AppPackage/Sources/NetworkingFeature/Request+Account.swift` (L139-326)
- `AppPackage/Sources/ParserFeature/Parser+Profile.swift` (L1-289)
- `AppPackage/Sources/ParserFeature/Parser+ResponseError.swift` (L1-197)
- `AppPackage/Sources/ParserFeature/Parser+Favorite.swift` (L20-38)
- `AppPackage/Sources/AppModels/Support/VerifyEhProfileResponse.swift` (L1-9)
- `AppPackage/Sources/AppModels/Support/EhSetting.swift` (L1-479)
- `AppPackage/Sources/AppModels/Support/EhSetting+Enums.swift` (L1-153)
- `AppPackage/Sources/AppModels/Support/EhSetting+Extensions.swift` (L1-85)
- `AppPackage/Sources/AppModels/Utilities/Defaults+Runtime.swift` (L29-31)
- `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift` (L1-200)
- `AppPackage/Sources/AppModels/Persistent/Setting.swift` (L1-250)
- `AppPackage/Sources/AppModels/Persistent/InstallSignalState.swift` (L1-42)
- `AppPackage/Sources/AppTools/Defaults.swift` (L24-36)
- `AppPackage/Sources/EhSettingClient/EhSettingClient.swift` (L1-121)
- `AppPackage/Sources/CookieClient/CookieClient.swift` (L214-260)
- `AppPackage/Sources/SettingFeature/SettingReducer.swift` (L1-136)
- `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift` (L1-350)
- `AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift` (L1-159)
- `AppPackage/Sources/SettingFeature/EhSetting/EhSettingReducer.swift` (L1-226)
- `AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections1.swift` (L1-80)
- `AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift` (L260-550)
- `AppPackage/Sources/TestingSupport/Resources/Parser/Other/EhSetting.html` (L1-609)
- `AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift` (L1-111)
- `AppPackage/Tests/SettingFeatureTests/SettingReducerNavigationTests.swift` (L275-291)
- `AppPackage/Tests/SettingFeatureTests/MyTagsLaunchFetchTests.swift` (L1-120)
- `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift` (L96-213, L901-946)
- `AppPackage/Tests/ParserFeatureTests/Other/EhSettingParserTests.swift` (L1-116)
- `Scripts/lint/app_storage_isolation.py` (L1-60)
- `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md`, `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`
- `.planning/research/ARCHITECTURE.md`, `.planning/research/FEATURES.md`, `.planning/research/PITFALLS.md`, `.planning/research/SUMMARY.md`
- `.planning/quick/261101-copy-audit/SUMMARY.md` (L168-174)

## Metadata

**Confidence breakdown:**
- Existing codebase & gaps: HIGH (all relevant files read directly)
- `uconfig.php` form structure: HIGH for bundled `EhSetting.html`; MEDIUM for live 2026 site additions / `create` response (requires signed-in capture)
- Retry & state persistence architecture: HIGH (follows existing `InstallSignalState` / `SiteFilterRules` / `EhSettingClient` patterns)

**Research date:** 2026-12-27
**Valid until:** 2027-01-26 (or until a signed-in capture updates Section 6)
