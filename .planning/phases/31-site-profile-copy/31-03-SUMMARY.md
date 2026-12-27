---
phase: 31-site-profile-copy
plan: "03"
type: execute
subsystem: site-profile-persistence
tags: [site-profile, app-models, persistence, schema-versioned, swift-testing]
requires:
  - phase: 31-01
    provides: SiteProfileFormField Codable pair preserving empty values and ordering
provides:
  - PendingSiteProfileCopy strict Codable model carrying memberID, sourceProfileValue, and [SiteProfileFormField]
  - SiteProfileCopyState SchemaVersioned v1 store scoped by GalleryHost rawValue
  - SharedKey.siteProfileCopy stored under "siteProfileCopy" outside Setting
  - SchemaMigrationTests well-formedness check for SiteProfileCopyState
affects: [31-04, 31-05]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: 447d0ef1a
  plan_head_after: 80c0bf9e6
tech-stack:
  added: []
  patterns:
    - "Pending copy retry state lives under its own @Shared(.siteProfileCopy) key outside Setting"
    - "Strict init(from:) on PendingSiteProfileCopy rejects empty memberID or empty fields alongside SchemaVersion v1 validation"
key-files:
  created:
    - AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift
    - AppPackage/Tests/AppModelsTests/SiteProfileCopyStateTests.swift
  modified:
    - AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift
    - AppPackage/Tests/AppModelsTests/SchemaMigrationTests.swift
key-decisions:
  - "Keyed pendingByHost by GalleryHost.rawValue with synthesized strict Codable on SiteProfileCopyState and field-level invariant checks in PendingSiteProfileCopy.init(from:)"
requirements-completed: [PROFILE-03]
coverage:
  - id: T1
    description: "Dedicated @Shared(.siteProfileCopy) store outside Setting, host-scoping, strict decoding, and isolation"
    requirement: PROFILE-03
    verification:
      - kind: unit
        ref: "AppModelsTests/SiteProfileCopyStateTests (9 test cases)"
        status: pass
      - kind: lint
        ref: "Scripts/lint/app_storage_isolation.py check (0 breaks)"
        status: pass
    human_judgment: false
  - id: T2
    description: "SiteProfileCopyState.hasWellFormedSchemas verified in SchemaMigrationTests"
    requirement: PROFILE-03
    verification:
      - kind: unit
        ref: "AppModelsTests/SchemaMigrationTests (21 test cases)"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 31 Plan 03: Pending Site Profile Copy Store Summary

**Added `PendingSiteProfileCopy`, `SiteProfileCopyState` (`SchemaVersioned` v1), and `@Shared(.siteProfileCopy)` outside `Setting`, with strict decode validation and host-scoped helpers.**

## Accomplishments

- Implemented `PendingSiteProfileCopy` (`memberID`, `sourceProfileValue`, `fields: [SiteProfileFormField]`) with a strict `init(from:)` throwing `DecodingError.dataCorruptedError` when `memberID` or `fields` is empty, and `SiteProfileCopyState` (`SchemaVersioned` v1, `pending(for:)`, `setPending(_:for:)`, `clearPending(for:)`) in `AppPackage/Sources/AppModels/Persistent/SiteProfileCopyState.swift`.
- Registered `SharedKey.siteProfileCopy` in `AppPackage/Sources/AppModels/Persistence/AppSharedKeys.swift` under `"siteProfileCopy"` outside `Setting`.
- Added unit tests in `AppPackage/Tests/AppModelsTests/SiteProfileCopyStateTests.swift` covering isolated `@Shared(.siteProfileCopy)` persistence, field order and `vp=""` preservation, host-scoping, strict decoding rejection (`schemaVersion: 2`, `schemaVersion: 0`, empty `memberID`, empty `fields`), Sharing fallback on corrupt blobs, schema well-formedness, and isolation from `Setting` resets.
- Registered `#expect(SiteProfileCopyState.hasWellFormedSchemas)` in `AppPackage/Tests/AppModelsTests/SchemaMigrationTests.swift`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `cf7cc1499` | `feat(31-03): persist pending site profile copy state outside Setting` |
| Task 2 | `80c0bf9e6` | `test(31-03): verify SiteProfileCopyState schema history` |

All commits are local and signed (`G`, `+08:00` twice); nothing was pushed.

## Verification

- `AppModelsTests/SiteProfileCopyStateTests` on `EhPanda iPhone Air`: 9 passed, 0 failed.
- `AppModelsTests/SchemaMigrationTests` on `EhPanda iPhone Air`: 21 passed, 0 failed.
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks.
- `swiftlint lint --strict --config .swiftlint.yml` on all 4 touched Swift files: 0 violations.

## Deviations from Plan

None.

## Next Phase Readiness

- Wave 3 (`31-04`) can consume `@Shared(.siteProfileCopy)`, `PendingSiteProfileCopy`, `SiteProfileCopyState`, `pending(for:)`, `setPending(_:for:)`, and `clearPending(for:)` alongside `31-02`'s `EhSettingClient` seam.

---
*Phase: 31-site-profile-copy*
*Completed: 2026-12-28*
