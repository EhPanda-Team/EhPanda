---
phase: 21-platform-foundation
plan: "26"
type: execute
subsystem: app-shell
tags: [swift, appfeature, parity, macos, visionos, archives]
requires:
  - phase: 21-platform-foundation
    provides: every module green below AppFeature (21-14 to 21-25)
provides:
  - AppFeature and EhPanda green on macOS and the visionOS Simulator
  - the iOS parity record against the 21-01 baseline

affects: [21-27, 21-28, 21-29]
actuals:
  tokens: 4000
  tasks: 4
  commits: 3
key-files:
  modified:
    - AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift
    - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
    - AppPackage/Sources/AppFeature/View/Library/LibraryView.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - AppPackage/Sources/CrashReporting/CrashReporter.swift

key-decisions:
  - "The Sentry options that exist only where the SDK has a UIKit window sit behind one os(iOS) || os(visionOS) conditional in CrashReporter, the SDK's own condition"
  - "The age wall names AppComponents.CheckboxToggleStyle by module, because SwiftUI has a checkbox toggle style of its own on macOS"

requirements-completed: [PLAT-01, PLAT-02, PLAT-03]
coverage:
  - id: D1
    description: "The AppFeature and EhPanda schemes build for macOS and the visionOS Simulator with zero repository warnings (the gate's default schemes)"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py default schemes, macOS and visionOS Simulator: no finding, exit 0 (.capture/phase-21/21-27/macos.out and visionos.out, on the final tree; the same result on the tree before 21-27 in .capture/phase-21/g2)"
        status: pass
    human_judgment: false
  - id: D2
    description: "No production file outside a Platform directory names a UIKit or AppKit type, imports UIKit, AppKit or BackgroundTasks, or calls a one-platform modifier directly"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "the plan's token scan over AppPackage/Sources prints nothing; the uikit_boundary rule of 21-27 later enforces it and lint_check reports no hit"
        status: pass
    human_judgment: false
  - id: D3
    description: "iOS and iPadOS parity with the 21-01 baseline: tests, lint, PR checks, release archives and the visual gates"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "Parity result table below (.capture/phase-21/21-26)"
        status: pass
    human_judgment: false
  - id: D4
    description: "The checks that run only on GitHub are listed with the owner step of 21-29 that runs them"
    requirement: PLAT-01
    verification: []
    human_judgment: true
    rationale: "Test, Lint and UI Tests on the pushed branch and the signed marketplace archive need the owner's go-ahead to push and the owner's signing identity (21-29)"
duration: long
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 26: AppFeature and the app green; iOS parity against the baseline

**The last AppFeature views use the vocabulary and wrappers, the whole app builds for macOS and the visionOS Simulator with no warning, and every iOS run of the 21-01 baseline gives the same result.**

## Accomplishments

- `AgeWallView` loads the icon with `PlatformImage(named:in: .main)` and shows it with `Image(platformImage:)`; `FirstLaunchGateView` and `LibraryView` use `Color(system: .groupedBackground)`, `platformScrollEdgeEffect` (same style expression and edges) and `platformInlineLarge`. `TabBarView` keeps the iOS 27.1 compression behavior under `#if os(iOS)` (single site, Phase 26 and Phase 33).
- The first whole-app run after the module plans (`.capture/phase-21/g1`) had 14 findings per platform, in `AgeWallView`, `TabBarView`, `GalleryView+HeaderSection`, `GalleryView+Subviews`, `ReportFormView`, `AdvancedList`, `ReadingToolbar`, `AboutView`, `SettingView`, `MyTagsView` and the two delegate twins; each was fixed in the plan that owns the file (21-17, 21-20, 21-22, 21-25) and the second run (`g2`) had none. `CrashReporting` was the one root outside every plan; see Deviations.

## Gate counts against the red baseline

Default schemes (`AppFeature`, then `EhPanda`), Debug, unsigned.

| Platform | `AppFeature` failures | `EhPanda` failures | Findings printed |
|---|---|---|---|
| macOS, red baseline (21-02) | 221 | 226 | 22 |
| macOS, after 21-13 (last whole-app run) | 82 | 87 | 68 |
| macOS, now | 0 | 0 | 0 (exit 0) |
| visionOS Simulator, red baseline (21-02) | 115 | 120 | 22 |
| visionOS Simulator, after 21-13 | 97 | 97 | 103 |
| visionOS Simulator, now | 0 | 0 | 0 (exit 0) |

## Parity result

Same runs, names and commands as the 21-01 baseline, on the final tree of this plan (iOS parity of 21-27 is unchanged: it adds a lint rule and a test only).

| Run | Baseline (21-01) | Now | Status vs baseline |
|---|---|---|---|
| FeatureTests, iPhone | 2691 passed, 145 skipped, 0 failed | 2705 passed, 145 skipped, 0 failed (`feature-iphone.xcresult`) | same or better (the extra passes are the tests added by plans 02 to 13) |
| FeatureTests, iPad | 2696 passed, 140 skipped, 0 failed | 2710 passed, 140 skipped, 0 failed (`feature-ipad.xcresult`) | same or better |
| `lint_check.py` | pass | pass, no warning, no violation, no `UIKit Boundary` finding (`lint.out`) | same |
| UITests, iPhone | 132 passed, 21 skipped, 0 failed | 132 passed, 21 skipped, 0 failed (`ui-iphone.xcresult`) | same |
| UITests-iPad, iPad | 19 passed, 0 failed | 19 passed, 0 failed (`ui-ipad.xcresult`) | same |
| Script tests, every directory | pass (Python 3.10) | pass: Scripts/catalog 43, Scripts/lint 59, Scripts/live-check 52, Scripts/ui-tests 115, Scripts/visual 477, actions-tool/tests 576 (`script-tests/`) | same (Scripts/lint and the others also contain this phase's new tests) |
| String catalog check | 0 problems, 25 catalogs, 1150 keys | 0 problems, 25 catalogs, 1150 keys | same |
| Cookie logging, both checks | pass | pass | same |
| Archives: deploy, beta, marketplace (unsigned) | UIDeviceFamily [1,2], iphoneos, ShareExtension present | the same for all three; app and extension Info.plists equal the 21-01 archives apart from build-machine keys (`parity.sh`) | same |
| Exports (GitHub and beta `.ipa`) | contain `PlugIns/ShareExtension.appex` | contain it | same |
| Visual pin validation | pass | pass (`pin.log`) | same |
| Feasibility gate | pass | pass (`feasibility.log`) | same |
| Snapshot matrix, iPhone, en-large portrait | 256 recorded, 6 notApplicable, 6 error, 1 flaky | 255 recorded, 6 notApplicable, the same 6 error keys, and `reader-slider-scrub` light timed out on both attempts (`matrix-phone`); a rerun of `ReaderSnapshotTests` recorded it (`matrix-phone-reader`: 14 recorded, the 2 reader-settings-sheet page-height errors and the 2 landscape-only notApplicable keys as in the baseline) | same: the key was the baseline's flaky one (the same slider settle region `405,810,15x79` timed out on the baseline's first attempt) |
| Snapshot matrix, iPad, en-large portrait | 259 recorded, 6 notApplicable, 2 error, 1 timeout, 1 flaky | 260 recorded, 6 notApplicable, 2 error (`matrix-pad`) | better: only the `comments-posting-warning` caret pair remains (baseline error); the slider timeout and flake did not recur |
| Test on the pushed branch | not run before the push | hosted | 21-29 Task 2 (owner go-ahead to push) |
| Lint on the pushed branch | hosted | hosted | 21-29 Task 2 |
| UI Tests on the pushed branch | hosted | hosted | 21-29 Task 3 |
| Signed marketplace archive and export | hosted | hosted | 21-29 Task 7 |

Baseline failures that still fail, listed and not fixed (D-14): the iPhone matrix pairs `comments-posting-warning` (caret not focused), `reader-settings-sheet` (page height 1012 pt needed, 960 committed) and `settings-pages-reading` (972 needed, 920 committed); the iPad matrix pair `comments-posting-warning`.

## Files changed by Task 2

| File | Log line that named it | Reason |
|---|---|---|
| `AppPackage/Sources/CrashReporting/CrashReporter.swift` | macOS: `value of type 'Options' has no member 'attachScreenshot'` (and `attachViewHierarchy`, `enableUIViewControllerTracing`, `enableUserInteractionTracing`, `enablePreWarmedAppStartTracing`, `enableStandaloneAppStartTracing`, `sessionReplay`, eight errors) | The Sentry SDK declares those options only on iOS, tvOS and visionOS. They are set to off under `#if os(iOS) \|\| os(visionOS)`, the SDK's own condition, so the crash-only configuration is unchanged there and macOS has nothing to turn off. `canImport(UIKit)` would have tripped the `uikit_boundary` rule of 21-27. |

The other files the first whole-app run named were fixed in their own plans (listed above) because their module belongs to that plan.

## Task Commits

1. **Task 1: the last AppFeature views** - `0acf0b4ee` (feat)
2. **Task 2: CrashReporting on macOS** - `c2b6c4dfb` (fix)
3. **Tasks 3 and 4: parity** - recorded here, no source change

## Deviations from Plan

- **CrashReporting (Rule 3, blocking).** Not in the research or any plan; fixed as above, recorded in the table.
- Parity runs were taken once on the tree after 21-26 and not repeated after 21-27 (a lint rule, a test and a paragraph). `lint_check.py` and both platform gates were rerun after 21-27 (`.capture/phase-21/21-27`).
- The gate and parity runs of 21-14 to 21-26 were done as a batch on the shared machine, as in waves 4 to 8.
- To free disk for other runs, the derived-data folders of the lint run, the feasibility gate and the archive build were deleted after use; xcresults, logs and archives stay.

## Issues Encountered

Waiting for the shared build lock took most of the wall time; no run failed for environment reasons.

## Next Phase Readiness

21-27 landed the boundary rule on this tree; 21-29 needs the owner (below).

## Self-Check: PASSED
