---
phase: "28"
slug: "selecting-several-galleries"
status: verified
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-31"
updated: "2027-01-01"
---

# Phase 28 - Validation Strategy

> How the phase is checked while it is built, and which plan covers which goal, requirement and decision. The commands are written out in the plans. Plan 28-09 fills in the results.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (package and hosted tests), XCTest (`EhPandaUITests`, `EhPandaMacUITests`, `VisualSnapshotTests`) |
| **Test plans** | `AppPackage/Tests/FeatureTests.xctestplan`, `AppPackage/Tests/FeatureTests-macOS.xctestplan`, `UITests.xctestplan`, `UITests-iPad.xctestplan`, `UITests-macOS.xctestplan` |
| **Simulators** | `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` on iOS 27.3 |
| **Quick run** | the FeatureTests command of the task, limited to the modules it changes |
| **Full suite** | Plan 28-09 Task 1 |
| **Gates** | `lint_check.py`, `fast_check.sh`, `check_repo.py`, `check_catalogs.py`, `app_storage_isolation.py`, `platform_build_check.py` for macOS and visionOS |
| **Runtime** | not measured for this phase; each summary records its runs |

## Physical devices

"On physical iPhones and iPads, use Device MCP only. Never run a UI test there, not even as a fallback. If Device MCP can't do something, stop, show the owner what you tried, and wait for his yes before using any other tool or anything that brings up a passcode prompt. Put this rule in every helper's brief. No brief may make an exception."

## Sampling

- After every task: its commands, before the commit.
- After every plan: its live check against the named boards, with the differences written down.
- After every wave: FeatureTests of all changed modules on the merged branch, on iOS and macOS.
- No three tasks in a row are without an automated check.

## Test hygiene

- Suites that touch app storage use `@Suite(.isolatedAppStorage)`, hosted tests use `withIsolatedAppStorage`, snapshot tests use `makeIsolatedAppStorage()`. `python3 Scripts/lint/app_storage_isolation.py check` proves it.
- Tests that write downloads use a folder of their own and remove it in a teardown block.

## Coverage: requirements

| Requirement | Plans | Automated | Live |
|---|---|---|---|
| SELECT-01 | 28-01, 28-10, 28-03, 28-04 | `FavoritesSelectionTests`, `SelectionToolbarTests`, `DownloadsSelectionModeTests`, `SelectionModeUITests` | 28-01, 28-10, 28-03, 28-04, 28-09 |
| SELECT-02 | 28-01, 28-10, 28-03, 28-04, 28-05 | the same, `SelectionClearingTests` | 28-10, 28-03, 28-04, 28-05, 28-09 |
| SELECT-03 | 28-03, 28-06 | `GalleryFavoritesBatchTests` | 28-03, 28-06, 28-09 |
| SELECT-04 | 28-03, 28-06 | `GalleryFavoritesBatchTests`, `FavoritesCacheMutationTests` | 28-03, 28-06, 28-09 |
| SELECT-05 | 28-02, 28-04, 28-07 | `DownloadsBatchActionTests`, `SelectionModeUITests` | 28-04, 28-07, 28-09 |
| SELECT-06 | 28-02, 28-04, 28-07 | `DownloadExplicitPauseResumeTests`, `DownloadsBatchActionTests` | 28-04, 28-07, 28-09 |
| SELECT-07 | 28-01, 28-10, 28-03 to 28-07 | `GallerySelectionCellTests`, `SelectionPlatformSourceTests`, `MacFinderSelectionTests`, `MacCommandsTests` | 28-03 to 28-07, 28-09 |

## Coverage: roadmap success criteria

| Criterion | Plans |
|---|---|
| 1. Enter, leave, keep, gestures off, macOS selection | 28-01, 28-10, 28-03, 28-04, 28-05, 28-06, 28-07 |
| 2. Count, select all, disabled actions, clearing | 28-01, 28-10, 28-03, 28-04, 28-05 |
| 3. Move and remove favorites | 28-03, 28-06 |
| 4. Delete, pause and resume downloads | 28-02, 28-04, 28-07 |

## Coverage: decisions

| Decision | Plans |
|---|---|
| D-01 | 28-01, 28-10, 28-04, 28-06, 28-07, 28-08, 28-09 |
| D-02 | 28-01, 28-10, 28-09 |
| D-03 | 28-10, 28-03, 28-04, 28-08, 28-09 |
| D-04 | 28-10, 28-09 |
| D-05, D-07, D-08 | 28-01, 28-04 |
| D-06 | 28-10, 28-04 |
| D-09 | 28-03, 28-04, 28-05 |
| D-10 | 28-10, 28-04 |
| D-11 | 28-03 |
| D-12 | 28-02, 28-04, 28-07 |
| D-13 | 28-02, 28-03, 28-04, 28-06 |
| D-14 | 28-02, 28-07 |
| D-15 | 28-03, 28-04, 28-06, 28-07 |
| D-16 | 28-01, 28-10, 28-04 |
| D-17 | 28-03, 28-04 |
| D-18 | 28-05, 28-06 |
| D-19 | 28-06 |
| D-20 | 28-07 |
| D-21 | 28-01 (shared texts), 28-02 (Downloads texts) |
| D-22 | gates of the plans that need an answer; the designer's yes in 28-08 |
| D-23 | every plan |
| D-24 | 28-01, 28-04, 28-06 |
| D-25 | 28-03, 28-04, 28-08, 28-09 |

## Automatic checks for D-01, D-02 and D-04

| Decision | Test | Plans |
|---|---|---|
| D-01 | `SelectionPlatformSourceTests`: macOS source holds no select control, confirm button or cover badge, and the toolbars are as today | 28-10 creates it, 28-04 adds Downloads, 28-06 and 28-07 run it on macOS |
| D-02 | `SelectionToolbarTests`: the confirm item has an image, no text label and a spoken name | 28-10 |
| D-04 | `SelectionToolbarTests`: the row is as high at AX5 as at Extra Large | 28-10 |

## Coverage: research

| Finding in `28-RESEARCH.md` | Plans |
|---|---|
| Reducer-owned selection in both layouts | 28-01, 28-10, 28-03, 28-04 |
| Batch favorites requests exist | 28-03 |
| Explicit pause and resume beside the toggle | 28-02 |
| Clearing on folder, order, search and tab | 28-03, 28-04, 28-05 |
| macOS advice and other superseded points | not used; see "Research corrections" in `28-CONTEXT.md` |

## Results

Verified across `d07d4df19` (code baseline) and `HEAD` `d357de711` (adds `28-08-SUMMARY.md` only; zero code diff against `d07d4df19`) on 2027-01-01 (`+08:00`):

| Gate | Command / Scope | Commit | Date | Host / Target | Result |
|---|---|---|---|---|---|
| SwiftLint | `python3 Scripts/lint/lint_check.py --swiftlint all` | `d357de711` | 2027-01-01 | Local Mac | Passed (`SwiftLint: no violation.`) |
| Fast lint & script checks | `Scripts/lint/fast_check.sh` | `d357de711` | 2027-01-01 | Local Mac | Passed (1,503 script tests across 6 suites, dependency allowlist, pin & test plan checks, string catalogs, cookie audit, suppression check, Ruff, ShellCheck, shfmt, actionlint) |
| Repo rules | `python3 Scripts/lint/check_repo.py` | `d357de711` | 2027-01-01 | Local Mac | Passed (`rc=0`) |
| String catalogs | `python3 Scripts/catalog/check_catalogs.py` | `d357de711` | 2027-01-01 | Local Mac | Passed (0 problems in 26 catalogs, 1,357 keys) |
| App storage isolation | `python3 Scripts/lint/app_storage_isolation.py check` | `d357de711` | 2027-01-01 | Local Mac | Passed (0 break(s) of the app-storage isolation rule) |
| UserDefaults plist check | `ls $HOME/Library/Preferences/` | `d357de711` | 2027-01-01 | Local Mac | Passed (zero new `UserDefaults` plists created by Phase 28 or Plan 28-09 verification runs) |
| macOS build check | `python3 Scripts/lint/platform_build_check.py --platform macos --output .airbuild/jobs/phase-28/09/macos` | `d357de711` | 2027-01-01 | Local Mac | Passed (0 compiler warnings/errors in repo code; no shared public AppKit type; Info.plist clean) |
| visionOS build check | `python3 Scripts/lint/platform_build_check.py --platform visionos` | `d07d4df19` | 2027-01-01 | Full-suite Mac mini | Passed (0 compiler warnings/errors in repo code; no shared public UIKit type) |
| iOS unit & hosted tests | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests` | `d07d4df19` | 2027-01-01 | Full-suite Mac mini (iOS Simulator) | Passed (**6,092 runs / 3,624 methods**, 0 failed, 0 runtime warnings, 492.8s) |
| macOS unit & hosted tests | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS CODE_SIGNING_ALLOWED=NO` | `d07d4df19` | 2027-01-01 | Full-suite Mac mini (`macOS`) | Passed (**5,227 runs / 3,166 methods**, 0 failed, 53.8s; fixes all 4 earlier `SelectionClearingTests` / `MacCommandsTests` failures) |
| iPhone selection UI & audit tests | `xcodebuild test ... -testPlan UITests -only-testing:EhPandaUITests/SelectionModeUITests -only-testing:.../testFavoritesSelectionAudit -only-testing:.../testDownloadsSelectionAudit` | `d357de711` | 2027-01-01 | `EhPanda select iPhone` (iOS 27.3) | Passed (4 of 4 passed, 0 failed, 0 skipped) |
| iPad selection UI & audit tests | `xcodebuild test ... -testPlan UITests-iPad -only-testing:EhPandaUITests/SelectionModeUITests -only-testing:.../testFavoritesSelectionAudit -only-testing:.../testDownloadsSelectionAudit` | `d357de711` | 2027-01-01 | `EhPanda select iPad` (iPadOS 27.3) | Passed (4 of 4 passed, 0 failed, 0 skipped) |
| macOS live walkthrough & captures | Cua Driver live session on `EhPanda.app` (Favorites Light/Dark + Downloads Light, marquee, `Edit > Select All`, `Escape`, batch menus, `"Delete 2 Downloads?"` alert) | `d07d4df19` | 2027-01-01 | Second Mac (`macOS 27.3`) | Passed (D-01 unchanged toolbars, Finder-style green borders, G-08/D-20 menu order & system alert; 5 PNGs saved under `.airbuild/jobs/phase-28/09/captures/`) |
| macOS UI tests (build only) | `xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan UITests-macOS CODE_SIGNING_ALLOWED=NO` | `d317dd31e` | 2027-01-01 | Local Mac | `TEST BUILD SUCCEEDED` (unsigned runner requires GUI Accessibility authorization; live behavior verified via Cua Driver above) |
| Advisory visual report | `Scripts/visual/snapshot_advisory.py --groups favorites,downloads --base 7b7bff5a0cc5` | `d07d4df19` | 2027-01-01 | Local Mac | Exit `0` (`added: 18`, `beyond-tolerance: 38`, `within-tolerance: 1`, `identical-digest: 2`, `notApplicable: 1`, `noisy: 0`); report at `.capture/p28-08-advisory/report/index.html` |
| Real-account batch favorites move & restore (`SELECT-03`, `FAV-11`, `T-28-20`) | Signed-in `EhPanda.app` on `EhPanda real-favs iPhone` (iOS 27.3, Device MCP; simulator deleted after check): 2 slot-0 favorites with temporary neutral notes moved to slot 9 and back to slot 0 via `Move` | `e47b6ee9b` | 2027-01-01 | Local Mac (`iPhone Air`, iOS 27.3) | Passed (single batch move out & back, auto-exit of selection mode per `G-02`, identical note SHA-256 hashes/byte lengths, identical favorited timestamps, and exact baseline restoration verified via `favorites.php?inline_set=fs_f` and `gallerypopups.php`) |

## Human-Check Items (Pending Owner Go-Ahead)

1. **Physical iPhone / iPad live check** (`T-28-19`): Device MCP only on physical devices (real-account `SELECT-03` / `FAV-11` / `T-28-20` batch move-and-restore check completed on `EhPanda real-favs iPhone` simulator at `e47b6ee9b`).
2. **Owner visual review** of the 29 fresh captures across all 10 boards (iPhone, iPad, and macOS Light/Dark) under `.airbuild/jobs/phase-28/09/captures/` alongside `28-VERIFICATION.md`.
