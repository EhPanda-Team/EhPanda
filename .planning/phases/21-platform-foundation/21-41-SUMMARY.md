---
phase: 21-platform-foundation
plan: "41"
type: execute
subsystem: parity
tags: [parity, ios, macos, visionos, archives, exports, public-api, bundle-keys]
requires:
  - phase: 21-platform-foundation
    provides: the whole gap closure (21-30 to 21-40) and the 21-26 baseline
provides:
  - the iOS parity record of the final tree against the 21-26 baseline
  - the macOS and visionOS gates green on the final tree with the public API guard and the bundle check
affects: []
actuals:
  tokens: 0
  tasks: 1
  commits: 1
key-files:
  modified: []
key-decisions:
  - "The string catalog check and the actions-tool tests are run with Python 3.10, the version of the 21-26 baseline: check_catalogs.py needs Counter comparison, which the default python3 here (3.9.6) lacks"
requirements-completed: [PLAT-01, PLAT-02]
coverage:
  - id: D1
    description: "iPhone and iPad behave as at the phase head: FeatureTests, lint_check.py and the three release archive shapes match the 21-26 baseline"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "Parity result table below (.capture/phase-21/21-30)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The macOS and visionOS gates pass on the final tree with the public API guard and the Info.plist key check"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py --platform macos and --platform visionos exit 0 (final-macos, final-visionos)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The hosted runs of the pushed branch and the first dependency run are still to be seen"
    requirement: PLAT-02
    verification: []
    human_judgment: true
    rationale: "They run on GitHub after the owner's go-ahead to push (Hosted follow-ups)"
duration: about 1 hour of machine time, plus the wait for the shared lock
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 41: iOS parity and the platform gates on the final tree

**On the final tree of the gap closure (head `4fe7ee74d`, every commit of plans 21-30 to 21-40), iPhone and iPad give the 21-26 results, the macOS and visionOS gates pass with the public API guard and the bundle check, and the release archives and exports have the 21-26 shape and Info.plists. No source file changed in this plan.**

## Parity result

Same runs as the 21-26 table (run, baseline, now, status against the baseline). The 21-26 baseline is `21-26-SUMMARY.md`; its archives are linked from the main checkout. Evidence is under `.capture/phase-21/21-30/` (build products and archives were deleted after their numbers were recorded; logs, xcresults, `parity.log` and the gate and lint output stay).

| Run | Baseline (21-26) | Now | Status vs baseline |
|---|---|---|---|
| FeatureTests, iPhone (`EhPanda iPhone Air`) | 2705 passed, 145 skipped, 0 failed | 2726 passed, 145 skipped, 0 failed (`feature-iphone.xcresult`; test build 0 warnings) | same or better (the extra 21 passes are the tests of plans 21-30 to 21-40) |
| FeatureTests, iPad (`EhPanda iPad Pro 11-inch (M5)`) | 2710 passed, 140 skipped, 0 failed | 2731 passed, 140 skipped, 0 failed (`feature-ipad.xcresult`; test build 0 warnings) | same or better (the same 21 added tests) |
| `lint_check.py` | pass, no warning, no violation | pass (exit 0): no compiler warning or error, no SwiftLint violation, no app-storage isolation break, no public UIKit declaration, no wrong key in the built iOS Info.plist (`lint/`) | same, plus the two checks added by 21-34 and 21-36 |
| Public API guard, iOS (`public_api_check.py` on `dd-ios`) | not in the baseline | 0 findings, empty `public-api-ios.txt` | new check, clean |
| macOS gate (`platform_build_check.py --platform macos`) | 0 failures, 0 findings | exit 0: no warning or error in repository code, no AppKit type in a public declaration, the built macOS Info.plist has no iOS-only key (`final-macos`) | same, plus the guard and bundle check |
| visionOS gate (`--platform visionos`) | 0 failures, 0 findings | exit 0: no warning or error, no UIKit type in a public declaration, the built Info.plist has the right keys (`final-visionos`) | same, plus the guard and bundle check |
| Script tests, every directory | pass: catalog 43, lint 59, live-check 52, ui-tests 115, visual 477, actions-tool/tests 576 | catalog 43 OK, lint 158 OK, live-check 52 OK, ui-tests 115 OK, visual 477 OK, actions-tool/tests 602 OK (Python 3.10) | same or better (see Deviations for the Python version) |
| String catalog check | 0 problems, 25 catalogs, 1150 keys | 0 problems in 25 catalogs, 1150 keys (Python 3.10) | same |
| Cookie logging, both checks | pass | pass (`Cookie logging gate fixtures passed.`, `Cookie logging audit passed.`) | same |
| Archives: deploy, beta, marketplace (unsigned) | UIDeviceFamily [1,2], iphoneos, ShareExtension present | `ARCHIVE SUCCEEDED` for all three (88 s, 99 s, 74 s); `[1,2]`, `iphoneos`, `PlugIns/ShareExtension.appex` present; the app and extension Info.plists equal the 21-26 archives of the same shape apart from build-machine and toolchain keys (`parity.log`: `ok deploy`, `ok beta`, `ok marketplace`; `grep -c 'archive parity failed'` prints 0) | same |
| Archive compiler warnings | 2 per archive (`RecentlyViewedFrameLog.swift` unused public import) | the same 2 per archive | same |
| Exports (GitHub and beta `.ipa`) | contain `PlugIns/ShareExtension.appex` | both contain `Payload/EhPanda.app/PlugIns/ShareExtension.appex/Info.plist` (21190750 and 21190774 bytes) | same |
| iOS bundle check (`bundle_keys.py --platform ios` on the deploy archive) | not in the baseline | exit 0: the four keys with their values | new check, clean |
| UITests, iPhone and UITests-iPad | 132 passed, 21 skipped; 19 passed | not run | UI paths: nothing is drawn differently (see below) |
| Snapshot matrix, iPhone and iPad | 255 and 260 recorded | not run | UI paths |
| Visual pin validation | pass | not run | UI paths: no screenshot, pin or fixture changed |
| Feasibility gate | pass | not run | UI paths: no capture input changed |
| Test, Lint, UI Tests on the pushed branch; signed marketplace archive and export | hosted | hosted | Hosted follow-ups |

The one intended iOS difference is the link refusal of plan 21-35: links from comments and tags open only `http` and `https` links. It draws nothing, and no parity row shows another difference.

## UI paths

No UI test, snapshot matrix, visual pin validation, feasibility gate or advisory report ran. No plan of the gap closure changes what is drawn or how a screen behaves, apart from the link refusal of plan 21-35, which draws nothing: the representables create the same UIKit controller or view with the same configuration inside a wrapper whose body has no modifier; the delegate move keeps the same launch calls in the same order; `PlatformImage` carries the same `UIImage` objects into `Image(uiImage:)`, the pasteboard and the share sheet. No check of this plan showed a difference on screen.

## Hosted follow-ups

- The Platforms, Test and Lint runs of the pushed branch (after the owner's go-ahead to push).
- The first dependency run that shows `Start the required checks` dispatching Platforms on `update-dependencies` (T-21-56, plan 21-37).

## Deviations

1. **Python version (environment, not a code change).** The default `python3` of this machine is 3.9.6. With it, `check_catalogs.py` and 13 tests of `Scripts/catalog` fail with `TypeError: '<=' not supported between instances of 'Counter' and 'Counter'` (Counter comparison needs 3.10), and 3 `test_asc.CertificateFailureTests` of `actions-tool/tests` fail on the certificate (SSL behavior of the 3.9 build; they fail on the base too). The 21-26 baseline ran on Python 3.10. Rerun with `python3.10` (3.10.22): the catalog check prints `0 problems in 25 catalogs, 1150 keys`, `Scripts/catalog` 43 OK, `actions-tool/tests` 602 OK, 0 failures. No script, threshold or test was changed. Every other script directory passes on both versions.
2. **Export step noise.** `actions-tool/thin-payload.sh` prints `[: eq: binary operator expected` and `lipo ... must be a fat file` on the unsigned arm64-only archives; both exports still package and carry the share extension. The script is unchanged by the gap closure, and 21-26 discarded its output.
3. **Shared-machine lock.** The test and build steps each took `/tmp/br-73/test.mutex` for their own run (the brief's rule, which includes builds), released by a trap.
4. The plan's verify line for the export step ends in `unzip -l ... | grep -qF`, which can report 141 (SIGPIPE) under `pipefail`; the two `.ipa` entries were confirmed with `grep -F` without `-q` (both found).

## Task Commits

Task 1 changed no source file; the only commit is this summary.

## Self-Check: PASSED
