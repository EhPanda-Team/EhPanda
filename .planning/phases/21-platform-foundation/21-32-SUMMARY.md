---
phase: 21-platform-foundation
plan: "32"
type: execute
subsystem: platform
tags: [public-api, app-delegate, app-shell, platform-neutral]
requires:
  - phase: 21-platform-foundation
    provides: the public API guard (21-30), the neutral helpers and representables (21-31)
provides:
  - the UIKit and AppKit application delegates in the app shell (App/AppDelegate.swift)
  - AppLaunch, a public main-actor class: store, launch, background download hand-off
  - RootView(launch:)
affects: [21-33, 21-34]
actuals:
  tokens: 0
  tasks: 1
  commits: 2
key-files:
  created:
    - App/AppDelegate.swift
    - AppPackage/Tests/AppFeatureTests/AppLaunchTests.swift
  modified:
    - App/EhPandaApp.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/AppFeature/RootView.swift
    - AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift
    - .swiftlint.yml
    - Scripts/lint/test_uikit_boundary.py
  deleted:
    - AppPackage/Sources/AppFeature/Platform/AppDelegate+UIKit.swift
    - AppPackage/Sources/AppFeature/Platform/AppDelegate+AppKit.swift

key-decisions:
  - "The UIKit twin calls AppLaunch directly (UIApplicationDelegate is main-actor isolated, so the compiler needs no assumeIsolated); the AppKit twin keeps MainActor.assumeIsolated as before"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "No public declaration of AppFeature names an application type; the shell owns both delegates and only forwards to AppLaunch"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "public_api_check.py --platform ios on the rebuilt products: 27 findings (31 before), none in AppFeature; no AppDelegate, AppLaunch or RootView line"
        status: pass
    human_judgment: false
  - id: D2
    description: "Launch order and the background download hand-off are unchanged; the macOS app builds"
    requirement: PLAT-01
    verification:
      - kind: test
        ref: "xcodebuild test-without-building FeatureTests -only-testing:AppFeatureTests on EhPanda iPhone Air: exit 0, 392 test cases passed, 0 failed, both AppLaunchTests cases among them"
        status: pass
      - kind: other
        ref: "platform_build_check.py --platform macos: exit 0, no warning or error in repository code (AppFeature and EhPanda schemes)"
        status: pass
    human_judgment: false
duration: about 25 minutes, including a short wait for the shared test mutex
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 32: The application delegate moves into the app shell

## Outcome

AppFeature exposes no `AppDelegate`. `App/AppDelegate.swift` holds two internal delegates chosen with `#if os(macOS)`, as `EhPandaApp.swift` does; each builds an `AppLaunch` in `override init()` (the store exists at the same point of launch as before) and forwards. `EhPandaApp` calls `RootView(launch: appDelegate.launch)`. The public API guard reports 27 findings on iOS (31 before): AppTools 13, AppComponents 4, AnimatedImageFeature 3, LibraryClient 3, ClipboardClient 2, ImageClient 1, ReadingFeature 1. The four AppFeature findings are gone. The rest belongs to plan 21-33.

## What changed

- `AppLaunch` (in `AppDelegateReducer.swift`) is `@MainActor public final class`: internal `let store`, `public init()` with the body of the old `makeStore()`, `public func finishLaunching()` (crash reporting first, then the launch action unless testing) and `public static func handleEventsForBackgroundURLSession(_:completionHandler:)`, which calls `DownloadBackgroundSessionEvents.setCompletionHandler(_:for:)`.
- `RootView` has `public init(launch: AppLaunch)` and reads `launch.store`.
- Both `AppFeature/Platform/AppDelegate+*.swift` are deleted (the `Platform` folder of AppFeature is now empty and gone).
- AppKit twin: `applicationDidFinishLaunching` runs `launch.finishLaunching()` inside `MainActor.assumeIsolated`; the comment that Phase 26 wires the window, the menu and the download hand-off is kept, worded with "macOS". UIKit twin: `didFinishLaunchingWithOptions` calls `launch.finishLaunching()` and returns true; the background session method forwards the identifier and handler unchanged.
- `.swiftlint.yml`: new `uikit_boundary` entry `.*/App/AppDelegate\.swift$` under the shell entry; `test_uikit_boundary.py` pins seven entries and adds `/r/App/AppDelegate.swift` to the shell sample.
- `UITestAutomation.swift`: the comment now names `AppLaunch.init` (em dash removed).
- `AppLaunchTests` (Swift Testing, `@MainActor`): a handler runs once when `finishEvents(for:)` gets its identifier, not again on a second call, and never for another identifier or for nil; identifiers are fresh UUID strings.

## Verification

| Check | Result |
|---|---|
| acceptance before the change: `git grep 'class AppDelegate' -- AppPackage/Sources` | two hits; `App/AppDelegate.swift` absent; `RootView(launch:` and `App/AppDelegate` counts 0 (the failing direction) |
| `xcodebuild build-for-testing` FeatureTests, EhPanda iPhone Air, derived data `.capture/phase-21/21-30/dd-ios` | exit 0, `** TEST BUILD SUCCEEDED **`, no `warning:` or `error:` line |
| `xcodebuild test-without-building ... -only-testing:AppFeatureTests` under the test mutex | exit 0, `** TEST EXECUTE SUCCEEDED **`, 392 test cases passed, 0 failed, both `AppLaunchTests` cases passed |
| `python3 -m unittest discover -s Scripts/lint -p test_uikit_boundary.py` | 9 tests OK |
| `platform_build_check.py --platform macos` into `.capture/phase-21/21-30/gate-macos-t3` | exit 0, no compiler warning or error in repository code |
| acceptance after: no `class AppDelegate` in the package; `class AppDelegate` count in `App/AppDelegate.swift` 2; `RootView(launch: appDelegate.launch)` count 1; `App/AppDelegate` in `.swiftlint.yml` 1 | all as expected |
| extra, not in the plan: `public_api_check.py --platform ios` into `.capture/phase-21/21-32/api-t1` | exit 1 as planned, 27 findings, none in AppFeature |

Not verified: the macOS delegate was built, not launched, and the iPhone and iPad launch was not run on screen; the plan runs no UI test for this move.

## Deviations

1. **Extra check.** The public API guard was run on the rebuilt iOS products to show the AppFeature findings are gone (the plan has no guard command here).
2. **UIKit twin without `MainActor.assumeIsolated`.** The plan leaves the wording open for UIKit and names `assumeIsolated` only for the AppKit twin; `UIApplicationDelegate` is main-actor isolated, and the build is clean without it.
3. **State files not touched.** The orchestrator updates STATE.md and ROADMAP.md centrally; no gsd-tools state command was run.
4. **Shared test mutex.** The test run waited for another holder, then ran under its own mutex, released by its trap.

## Next

Ready for 21-33 (`PlatformImage` and its members, the Kingfisher modifiers).

## Self-Check: PASSED

- The code commit is signed with a +0800 date and holds the ten source paths (two deleted).
- The tests, the macOS gate and the guard run were made on the committed code.
