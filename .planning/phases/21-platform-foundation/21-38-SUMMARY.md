---
phase: 21-platform-foundation
plan: "38"
type: execute
subsystem: comments
tags: [comments, macOS, AppTools, AppComponents, T-21-66]
requires:
  - phase: 21-platform-foundation
    provides: the required-checks dispatch and the checkout setting (21-37)
provides:
  - AppTools and AppComponents comments that say "macOS" for the platform
affects: [21-39]
actuals:
  tokens: 0
  tasks: 2
  commits: 2

key-files:
  modified:
    - AppPackage/Sources/AppTools/InteractiveHover.swift
    - AppPackage/Sources/AppTools/Platform/DataCachePurgeTriggers.swift
    - AppPackage/Sources/AppTools/SystemColor.swift
    - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
    - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
    - AppPackage/Sources/AppComponents/Platform/ActivityView.swift
    - AppPackage/Sources/AppComponents/Platform/FirstLineCapMetrics.swift
    - AppPackage/Sources/AppComponents/Platform/SessionWebViewController.swift
    - AppPackage/Sources/AppComponents/Platform/TitleWidowGuardFont.swift
    - AppPackage/Sources/AppComponents/Platform/WindowDeviceObservation.swift
    - AppPackage/Sources/AppComponents/PlatformToolbarOverflowMenu.swift

key-decisions:
  - "Where the word meant the computer, the comment names the app instead: the iPad app run on macOS, the macOS app draws the same gray as the iPhone app"
  - "Four lines that grew past the 120-column limit were rewrapped inside the same comment block"

requirements-completed: [PLAT-02]
coverage:
  - id: D1
    description: "No comment of AppTools or AppComponents says Mac alone; the device-kind value of ErrorInfoView stays (T-21-66)"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "git grep -nw Mac in AppTools exits 1; in AppComponents without ErrorInfoView.swift exits 1; grep -c '\"Mac\"' ErrorInfoView.swift prints 1"
        status: pass
      - kind: build
        ref: "iOS FeatureTests build-for-testing: TEST BUILD SUCCEEDED, no warning in the log"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 38: "macOS" in the AppTools and AppComponents comments

## Outcome

Fourteen comment lines of eleven files (AppTools 4 files, AppComponents 7 files; 15 lines edited with the rewraps) now say "macOS" for the platform. Only
comment lines changed. The device-kind value `case .mac: "Mac"` of `ErrorInfoView.swift` is unchanged.
`Platform/EndEditing+UIKit.swift`, which the plan lists in its facts, no longer exists (21-31) and had no match.

## Verification

| Check | Result |
|---|---|
| `git grep -nw 'Mac' -- AppPackage/Sources/AppTools` before | 4 files, 6 lines matched (exit 0), as required |
| same after | no output, exit 1 |
| `git grep -nw 'Mac' -- AppComponents ':!ErrorInfoView.swift'` before / after | matched (exit 0) / no output, exit 1 |
| `grep -c '"Mac"' ErrorInfoView.swift` | 1 |
| iOS `build-for-testing`, FeatureTests plan, `dd-ios` | `TEST BUILD SUCCEEDED`, 0 warnings in the log |
| `public_api_check.py --platform ios` after that build | 0 findings |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | 158 tests OK, 0 failures |
| edited lines | longest 119 columns (limit 120), no em dash |

The shared-machine mutex was taken for the build and released by a trap. The wait for the capture-priority flag did not
change any timing that matters here.

## Shared modules

AppTools and AppComponents are shared with macOS and visionOS, but only comments changed. The phase verification builds
those platforms later; nothing here needs it earlier.

## Deviations

1. Four edited lines passed 120 columns with "macOS"; they were rewrapped inside their comment blocks (SystemColor,
   SessionWebViewController, FirstLineCapMetrics, TitleWidowGuardFont) so SwiftLint's line length stays met.
2. `gsd-tools` state update was not run; STATE.md and ROADMAP.md are untouched.

## Self-Check: PASSED

- Commit signed with a +0800 date; the hook scan of `origin/develop..HEAD` is empty.
- Every line this plan adds is free of em dashes and of the banned terms.
