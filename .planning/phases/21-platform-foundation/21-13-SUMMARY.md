---
phase: 21-platform-foundation
plan: "13"
type: execute
subsystem: ui-components
tags: [swift, wrappers, appcomponents, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: the vocabulary and wrappers of 21-03 and 21-04
provides:
  - AppComponents green on macOS and the visionOS Simulator
  - a module-level XMLElement alias in ParserFeature

affects: [21-14 onward]
actuals:
  tokens: 45000
  tasks: 2
  commits: 3
key-files:
  created:
    - AppPackage/Sources/ParserFeature/XMLElement+.swift

  modified:
    - AppPackage/Sources/AppComponents/AppAlertState.swift
    - AppPackage/Sources/AppComponents/ErrorInfoView.swift
    - AppPackage/Sources/AppComponents/SheetCloseToolbar.swift
    - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
    - AppPackage/Sources/AppComponents/StateViews.swift

key-decisions:
  - "Browser toolbar role and the title toolbar slot are iOS only (macOS and visionOS lack them): single-site os(iOS) conditionals with Phase 26 and Phase 33 comments; the navigation subtitle is missing on visionOS only"
  - "SheetCloseToolbar compiles the iOS 27.1 axis behavior for iOS only (visionOS 27 has no axisBehavior)"

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "AppComponents builds for macOS and the visionOS Simulator with zero repository warnings"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "platform_build_check.py --scheme AppComponents on macOS and visionOS: no finding, exit 0 (.capture/phase-21/w678/macos2.out and visionos2.out)"
        status: pass
    human_judgment: false
  - id: D2
    description: "On iOS every modifier chain is the same as before; AppToolsTests, AppFeatureTests and HostedViewTests pass"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "FeatureTests, iPhone Air, whole plan, on the tree after 21-13: 2705 passed, 0 failed, 145 skipped (.capture/phase-21/w678/feature-iphone.xcresult); lint_check.py over the tree after 21-13: exit 0, no compiler warning or error, no SwiftLint violation (.capture/phase-21/w678/lint.out)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-13
status: complete
---

# Phase 21 Plan 13: AppComponents green on all three platforms

**The last five `AppComponents` files use the wrappers or single-site conditionals, and `AppComponents` builds for macOS and the visionOS Simulator with no warning.**

## Accomplishments

- `AppAlertState` (`platformKeyboardType`), `ErrorInfoView` (`platformScrollEdgeEffect`), `SheetCloseToolbar` (`platformTopBarLeading`), `StateViews` (`platformGlassEffect(in:)` and `platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))` at the four button sites), `LibraryNavigationTitle` (`platformInlineLarge`, `platformNavigationBarMinimizationBehavior`), each in the position of the modifier it replaces.
- Single-site conditionals where the gate named a missing symbol: `LibraryNavigationTitle` compiles the browser role and the title toolbar item for iOS only and the subtitle for everything but visionOS; `SheetCloseToolbar` compiles `axisBehavior` for iOS only. Each carries a comment naming Phase 26 or 33.

## Verification

| Check | Result |
|---|---|
| macOS gate, `AppComponents` | no finding, exit 0 (`.capture/phase-21/w678/macos2.out`) |
| visionOS gate, `AppComponents` | no finding, exit 0 (`.capture/phase-21/w678/visionos2.out`) |
| iOS: FeatureTests, iPhone (AppToolsTests, AppFeatureTests and HostedViewTests included) | 2705 passed, 0 failed, 145 skipped |
| `lint_check.py` | exit 0 |
| Whole-app gate, default schemes (`AppFeature`, `EhPanda`), against the red baseline | see the section below |

## Gate counts against the red baseline

Default schemes (`AppFeature`, then `EhPanda`), Debug, unsigned, on the tree after 21-13 (`.capture/phase-21/w678/full-macos` and `full-visionos`). Both still exit 1, as expected: the upper modules are not done yet.

| Platform | `AppFeature` failures | `EhPanda` failures | Findings printed (roots first) | Follow-on lines left out |
|---|---|---|---|---|
| macOS, red baseline (21-02) | 221 | 226 | 22 | 440 |
| macOS, now | 82 | 87 | 68 | 66 |
| visionOS Simulator, red baseline (21-02) | 115 | 120 | 22 | 167 |
| visionOS Simulator, now | 97 | 97 | 103 | 0 |

The printed counts are higher than the baseline's 22 because the modules below `AppComponents` now compile, so the build reaches the sources of the upper modules, which no build reached before. Remaining roots by module, macOS: ReadingFeature 29, GalleryListComponents 13, CrashReporting 8 (Sentry options missing on macOS; not in the research list, owned by the next plans), QuickSearchFeature 5, MyTagEditor 3, and one each in AppFeature, DownloadsFeature, GalleryFeature, HomeFeature, SearchFeature, SettingFeature. visionOS: GalleryFeature 29, SettingFeature 25, ReadingFeature 15, HomeFeature 10, AppFeature 8, DownloadsFeature 4, and a few elsewhere (SystemNotification `glassEffect(_:in:)` among them). Every module of waves 1 to 8 (everything up to and including `AppComponents`) is clean on both platforms.

## Task Commits

1. **Task 1: alert, error and sheet toolbar** - `0ee492669` (feat)
2. **Task 2: Library title and state views, AppComponents green** - `7f899829a` (feat)
3. **Deviation fix: ParserFeature XMLElement** - `b096df8fb` (fix)

## Deviations from Plan

- **ParserFeature on macOS (Rule 3, blocking).** Once `AppModels` compiled, the macOS build reached `ParserFeature`, which no earlier build had compiled: Foundation's macOS `XMLElement` class collided with Kanna's `XMLElement` protocol in seven files (about 30 errors). The research and the plan list did not mention it. Fix: one module-level `typealias XMLElement = Kanna.XMLElement` in `ParserFeature/XMLElement+.swift`; no call site changed. No later plan owns `ParserFeature`.
- Verified in one batch with 21-11 and 21-12.

## Issues Encountered

First gate runs failed on a SwiftLint rule in the new `ActivityView` twin, on the macOS-only symbols above and on a public-import warning; all fixed in the files they named.

## Next Phase Readiness

The module plans from 21-14 can each prove their own module green; `AppComponents` and everything below it is clean on macOS and visionOS.

## Self-Check: PASSED
