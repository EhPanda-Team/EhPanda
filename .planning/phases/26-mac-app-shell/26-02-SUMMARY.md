---
phase: 26-mac-app-shell
plan: "02"
type: execute
subsystem: macos-sandbox-plist-and-platform-clients
tags: [macos, entitlements, info-plist, application-client, clipboard-client, download-client]
requires: []
provides:
  - "App/EhPanda-macOS.entitlements wired exclusively to CODE_SIGN_ENTITLEMENTS[sdk=macosx*]"
  - "Cleaned App/Info-macOS.plist with all 11 unused iOS-only keys removed and guarded by Scripts/lint/bundle_keys.py"
  - "SearchFieldPlacement .platformDrawer and .platformDrawerAlwaysVisible mapped to .toolbar on macOS"
  - "ApplicationClient openDownloadsDirectory(), openLogDirectory(), Finder reveal, System Settings localization link, and macOS hideKeyboard"
  - "ClipboardClient AppKit URL detection using accessBehavior, type pre-filtering, and NSPasteboard.detectedPatterns"
  - "DownloadClient ProcessInfo sleep/termination assertion, Mutex-backed hasActiveDownloads snapshot, and pauseActiveDownloadsForQuit()"
affects: [26-04, 26-07]
actuals:
  tasks: 4
  commits: 2
  plan_head_before: 4a99aded8
  plan_head_after: 6deff3c7d
tech-stack:
  added: []
  patterns:
    - "Mutex-backed DownloadSleepAssertionState exposes nonisolated synchronous active-download status without awaiting DownloadCoordinator"
    - "NSPasteboard URL reads check accessBehavior, pasteboard types, and async detectedPatterns before touching string contents"
key-files:
  created:
    - App/EhPanda-macOS.entitlements
    - AppPackage/Sources/DownloadClient/DownloadClient+SleepPrevention.swift
    - AppPackage/Sources/DownloadClient/Platform/SleepPrevention+AppKit.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadSleepAssertionTests.swift
  modified:
    - App/Info-macOS.plist
    - EhPanda.xcodeproj/project.pbxproj
    - Scripts/lint/bundle_keys.py
    - Scripts/lint/test_bundle_keys.py
    - AppPackage/Sources/AppTools/View+PlatformToolbar.swift
    - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+AppKit.swift
    - AppPackage/Sources/ApplicationClient/Platform/ApplicationClient+UIKit.swift
    - AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift
    - AppPackage/Sources/DownloadClient/DownloadClient.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift
    - AppPackage/Sources/DownloadClient/DownloadClient+Scheduling.swift
key-decisions:
  - "Placed DownloadSleepAssertionTests inside existing DownloadsFeatureTests target instead of introducing a new DownloadClientTests SPM target so Package.swift and FeatureTests.xctestplan stay untouched and disjoint from parallel plans"
requirements-completed: [MAC-01, MAC-10, MAC-12, MAC-14, MAC-15, IN-05]
coverage:
  - id: T1
    description: "macOS sandbox entitlements, cleaned Info-macOS.plist, and bundle_keys.py macOS key guard"
    requirement: MAC-15, IN-05
    verification:
      - kind: script-unit
        ref: "Scripts/lint/test_bundle_keys.py (27 tests)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos"
        status: pass
    human_judgment: false
  - id: T2
    description: "AppTools toolbar search placement and ApplicationClient directory/settings hooks"
    requirement: MAC-01, MAC-12
    verification:
      - kind: unit
        ref: "AppToolsTests (76 tests), GalleryFeatureTests (302 tests), SettingFeatureTests (258 tests, 1 expected)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
  - id: T3
    description: "Privacy-safe AppKit ClipboardClient URL detection via accessBehavior and detectedPatterns"
    requirement: MAC-14
    verification:
      - kind: unit
        ref: "AppFeatureTests (239 tests)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos"
        status: pass
    human_judgment: false
  - id: T4
    description: "DownloadClient ProcessInfo sleep/termination assertion, synchronous active-download mirror, and quit pause"
    requirement: MAC-10
    verification:
      - kind: unit
        ref: "DownloadsFeatureTests (571 tests, 6 expected, incl. 4 DownloadSleepAssertionTests)"
        status: pass
      - kind: platform-build
        ref: "Scripts/lint/platform_build_check.py --platform macos & visionos"
        status: pass
    human_judgment: false
completed: 2026-12-28
status: complete
---

# Phase 26 Plan 02: Sandbox Entitlements, Info-macOS Cleanup & Platform Clients Summary

**Added sandboxed macOS entitlements, stripped the 11 unused iOS-only keys from `App/Info-macOS.plist`, and implemented the macOS `AppTools`, `ApplicationClient`, `ClipboardClient`, and `DownloadClient` platform seams.**

## Accomplishments

- **App Sandbox & `Info-macOS.plist` cleanup (`MAC-15`, `IN-05`):** Created `App/EhPanda-macOS.entitlements` (`com.apple.security.app-sandbox`, `com.apple.security.network.client`, `com.apple.security.files.user-selected.read-write`) and wired `CODE_SIGN_ENTITLEMENTS[sdk=macosx*]` on Debug and Release of `EhPanda` in `EhPanda.xcodeproj/project.pbxproj` while keeping `App/EhPanda.entitlements` unchanged for iOS and visionOS. Removed all 11 unused iOS-only keys from `App/Info-macOS.plist` and extended `Scripts/lint/bundle_keys.py` and `Scripts/lint/test_bundle_keys.py` to forbid all 15 iOS-only keys in built macOS `Contents/Info.plist` bundles.
- **Search placement & `ApplicationClient` Finder/Settings hooks (`MAC-01`, `MAC-12`):** Mapped `SearchFieldPlacement.platformDrawer` and `.platformDrawerAlwaysVisible` to `.toolbar` on macOS in `AppPackage/Sources/AppTools/View+PlatformToolbar.swift`. Added `openLogDirectory()` and `openDownloadsDirectory()` on `ApplicationClient` (preserving `openFileApp()` as a compatibility alias and `shareddocuments://` on UIKit platforms), configured macOS System Settings localization link (`x-apple.systempreferences:com.apple.Localization-Settings.extension`), ensured Finder reveal directory creation with explicit error logging, and implemented macOS `hideKeyboard` via `NSApp.keyWindow?.makeFirstResponder(nil)`.
- **Privacy-safe macOS pasteboard detection (`MAC-14`):** Hardened `AppPackage/Sources/ClipboardClient/Platform/Pasteboard+AppKit.swift` to respect `NSPasteboard.general.accessBehavior`, skip non-URL file URLs (`urlReadingFileURLsOnly`), and pre-screen plain-text pasteboard entries with `NSPasteboard.detectedPatterns(for: [\.probableWebURL, \.links])` before reading string contents.
- **Download sleep/termination assertion & quit pause (`MAC-10`):** Added `DownloadSleepAssertionController` (`ProcessInfo.processInfo.beginActivity` with `.idleSystemSleepDisabled`, `.suddenTerminationDisabled`, and `.automaticTerminationDisabled` inside `AppPackage/Sources/DownloadClient/Platform/SleepPrevention+AppKit.swift`), `Mutex`-backed `DownloadSleepAssertionState`, synchronous `hasActiveDownloads()`, and `pauseActiveDownloadsForQuit()` in `DownloadClient+SleepPrevention.swift` while keeping `DownloadClient+Manager.swift` at 998 lines (under SwiftLint's 1000-line limit). Added 4 parallel unit tests in `AppPackage/Tests/DownloadsFeatureTests/DownloadSleepAssertionTests.swift`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Tasks 1-4 | `6deff3c7d` | `feat(macos): configure sandbox entitlements, clean plist, and platform client seams` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `plutil -lint App/EhPanda-macOS.entitlements App/Info-macOS.plist`: OK.
- `Scripts/lint/fast_check.sh`: passed (check_repo, string catalogs, 43 + 201 + 52 + 115 + 483 + 608 script unit tests incl. 27 in `test_bundle_keys.py`, cookie logging gate, Ruff, ShellCheck, shfmt, actionlint).
- `Scripts/lint/lint_check.py --swiftlint all`: `SwiftLint: no violation.`
- `Scripts/lint/platform_build_check.py --platform macos`:
  - `No compiler warning or error in repository code for macOS.`
  - `No public declaration of a shared module names an AppKit type on macOS.` (`public_api_check.py`)
  - `The built Info.plist of macOS has the right iOS-only keys.` (`bundle_keys.py`)
  - Verified `CODE_SIGN_ENTITLEMENTS = App/EhPanda-macOS.entitlements` on `macosx` and `App/EhPanda.entitlements` on `iphoneos`, and verified `EhPanda-macOS.entitlements` is not copied into `EhPanda.app/Contents/Resources`.
- `Scripts/lint/platform_build_check.py --platform visionos`:
  - `No compiler warning or error in repository code for visionOS.`
  - `No public declaration of a shared module names a UIKit type on visionOS.` (`public_api_check.py`)
  - `The built Info.plist of visionOS has the right iOS-only keys.` (`bundle_keys.py`)
- iOS Simulator unit tests (`FeatureTests` on temporary `EhPanda 26B iPhone Air`, iOS 27.3):
  - `AppToolsTests`: 76 passed, 0 failed, 0 skipped
  - `AppFeatureTests`: 239 passed, 0 failed, 0 skipped
  - `DownloadsFeatureTests`: 571 passed, 0 failed, 0 skipped, 6 expected failures (includes all 4 `DownloadSleepAssertionTests`, `DownloadSourceInventoryTests`, `DownloadLogPrivacyInvariantTests`)
  - `GalleryFeatureTests`: 302 passed, 0 failed, 0 skipped
  - `SettingFeatureTests`: 258 passed, 0 failed, 0 skipped, 1 expected failure

## Deviations from Plan

- `DownloadClientTests` and `ClipboardClientTests` do not exist as targets in `AppPackage/Package.swift`; all `DownloadClient` and `DownloadCoordinator` tests live in `DownloadsFeatureTests`, and `ClipboardClient` callers are covered in `AppFeatureTests` and `GalleryFeatureTests`. Placed `DownloadSleepAssertionTests.swift` in `AppPackage/Tests/DownloadsFeatureTests/` to keep `AppPackage/Package.swift` and `AppPackage/Tests/FeatureTests.xctestplan` untouched and disjoint from parallel plans.
- Added `let sleepAssertionState = DownloadSleepAssertionState()` in `AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift` (and folded one multi-line statement in `init` so the file dropped from 997 to 998 lines net after the addition, staying under SwiftLint's 1000-line limit).

## Next Phase Readiness

- Wave 2 plans `26-04` (AppDelegate quit hook, window scenes, deep-link routing) and Wave 3 plan `26-07` (Settings Finder reveals and System Settings link) can consume `ApplicationClient.openLogDirectory()`, `ApplicationClient.openDownloadsDirectory()`, `DownloadClient.hasActiveDownloads()`, and `DownloadClient.pauseActiveDownloadsForQuit()` directly.

---
*Phase: 26-mac-app-shell*
*Completed: 2026-12-28*
