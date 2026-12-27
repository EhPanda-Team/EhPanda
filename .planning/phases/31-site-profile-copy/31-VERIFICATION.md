---
phase: 31-site-profile-copy
verified: 2026-12-28T05:44:19+08:00
status: passed
score: "4/4 requirements verified (PROFILE-01..PROFILE-04)"
covered_files:
  - .planning/REQUIREMENTS.md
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
  - .planning/phases/31-site-profile-copy/31-VERIFICATION.md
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
---

# Phase 31: Site Profile Copy Verification Report

**Phase Goal:** Copy a signed-in user's existing site profile settings into the newly created `"EhPanda"` profile when the account has exactly one site profile, skip copying when more than one profile exists, retry safely after a failed post-create submit without creating duplicate profiles, and issue no profile calls when signed out.
**Verified:** 2026-12-28T05:44:19+08:00
**Status:** `passed` (`4/4` requirements verified across automated gates on commit `f4d7459f9` and signed-in live `uconfig.php` verification in Task 2)
**Branch / Code HEAD:** `feat/phase-31-site-profile` at `f4d7459f9` (incorporating post-`31-04` review and build-warning fixes `065e2cda3` and `f4d7459f9`)

## Summary Verdict

- **Overall status:** `passed` (`PROFILE-01`, `PROFILE-02`, `PROFILE-03`, and `PROFILE-04` are verified and marked `Complete` in `.planning/REQUIREMENTS.md`).
- **Task 1 (Automated Verification Gates on `f4d7459f9`):** All five touched test targets (`AppModelsTests`, `ParserFeatureTests`, `NetworkingFeatureTests`, `SettingFeatureTests`, `DownloadsFeatureTests`), storage isolation checks, fast checks, SwiftLint (`--swiftlint all`), and multiplatform builds (`macOS` and `visionOS` for both `AppFeature` and `EhPanda` schemes) passed with `0` test failures, `0` SwiftLint violations, and `0` compiler errors or warnings in repository code.
- **Pre-gate fixes landed on branch before final verification:**
  - `065e2cda3`: Added alternate-host `apiuid` fallback in `SettingReducer+Body.swift` (`galleryHost == .exhentai` WebView sign-in race before `.ehentai` cookies mirror), added empty-`memberID` abort guard in `SettingReducer+Helpers.swift` when `ehProfiles.count == 1 && !formFields.isEmpty`, removed two unused `submitGate` bindings in `SiteProfileCopyTests.swift`, and split test helpers and new regression tests into `SiteProfileCopyTests+Support.swift` to satisfy SwiftLint's 1000-line `file_length` limit.
  - `f4d7459f9`: Removed unnecessary `public` access modifier on `import Foundation` in `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift` caught by the `macOS` build (`#UnusedImportAccess`).
- **Task 2 (Live Signed-In `uconfig.php` Verification):** All five live-site questions from `31-RESEARCH.md` section 6 were verified directly against signed-in `e-hentai.org` and `exhentai.org`, with all temporary test profile changes cleaned up afterward and zero personal profile names, account identifiers, cookies, or raw captures committed.
- **Tracked follow-up:** Live verification confirmed E-Hentai and ExHentai maintain separate profile tables on the same account. `AccountSettingReducer.Delegate.galleryHostChanged` in `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift` currently sends only `.fetchMyTags`; a follow-up should also trigger `.fetchEhProfileIndex` so switching hosts inside Account Settings checks and copies the newly selected host's `"EhPanda"` profile immediately instead of waiting for the next launch.

## Automated Gates (`f4d7459f9`)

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

### 2. Lint, Storage Isolation, and Multiplatform Build Gates (`f4d7459f9` + Post-Doc Hygiene)

| Gate | Result | Exit | Exact Outcome / Counts | Log |
| --- | --- | --- | --- | --- |
| `python3 Scripts/lint/app_storage_isolation.py check` | green | `0` | `0 break(s) of the app-storage isolation rule.` (verified on `f4d7459f9` and re-run after final doc edits) | `.airbuild/jobs/phase-31/31-05/logs/iso-final.log` |
| `Scripts/lint/fast_check.sh` | green | `0` | `check_repo.py` clean; `check_catalogs.py` `0 problems in 26 catalogs, 1241 keys`; `1501` script unit tests passed (`43 + 200 + 52 + 115 + 483 + 608`, OK); cookie logging fixtures & audit passed; zero lint suppressions; Ruff, ShellCheck, shfmt, and actionlint clean (plus `fast_check.sh --no-tests` re-run after final doc edits) | `.airbuild/jobs/phase-31/31-05/logs/fast-final.log` |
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

## Requirements Coverage

| Requirement | Automated Evidence | Live / Signed-In Evidence | Current Status |
| --- | --- | --- | --- |
| `PROFILE-01`: Signed-in user with 1 site profile gets settings copied into created `"EhPanda"` profile | `SiteProfileSnapshotTests` (5/5), `EhSettingParserTests` (7/7), `AccountRequestBaselineTests` (35/35 cases, 87 runs), `SettingReducerTests` (3/3), `SiteProfileCopyTests` (24/24) | Live `uconfig.php` `create`, `profile_set`, `apply` (`vp=""` verbatim), 101-control parity with `EhSetting.html` | `passed` |
| `PROFILE-02`: Account with more than one site profile receives no copy | `SiteProfileCopyTests` (`multiProfileCreatesEhPandaAndSetsCookieWithoutCopyingSettings`, `singleExistingEhPandaProfile...`, `incapableAccount...`) | Cross-host table independence confirmed; existing multi-profile accounts untouched on `e-hentai.org` and `exhentai.org` | `passed` |
| `PROFILE-03`: Failed post-create copy retries on later launch without duplicate profiles | `SiteProfileCopyStateTests` (6/6 cases, 9 runs), `SchemaMigrationTests` (19/19), `app_storage_isolation.py check` (0 breaks), `SiteProfileCopyTests` (`lostCreateResponseRetries...`, `submitFailurePreservesPending...`, `logoutMidSyncCancels...`, stale guards) | Live `apply=Apply` echo confirmed `vp=""` round-trips without server normalization to `"0"` | `passed` |
| `PROFILE-04`: Signed-out user triggers zero profile calls | `SiteProfileCopyTests` (`signedOutLaunchesAndFailedLoginTriggerZeroProfileCalls`), `MyTagsLaunchFetchTests` (5/5), `DownloadAutomationTests` (8/8) | N/A (signed-out path) | `passed` |
