---
phase: 21-platform-foundation
plan: "36"
type: execute
subsystem: security
tags: [info-plist, bundle-keys, T-21-55, T-21-60, T-21-62, photos]
requires:
  - phase: 21-platform-foundation
    provides: one scheme allow-list for links from page content (21-35)
provides:
  - App/Info-macOS.plist, the macOS Info.plist without the four iOS-only keys
  - bundle_keys.py, the built Info.plist check per platform, in the platform gate and the lint gate
  - a Photos save that returns false when the bundle has no purpose string
affects: [21-37]
actuals:
  tokens: 0
  tasks: 1
  commits: 2
key-files:
  created:
    - App/Info-macOS.plist
    - Scripts/lint/bundle_keys.py
    - Scripts/lint/test_bundle_keys.py
    - AppPackage/Tests/ImageClientTests/PhotoLibraryPurposeTests.swift
  modified:
    - EhPanda.xcodeproj/project.pbxproj
    - Scripts/lint/platform_build_check.py
    - Scripts/lint/test_platform_build_check.py
    - Scripts/lint/lint_check.py
    - Scripts/lint/test_lint_check.py
    - AppPackage/Sources/ImageClient/ImageClient.swift

key-decisions:
  - "PhotoLibraryPurposeTests carries no .isolatedAppStorage trait and no TestingSupport import: the repo's isolation check (app_storage_isolation.py, run by the lint gate) rejects the trait on a file that cannot reach app storage, and ImageClient is not a reader module"
  - "visionOS keeps the shared App/Info.plist and the four keys (Files app, background processing and PhotoKit additions exist there)"

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "The macOS app bundle carries none of UIFileSharingEnabled, LSSupportsOpeningDocumentsInPlace, UIBackgroundModes and NSPhotoLibraryAddUsageDescription; iOS and visionOS carry them as before (T-21-55)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "platform_build_check.py --platform macos (dd-macos) and --platform visionos (dd-visionos) exit 0 with 'The built Info.plist of macOS/visionOS has the right iOS-only keys'; plutil -extract UIBackgroundModes fails on the built macOS plist and prints [\"processing\"] on the visionOS one; bundle_keys.py --platform ios on dd-ios exit 0"
        status: pass
    human_judgment: false
  - id: D2
    description: "App/Info.plist is byte for byte unchanged and App/Info-macOS.plist is it minus exactly the four keys, pinned by a test (T-21-62)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "git diff --exit-code 54bb9ce43 -- App/Info.plist succeeds; test_bundle_keys.SourcePlistTests and ProjectTests pass"
        status: pass
    human_judgment: false
  - id: D3
    description: "The gates fail on a missing, extra or changed key or a bundled copy of Info-macOS.plist"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "test_bundle_keys (26 cases: fixtures per platform, derived-data form, command line) and the new gate tests in test_platform_build_check.py and test_lint_check.py"
        status: pass
    human_judgment: false
  - id: D4
    description: "A save to Photos on a bundle without a purpose string reports failure before PhotoKit (T-21-60)"
    requirement: PLAT-01
    verification:
      - kind: test
        ref: "PhotoLibraryPurposeTests/savingWithoutAPurposeStringReturnsFalseBeforePhotoKit passed on EhPanda iPhone Air, in the ImageClientTests and ReadingFeatureTests run (TEST EXECUTE SUCCEEDED, 372 test cases passed, 0 failed)"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 36: The macOS bundle drops the four iOS-only keys

## Outcome

`App/Info-macOS.plist` is `App/Info.plist` without `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`,
`UIBackgroundModes` (and its iOS comment) and `NSPhotoLibraryAddUsageDescription`. Both EhPanda configurations set
`"INFOPLIST_FILE[sdk=macosx*]" = "App/Info-macOS.plist";` beside `INFOPLIST_FILE = App/Info.plist;`, and the file is in
the App folder's `membershipExceptions`, so it is never copied into a bundle. `bundle_keys.py` reads the built
`EhPanda.app` Info.plist: on macOS each key must be absent; on iOS and visionOS each must be present with the value of
`App/Info.plist`; on every platform no `Info-macOS.plist` may be bundled; an unreadable plist or a missing app is a
finding. `platform_build_check.py` runs it after a successful `EhPanda` build (macOS and visionOS), `lint_check.py` for
the iOS Simulator app after the public API guard; a failed build skips it and says so.
`ImageClient.saveImageDataToPhotoLibrary(_:bundle:)` returns false before PhotoKit when the bundle has no
`NSPhotoLibraryAddUsageDescription`, so a macOS save shows the existing save-failed notification.

## Verification

| Check | Result |
|---|---|
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | 158 tests OK (was 120), test_bundle_keys ran (26) |
| `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` | 591 tests, 3 failures, all `test_asc.CertificateFailureTests` (SSL handshake failure from this machine's network); they fail the same on the base with these changes stashed, so environmental. `test_workflows` (166 tests, incl. `test_the_permissions_come_from_the_projects_files`) OK |
| `platform_build_check.py --platform macos ... gate-macos-t7 ... dd-macos` | exit 0: no warning or error, no public API finding, bundle keys right |
| `platform_build_check.py --platform visionos ... gate-visionos-t7 ... dd-visionos` | exit 0, same |
| iOS `build-for-testing` FeatureTests on `EhPanda iPhone Air`, dd-ios | TEST BUILD SUCCEEDED, 0 warning or error lines |
| `bundle_keys.py --platform ios --derived-data .capture/phase-21/21-30/dd-ios` | exit 0 |
| `test-without-building` `-only-testing:ImageClientTests -only-testing:ReadingFeatureTests` (under the lock) | TEST EXECUTE SUCCEEDED; 372 test cases passed, 0 failed; PhotoLibraryPurposeTests passed |
| `public_api_check.py --platform ios ... api-ios` | exit 0, 0 findings |
| `app_storage_isolation.py check` | 0 breaks |
| acceptance: `git diff --exit-code 54bb9ce43 -- App/Info.plist` | succeeds |
| acceptance: `grep -c 'INFOPLIST_FILE\[sdk=macosx\*\]'` in the project | 2 (was 0) |
| acceptance: four-key grep on `Info-macOS.plist` | 0 (was an error: no file) |
| acceptance: `plutil -extract UIBackgroundModes` on the built plists | fails for macOS, `["processing"]` for visionOS |

Shared modules: ImageClient is built by iOS, macOS and visionOS; the macOS and visionOS gates above built it.

## Deviations

1. **An unlocked build.** The first iOS `build-for-testing` ran without `/tmp/br-73/test.mutex` (the plan says builds
   run outside the lock; the shared-machine rule says every xcodebuild takes it). It ran no test or simulator. Every later
   xcodebuild (the iOS tests, the macOS and visionOS gates) took the mutex and released it by trap.
2. **No isolatedAppStorage trait on PhotoLibraryPurposeTests** (see key decisions): adding it made
   `app_storage_isolation.py check` fail ("belongs only on the top-level suite of a file that can reach app storage").
3. **Lock wait.** The test run and the gates waited well over an hour in total for the capture priority hold and for
   other holders of the mutex (a device run); it released nothing it did not take.
4. **Pre-existing environmental failures** in `actions-tool/tests` (3 `CertificateFailureTests`), see above; not caused
   by this plan.

## Next

21-37 (T-21-56 and the checkout hardening).

## Self-Check: PASSED

- The code commit and this record are signed with a +0800 date.
- Every line this plan adds is free of em dashes and of the banned terms.
