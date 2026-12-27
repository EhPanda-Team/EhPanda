---
phase: 31-site-profile-copy
verified: 2026-12-28T05:27:29+08:00
status: human_needed
score: "3/4 requirements automated-verified (PROFILE-02, PROFILE-03, PROFILE-04); PROFILE-01 automated-verified and awaiting Task 2 signed-in live uconfig.php capture"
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
---

# Phase 31: Site Profile Copy Verification Report

**Phase Goal:** Copy a signed-in user's existing site profile settings into the newly created `"EhPanda"` profile when the account has exactly one site profile, skip copying when more than one profile exists, retry safely after a failed post-create submit without creating duplicate profiles, and issue no profile calls when signed out.
**Verified:** 2026-12-28T05:27:29+08:00
**Status:** `human_needed` (Plan `31-05` Task 1 automated gates complete on commit `f4d7459f9`; Task 2 signed-in live `uconfig.php` capture checkpoint pending)
**Branch / Code HEAD:** `feat/phase-31-site-profile` at `f4d7459f9` (incorporating post-`31-04` review and build-warning fixes `065e2cda3` and `f4d7459f9`)

## Summary Verdict

- **Task 1 (Automated Verification Gates):** All automated test targets (`AppModelsTests`, `ParserFeatureTests`, `NetworkingFeatureTests`, `SettingFeatureTests`, `DownloadsFeatureTests`), storage isolation checks, fast checks, SwiftLint (`--swiftlint all`), and multiplatform builds (`macOS` and `visionOS` for both `AppFeature` and `EhPanda` schemes) passed with `0` test failures, `0` SwiftLint violations, and `0` compiler errors or warnings in repository code on commit `f4d7459f9`.
- **Pre-gate fixes landed on branch before final verification:**
  - `065e2cda3`: Added alternate-host `apiuid` fallback in `SettingReducer+Body.swift` (`galleryHost == .exhentai` WebView sign-in race before `.ehentai` cookies mirror), added empty-`memberID` abort guard in `SettingReducer+Helpers.swift` when `ehProfiles.count == 1 && !formFields.isEmpty`, removed two unused `submitGate` bindings in `SiteProfileCopyTests.swift`, and split test helpers and new regression tests into `SiteProfileCopyTests+Support.swift` to satisfy SwiftLint's 1000-line `file_length` limit.
  - `f4d7459f9`: Removed unnecessary `public` access modifier on `import Foundation` in `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift` caught by the `macOS` build (`#UnusedImportAccess`).
- **Remaining for `passed` (`31-05` Task 2):** Signed-in live `uconfig.php` capture behind Cloudflare (`PROFILE-01`) and sanitized fixture round-trip verification. `PROFILE-01`..`PROFILE-04` remain `Pending` in `.planning/REQUIREMENTS.md` until Task 2 completes.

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

### 2. Lint, Storage Isolation, and Multiplatform Build Gates (`f4d7459f9`)

| Gate | Result | Exit | Exact Outcome / Counts | Log |
| --- | --- | --- | --- | --- |
| `python3 Scripts/lint/app_storage_isolation.py check` | green | `0` | `0 break(s) of the app-storage isolation rule.` | `.airbuild/jobs/phase-31/31-05/logs/iso-final.log` |
| `Scripts/lint/fast_check.sh` | green | `0` | `check_repo.py` clean; `check_catalogs.py` `0 problems in 26 catalogs, 1241 keys`; `1501` script unit tests passed (`43 + 200 + 52 + 115 + 483 + 608`, OK); cookie logging fixtures & audit passed; zero lint suppressions; Ruff, ShellCheck, shfmt, and actionlint clean | `.airbuild/jobs/phase-31/31-05/logs/fast-final.log` |
| `python3 Scripts/lint/lint_check.py --swiftlint all` | green | `0` | `SwiftLint: no violation.` | `.airbuild/jobs/phase-31/31-05/logs/swiftlint-final.log` |
| `python3 Scripts/lint/platform_build_check.py --platform macos` (`AppFeature`, `EhPanda`) | green | `0` | Both schemes built; `No compiler warning or error in repository code for macOS.`; `No public declaration of a shared module names an AppKit type on macOS.`; `The built Info.plist of macOS has the right iOS-only keys.` | `.airbuild/jobs/phase-31/31-05/logs/macos2.log` |
| `python3 Scripts/lint/platform_build_check.py --platform visionos` (`AppFeature`, `EhPanda`) | green | `0` | Both schemes built; `No compiler warning or error in repository code for visionOS.`; `No public declaration of a shared module names a UIKit type on visionOS.`; `The built Info.plist of visionOS has the right iOS-only keys.` | `.airbuild/jobs/phase-31/31-05/logs/visionos.log` |

## Requirements Coverage (Task 1 Status)

| Requirement | Automated Evidence | Live / Human Gate | Current Status |
| --- | --- | --- | --- |
| `PROFILE-01`: Signed-in user with 1 site profile gets settings copied into created `"EhPanda"` profile | `SiteProfileSnapshotTests` (5/5), `EhSettingParserTests` (7/7), `AccountRequestBaselineTests` (35/35 cases, 87 runs), `SettingReducerTests` (3/3), `SiteProfileCopyTests` (`singleProfileAutoSelectedCreate...`, `singleProfileExplicitSelect...`, `exhentaiSyncFallsBackToEhentaiMemberID...`, etc.) | Task 2 signed-in live `uconfig.php` capture (`create`, `profile_set`, `apply`, cross-host) + sanitized fixture round-trip | `human_needed` (pending Task 2) |
| `PROFILE-02`: Account with more than one site profile receives no copy | `SiteProfileCopyTests` (`multiProfileCreatesEhPandaAndSetsCookieWithoutCopyingSettings`, `singleExistingEhPandaProfile...`, `incapableAccount...`) | Cross-host check (`e-hentai.org` vs `exhentai.org`) recorded in Task 2 | automated-verified (pending Task 2 cross-host confirmation) |
| `PROFILE-03`: Failed post-create copy retries on later launch without duplicate profiles | `SiteProfileCopyStateTests` (6/6 cases, 9 runs), `SchemaMigrationTests` (19/19), `app_storage_isolation.py check` (0 breaks), `SiteProfileCopyTests` (`lostCreateResponseRetries...`, `submitFailurePreservesPending...`, `logoutMidSyncCancels...`, stale guards) | Live `apply=Apply` echo check (`vp=""` normalization) in Task 2 | automated-verified (pending Task 2 echo check) |
| `PROFILE-04`: Signed-out user triggers zero profile calls | `SiteProfileCopyTests` (`signedOutLaunchesAndFailedLoginTriggerZeroProfileCalls`), `MyTagsLaunchFetchTests` (5/5), `DownloadAutomationTests` (8/8) | None | automated-verified |

## Task 2 Pending Signed-In Live Capture Checklist (`31-05-PLAN.md`)

On physical iPhones and iPads, use Device MCP only (never run a UI test there, not even as a fallback; if Device MCP cannot do something, stop, show the owner what was tried, and wait for yes before using any other tool or anything that brings up a passcode prompt).

When the signed-in live `uconfig.php` session is authorized:
1. **Live `uconfig.php` form fields:** Compare live E-Hentai / ExHentai `uconfig.php` form controls against the 51 active controls in `EhSetting.html`, note any new `xn_*` / `xl_*` or other inputs, and confirm `vp=""` round-trip behavior on `Apply`.
2. **`POST uconfig.php` (`profile_action=create`, `profile_name=EhPanda`):** Confirm whether `Set-Cookie: sp=<new_id>` is returned, whether `"EhPanda"` `<option>` carries `selected="selected"`, and what defaults the server seeds into the new profile.
3. **`POST uconfig.php` (`profile_set=<new_id>`, no `profile_action`):** Confirm `"EhPanda"` returns with `selected="selected"` and `Set-Cookie: sp=<new_id>`.
4. **`POST uconfig.php` (`apply=Apply` with copied fields):** Confirm echo response matches copied settings (recording any server normalization such as `vp=""` vs `"0"`) and leaves the original profile unmodified.
5. **Cross-host check (`e-hentai.org` vs `exhentai.org`):** Confirm whether profiles created/updated on E-Hentai appear immediately on ExHentai, and record whether `AccountSettingReducer.Delegate.galleryHostChanged` should also trigger `.fetchEhProfileIndex` in a follow-up.
6. **Sanitized fixture & closeout:** Scrub every account identifier, member ID, cookie, detected country/IP string, custom favorite name, and personal excluded-uploader entry before saving any captured HTML fixture under `AppPackage/Sources/TestingSupport/Resources/Parser/Other/`, add round-trip assertions in `EhSettingParserTests.swift`, re-run `EhSettingParserTests`, `SiteProfileSnapshotTests`, and `fast_check.sh`, update `31-VALIDATION.md` and `31-VERIFICATION.md`, and write `31-05-SUMMARY.md`.
