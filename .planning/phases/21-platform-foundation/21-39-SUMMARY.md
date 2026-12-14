---
phase: 21-platform-foundation
plan: "39"
type: execute
subsystem: comments
tags: [comments, macOS, AppFeature, ApplicationClient, ClipboardClient, DeviceClient, T-21-67]
requires:
  - phase: 21-platform-foundation
    provides: macOS wording in the AppTools and AppComponents comments (21-38)
provides:
  - comments of AppFeature, the three platform clients and the gate script that say "macOS" for the platform
affects: [21-40]
actuals:
  tokens: 0
  tasks: 1
  commits: 1

key-files:
  modified:
    - AppPackage/Sources/AppFeature/UITestSupport/Platform/CaptureDiagnostics+UIKit.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift
    - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift
    - AppPackage/Sources/DeviceClient/Platform/DeviceClient+Live.swift
    - Scripts/lint/platform_build_check.py

key-decisions:
  - "Where the word meant the computer, the comment says it without the bare word: a launch from a macOS host onto a device"
  - "The signing comment of the gate script now says the team cannot sign the macOS app"
  - "One line grew past the 120-column limit and was rewrapped inside its doc comment (UITestAutomation.swift)"

requirements-completed: [PLAT-02]
coverage:
  - id: D1
    description: "No comment of AppFeature, ApplicationClient, ClipboardClient, DeviceClient or the lint scripts says Mac alone (T-21-67)"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "git grep -nw Mac over the five paths printed 9 lines before (exit 0) and nothing after (exit 1)"
        status: pass
      - kind: build
        ref: "iOS FeatureTests build-for-testing: TEST BUILD SUCCEEDED, 0 warnings in the log"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 39: "macOS" in the AppFeature, platform client and gate script comments

## Outcome

Nine comment lines of eight files now say "macOS" for the platform. Only comment lines changed (10 insertions, 10
deletions in the code commit, the extra line being the rewrap). The `Platform/AppDelegate+AppKit.swift` file named in the plan's
facts no longer exists (21-32); nothing to edit there.

## Verification

| Check | Result |
|---|---|
| `git grep -nw 'Mac'` over AppFeature, ApplicationClient, ClipboardClient, DeviceClient, Scripts/lint, before | 9 lines matched (exit 0), as required |
| same after | no output, exit 1 |
| `python3 -m unittest discover -s Scripts/lint -p 'test_platform_build_check.py'` | 38 tests OK |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | 158 tests OK, 0 failures |
| iOS `build-for-testing`, FeatureTests plan, `dd-ios` | `TEST BUILD SUCCEEDED`, 0 warnings in the log |
| `public_api_check.py --platform ios` after that build | 0 findings |
| edited lines | longest 120 columns, no em dash |

The build ran under the shared-machine mutex (released by a trap); 68 GB were free before it.

## Shared modules

AppFeature, ApplicationClient, ClipboardClient and DeviceClient are shared with macOS and visionOS (the AppKit files
build only on macOS), but only comments changed. No macOS or visionOS build ran here; the phase verification builds
them later.

## Deviations

1. `Platform/AppDelegate+AppKit.swift` (plan facts) was deleted by 21-32; no match there.
2. One doc comment line of `UITestAutomation.swift` passed 120 columns with "macOS host" and was rewrapped inside its
   comment block.
