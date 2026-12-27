---
phase: 31-site-profile-copy
plan: "05"
subsystem: verification-and-live-uconfig-check
tags: [site-profile, verification, multiplatform, swift-testing, uconfig]
requires:
  - phase: 31-01
    provides: SiteProfileFormField, SiteProfileSnapshot, and raw uconfig.php parser extraction
  - phase: 31-02
    provides: Hardened EhProfileRequest, SiteProfileSnapshotRequest, SubmitSiteProfileFormRequest, and EhSettingClient
  - phase: 31-03
    provides: PendingSiteProfileCopy, SiteProfileCopyState, and @Shared(.siteProfileCopy)
  - phase: 31-04
    provides: SettingReducer profile copy orchestration and SiteProfileCopyTests suite
provides:
  - Full green verification across all 5 touched iOS test targets, storage isolation, fast lint, SwiftLint, macOS, and visionOS builds
  - Live signed-in uconfig.php verification confirming 101 live controls match EhSetting.html, Set-Cookie sp behavior, default seeding, verbatim vp="" echo, and per-host profile isolation
  - Completed Phase 31 validation and verification records with PROFILE-01 through PROFILE-04 marked Complete
affects: []
actuals:
  tasks: 2
  commits: 4
  plan_head_before: 78c3f5bac
tech-stack:
  added: []
  patterns:
    - "Live uconfig.php create seeds fresh site defaults and sets sp=<new_id>, confirming post-create apply=Apply submission is mandatory"
    - "Live apply=Apply echoes vp=\"\" verbatim without normalizing to \"0\""
    - "e-hentai.org and exhentai.org maintain independent profile tables on the same account"
key-files:
  created:
    - AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests+Support.swift
    - .planning/phases/31-site-profile-copy/31-VERIFICATION.md
    - .planning/phases/31-site-profile-copy/31-05-SUMMARY.md
  modified:
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift
    - AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift
    - AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift
    - .planning/phases/31-site-profile-copy/31-VALIDATION.md
    - .planning/REQUIREMENTS.md
key-decisions:
  - "No SiteProfileSnapshot.matchesCopiedSettings(from:) normalization override was needed because live apply=Apply echoed vp=\"\" verbatim"
  - "Recorded follow-up for AccountSettingReducer.Delegate.galleryHostChanged to also trigger .fetchEhProfileIndex after live confirmation that e-hentai.org and exhentai.org keep separate profile tables"
requirements-completed: [PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04]
coverage:
  - id: T1
    description: "Full automated tests (1412 passed, 0 failed, 7 expectedFailures across 1419 total), storage isolation, fast_check.sh, SwiftLint all, and macOS/visionOS builds"
    requirement: PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04
    verification:
      - kind: unit
        ref: "AppModelsTests (262/262), ParserFeatureTests (149/149), NetworkingFeatureTests (181/181), SettingFeatureTests (253/253 + 1 pre-existing expectedFailure), DownloadsFeatureTests (567/567 + 6 pre-existing expectedFailures)"
        status: pass
      - kind: lint
        ref: "app_storage_isolation.py (0 breaks), fast_check.sh (1501 script tests, 26 catalogs/1241 keys), lint_check.py --swiftlint all (no violation)"
        status: pass
      - kind: build
        ref: "platform_build_check.py macos & visionos (AppFeature + EhPanda, 0 errors/warnings)"
        status: pass
    human_judgment: false
  - id: T2
    description: "Signed-in live uconfig.php create/profile_set/apply/cross-host check and live control audit against EhSetting.html"
    requirement: PROFILE-01
    verification:
      - kind: live-site
        ref: "Signed-in e-hentai.org & exhentai.org uconfig.php checks + 101-control parity against EhSetting.html"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 31 Plan 05: Automated Gates and Signed-In Verification Summary

**Verified all five Phase 31 test targets, lint gates, and iOS/macOS/visionOS builds green, and confirmed live `uconfig.php` create/select/apply/cross-host behavior across `e-hentai.org` and `exhentai.org`.**

## Accomplishments

- Resolved post-`31-04` review and multiplatform build findings before final verification:
  - Added alternate-host `apiuid` fallback in `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift` and empty-`memberID` abort guard in `AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift` for the WebView sign-in race when `galleryHost == .exhentai`.
  - Removed two unused `submitGate` bindings and split `SiteProfileCopyTests` helpers plus two new regression tests into `AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests+Support.swift` (24 tests in `SiteProfileCopyTests`).
  - Changed `public import Foundation` to `import Foundation` in `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift` to clear `#UnusedImportAccess` on `macOS`.
- Verified all automated Phase 31 gates on commit `f4d7459f9`:
  - iOS `FeatureTests` (`EhPanda iPhone Air`, iOS 27.3): `1412` passed, `0` failed, `0` skipped, `7` pre-existing expected failures (`1419` total across `AppModelsTests` 262, `ParserFeatureTests` 149, `NetworkingFeatureTests` 181, `SettingFeatureTests` 253 + 1 expected failure, `DownloadsFeatureTests` 567 + 6 expected failures).
  - `Scripts/lint/app_storage_isolation.py check`: `0` breaks.
  - `Scripts/lint/fast_check.sh`: exit `0` (`1501` script tests, `26` catalogs / `1241` keys, cookie audit, Ruff, ShellCheck, shfmt, actionlint).
  - `Scripts/lint/lint_check.py --swiftlint all`: no violation.
  - `Scripts/lint/platform_build_check.py` for both `macOS` and `visionOS` (`AppFeature` and `EhPanda` schemes): exit `0`, `0` compiler errors or warnings in repository code, public API and `Info.plist` checks clean.
- Verified all five Task 2 live `uconfig.php` items on signed-in `e-hentai.org` and `exhentai.org`:
  - All 54 non-`xl_*` control names (including `xn_0`) and `xl_1`..`xl_2303` checkboxes from the 101 live controls are covered 100% by `EhSetting.html` (104 names) and `Parser.parseEhSettingFormFields(doc:)`.
  - `POST uconfig.php` (`profile_action=create`) returned `Set-Cookie: sp=<new_id>`, marked `<option selected="selected">`, and seeded fresh site defaults (`rx="0"`, `ts="0"`, `dm="0"`, `vp=""` unchecked) instead of source settings (`ts="2"`, `dm="2"`).
  - `POST uconfig.php` (`profile_set=<new_id>`) returned `<option selected="selected">` with `sp=<new_id>`.
  - `POST uconfig.php` (`apply=Apply`) echoed submitted values (`rx="1280"`, `ts="1"`, `vp=""` unchecked) verbatim without coercing `vp=""` to `"0"`, and deleting the temporary profile left the original profile intact.
  - Confirmed `e-hentai.org` and `exhentai.org` maintain separate profile tables on the same account; recorded follow-up for `AccountSettingReducer.Delegate.galleryHostChanged` to trigger `.fetchEhProfileIndex` alongside `.fetchMyTags`.
- Updated `.planning/phases/31-site-profile-copy/31-VALIDATION.md` (`status: complete`), `.planning/phases/31-site-profile-copy/31-VERIFICATION.md` (`status: passed`), and `.planning/REQUIREMENTS.md` (`PROFILE-01..PROFILE-04` marked `Complete`).

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Review fix | `065e2cda3` | `fix(31-04): guard empty memberID and fallback host lookup on profile copy` |
| Build fix | `f4d7459f9` | `fix(31-03): drop unnecessary public access on Foundation import in SiteProfileCopyState` |
| Task 1 | `6a1200288` | `docs(31-05): record Task 1 automated verification gates` |
| Task 2 | `HEAD` | `docs(31-05): record Task 2 live uconfig.php verification and complete Phase 31` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Re-ran `Scripts/lint/app_storage_isolation.py check` and `Scripts/lint/fast_check.sh --no-tests` after updating all `.planning/` docs and `31-05-SUMMARY.md`: exit `0`, zero violations or home-path leaks.

## Deviations from Plan

- No new raw HTML capture file was committed under `AppPackage/Sources/TestingSupport/Resources/Parser/Other/` because programmatic comparison verified 100% of the 101 live controls are already present in `EhSetting.html` (104 names) and `apply=Apply` echoed `vp=""` verbatim without server normalization.

## Follow-Up

- Update `AccountSettingReducer.Delegate.galleryHostChanged` (`AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`) in a follow-up so switching hosts inside Account Settings triggers `.fetchEhProfileIndex` alongside `.fetchMyTags`.

---
*Phase: 31-site-profile-copy*
*Completed: 2026-12-28*
