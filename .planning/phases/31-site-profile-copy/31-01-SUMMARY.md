---
phase: 31-site-profile-copy
plan: "01"
type: execute
subsystem: site-profile-model-and-parser
tags: [site-profile, app-models, parser, swift-testing]
requires: []
provides:
  - SiteProfileFormField Codable/Equatable/Sendable pair preserving empty strings and exposing queryItem
  - SiteProfileSnapshot bundling EhSetting and raw formFields with matchesCopiedSettings(from:)
  - Parser.parseEhSettingFormFields(doc:) scoped strictly to the settings form via relative XPath
  - Parser.parseSiteProfileSnapshot(doc:) extracting EhSetting and raw formFields from one HTMLDocument
affects: [31-02, 31-03, 31-04, 31-05]
actuals:
  tasks: 2
  commits: 2
  plan_head_before: 5805749ee
  plan_head_after: 30aff50ce
tech-stack:
  added: []
  patterns:
    - "Raw uconfig.php form extraction preserves unmodeled controls and empty strings verbatim without coercing to defaults"
    - "Relative XPath (.//input | .//select | .//textarea) prevents #profile_form fields from leaking into settings extraction"
key-files:
  created:
    - AppPackage/Sources/AppModels/Support/SiteProfileSnapshot.swift
    - AppPackage/Tests/AppModelsTests/SiteProfileSnapshotTests.swift
  modified:
    - AppPackage/Sources/ParserFeature/Parser+Profile.swift
    - AppPackage/Tests/ParserFeatureTests/Other/EhSettingParserTests.swift
key-decisions:
  - "Reused a single settingsForm(in:) helper across parseEhSetting and parseEhSettingFormFields while leaving parseProfileIndex and VerifyEhProfileResponse unchanged"
requirements-completed: []
coverage:
  - id: T1
    description: "SiteProfileFormField Codable fidelity and SiteProfileSnapshot.matchesCopiedSettings(from:) matching"
    requirement: PROFILE-01
    verification:
      - kind: unit
        ref: "AppModelsTests/SiteProfileSnapshotTests (5 tests)"
        status: pass
    human_judgment: false
  - id: T2
    description: "Raw uconfig.php form extraction (51 active controls, unmodeled inputs, disabled/unnamed skipped, zero #profile_form leak, apply=Apply) and snapshot parsing"
    requirement: PROFILE-01
    verification:
      - kind: unit
        ref: "ParserFeatureTests/EhSettingParserTests (7 tests)"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 31 Plan 01: Raw Form Field Models and Extractor Summary

**Added `SiteProfileFormField`, `SiteProfileSnapshot`, `Parser.parseEhSettingFormFields(doc:)`, and `Parser.parseSiteProfileSnapshot(doc:)` so `uconfig.php` settings extract verbatim in DOM order without dropping unmodeled controls or coercing empty strings.**

## Accomplishments

- Added `SiteProfileFormField` (`name`, `value`, `queryItem`) and `SiteProfileSnapshot` (`ehSetting`, `formFields`, profile metadata forwarders, and `matchesCopiedSettings(from:)` grouped comparison excluding `apply`) in `AppPackage/Sources/AppModels/Support/SiteProfileSnapshot.swift`.
- Extracted `settingsForm(in:)` in `AppPackage/Sources/ParserFeature/Parser+Profile.swift` and implemented `parseEhSettingFormFields(doc:)` using relative XPath (`.//input | .//select | .//textarea`) scoped strictly to `<form method="post">` (`id == nil`), skipping disabled, unnamed, and non-submittable controls, preserving `vp=""` and `xn_0="on"`, and ensuring `apply=Apply` is emitted once.
- Implemented `Parser.parseSiteProfileSnapshot(doc:)` and left `VerifyEhProfileResponse`, `Parser.parseProfileIndex(doc:)`, and `Parser.parseEhSetting(doc:)` behavior unchanged.
- Added unit tests in `AppPackage/Tests/AppModelsTests/SiteProfileSnapshotTests.swift` (5 tests) and extended `AppPackage/Tests/ParserFeatureTests/Other/EhSettingParserTests.swift` (5 new tests alongside 2 existing tests).

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `6f52b4084` | `feat(31-01): add SiteProfileFormField and SiteProfileSnapshot models` |
| Task 2 | `30aff50ce` | `feat(31-01): extract raw uconfig.php form fields in ParserFeature` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `AppModelsTests/SiteProfileSnapshotTests` on `EhPanda iPhone Air`: 5 passed, 0 failed (verified after Task 1 and re-verified after Task 2).
- `ParserFeatureTests/EhSettingParserTests` + `AppModelsTests/SiteProfileSnapshotTests` on `EhPanda iPhone Air`: 12 passed (7 in `EhSettingParserTests`, 5 in `SiteProfileSnapshotTests`), 0 failed.
- `Scripts/lint/app_storage_isolation.py check`: 0 breaks.
- `Scripts/lint/lint_check.py --swiftlint all`: no violation.

## Deviations from Plan

None.

## Next Phase Readiness

- Wave 2 plans `31-02` and `31-03` are ready to execute in parallel against `SiteProfileFormField`, `SiteProfileSnapshot`, `Parser.parseEhSettingFormFields(doc:)`, and `Parser.parseSiteProfileSnapshot(doc:)`.
- `31-02` and `31-03` have disjoint file sets (`NetworkingFeature` + `EhSettingClient` vs `AppModels` persistence + `SchemaMigrationTests`).

---
*Phase: 31-site-profile-copy*
*Completed: 2026-12-28*
