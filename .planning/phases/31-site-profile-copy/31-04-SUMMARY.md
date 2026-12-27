---
phase: 31-site-profile-copy
plan: "04"
subsystem: setting-profile-copy-orchestration
tags: [site-profile, setting-feature, tca, swift-testing]
requires:
  - phase: 31-02
    provides: EhSettingClient.fetchProfileSnapshot, performProfileAction, and submitRawChanges
  - phase: 31-03
    provides: PendingSiteProfileCopy, SiteProfileCopyState, and @Shared(.siteProfileCopy)
provides:
  - SettingReducer orchestration for single-profile copy, multi-profile no-copy, retry-without-duplicate, and logout cancellation
  - DownloadsFeatureTests dependency linkage for EhSettingClient and signed-in launch stubs
  - Full SiteProfileCopyTests TDD matrix covering PROFILE-01 through PROFILE-04
affects: [31-05]
actuals:
  tasks: 3
  commits: 3
  plan_head_before: 0bb0e6547
  plan_head_after: 6b337cdb5
tech-stack:
  added: []
  patterns:
    - "CancelID.siteProfileSync and isSyncingEhProfile deduplicate concurrent profile syncs and cancel cleanly on logout"
    - "PendingSiteProfileCopy persists before create and clears only on verified select + submit echo, stale mismatch, or logout"
key-files:
  created:
    - AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/SettingFeature/SettingReducer.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Body.swift
    - AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadAutomationTests.swift
    - AppPackage/Tests/SettingFeatureTests/MyTagsLaunchFetchTests.swift
    - AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift
key-decisions:
  - "Added CancelID.siteProfileSync in SettingReducer+Body.swift covering fetchEhProfileIndex, createDefaultEhProfile, and applyCopiedEhProfileSettings effects, cancelled on logout alongside $siteProfileCopy reset"
  - "Gated deterministic submitRawChanges completions with AsyncStream in multi-hop TestStore cases so intermediate @Shared(.siteProfileCopy) writes are asserted before applyCopiedEhProfileSettingsDone clears pending state"
requirements-completed: [PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04]
coverage:
  - id: T1
    description: "Package.swift ehSettingClient test dependency and signed-in launch stubs in MyTagsLaunchFetchTests and DownloadAutomationTests"
    requirement: PROFILE-01, PROFILE-04
    verification:
      - kind: unit
        ref: "SettingFeatureTests/MyTagsLaunchFetchTests (5 passed) + DownloadsFeatureTests/DownloadAutomationTests (8 passed)"
        status: pass
    human_judgment: false
  - id: T2
    description: "SettingReducer state machine on EhSettingClient with @Shared(.siteProfileCopy), isSyncingEhProfile, CancelID.siteProfileSync, sp cookie ordering, and logout cleanup"
    requirement: PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04
    verification:
      - kind: unit
        ref: "SettingFeatureTests/SettingReducerTests (3 passed) + SettingFeatureTests/SettingReducerNavigationTests (13 passed)"
        status: pass
    human_judgment: false
  - id: T3
    description: "Comprehensive SiteProfileCopyTests matrix (22 test cases covering PROFILE-01 through PROFILE-04)"
    requirement: PROFILE-01, PROFILE-02, PROFILE-03, PROFILE-04
    verification:
      - kind: unit
        ref: "SettingFeatureTests/SiteProfileCopyTests (22 passed)"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 31 Plan 04: `SettingReducer` Site Profile Copy Orchestration Summary

**Wired `SettingReducer` onto `EhSettingClient` and `@Shared(.siteProfileCopy)` to copy single-profile settings safely into the `"EhPanda"` profile with retry-without-duplicate guarantees, signed-out silence, and 22 `SiteProfileCopyTests` cases.**

## Accomplishments

- Added `.module(.ehSettingClient)` to `downloadsFeatureTests` in `AppPackage/Package.swift` and stubbed `ehSettingClient = .failing(.networkingFailed)` in `AppPackage/Tests/SettingFeatureTests/MyTagsLaunchFetchTests.swift` and `AppPackage/Tests/DownloadsFeatureTests/DownloadAutomationTests.swift`.
- Replaced direct `VerifyEhProfileRequest` calls in `AppPackage/Sources/SettingFeature/SettingReducer.swift`, `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`, and `AppPackage/Sources/SettingFeature/SettingReducer+Helpers.swift` with `EhSettingClient.fetchProfileSnapshot`, `performProfileAction`, and `submitRawChanges`, backed by `@Shared(.siteProfileCopy)`, `isSyncingEhProfile`, and `CancelID.siteProfileSync`.
- Persisted `PendingSiteProfileCopy` before `.createDefaultEhProfile` strictly when `ehProfiles.count == 1`, `isCapableOfCreatingNewProfile == true`, `!memberID.isEmpty`, and `!formFields.isEmpty`; wrote the `sp` cookie synchronously on the originating `GalleryHost` before any `profile_set` or `submitRawChanges` POST; verified `ehpandaProfile?.isSelected == true` and `matchesCopiedSettings(from:)` before clearing pending state; reset `isSyncingEhProfile` on every error, empty, incapable, or logout path; and cleared `@Shared(.siteProfileCopy)` plus cancelled `CancelID.siteProfileSync` on logout.
- Updated `AppPackage/Tests/SettingFeatureTests/SettingReducerTests.swift` for `SiteProfileSnapshot` / `memberID` signatures and logout clearing of `$siteProfileCopy`, and created `AppPackage/Tests/SettingFeatureTests/SiteProfileCopyTests.swift` with 22 `@Test` cases covering `PROFILE-01` through `PROFILE-04`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `30e58f10a` | `test(31-04): stub ehSettingClient in signed-in launch tests` |
| Task 2 | `b0a8b6261` | `feat(31-04): orchestrate safe single-profile copy in SettingReducer` |
| Task 3 | `6b337cdb5` | `test(31-04): cover Phase 31 profile copy matrix and guards` |

All commits are local and signed (`G`, `+08:00` twice); nothing was pushed.

## Verification

- `SettingFeatureTests` + `DownloadsFeatureTests/DownloadAutomationTests` on `EhPanda iPhone Air`: 312 test runs passed (251 test cases in `SettingFeatureTests` plus 1 pre-existing expected failure in `SettingPresentationTests/pushingAccountLoadsCookies()`, and 8 test cases in `DownloadsFeatureTests/DownloadAutomationTests`), 0 failed, 0 skipped.
  - `SettingReducerTests`: 3 passed
  - `SettingReducerNavigationTests`: 13 passed
  - `MyTagsLaunchFetchTests`: 5 passed
  - `SiteProfileCopyTests`: 22 passed
  - `DownloadAutomationTests`: 8 passed
- `AppFeatureTests/FirstLaunchGateTests` on `EhPanda iPhone Air`: 29 test cases (53 test runs) passed, 0 failed.
- Strict SwiftLint over all 8 touched Swift files: 0 violations, 0 serious.
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks.
- `Scripts/lint/check_repo.py`: passed.

## Deviations from Plan

- None.

## Next Phase Readiness

- Wave 3 (`31-04`) is complete and verified; Wave 4 (`31-05`) is ready to run full touched test targets, multiplatform builds, and signed-in live capture verification.

---
*Phase: 31-site-profile-copy*
*Completed: 2026-12-28*
