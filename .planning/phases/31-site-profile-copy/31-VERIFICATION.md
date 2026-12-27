---
phase: 31-site-profile-copy
verified: 2026-12-27T21:49:00Z
status: passed
score: "4/4 requirements verified (PROFILE-01..PROFILE-04); 14/14 observable truths verified"
covered_files:
  - .planning/phases/31-site-profile-copy/31-01-PLAN.md
  - .planning/phases/31-site-profile-copy/31-01-SUMMARY.md
  - .planning/phases/31-site-profile-copy/31-02-PLAN.md
  - .planning/phases/31-site-profile-copy/31-02-SUMMARY.md
  - .planning/phases/31-site-profile-copy/31-03-PLAN.md
  - .planning/phases/31-site-profile-copy/31-03-SUMMARY.md
  - .planning/phases/31-site-profile-copy/31-04-PLAN.md
  - .planning/phases/31-site-profile-copy/31-04-SUMMARY.md
  - .planning/phases/31-site-profile-copy/31-05-PLAN.md
  - .planning/phases/31-site-profile-copy/31-05-SUMMARY.md
  - .planning/phases/31-site-profile-copy/31-RESEARCH.md
  - .planning/phases/31-site-profile-copy/31-VALIDATION.md
  - AppPackage/Package.swift
  - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
  - AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift
  - AppPackage/Sources/AppModels/Support/SiteProfileSnapshot.swift
  - AppPackage/Sources/EhSettingClient/EhSettingClient.swift
  - AppPackage/Sources/NetworkingFeature/Request+Account.swift
  - AppPackage/Sources/ParserFeature/Parser+Profile.swift
  - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
  - AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift
  - AppPackage/Sources/SettingFeature/SettingReducer.swift
  - AppPackage/Tests/AppModelsTests/SchemaMigrationTests.swift
  - AppPackage/Tests/AppModelsTests/SiteProfileCopyStateTests.swift
  - AppPackage/Tests/AppModelsTests/SiteProfileSnapshotTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadAutomationTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests+SiteProfile.swift
  - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift
  - AppPackage/Tests/ParserFeatureTests/Other/EhSettingParserTests.swift
  - AppPackage/Tests/SettingFeatureTests/MyTagsLaunchFetchTests.swift
  - AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift
  - AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests+Support.swift
  - AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift
covered_digest: "v4:sha256:3aa862caacae4b80620cda864c89df033ecb64614ba214fe5a0061b89a63cf2d"
behavior_unverified: 0
---

# Phase 31: Site Profile Copy Verification Report

**Phase Goal:** Signed-in users whose account has one site profile get its settings in the "EhPanda" profile without doing anything.
**Verified:** 2026-12-27T21:49:00Z
**Status:** `passed` (`4/4` requirements verified across automated gates on code HEAD `f4d7459f9` / branch HEAD `59bedabb2` and signed-in live `uconfig.php` verification in Task 2)
**Branch / Code HEAD:** `feat/phase-31-site-profile` (`59bedabb2` docs-only over verified code commit `f4d7459f9`)
**Re-verification:** Yes (refreshed verification digest and re-verified against HEAD `59bedabb2`)

## Summary Verdict

- **Overall status:** `passed` (`PROFILE-01`, `PROFILE-02`, `PROFILE-03`, and `PROFILE-04` are verified and marked `Complete` in `.planning/REQUIREMENTS.md`).
- **Automated gates on code commit `f4d7459f9` (unchanged in code at `59bedabb2`):** All five touched test targets (`AppModelsTests`, `ParserFeatureTests`, `NetworkingFeatureTests`, `SettingFeatureTests`, `DownloadsFeatureTests`), storage isolation checks, fast checks, SwiftLint (`--swiftlint all`), and multiplatform builds (`macOS` and `visionOS` for both `AppFeature` and `EhPanda` schemes) passed with `0` test failures, `0` SwiftLint violations, and `0` compiler errors or warnings in repository code. Storage isolation (`Scripts/lint/app_storage_isolation.py check`) and `Scripts/lint/fast_check.sh --no-tests` also re-ran cleanly at `59bedabb2`.
- **Pre-gate fixes landed on branch before final verification:**
  - `065e2cda3`: Added alternate-host `apiuid` fallback in `SettingReducer+Body.swift` (`galleryHost == .exhentai` WebView sign-in race before `.ehentai` cookies mirror), added empty-`memberID` abort guard in `SettingReducer+Helpers.swift` when `ehProfiles.count == 1 && !formFields.isEmpty`, removed two unused `submitGate` bindings in `SiteProfileCopyTests.swift`, and split test helpers and new regression tests into `SiteProfileCopyTests+Support.swift` to satisfy SwiftLint's 1000-line `file_length` limit.
  - `f4d7459f9`: Removed unnecessary `public` access modifier on `import Foundation` in `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift` caught by the `macOS` build (`#UnusedImportAccess`).
- **Task 2 (Live Signed-In `uconfig.php` Verification):** All five live-site questions from `31-RESEARCH.md` section 6 were verified directly against signed-in `e-hentai.org` and `exhentai.org`, with all temporary test profile changes cleaned up afterward and zero personal profile names, account identifiers, cookies, or raw captures committed.
- **Tracked follow-up:** Live verification confirmed E-Hentai and ExHentai maintain separate profile tables on the same account. `AccountSettingReducer.Delegate.galleryHostChanged` in `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift` currently sends only `.fetchMyTags`; a follow-up should also trigger `.fetchEhProfileIndex` so switching hosts inside Account Settings checks and copies the newly selected host's `"EhPanda"` profile immediately instead of waiting for the next launch.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
| --- | --- | --- | --- |
| 1 | `SiteProfileFormField` preserves ordered `(name, value)` pairs (including `vp=""`) and `queryItem`, and `SiteProfileSnapshot.matchesCopiedSettings(from:)` compares copied settings excluding `apply` | ✓ VERIFIED | `AppPackage/Sources/AppModels/Support/SiteProfileSnapshot.swift` (`SiteProfileFormField`, `SiteProfileSnapshot`, `matchesCopiedSettings(from:)`); `SiteProfileSnapshotTests` (5/5) |
| 2 | `Parser.parseEhSettingFormFields(doc:)` reads only the settings `<form method="post">` (`id == nil`), never leaks `#profile_form`, skips disabled/unnamed/non-submittable inputs, and `Parser.parseSiteProfileSnapshot(doc:)` parses `EhSetting` and raw `formFields` together | ✓ VERIFIED | `AppPackage/Sources/ParserFeature/Parser+Profile.swift` (`settingsForm(in:)`, `.//input \| .//select \| .//textarea`, `apply=Apply` fallback); `EhSettingParserTests` (7/7) + 101-control live `uconfig.php` diff |
| 3 | `EhProfileRequest` and `SubmitSiteProfileFormRequest` post ordered `formURLEncodedString()` with `attempts: 1`, `requireSuccessStatus(response)`, and `parseResponse` error rejection; `SiteProfileSnapshotRequest` fetches and parses `SiteProfileSnapshot` | ✓ VERIFIED | `AppPackage/Sources/NetworkingFeature/Request+Account.swift` (lines 160-264); `AccountRequestBaselineTests+SiteProfile.swift` & `AccountRequestBaselineTests` (35/35 cases, 87 runs) |
| 4 | `EhSettingClient` exposes `fetchProfileSnapshot` and `submitRawChanges` alongside unchanged existing closures across `.live`, `.noop`, `.unimplemented`, and `.failing(_:)` | ✓ VERIFIED | `AppPackage/Sources/EhSettingClient/EhSettingClient.swift`; `EhSettingReducerTests` (19/19) |
| 5 | `SiteProfileCopyState` persists outside `Setting` under `@Shared(.siteProfileCopy)` as `SchemaVersioned` (v1), decodes strictly on empty `memberID` or empty `fields`, and scopes entries per `GalleryHost` | ✓ VERIFIED | `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift`, `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift`; `SiteProfileCopyStateTests` (6/6 cases, 9 runs), `SchemaMigrationTests` (19/19), `app_storage_isolation.py check` (0 breaks) |
| 6 | Signed-in user with 1 non-EhPanda profile saves `PendingSiteProfileCopy` before create, creates `"EhPanda"` once, sets `sp` cookie synchronously, switches if needed, submits captured raw fields, verifies selection and echoed fields, and clears pending state on verified success (`PROFILE-01`) | ✓ VERIFIED | `SettingReducer+Helpers.swift` (`handleFetchEhProfileIndexDone`, `handleCreateDefaultEhProfileDone`, `handleApplyCopiedEhProfileSettingsDone`), `SettingReducer+Body.swift` (`applyCopiedEhProfileSettings`); `SiteProfileCopyTests` (24/24) + live `uconfig.php` verification |
| 7 | Signed-in user with >1 profile creates `"EhPanda"` (when capable) and sets `sp` without copying settings; single profile already named `"EhPanda"` neither creates nor copies (`PROFILE-02`) | ✓ VERIFIED | `SettingReducer+Helpers.swift` (copy snapshot only captured when `ehProfiles.count == 1`; existing `ehpandaProfile` skips create and clears invalid pending); `SiteProfileCopyTests` |
| 8 | Failed fetch, lost create response, failed `profile_set`, failed submit, or echo mismatch preserves `PendingSiteProfileCopy` and resets `isSyncingEhProfile`; later launch sees 2 profiles and retries select + submit without creating duplicate profiles (`PROFILE-03`) | ✓ VERIFIED | `SettingReducer+Helpers.swift` (`isValidPendingCopy` checks `!memberID.isEmpty && pending.memberID == memberID && profiles.count == 2 && distinct sourceProfileValue`); `SiteProfileCopyTests` |
| 9 | Concurrent `.fetchEhProfileIndex` while `isSyncingEhProfile == true` is ignored; `memberID` mismatch or invalid profile count clears stale pending state; logout cancels `CancelID.siteProfileSync`, resets `isSyncingEhProfile`, and clears `@Shared(.siteProfileCopy)` (`PROFILE-03`) | ✓ VERIFIED | `SettingReducer+Body.swift` (`guard cookieClient.didLogin, !state.isSyncingEhProfile`, `.onLogoutConfirmButtonTapped`); `SiteProfileCopyTests` |
| 10 | Originating `GalleryHost` and `memberID` (including alternate-host fallback and empty-`memberID` abort guard) are captured at `.fetchEhProfileIndex` start and preserved across chained actions | ✓ VERIFIED | `SettingReducer+Body.swift` (lines 303-318), `SettingReducer+Helpers.swift` (lines 167-170); `SiteProfileCopyTests` + `SiteProfileCopyTests+Support.swift` |
| 11 | Signed-out launch, signed-out `.fetchEhProfileIndex`, and failed `.loginDone` trigger zero calls on `EhSettingClient.unimplemented` (`PROFILE-04`) | ✓ VERIFIED | `SettingReducer+Helpers.swift` (`handleLoadUserSettings` checks `cookieClient.didLogin`), `SettingReducer+Body.swift` (`fetchEhProfileIndex` checks `cookieClient.didLogin`); `SiteProfileCopyTests` (`signedOutLaunchesAndFailedLoginTriggerZeroProfileCalls`), `MyTagsLaunchFetchTests` (5/5), `DownloadAutomationTests` (8/8) |
| 12 | All five touched iOS test targets pass on `EhPanda iPhone Air` (iOS 27.3) with zero test failures | ✓ VERIFIED | `xcodebuild test` (`tests-final.log`: 1412 passed, 0 failed, 7 pre-existing expected failures across 1419 total) |
| 13 | Storage isolation, `fast_check.sh`, SwiftLint all, `macOS` build, and `visionOS` build pass cleanly | ✓ VERIFIED | `app_storage_isolation.py check` (0 breaks), `fast_check.sh` (0), `lint_check.py --swiftlint all` (0), `platform_build_check.py` `macOS` & `visionOS` (0 errors/warnings) |
| 14 | Live `uconfig.php` `create`, `profile_set`, `apply`, cross-host table separation, and 101-control parity against `EhSetting.html` verified | ✓ VERIFIED | Task 2 signed-in `e-hentai.org` & `exhentai.org` verification |

**Score:** `14/14` truths verified (`0` present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
| --- | --- | --- | --- |
| `AppPackage/Sources/AppModels/Support/SiteProfileSnapshot.swift` | `SiteProfileFormField`, `SiteProfileSnapshot`, `matchesCopiedSettings(from:)` | ✓ EXISTS + SUBSTANTIVE | 55 lines; `Codable`, `Equatable`, `Sendable`, `apply` excluded from grouped map equality |
| `AppPackage/Sources/ParserFeature/Parser+Profile.swift` | `parseEhSettingFormFields(doc:)`, `parseSiteProfileSnapshot(doc:)` | ✓ EXISTS + SUBSTANTIVE | 343 lines; relative XPath inside settings form (`id == nil`), handles checkboxes/radios/selects/textareas/submit |
| `AppPackage/Sources/NetworkingFeature/Request+Account.swift` | Hardened `EhProfileRequest`, `SiteProfileSnapshotRequest`, `SubmitSiteProfileFormRequest` | ✓ EXISTS + SUBSTANTIVE | `attempts: 1`, `requireSuccessStatus`, `formURLEncodedString()`, `parseResponse` |
| `AppPackage/Sources/EhSettingClient/EhSettingClient.swift` | `fetchProfileSnapshot` and `submitRawChanges` across all test/live values | ✓ EXISTS + SUBSTANTIVE | 161 lines; `.live`, `.noop`, `.unimplemented`, `.failing(_:)` |
| `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift` | `PendingSiteProfileCopy`, `SchemaVersioned` `SiteProfileCopyState` | ✓ EXISTS + SUBSTANTIVE | 65 lines; v1 schema, strict decoder rejecting empty `memberID` or `fields`, host-keyed helpers |
| `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift` | `SharedKey.siteProfileCopy` | ✓ EXISTS + SUBSTANTIVE | Dedicated key `"siteProfileCopy"` outside `Setting` |
| `AppPackage/Sources/SettingFeature/SettingReducer.swift`, `+Body.swift`, `+Helpers.swift` | Profile copy orchestration, cookie sync, cancellation, logout cleanup | ✓ EXISTS + SUBSTANTIVE | `@Shared(.siteProfileCopy)`, `isSyncingEhProfile`, `CancelID.siteProfileSync`, `sp` cookie write before POST |
| `AppPackage/Tests/AppModelsTests/SiteProfileSnapshotTests.swift`, `SiteProfileCopyStateTests.swift`, `SchemaMigrationTests.swift` | Snapshot, copy-state, and schema tests | ✓ EXISTS + SUBSTANTIVE | 5 + 6 + 19 passing tests |
| `AppPackage/Tests/ParserFeatureTests/Other/EhSettingParserTests.swift` | Raw form parsing tests | ✓ EXISTS + SUBSTANTIVE | 7 passing tests |
| `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests+SiteProfile.swift` | Request ordering, single-attempt, status, wrong-2xx tests | ✓ EXISTS + SUBSTANTIVE | 35/35 cases (87 runs) in `AccountRequestBaselineTests` |
| `AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift`, `+Support.swift`, `SettingReducerTests.swift` | Full profile-copy matrix & reducer tests | ✓ EXISTS + SUBSTANTIVE | 24 + 3 passing tests |

### Key Link Verification

| From | To | Via | Status | Details |
| --- | --- | --- | --- | --- |
| `Parser+Profile.swift` | `SiteProfileSnapshot.swift` | `parseSiteProfileSnapshot(doc:)` | ✓ WIRED | Returns `SiteProfileSnapshot(ehSetting:formFields:)` |
| `EhSettingClient.swift` | `Request+Account.swift` | `.live` closures | ✓ WIRED | Forwards directly to `SiteProfileSnapshotRequest`, `SubmitSiteProfileFormRequest`, `EhProfileRequest` |
| `AppSharedKeys.swift` | `SiteProfileCopyState.swift` | `SharedKey.siteProfileCopy` | ✓ WIRED | `AppStorageKey<SiteProfileCopyState>.Default` under `"siteProfileCopy"` |
| `SettingReducer+Body.swift` | `EhSettingClient.swift` | `fetchProfileSnapshot`, `performProfileAction`, `submitRawChanges` | ✓ WIRED | Drives launch sync, create, `profile_set`, and raw settings POST |
| `SettingReducer+Helpers.swift` | `SiteProfileCopyState.swift` | `$siteProfileCopy.withLock` | ✓ WIRED | Saves before create; clears only on verified success, mismatch, invalid shape, or logout |
| `SettingReducer+Body.swift` | `CookieClient` | `Defaults.Cookie.selectedProfile` (`"sp"`) | ✓ WIRED | Writes `sp` synchronously before any `profile_set` or `submitRawChanges` POST |

### Requirements Coverage

| Requirement | Automated Evidence | Live / Signed-In Evidence | Current Status |
| --- | --- | --- | --- |
| `PROFILE-01`: Signed-in user with 1 site profile gets settings copied into created `"EhPanda"` profile | `SiteProfileSnapshotTests` (5/5), `EhSettingParserTests` (7/7), `AccountRequestBaselineTests` (35/35 cases, 87 runs), `SettingReducerTests` (3/3), `SiteProfileCopyTests` (24/24) | Live `uconfig.php` `create`, `profile_set`, `apply` (`vp=""` verbatim), 101-control parity with `EhSetting.html` | ✓ SATISFIED (`passed`) |
| `PROFILE-02`: Account with more than one site profile receives no copy | `SiteProfileCopyTests` (`multiProfileCreatesEhPandaAndSetsCookieWithoutCopyingSettings`, `singleExistingEhPandaProfile...`, `incapableAccount...`) | Cross-host table independence confirmed; existing multi-profile accounts untouched on `e-hentai.org` and `exhentai.org` | ✓ SATISFIED (`passed`) |
| `PROFILE-03`: Failed post-create copy retries on later launch without duplicate profiles | `SiteProfileCopyStateTests` (6/6 cases, 9 runs), `SchemaMigrationTests` (19/19), `app_storage_isolation.py check` (0 breaks), `SiteProfileCopyTests` (`lostCreateResponseRetries...`, `submitFailurePreservesPending...`, `logoutMidSyncCancels...`, stale guards) | Live `apply=Apply` echo confirmed `vp=""` round-trips without server normalization to `"0"` | ✓ SATISFIED (`passed`) |
| `PROFILE-04`: Signed-out user triggers zero profile calls | `SiteProfileCopyTests` (`signedOutLaunchesAndFailedLoginTriggerZeroProfileCalls`), `MyTagsLaunchFetchTests` (5/5), `DownloadAutomationTests` (8/8) | N/A (signed-out path) | ✓ SATISFIED (`passed`) |

**Coverage:** `4/4` requirements satisfied

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| --- | --- | --- | --- | --- |
| `AppPackage/Sources/ParserFeature/Parser+Profile.swift` | 28, 201 | Pre-existing `// swiftlint:disable line_length` in `parseEhSetting` | ℹ️ Info | Pre-existing outside Phase 31 additions; new functions have `0` suppressions |

**Anti-patterns:** `0` blockers, `0` warnings in Phase 31 additions

### Human Verification Required

None. All automated checks and Task 2 live signed-in `uconfig.php` verifications passed.

### Gaps Summary

**No gaps found.** Phase goal achieved. Ready to complete Phase 31.

## Automated Gates (`f4d7459f9` and `59bedabb2`)

### 1. Touched iOS Test Targets (`FeatureTests` plan on `EhPanda iPhone Air`, iOS 27.3)

Command (wrapped in `fairlock.sh`):
`env DEVELOPER_DIR=/Applications/Xcode-27.3.0.app/Contents/Developer xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,id=68935E27-ECFB-454C-ACA9-9D568AEEF5F0" -only-testing:AppModelsTests -only-testing:ParserFeatureTests -only-testing:NetworkingFeatureTests -only-testing:SettingFeatureTests -only-testing:DownloadsFeatureTests -resultBundlePath .airbuild/jobs/phase-31/31-05/tests-final.xcresult -derivedDataPath .airbuild/jobs/phase-31/dd-ios`

- **Overall result:** `** TEST SUCCEEDED **` (`174.134 s`, `totalTestCount: 1419`, `passedTests: 1412`, `failedTests: 0`, `skippedTests: 0`, `expectedFailures: 7`, `0` compiler warnings/errors in repository code).

| Test Bundle | Total | Passed | Failed | Skipped | Expected Failures | Key Phase 31 Suites | Log / Result |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `AppModelsTests` | 262 | 262 | 0 | 0 | 0 | `SiteProfileSnapshotTests` (5/5), `SiteProfileCopyStateTests` (6/6 cases, 9 runs), `SchemaMigrationTests` (19/19) | `.airbuild/jobs/phase-31/31-05/logs/tests-final.log` |
| `ParserFeatureTests` | 149 | 149 | 0 | 0 | 0 | `EhSettingParserTests` (7/7) | `.airbuild/jobs/phase-31/31-05/logs/tests-final.log` |
| `NetworkingFeatureTests` | 181 | 181 | 0 | 0 | 0 | `AccountRequestBaselineTests` (35/35 cases, 87 runs) | `.airbuild/jobs/phase-31/31-05/logs/tests-final.log` |
| `SettingFeatureTests` | 254 | 253 | 0 | 0 | 1 | `EhSettingReducerTests` (19/19), `SettingReducerTests` (3/3), `SettingReducerNavigationTests` (13/13), `MyTagsLaunchFetchTests` (5/5), `SiteProfileCopyTests` (24/24); 1 pre-existing expected failure (`SettingPresentationTests/pushingAccountLoadsCookies()`) | `.airbuild/jobs/phase-31/31-05/logs/tests-final.log` |
| `DownloadsFeatureTests` | 573 | 567 | 0 | 0 | 6 | `DownloadAutomationTests` (8/8); 6 pre-existing expected failures | `.airbuild/jobs/phase-31/31-05/logs/tests-final.log` |

### 2. Lint, Storage Isolation, and Multiplatform Build Gates (`f4d7459f9` + `59bedabb2`)

| Gate | Result | Exit | Exact Outcome / Counts | Log |
| --- | --- | --- | --- | --- |
| `python3 Scripts/lint/app_storage_isolation.py check` | green | `0` | `0 break(s) of the app-storage isolation rule.` (verified on `f4d7459f9` and re-run at `59bedabb2`) | `.airbuild/jobs/phase-31/31-05/logs/iso-final.log` |
| `Scripts/lint/fast_check.sh` | green | `0` | `check_repo.py` clean; `check_catalogs.py` `0 problems in 26 catalogs, 1241 keys`; `1501` script unit tests passed (`43 + 200 + 52 + 115 + 483 + 608`, OK); cookie logging fixtures & audit passed; zero lint suppressions; Ruff, ShellCheck, shfmt, and actionlint clean (plus `fast_check.sh --no-tests` re-run at `59bedabb2`) | `.airbuild/jobs/phase-31/31-05/logs/fast-final.log` |
| `python3 Scripts/lint/lint_check.py --swiftlint all` | green | `0` | `SwiftLint: no violation.` | `.airbuild/jobs/phase-31/31-05/logs/swiftlint-final.log` |
| `python3 Scripts/lint/platform_build_check.py --platform macos` (`AppFeature`, `EhPanda`) | green | `0` | Both schemes built; `No compiler warning or error in repository code for macOS.`; `No public declaration of a shared module names an AppKit type on macOS.`; `The built Info.plist of macOS has the right iOS-only keys.` | `.airbuild/jobs/phase-31/31-05/logs/macos2.log` |
| `python3 Scripts/lint/platform_build_check.py --platform visionos` (`AppFeature`, `EhPanda`) | green | `0` | Both schemes built; `No compiler warning or error in repository code for visionOS.`; `No public declaration of a shared module names a UIKit type on visionOS.`; `The built Info.plist of visionOS has the right iOS-only keys.` | `.airbuild/jobs/phase-31/31-05/logs/visionos.log` |

## Task 2 Live Signed-In `uconfig.php` Verification (`PROFILE-01`)

Verified on live signed-in `e-hentai.org` and `exhentai.org` sessions (with temporary profile deleted and original profile restored cleanly afterwards):

1. **Live `uconfig.php` controls vs `EhSetting.html` and `Parser.parseEhSettingFormFields(doc:)`:**
   - Live `e-hentai.org/uconfig.php` exposed 101 unique control names: all core controls (`ar`, `co`, `cs`, `ct_artistcg`, `ct_asianporn`, `ct_cosplay`, `ct_doujinshi`, `ct_gamecg`, `ct_imageset`, `ct_manga`, `ct_misc`, `ct_non-h`, `ct_western`, `dm`, `favorite_0`..`favorite_9`, `fs`, `ft`, `lt`, `ms`, `mt`, `oi`, `pn`, `pp`, `profile_action`, `profile_name`, `profile_set`, `qb`, `rc`, `ru`, `rx`, `ry`, `sc`, `tb`, `tf`, `tl`, `tp`, `tr`, `ts`, `uh`, `vp`, `wt`, `xr`, `xu`, `apply`), `xn_0`, and 49 `xl_*` checkboxes (`xl_1`..`xl_2303`).
   - Programmatic comparison against `AppPackage/Sources/TestingSupport/Resources/Parser/Other/EhSetting.html` (104 unique control names: all 54 non-`xl_*` names matching `100%` with `0` missing controls, plus 50 `xl_*` slots matching `EhSetting.languageValues`) confirms `Parser.parseEhSetting` and `Parser.parseEhSettingFormFields(doc:)` (which extracts all enabled named `<input>`, `<select>`, and `<textarea>` controls dynamically via `.//input | .//select | .//textarea` inside `<form method="post">` where `id == nil`) cover every single live control.
   - Live `vp` renders unchecked as `<input id="vp" name="vp" value="">`.
2. **`POST uconfig.php` (`profile_action=create`):**
   - Confirmed `Set-Cookie: sp=<new_id>` was returned (`document.cookie` immediately reflected `sp=<new_id>`).
   - Confirmed the created `<option value="<new_id>" selected="selected">` carried `selected`.
   - Confirmed the server seeded fresh site defaults (`rx="0"`, `ts="0"`, `dm="0"`, `vp=""` unchecked) rather than the source profile's settings (`ts="2"`, `dm="2"`), proving that post-create copy submission is required.
3. **`POST uconfig.php` (`profile_set=<new_id>`, no `profile_action`):**
   - Confirmed the target `<option value="<new_id>" selected="selected">` returned selected with `sp=<new_id>`.
4. **`POST uconfig.php` (`apply=Apply` with `rx=1280`, `ry=0`, `ts=1`, `dm=l`, `vp=""`):**
   - Confirmed echoed HTML returned `rx="1280"`, `ts="1"`, and `vp` as `{ value: "", checked: false }` verbatim without normalizing `vp=""` to `"0"`. No override to `SiteProfileSnapshot.matchesCopiedSettings(from:)` is required.
   - Confirmed deleting the temporary profile (`profile_action=delete`, `profile_set=<new_id>`) and re-selecting the original profile (`profile_set=1`) left the original profile 100% unmodified (`rx="0"`, `ts="2"`, `dm="2"`).
5. **Cross-host behavior (`e-hentai.org` vs `exhentai.org`):**
   - Confirmed E-Hentai and ExHentai maintain separate profile tables on the same account (different profile counts on each host; creating or updating a profile on one host does not appear on the other).
   - `SiteProfileCopyState` already stores pending copies keyed by `GalleryHost`. Follow-up recorded: `AccountSettingReducer.Delegate.galleryHostChanged` (`AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`) currently emits only `.fetchMyTags` and should also emit `.fetchEhProfileIndex` so switching hosts inside Account Settings syncs the target host's `"EhPanda"` profile immediately.

## Verification Metadata

**Verification approach:** Goal-backward (derived from `31-01-PLAN.md`..`31-05-PLAN.md` `must_haves` and `ROADMAP.md` Phase 31 goal)
**Must-haves source:** `31-01-PLAN.md`..`31-05-PLAN.md` frontmatter and `REQUIREMENTS.md` (`PROFILE-01`..`PROFILE-04`)
**Automated checks:** 1412 iOS tests passed (0 failed, 7 pre-existing expected failures), 1501 script tests passed, 26 string catalogs clean, storage isolation 0 breaks, SwiftLint 0 violations, `macOS` & `visionOS` builds 0 warnings/errors
**Human checks required:** 0 (live signed-in `uconfig.php` checks completed in Task 2)
