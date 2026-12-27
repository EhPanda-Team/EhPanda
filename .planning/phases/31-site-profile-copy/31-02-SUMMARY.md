---
phase: 31-site-profile-copy
plan: "02"
subsystem: uconfig-requests-and-client
tags: [site-profile, networking, eh-setting-client, swift-testing]
requires:
  - phase: 31-01
    provides: SiteProfileFormField, SiteProfileSnapshot, and Parser.parseSiteProfileSnapshot
provides:
  - Hardened EhProfileRequest with ordered URLQueryItem encoding, attempts 1, requireSuccessStatus, and parseResponse error checks
  - SiteProfileSnapshotRequest for GET uconfig.php returning SiteProfileSnapshot
  - SubmitSiteProfileFormRequest for single-attempt POST uconfig.php with ordered formURLEncodedString and SiteProfileSnapshot verification
  - EhSettingClient extended with fetchProfileSnapshot and submitRawChanges across live, noop, unimplemented, and failing
affects: [31-04, 31-05]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: 447d0ef1a
  plan_head_after: 87daa1fe8
tech-stack:
  added: []
  patterns:
    - "Single-attempt uconfig.php mutations validate HTTP 2xx via requireSuccessStatus and map wrong 2xx HTML through parseResponse"
    - "Ordered [URLQueryItem].formURLEncodedString() preserves form field order, empty values, and structural characters"
key-files:
  created:
    - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests+SiteProfile.swift
  modified:
    - AppPackage/Sources/NetworkingFeature/Request+Account.swift
    - AppPackage/Sources/EhSettingClient/EhSettingClient.swift
    - AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift
key-decisions:
  - "Placed new site profile request tests in AccountRequestBaselineTests+SiteProfile.swift as an extension on AccountRequestBaselineTests to keep each file under SwiftLint's 1000-line limit"
requirements-completed: []
coverage:
  - id: T1
    description: "EhProfileRequest, SiteProfileSnapshotRequest, and SubmitSiteProfileFormRequest ordered encoding, single-attempt writes, HTTP 500 rejection, and wrong-200 rejection"
    requirement: PROFILE-01, PROFILE-03
    verification:
      - kind: unit
        ref: "NetworkingFeatureTests/AccountRequestBaselineTests (87 runs)"
        status: pass
    human_judgment: false
  - id: T2
    description: "EhSettingClient seam extended with fetchProfileSnapshot and submitRawChanges while EhSettingReducerTests remain green"
    requirement: PROFILE-01, PROFILE-02, PROFILE-03
    verification:
      - kind: unit
        ref: "SettingFeatureTests/EhSettingReducerTests (19 runs)"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 31 Plan 02: Hardened `uconfig.php` Requests and `EhSettingClient` Summary

**Hardened `EhProfileRequest` to single-attempt writes with status and HTML error verification, added `SiteProfileSnapshotRequest` and `SubmitSiteProfileFormRequest`, and exposed `fetchProfileSnapshot` and `submitRawChanges` on `EhSettingClient`.**

## Accomplishments

- Hardened `EhProfileRequest` in `AppPackage/Sources/NetworkingFeature/Request+Account.swift` to encode ordered `[URLQueryItem]` (`profile_action`, `profile_name`, `profile_set`) via `formURLEncodedString()`, execute with `attempts: 1`, and verify `requireSuccessStatus(response)` before `parseResponse`.
- Added `SiteProfileSnapshotRequest` (`GET uconfig.php` -> `SiteProfileSnapshot`) and `SubmitSiteProfileFormRequest` (`POST uconfig.php` with ordered `[SiteProfileFormField]` via `formURLEncodedString()`, `attempts: 1`, `requireSuccessStatus(response)`, and `parseResponse(doc: document, Parser.parseSiteProfileSnapshot)`) while keeping `VerifyEhProfileRequest`, `EhSettingRequest`, and `SubmitEhSettingChangesRequest` intact.
- Extended `AppPackage/Sources/EhSettingClient/EhSettingClient.swift` with `fetchProfileSnapshot` and `submitRawChanges` across `.live`, `.noop`, `.unimplemented`, and `.failing(_:)` without altering `fetchSettings`, `submitChanges`, or `performProfileAction`.
- Updated `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift` and added `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests+SiteProfile.swift` locking ordered form bodies, `attempts == 1` on transport/HTTP errors, HTTP 500 rejection, and wrong-200 HTML rejection across all three requests.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `464a66111` | `feat(31-02): harden EhProfileRequest and add raw uconfig.php snapshot requests` |
| Task 2 | `87daa1fe8` | `feat(31-02): expose profile snapshot and raw form submit on EhSettingClient` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `NetworkingFeatureTests/AccountRequestBaselineTests` + `SettingFeatureTests/EhSettingReducerTests` on `EhPanda iPhone Air`: 106 passed (87 runs in `AccountRequestBaselineTests`, 19 runs in `EhSettingReducerTests`; 54 test functions total), 0 failed, 0 skipped.
- Strict SwiftLint over `NetworkingFeature` (17 files), `NetworkingFeatureTests` (22 files), and `EhSettingClient` (1 file): 0 violations, 0 serious.
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks.

## Deviations from Plan

- Placed the new `AccountRequestBaselineTests` test methods in `AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests+SiteProfile.swift` (using `extension AccountRequestBaselineTests`) so `AccountRequestBaselineTests.swift` stays under SwiftLint's 1000-line `file_length` limit.

## Next Phase Readiness

- `EhSettingClient` (`fetchProfileSnapshot`, `submitRawChanges`, `performProfileAction`) is ready for Wave 3 (`31-04`) integration in `SettingReducer` alongside `31-03` (`SiteProfileCopyState`).

---
*Phase: 31-site-profile-copy*
*Completed: 2026-12-28*
