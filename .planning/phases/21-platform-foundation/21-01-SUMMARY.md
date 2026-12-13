---
phase: 21-platform-foundation
plan: "01"
subsystem: build
tags: [swiftpm, xcodeproj, multiplatform, macos, visionos, parity-baseline]
requires:
  - phase: 20-distribution
    provides: the iOS release workflows whose archives this plan re-checks
provides:
  - package platforms iOS 27, macOS 27 and visionOS 27
  - one app target that resolves to the macOS and visionOS SDKs, with ShareExtension kept on iOS
  - the iOS parity baseline every later plan compares against
affects: [21-02, 21-28, 21-29]
actuals:
  tokens: 6000
  tasks: 4
  commits: 2
tech-stack:
  added: []
  patterns: ["platformFilter = ios on the ShareExtension embed and dependency"]
key-files:
  created: []
  modified:
    - AppPackage/Package.swift
    - EhPanda.xcodeproj/project.pbxproj
key-decisions:
  - "TARGETED_DEVICE_FAMILY = \"1,2,7\" kept: all four unsigned iOS archives report exactly [1,2], so the per-SDK fallback is not needed"
requirements-completed: [PLAT-01, PLAT-02]
coverage:
  - id: D1
    description: "Package manifest opens to macOS 27 and visionOS 27; Resources builds on both and AppFeature still builds for the iOS Simulator"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "xcodebuild build -scheme Resources (generic/platform=macOS and visionOS Simulator) and -scheme AppFeature (iOS Simulator), all BUILD SUCCEEDED"
        status: pass
    human_judgment: false
  - id: D2
    description: "App target resolves to macosx27.2 and xrsimulator27.2 (family 1,2,7), ShareExtension filtered to iOS, every release archive shape unchanged"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "four unsigned iOS archives: UIDeviceFamily [1,2], iphoneos, ShareExtension.appex present; before/after deploy archives equal in both Info.plists and file list; both export paths package the extension; test_workflows.py OK"
        status: pass
    human_judgment: false
  - id: D3
    description: "iOS parity baseline recorded before any Swift change"
    verification:
      - kind: other
        ref: "Parity baseline table below"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 01: Platform targets and parity baseline Summary

**The package and the one app target now resolve for macOS 27 and visionOS 27, ShareExtension stays iOS-only, every iOS archive is byte-for-byte the same shape as before, and the iOS test, lint and visual baseline is on record.**

## Accomplishments

- `AppPackage/Package.swift`: `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`; the products filter is untouched (D-19).
- `EhPanda.xcodeproj/project.pbxproj`: in both app-target configurations `MACOSX_DEPLOYMENT_TARGET`, `XROS_DEPLOYMENT_TARGET` (27.0), `SDKROOT = auto`, `SUPPORTED_PLATFORMS`, the three `SUPPORTS_*` switches off, `TARGETED_DEVICE_FAMILY = "1,2,7"`; `platformFilter = ios;` on the ShareExtension embed build file and its target dependency. Project-level `SDKROOT = iphoneos` stays, so the test targets and ShareExtension are iOS-only.
- `-showBuildSettings` gives `SDK_NAME = macosx27.2` and `xrsimulator27.2` (family 1,2,7) for the EhPanda scheme.

## Archive record (T-21-02)

Archives made with each release workflow's own line, unsigned, at `generic/platform=iOS` (before = unedited project, deploy line):

| Archive | UIDeviceFamily | DTPlatformName | MinimumOSVersion | App id | Extension id |
|---|---|---|---|---|---|
| before-deploy | [1,2] | iphoneos | 27.0 | app.ehpanda | app.ehpanda.ShareExtension |
| deploy | [1,2] | iphoneos | 27.0 | app.ehpanda | app.ehpanda.ShareExtension |
| beta | [1,2] | iphoneos | 27.0 | app.ehpanda.beta | app.ehpanda.beta.ShareExtension |
| marketplace (unsigned) | [1,2] | iphoneos | 27.0 | app.ehpanda.store | app.ehpanda.store.ShareExtension |

The before and after deploy archives have identical app Info.plist, extension Info.plist and bundle file list. The marketplace archive reports `EhPandaDistributionChannel = altstorePAL`. The deploy and beta export steps (`thin-payload.sh`, `package-channel.sh`) produce `.ipa` files that contain `PlugIns/ShareExtension.appex`. `actions-tool/tests/test_workflows.py` passes. The signed marketplace archive is the hosted owner step of 21-29.

## Parity baseline (commit `c1766bda`, before any Swift change)

| Run | Status | Counts | Notes |
|---|---|---|---|
| FeatureTests, iPhone | pass | 2691 passed, 145 skipped, 0 failed | `.capture/phase-21/21-01/feature-iphone.xcresult` |
| FeatureTests, iPad | pass | 2696 passed, 140 skipped, 0 failed | `feature-ipad.xcresult` |
| `lint_check.py` (with app-storage isolation) | pass | no warning, no violation | `lint/` |
| UITests, iPhone | pass | 132 passed, 21 skipped, 0 failed | `ui-iphone.xcresult` |
| UITests-iPad, iPad | pass | 19 passed, 0 skipped, 0 failed | `ui-ipad.xcresult` |
| Script tests, all 6 directories | pass under Python 3.10 | Scripts/catalog 43, actions-tool/tests 576 | see Environment notes |
| String catalog check | pass | 0 problems in 25 catalogs, 1150 keys | Python 3.10 |
| Cookie logging (2 checks) | pass | | |
| Visual pin validation | pass | | `environment-pin-check/` |
| Feasibility gate | pass | phone and tablet, all probes | `feasibility/gate.json` |
| Snapshot matrix, iPhone, en-large portrait | FAIL (recorded, pre-existing) | 256 recorded, 6 notApplicable, 6 error, 1 flaky | keys below |
| Snapshot matrix, iPad, en-large portrait | FAIL (recorded, pre-existing) | 259 recorded, 6 notApplicable, 2 error, 1 timeout, 1 flaky (268 keys) | keys below |

Pre-existing iPhone matrix errors (the list later plans compare against):

- `comments-posting-warning__en__large__portrait__iphone__light` and `__dark`: `interaction:caret-not-focused` (twice, after a retry).
- `reader-settings-sheet__en__large__portrait__iphone__light` and `__dark`: page height needs 1012 pt, committed 960 pt.
- `settings-pages-reading__en__large__portrait__iphone__light` and `__dark`: page height needs 972 pt, committed 920 pt.

Pre-existing iPad matrix errors (same command line as the iPhone run, `--device pad`; on `EhPanda iPad Pro 11-inch (M5)`):

- `comments-posting-warning__en__large__portrait__ipad__light` and `__dark`: `interaction:caret-not-focused` (twice, after a retry), the same cause as the iPhone pair.
- `reader-slider-scrub__en__large__portrait__ipad__dark`: `timeout`, `settle-timeout:pixels:811,1100,23x110` (the slider thumb area never settled; two attempts).
- `reader-slider-scrub__en__large__portrait__ipad__light`: recorded but flaky (first attempt `settle-timeout:pixels:0,1108,834x102`, second recorded).
- Not applicable by design: `favorites-category-menu`, `reader-two-page-spread` and `shell-library-title-menu`, light and dark.

## Environment notes

- The iPad simulator needs the Full Screen Apps pin before the matrix runs. Two earlier iPad runs failed for environment reasons: the first on "Accessibility list of active applications" while turning the iPad, the second with `geometry` on every key (`UISceneErrorDomain` code 101: the windowing mode does not allow programmatic orientation changes; the window was 834 x 1210 but in Windowed Apps mode). Cause: `EhPanda iPad Pro 11-inch (M5)` was created without `SBMedusaMultitaskingEnabled = NO` (the key was unset, so the iPad ran Windowed Apps), and the Reduce Motion and accessibility switches had been written into a running device. Fix, as `Scripts/visual/README.md` and `hosted-simulator.sh` prescribe: write the three switches, reboot once, read them back (`SBMedusaMultitaskingEnabled` 0, `ReduceMotionEnabled` 1, `ApplicationAccessibilityEnabled` 1). The FeatureTests and UITests-iPad rows of the baseline table ran on the unpinned iPad (Windowed Apps) and passed; a later plan that sees an iPad difference there reruns it on the pinned device. A one-scenario probe then recorded its picture, and the full run above followed. Later plans that run the iPad matrix on this simulator get the same pins.

- The default `python3` of this host is 3.9.6, which fails `Scripts/catalog` (13 tests, `Counter <= Counter` needs 3.10) and three TLS tests of `actions-tool/tests`; with Python 3.10 (the mise shim) all pass. Later plans run the catalog check and `actions-tool` tests with Python 3.10; `lint_check.py` and `platform_build_check.py` run under either.
- `actions-tool/thin-payload.sh` prints `[: eq: binary operator expected` and `lipo ... must be a fat file` for an already-thin app; the exports still succeed. This is existing behavior of the script, unchanged.
- The disk filled once during the baseline; the affected runs were repeated (FeatureTests iPhone, lint, both UI plans, matrix).

## Simulators created by this phase

`EhPanda iPhone Air`, `EhPanda iPad Pro 11-inch (M5)`, `EhPanda Visual iPhone Air`, `EhPanda Visual iPad Pro 11-inch (M5)` (none existed before; 21-29 deletes exactly these). The two visual simulators carry the README pins (Reduce Motion, dark on the iPhone, Full Screen Apps on the iPad, Large text), read back after a reboot, and were returned to Shutdown.

## Task Commits

1. **Task 1: package platforms** - `fa13b63b6` (feat)
2. **Task 2: multiplatform app target, ShareExtension filter** - `c1766bdaa` (feat)
3. **Tasks 3 and 4: baselines** - recorded here, no source change

## Deviations from Plan

None in scope. The before archive was made on the unedited tree before Task 1 (stricter than the plan's order, same purpose). Python 3.10 is used where the plan says `python3` for the two checks that need it.

## Issues Encountered

The pre-existing matrix errors above, the host's Python 3.9 and one disk-full interruption (all repeated).

## Next Phase Readiness

Ready for 21-02 and 21-03.

## Self-Check: PASSED
