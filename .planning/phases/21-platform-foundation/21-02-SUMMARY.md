---
phase: 21-platform-foundation
plan: "02"
subsystem: ci
tags: [python, xcodebuild, macos, visionos, platform-gate]
requires:
  - phase: 21-platform-foundation
    provides: the app target and package that resolve for macOS and visionOS (21-01)
provides:
  - Scripts/lint/platform_build_check.py, the one command both CI jobs and every module proof run
  - the red baseline of today's tree on macOS and the visionOS Simulator
affects: [21-04, 21-05, 21-28]
actuals:
  tokens: 60000
  tasks: 3
  commits: 1
tech-stack:
  added: []
  patterns: ["one script judges the build logs with lint_check's own functions"]
key-files:
  created:
    - Scripts/lint/platform_build_check.py
    - Scripts/lint/test_platform_build_check.py
  modified: []
key-decisions:
  - "Follow-on lines of a module that did not build (unresolved local modules, clang scanning failures with no detail, missing module files) are counted, not listed, so the roots read first"
requirements-completed: [PLAT-02]
coverage:
  - id: D1
    description: "One command builds a scheme set for macOS or the visionOS Simulator and fails on a build error or any compiler warning in repository code, with lint_check.py's judgment"
    requirement: PLAT-02
    verification:
      - kind: unit
        ref: "python3 -m unittest discover -s Scripts/lint -p 'test_*.py': 59 tests OK (18 in test_platform_build_check.py); also OK under Python 3.10"
        status: pass
      - kind: other
        ref: "platform_build_check.py --scheme Resources on macOS and visionOS: no finding, exit 0 (build-Resources.log in .capture/phase-21/21-02/)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The SDK is checked before any build, with a named error"
    requirement: PLAT-02
    verification:
      - kind: unit
        ref: "test_a_missing_sdk_ends_the_run_with_a_named_error_before_any_build (no subprocess run, ::error:: line naming xrsimulator)"
        status: pass
    human_judgment: false
  - id: D3
    description: "A failing build lists the roots first, not the cascade; today's red baseline is recorded"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "red baseline below: macOS and visionOS, both default schemes, exit 1 from real builds (both logs non-empty, ** BUILD FAILED ** in each)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 02: The platform build gate script Summary

**`Scripts/lint/platform_build_check.py` builds the package and the app for macOS or the visionOS Simulator, holds the zero-warning bar of `lint_check.py`, prints root errors before follow-on noise, and is green on `Resources` and red, with named roots, on today's tree for both platforms.**

## Accomplishments

- `platform_build_check.py --platform macos|visionos --output DIR [--scheme S]... [--derived-data DIR] [--cloned-packages DIR]`. First action: `xcodebuild -showsdks` must list `-sdk macosx<digit>` or `-sdk xrsimulator<digit>`, else a named `::error::` and exit 1 before any build (no download step is added; a build needs the SDK only).
- Builds `AppFeature` then `EhPanda` (D-26) in Debug: `-destination 'generic/platform=macOS'` or `'generic/platform=visionOS Simulator'`, `-skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile -IDEBuildingContinueBuildingAfterErrors=YES`, `ARCHS=<host>`, `CODE_SIGNING_ALLOWED=NO`, in `lint_check.build_environment`. A failing scheme does not stop the next; each leaves `build-<scheme>.log`, and a non-zero status is a finding even with a clean log.
- Judgment is `lint_check.findings` and `lint_check.judged` (no regex of its own): a repository warning or a file-less warning fails, a warning inside the fetched packages is allowed and printed. Under `GITHUB_ACTIONS` the roots are annotated; with `GITHUB_STEP_SUMMARY` a `### Build <platform>` section is appended.
- Roots first: a finding that only follows from a module not building is counted in one line instead of printed. Three kinds are recognised: `Unable to resolve module dependency` for a module of `AppPackage/Sources` (not for `UIKit`), `Clang dependency scanning failure:` with no detail, and `The file "<Module>.swiftmodule|swiftdoc|abi.json|swiftsourceinfo" couldn't be opened`.
- 18 unit tests (SDK present and absent, the exact argument lists, default and repeated schemes, continue after a failed scheme, warning judgment, third-party allowance, cascade ordering and the three cascade kinds, annotations, step summary).

## Verification

| Check | Result |
|---|---|
| `unittest discover -s Scripts/lint -p 'test_*.py'` | 59 tests OK (Python 3.9.6 and 3.10) |
| Gate on `Resources`, macOS | exit 0, no finding |
| Gate on `Resources`, visionOS Simulator | exit 0, no finding |

## Red baseline

Made on a clean export of the tree at the 21-02 commit (no other change), default schemes, fresh derived data, fetched packages reused. Both exit 1 from real builds: all four `build-*.log` files are non-empty and end in `** BUILD FAILED **`.

| Platform | `AppFeature` | `EhPanda` | Roots printed | Follow-on lines left out |
|---|---|---|---|---|
| macOS | 221 failures | 226 failures | 22 | 440 |
| visionOS Simulator | 115 failures | 120 failures | 22 | 167 |

macOS roots: `Unable to resolve module dependency: 'UIKit'` in 13 modules (`AnimatedImageFeature`, `AppComponents`, `AppFeature`, `AppModels`, `AppTools`, `DateSeekFeature`, `DeviceClient`, `DownloadsFeature`, `GalleryFeature`, `HomeFeature`, `LiveTextTranslation`, `SearchFeature`, `SettingFeature`), and `HapticsClient` (5 errors naming `UIImpactFeedbackGenerator` and `UINotificationFeedbackGenerator`, plus 2 unused public `SwiftUI` import warnings).

visionOS roots: `BackgroundProcessingClient` 4 (`BGContinuedProcessingTask`, `BGContinuedProcessingTaskRequest`), `HapticsClient` 5, `LiveTextTranslation` 8 plus 3 macro-expansion lines (`LanguageAvailability`, `TranslationSession`, `translationTask`), `ReadingSettingFeature` 1 (`scrollEdgeEffectStyle(_:for:)`).

These match the research's compile baseline. Differences: the visionOS `AppFeature` build now reports 115 failures where the research counted 229 (the research's figure was taken before the 21-01 target settings; the root set is the same). Nothing new was found: the upper modules (`GalleryFeature`, `SearchFeature`, `FavoritesFeature`, `DownloadsFeature`, `AppFeature`) are still not reached past the missing `UIKit`, so their own missing symbols stay unknown until the layers below compile. The recorded logs were judged with the final script (the build run used the script before the two extra follow-on kinds were added; the logs are identical input).

## Discovered (for later plans)

- The follow-on noise has two more kinds than the research listed (scanning failures and missing module files); both are handled in the script. No AppIntents notice (Pitfall 6) appeared in these builds.
- `Resources` builds clean on both platforms, the first module proof of every later plan.

## Task Commits

1. **Tasks 1 and 2: script spine, judgment and tests** - `99c131183` (feat). The two tasks edit the same two files and were committed together.
2. **Task 3: red baseline** - recorded here, no source change.

## Deviations from Plan

- Tasks 1 and 2 share one commit (same files, written and tested together).
- The plan's cascade rule named only `Unable to resolve module dependency`; the red run showed two more follow-on kinds that would have buried the roots (the first run printed 236 and 118 findings), so the rule covers them (Rule 2, correctness of the summary the plan asks for), with tests.

## Issues Encountered

The test mutex was held by other agents' runs for about an hour before the builds could start; no effect on results.

## Next Phase Readiness

21-04 and every later module plan can run the script as its proof; 21-05 reuses it for the workflow.

## Self-Check: PASSED
