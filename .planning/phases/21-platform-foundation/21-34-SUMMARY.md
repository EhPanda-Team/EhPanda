---
phase: 21-platform-foundation
plan: "34"
type: execute
subsystem: lint
tags: [public-api, gates, platform-neutral]
requires:
  - phase: 21-platform-foundation
    provides: the public API guard (21-30), the SC4 code (21-31 to 21-33)
provides:
  - the platform gate (Build macOS, Build visionOS) and the iOS lint gate run the public API guard on their own build products
  - the guard green on iOS, macOS and visionOS
affects: [21-35]
actuals:
  tokens: 0
  tasks: 1
  commits: 3
key-files:
  created: []
  modified:
    - Scripts/lint/platform_build_check.py
    - Scripts/lint/test_platform_build_check.py
    - Scripts/lint/lint_check.py
    - Scripts/lint/test_lint_check.py
    - .github/workflows/platforms.yml
    - actions-tool/tests/test_platforms_workflow.py
    - AppPackage/Tests/AppFeatureTests/AppLaunchTests.swift
    - AppPackage/Tests/ReadingFeatureTests/ShareItemTests.swift

key-decisions:
  - "The two gates' build functions return (findings, succeeded), so a failed build skips the guard without reading a message"
  - "lint_check imports public_api_check inside its helper, because the guard imports lint_check for the repository root"

requirements-completed: [PLAT-03, PLAT-02]
coverage:
  - id: D1
    description: "No public declaration of a shared module names a UIKit or AppKit type on iOS, macOS and visionOS"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "platform_build_check.py --platform macos and --platform visionos exit 0 with the 'No public declaration' line and an empty finding file; public_api_check.py --platform ios on dd-ios exit 0, empty finding file"
        status: pass
    human_judgment: false
  - id: D2
    description: "Both gates run the guard and fail on a finding; a failed build skips it; the workflow header names it"
    requirement: PLAT-03
    verification:
      - kind: test
        ref: "python3 -m unittest discover -s Scripts/lint -p 'test_*.py': 120 tests OK; test_platforms_workflow.py: 15 tests OK, 0 skipped"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 34: The guard is green on every platform and runs in both gates

## Outcome

`platform_build_check.py` (the Build macOS and Build visionOS step) and `lint_check.py` (the iOS lint gate) run
`public_api_check.run` on their own derived data and output folders after the builds, and only when every build
succeeded. A finding fails the run: the platform gate prints it after the build report (`::error::` under GitHub
Actions, a "Public API" section in the step summary), the lint gate carries it as an error finding. A failed build skips
the guard and says so (the failed build is a finding of its own). An internal error in the guard is a finding, not a
traceback. The workflow header names `Scripts/lint/public_api_check.py`; the job steps are unchanged.

## Verification

| Check | Result |
|---|---|
| new tests against the old gate scripts (the two scripts and the workflow stashed) | 10 failures and 7 errors in the new tests, the new workflow test failed (the failing direction) |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | Ran 120 tests, OK (after the deviation below; one failure before it) |
| `python3 -m unittest discover -s actions-tool/tests -p 'test_platforms_workflow.py' -v` | 15 tests OK, 0 skipped |
| `platform_build_check.py --platform macos --output .capture/phase-21/21-30/gate-macos --derived-data .capture/phase-21/21-30/dd-macos` | exit 0, no warning or error, `No public declaration of a shared module names an AppKit type on macOS.`, `public-api-macos.txt` 0 lines |
| `platform_build_check.py --platform visionos --output .capture/phase-21/21-30/gate-visionos --derived-data .capture/phase-21/21-30/dd-visionos` | exit 0, no warning or error, `No public declaration of a shared module names a UIKit type on visionOS.`, `public-api-visionos.txt` 0 lines |
| `public_api_check.py --platform ios --derived-data .capture/phase-21/21-30/dd-ios --output .capture/phase-21/21-30/api-ios` (as written, after the stray folder below was removed) | exit 0, `No public declaration of a shared module names a UIKit type on iOS.`, `public-api-ios.txt` 0 lines |
| acceptance greps | `public_api_check` in platform_build_check.py 5, in lint_check.py 4; `public_api_check.py` in platforms.yml 1; the three finding files 0 lines |
| the two repaired suites: `xcodebuild build-for-testing` then `test-without-building -only-testing:AppFeatureTests/AppLaunchTests -only-testing:ReadingFeatureTests/ShareItemTests`, EhPanda iPhone Air, dd-ios | build exit 0; test exit 0, 4 test cases passed |

Not verified: `lint_check.py` end to end (a full clean build of every test plan); its wiring is proved by the mocked
tests (builds, SwiftLint and the guard replaced) and the grep, which are what the plan asks. The guard has not run on the
products of a lint gate run, only on the dd-ios products (same `Debug-iphonesimulator` folder layout). No UI test or
snapshot matrix (the plan runs none); visionOS and macOS were built, not launched.

## Deviations

1. **The app storage isolation rule failed at the plan-time head** (a defect of plans 21-32 and 21-33, not of this plan): the
   suites `AppLaunchTests` (added by 21-32) and `ShareItemTests` (added by 21-33) can reach app storage and had no
   `.isolatedAppStorage` trait, so `AppStorageIsolationTests` in `Scripts/lint` failed and the lint gate would have too. Fixed
   in its own commit (`3be2bdb49`, outside the plan's file list, by the orchestrator's decision): `@Suite(.isolatedAppStorage)`
   and `import TestingSupport` on both suites, as the other suites do; both targets already depend on TestingSupport. Nothing
   else changed in those files.
2. **A stray folder in the iOS products**: `.capture/phase-21/21-30/dd-ios/SourcePackages/checkouts/checkouts`, a nested duplicate
   of the fetched checkouts left by an earlier run of this phase, made the guard define every Clang module twice, so the
   plain iOS guard command exited 1 with 16 failed extractions. By the orchestrator's decision the nested folder (only it) was
   deleted; the command then passed as written. The guard itself is unchanged (it walks every `include` folder under the
   checkouts; a duplicated checkout tree is the caller's fault).
3. **`build` returns a pair** in both gates (findings, whether it succeeded), so a failed build is known without reading the
   message. No other caller exists.
4. **Mutex waits**: the macOS run waited about 4 minutes and the visionOS run about 60 minutes for other holders; each run took
   its own mutex and released it. The state files were not touched.

## Next

21-35 (T-21-54).

## Self-Check: PASSED

- The two code commits and this record are signed with a +0800 date.
- The gates were run on the committed gate code; the guard findings files are empty on all three platforms.
