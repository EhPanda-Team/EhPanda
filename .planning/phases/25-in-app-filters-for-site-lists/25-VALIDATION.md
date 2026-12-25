---
phase: 25
slug: in-app-filters-for-site-lists
status: complete
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-25"
---

# Phase 25: Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: 25-RESEARCH.md §8 "Validation Architecture".

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (FeatureTests), XCTest (`EhPandaUITests`), Python (`SnapshotMatrix`) |
| **Config file** | `AppPackage/Tests/FeatureTests.xctestplan`, `UITests-iPad.xctestplan`, `.swiftlint.yml` |
| **Devices** | `EhPanda iPhone Air` (`$PHONE`) then `EhPanda iPad Pro 11-inch (M5)` (`$PAD`), resolved by name: `PHONE=$(xcrun simctl list devices \| grep "EhPanda iPhone Air (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)`; `PAD=$(xcrun simctl list devices \| grep "EhPanda iPad Pro 11-inch (M5) (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)` |
| **Quick run command** | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,id=$PHONE" -only-testing:<Module>Tests` |
| **Full suite command** | FeatureTests on `$PHONE`, then `$PAD`; UITests on `$PHONE`, then `$PAD`; one `xcodebuild` invocation at a time |
| **Lint** | `swiftlint lint --strict --no-cache --config .swiftlint.yml AppPackage/Sources App ShareExtension EhPandaUITests AppPackage/Tests` → `Found 0 violations` |
| **Estimated runtime** | module FeatureTests ~60-180 s; UI tests ~10 min per device; full suites as Phase 25 |

---

## Sampling Rate

- **After every task commit:** the touched module's FeatureTests on `$PHONE` and strict lint of touched paths.
- **After every plan:** the touched modules' FeatureTests on `$PHONE` then `$PAD`.
- **Before `/gsd-verify-work`:** plan 25-15's gate: FeatureTests and UITests on both devices, 0 failures, strict no-cache lint 0 violations, all visual snapshots; then agent-run live check.
- **Max feedback latency:** 300 s for a module run.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 25-01-01 | 01 | 1 | FILTER-01 |: | filter rule models support exact tag/title/uploader matching | unit | `-only-testing:AppModelsTests/SiteFilterRulesTests` | ✅ | ✅ green |
| 25-02-01 | 02 | 1 | FILTER-02 |: | filter list persistence and state synchronization | unit | `-only-testing:AppModelsTests/SiteListFilterTests` | ✅ | ✅ green |
| 25-03-01 | 03 | 1 | FILTER-03 |: | rule editor reducer state machine and input validation | unit | `-only-testing:SettingFeatureTests/FilterRuleEditorReducerTests` | ✅ | ✅ green |
| 25-04-01 | 04 | 2 | FILTER-04 |: | rules list management and persistence wiring | unit | `-only-testing:SettingFeatureTests/FilterRulesReducerTests` | ✅ | ✅ green |
| 25-05-01 | 05 | 2 | FILTER-05 |: | front page filtering integration | unit | `-only-testing:HomeFeatureTests/FrontPageFilteringTests` | ✅ | ✅ green |
| 25-06-01 | 06 | 2 | FILTER-06 |: | popular list filtering integration | unit | `-only-testing:HomeFeatureTests/PopularFilteringTests` | ✅ | ✅ green |
| 25-07-01 | 07 | 2 | FILTER-07 |: | toplists filtering integration | unit | `-only-testing:HomeFeatureTests/ToplistsFilteringTests` | ✅ | ✅ green |
| 25-08-01 | 08 | 2 | FILTER-08 |: | watched list filtering integration | unit | `-only-testing:HomeFeatureTests/WatchedFilteringTests` | ✅ | ✅ green |
| 25-09-01 | 09 | 2 | FILTER-09 |: | search results filtering integration | unit | `-only-testing:SearchFeatureTests/SearchFilteringTests` | ✅ | ✅ green |
| 25-10-01 | 10 | 2 | FILTER-10 |: | gallery detail and related lists filtering integration | unit | `-only-testing:GalleryFeatureTests/GallerySearchFilteringTests` | ✅ | ✅ green |
| 25-11-01 | 11 | 3 | FILTER-11 |: | hosted view interactions and keyboard handling for filter editor | unit | `-only-testing:HostedViewTests/FilterRuleEditorFocusTests` | ✅ | ✅ green |
| 25-12-01 | 12 | 3 | FILTER-12 |: | UI tests and layout audit for filter rules and filtered lists | UI | `-only-testing:EhPandaUITests/FilterRulesTitleLayoutUITests` | ✅ | ✅ green |
| 25-13-01 | 13 | 4 | FILTER-01..12 |: | visual snapshots for filter rules and filtered states | snapshot | `-only-testing:VisualSnapshotTests` | ✅ | ✅ green |
| 25-14-01 | 14 | 4 | FILTER-01..12 |: | integration verification across home and search modules | unit | `-only-testing:HomeFeatureTests` | ✅ | ✅ green |
| 25-15-01 | 15 | 4 | FILTER-01..12 |: | full gating check across all feature modules and devices | all | see plan | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Test-first tasks inside their plans (no separate Wave 0 plan; no framework install):

- [x] `AppPackage/Tests/AppModelsTests/SiteFilterRulesTests.swift` (25-01)
- [x] `AppPackage/Tests/AppModelsTests/SiteListFilterTests.swift` (25-02)
- [x] `AppPackage/Tests/SettingFeatureTests/FilterRuleEditorReducerTests.swift` (25-03)
- [x] `AppPackage/Tests/SettingFeatureTests/FilterRulesReducerTests.swift` (25-04)
- [x] `AppPackage/Tests/HomeFeatureTests/FrontPageFilteringTests.swift` (25-05)
- [x] `AppPackage/Tests/HomeFeatureTests/PopularFilteringTests.swift` (25-06)
- [x] `AppPackage/Tests/HomeFeatureTests/ToplistsFilteringTests.swift` (25-07)
- [x] `AppPackage/Tests/HomeFeatureTests/WatchedFilteringTests.swift` (25-08)
- [x] `AppPackage/Tests/SearchFeatureTests/SearchFilteringTests.swift` (25-09)
- [x] `AppPackage/Tests/GalleryFeatureTests/GallerySearchFilteringTests.swift` (25-10)
- [x] `AppPackage/Tests/HostedViewTests/FilterRuleEditorFocusTests.swift` (25-11)
- [x] `EhPandaUITests/FilterRulesTitleLayoutUITests.swift` (25-12)

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Visual appearance of filter rules UI on different iPad/iPhone form factors | FILTER-12 | visual validation across screen sizes | Inspect generated snapshots in `VisualSnapshotTests` |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 300 s for module runs
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** approved 2026-12-25. Gate green; all 12 requirements verified against automated suites and unit tests.
