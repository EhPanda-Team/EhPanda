---
phase: "31"
slug: "site-profile-copy"
status: complete
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-27"
updated: "2026-12-28"
---

# Phase 31 - Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: `31-RESEARCH.md` section 8.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (`Testing`), TCA `TestStore` |
| **Config files** | `AppPackage/Tests/FeatureTests.xctestplan`, `.swiftlint.yml` |
| **Devices** | Simulator `EhPanda iPhone Air` resolved dynamically (`xcrun simctl list devices available \| grep 'EhPanda iPhone Air (' \| grep -Eo '[0-9A-F-]{36}' \| head -1`; create with `EhPanda ` prefix if absent and delete once finished). Physical devices in Plan 31-05 Task 2 only, under the mandatory Device MCP rule below. |
| **Quick run command** | `/tmp/br-73/fairlock.sh <label> env DEVELOPER_DIR=/Applications/Xcode-27.3.0.app/Contents/Developer xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,id=$SIM" -only-testing:<Module>Tests/<Suite> -derivedDataPath .airbuild/jobs/phase-31/dd-ios` |
| **Full touched suite** | `-only-testing:AppModelsTests -only-testing:ParserFeatureTests -only-testing:NetworkingFeatureTests -only-testing:SettingFeatureTests -only-testing:DownloadsFeatureTests` (wrapped in `fairlock.sh`) |
| **Gates** | `Scripts/lint/app_storage_isolation.py check`, `Scripts/lint/fast_check.sh`, `Scripts/lint/lint_check.py --swiftlint all`, `Scripts/lint/platform_build_check.py` (macOS and visionOS) |
| **Estimated runtime** | module runs ~60-180 s; full touched suites + multiplatform builds ~8-15 min total |

### Mandatory Device Rule

"On physical iPhones and iPads, use Device MCP only. Never run a UI test there, not even as a fallback. If Device MCP can't do something, stop, show the owner what you tried, and wait for his yes before using any other tool or anything that brings up a passcode prompt. Put this rule in every helper's brief. No brief may make an exception."

## Sampling Rate

- **After every task commit:** run that task's targeted `<verify>` command wrapped in `fairlock.sh`.
- **After every plan:** confirm zero warnings/errors in touched files and signed commit (`G`, `+08:00` twice).
- **Before live capture:** Plan 31-05 Task 1 runs all five touched test targets, isolation check, fast check, SwiftLint, macOS build, and visionOS build.
- **No three tasks in a row without an automated check.**

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | What Is Proven | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|----------------|-----------|-------------------|-------------|--------|
| 31-01-01 | 01 | 1 | PROFILE-01, PROFILE-02, PROFILE-03 | T-31-02 | `SiteProfileFormField` Codable fidelity (`vp=""`) and `SiteProfileSnapshot.matchesCopiedSettings(from:)` | unit | `-only-testing:AppModelsTests/SiteProfileSnapshotTests` | green (5/5) | green |
| 31-01-02 | 01 | 1 | PROFILE-01, PROFILE-02, PROFILE-03 | T-31-01 | Raw `uconfig.php` form extraction (51 active controls, unmodeled inputs, disabled/unnamed skipped, zero `#profile_form` leak, `apply=Apply`) | unit | `-only-testing:ParserFeatureTests/EhSettingParserTests` | green (7/7) | green |
| 31-02-01 | 02 | 2 | PROFILE-01, PROFILE-03 | T-31-03, T-31-04 | `EhProfileRequest` and `SubmitSiteProfileFormRequest` use `attempts: 1`, `requireSuccessStatus`, ordered `formURLEncodedString()`, and reject wrong 2xx pages; `SiteProfileSnapshotRequest` GET parsing | unit | `-only-testing:NetworkingFeatureTests/AccountRequestBaselineTests` | green (35/35 cases, 87 runs) | green |
| 31-02-02 | 02 | 2 | PROFILE-01, PROFILE-02, PROFILE-03 | T-31-03 | `EhSettingClient` exposes `fetchProfileSnapshot` and `submitRawChanges` without breaking `EhSettingReducer` | unit | `-only-testing:SettingFeatureTests/EhSettingReducerTests` | green (19/19) | green |
| 31-03-01 | 03 | 2 | PROFILE-03 | T-31-05, T-31-06 | `SiteProfileCopyState` persists outside `Setting` under `@Shared(.siteProfileCopy)`, scoped by `(host, memberID)`, with strict decode and isolation | unit, lint | `-only-testing:AppModelsTests/SiteProfileCopyStateTests` + `app_storage_isolation.py check` | green (6/6 cases, 9 runs; 0 isolation breaks) | green |
| 31-03-02 | 03 | 2 | PROFILE-03 | T-31-05 | `SiteProfileCopyState.hasWellFormedSchemas` verified | unit | `-only-testing:AppModelsTests/SchemaMigrationTests` | green (19/19) | green |
| 31-04-01 | 04 | 3 | PROFILE-01, PROFILE-04 | - | Existing signed-in launch tests stub `ehSettingClient` cleanly | unit | `-only-testing:SettingFeatureTests/MyTagsLaunchFetchTests -only-testing:DownloadsFeatureTests/DownloadAutomationTests` | green (5/5 + 8/8) | green |
| 31-04-02 | 04 | 3 | PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04 | T-31-07, T-31-08, T-31-09, T-31-10 | `SettingReducer` orchestration on `EhSettingClient`, `isSyncingEhProfile`, `CancelID.siteProfileSync`, `sp` cookie ordering, logout cleanup/cancellation, originating host | unit | `-only-testing:SettingFeatureTests/SettingReducerTests -only-testing:SettingFeatureTests/SettingReducerNavigationTests` | green (3/3 + 13/13) | green |
| 31-04-03 | 04 | 3 | PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04 | T-31-07, T-31-08, T-31-09, T-31-10 | Full edge-case matrix: 1-profile copy (both auto-selected and explicit `profile_set`), >1 no-copy, already EhPanda, incapable, retry without duplicate, fetch failure reset, logout mid-sync cancellation, failure preservation, in-flight guard, empty profiles guard, stale cleanup, host preservation, signed-out no-op, `.exhentai` alternate-host `memberID` fallback, empty `memberID` abort | unit | `-only-testing:SettingFeatureTests/SiteProfileCopyTests` | green (24/24) | green |
| 31-05-01 | 05 | 4 | PROFILE-01..PROFILE-04 | - | Full touched test targets, isolation check, `fast_check.sh`, SwiftLint all, macOS and visionOS builds | all automated | see `31-05-PLAN.md` Task 1 | green (1412 passed, 0 failed, 7 expectedFailures across 1419 total; lint/macOS/visionOS exit 0) | green |
| 31-05-02 | 05 | 4 | PROFILE-01 | T-31-11 | Signed-in live `uconfig.php` capture (`create`, `profile_set`, `apply`, cross-host) and live-control audit against `EhSetting.html` / `Parser` | signed-in check + unit | live signed-in `uconfig.php` verification + `EhSetting.html` 101/104 control diff + `EhSettingParserTests` (7/7) + `SiteProfileSnapshotTests` (5/5) | green | green |

## Wave 0 Requirements

Test-first creation lives inside the owning plan (no separate Wave 0 plan; no new packages):

- [x] `AppPackage/Tests/AppModelsTests/SiteProfileSnapshotTests.swift` (31-01 Task 1)
- [x] `AppPackage/Tests/AppModelsTests/SiteProfileCopyStateTests.swift` (31-03 Task 1)
- [x] `AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift` + `SiteProfileCopyTests+Support.swift` (31-04 Task 3, extended in 31-05 Task 1)
- [x] Live `uconfig.php` control set (101 unique control names) verified 100% covered by `AppPackage/Sources/TestingSupport/Resources/Parser/Other/EhSetting.html` (104 names) and `Parser.parseEhSettingFormFields(doc:)` with zero missing controls (31-05 Task 2)

## Manual-Only / Signed-In Verifications

| Behavior | Requirement | Result & Finding | Where |
|----------|-------------|------------------|-------|
| Live 2026 `uconfig.php` form fields and `vp=""` round-trip echo | PROFILE-01 | Verified: 101 unique live control names (all 54 non-`xl_*` names including `xn_0` + 49 `xl_*` checkboxes `xl_1`..`xl_2303`), all covered by `EhSetting.html` (104 names) and `Parser.parseEhSettingFormFields(doc:)`; `<input id="vp" name="vp" value="">` renders unchecked and echoes verbatim without `"0"` normalization | 31-05 Task 2 |
| `POST uconfig.php` (`profile_action=create`) `Set-Cookie: sp` and `selected="selected"` behavior | PROFILE-01 | Verified: returned `Set-Cookie: sp=<new_id>`, marked `<option value="<new_id>" selected="selected">`, and seeded fresh site defaults (`rx="0"`, `ts="0"`, `dm="0"`, `vp=""` unchecked) rather than source settings (`ts="2"`, `dm="2"`), proving post-create copy submission is required | 31-05 Task 2 |
| `POST uconfig.php` (`profile_set=<id>`) switch confirmation and `apply=Apply` echo leaving original profile intact | PROFILE-01 | Verified: `profile_set=<new_id>` returned `selected="selected"` with `sp=<new_id>`; `apply=Apply` echoed submitted fields (`rx="1280"`, `ts="1"`, `vp=""` unchecked) and left original profile untouched (`rx="0"`, `ts="2"`, `dm="2"`) after deleting the temporary test profile | 31-05 Task 2 |
| Cross-host profile sharing (`e-hentai.org` vs `exhentai.org`) and `galleryHostChanged` decision | PROFILE-01, PROFILE-02 | Verified: E-Hentai and ExHentai maintain separate profile tables on the same account (changes on one host do not appear on the other). `SiteProfileCopyState` already scopes per `GalleryHost`; follow-up recorded for `AccountSettingReducer.Delegate.galleryHostChanged` to also trigger `.fetchEhProfileIndex` | 31-05 Task 2 |

## Source Audit

| Source | Item | Plans |
|--------|------|-------|
| Goal | Signed-in user with one site profile gets its settings in the `"EhPanda"` profile without doing anything | 31-01, 31-02, 31-04, 31-05 |
| Success criterion 1 / PROFILE-01 | Exactly one site profile copied into created `"EhPanda"` profile (+ signed-in capture) | 31-01, 31-02, 31-04, 31-05 |
| Success criterion 2 / PROFILE-02 | More than one site profile gets no copy | 31-01, 31-02, 31-04, 31-05 |
| Success criterion 3 / PROFILE-03 | Failed copy after create retried on later launch with no duplicate profiles | 31-01, 31-02, 31-03, 31-04, 31-05 |
| Success criterion 4 / PROFILE-04 | Signed-out user triggers no profile call | 31-04, 31-05 |
| Research sec 2 | Raw form extraction preserving unmodeled fields and empty strings (`vp=""`), excluding `#profile_form` | 31-01 |
| Research sec 3.2 | `attempts: 1`, `requireSuccessStatus`, `formURLEncodedString()`, synchronous `sp` cookie + `isSelected` guard | 31-02, 31-04 |
| Research sec 4 | Dedicated `SchemaVersioned` `@Shared(.siteProfileCopy)` outside `Setting`, scoped by `(host, memberID)`, cleared on logout | 31-03, 31-04 |
| Research sec 5.2 | `EhSettingClient` migration and existing `MyTagsLaunchFetchTests` / `DownloadAutomationTests` stub updates | 31-02, 31-04 |
| Research sec 6 | Signed-in live capture checklist and identifier scrubbing | 31-05 |

## Waves and Serial Edges

Files of plans in the same wave are disjoint:

| Wave | Plan(s) | Reason |
|------|---------|--------|
| 1 | 31-01 | Defines `SiteProfileFormField`, `SiteProfileSnapshot`, and `Parser` raw form extraction |
| 2 | 31-02, 31-03 | Parallel, zero file overlap: `31-02` owns `NetworkingFeature` + `EhSettingClient`; `31-03` owns `SiteProfileCopyState` + `AppSharedKeys` + `SchemaMigrationTests` |
| 3 | 31-04 | Consumes `31-02` (`EhSettingClient` seam) and `31-03` (`@Shared(.siteProfileCopy)`) in `SettingReducer` |
| 4 | 31-05 | Full automated gates first (Task 1), then isolated signed-in capture checkpoint (Task 2) |

## Validation Sign-Off

- [x] All tasks have `<automated>` verify commands wrapped in `fairlock.sh`
- [x] Sampling continuity: no 3 consecutive tasks without automated verification
- [x] Wave 0 covers all new test files inline in owning plans
- [x] No watch-mode flags
- [x] Mandatory Device MCP rule embedded verbatim
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated (2026-12-28)
