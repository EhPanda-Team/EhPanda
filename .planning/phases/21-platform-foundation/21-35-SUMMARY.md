---
phase: 21-platform-foundation
plan: "35"
type: execute
subsystem: security
tags: [external-link, allow-list, T-21-54, application-client]
requires:
  - phase: 21-platform-foundation
    provides: the public API guard green on every platform (21-34)
provides:
  - one scheme allow-list (http and https with a host) for links from page content
  - ApplicationClient.openExternalLink as the only entry point features have for such links
affects: [21-36]
actuals:
  tokens: 0
  tasks: 1
  commits: 2
key-files:
  created:
    - AppPackage/Sources/ApplicationClient/ExternalLink.swift
    - AppPackage/Tests/GalleryFeatureTests/ExternalLinkTests.swift
  modified:
    - AppPackage/Sources/ApplicationClient/ApplicationClient.swift
    - AppPackage/Sources/GalleryFeature/Comments/CommentsReducer.swift
    - AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift
    - AppPackage/Package.swift

key-decisions:
  - "mailto is refused: neither link source needs mail, a link's visible text can differ from its target, and opening it hands the address and any subject or body to the mail app"
  - "openURL becomes internal; openSettings and openFileApp keep using it for their fixed URLs"

requirements-completed: [PLAT-02, PLAT-01]
coverage:
  - id: D1
    description: "A comment link or a tag link with any scheme other than http or https, or without a host, opens nothing on any platform (T-21-54)"
    requirement: PLAT-02
    verification:
      - kind: test
        ref: "ExternalLinkTests (GalleryFeatureTests) on EhPanda iPhone Air: isAllowed accepts 5 http and https URLs and refuses 11 others (file, smb, afp, javascript, mailto, custom app scheme, settings scheme, hostless, relative); openExternalLink opens an allowed link once and a refused one never; a CommentsReducer TestStore opens nothing for a file: link and once for an https non-gallery link"
        status: pass
    human_judgment: false
  - id: D2
    description: "Features can open a link from page content only through openExternalLink; openURL is no longer public"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "git grep 'applicationClient.openURL(' -- AppPackage/Sources prints nothing; 'public let openURL' count 0; openExternalLink count 1 in CommentsReducer.swift and in TagDetailView.swift; the iOS FeatureTests build compiles with openURL internal"
        status: pass
    human_judgment: false
  - id: D3
    description: "The one intended iOS change: a comment or tag link with a custom app scheme or mailto no longer opens that app"
    requirement: PLAT-01
    verification:
      - kind: test
        ref: "ExternalLinkTests refuses pixiv://illusts/1 and mailto:a@example.com"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 35: One scheme allow-list for links from page content

## Outcome

`ExternalLink.isAllowed(_:)` is true only for a URL whose lowercased scheme is `http` or `https` and that has a non-empty
host. `ApplicationClient.openExternalLink(_:)` (`@MainActor`, `@discardableResult`) opens a URL through the stored
`openURL` only when `isAllowed` accepts it and returns whether it did. The stored `openURL` closure is internal, so no
feature can open a URL any other way; `openSettings()` and `openFileApp()` still open their fixed URLs through it.
`CommentsReducer.handleCommentLink` (non-gallery branch) and `TagDetailView`'s `LinksSection` call `openExternalLink`. A
refused link does nothing, as an unsupported scheme does on iOS today. This closes T-21-54 on every platform.

**PLAT-01 record (the one intended iOS change of the gap closure):** on iOS, a comment link or a tag link with a custom app
scheme or `mailto` no longer opens that app. `http` and `https` links behave as before.

## Verification

| Check | Result |
|---|---|
| acceptance: `git grep -n 'applicationClient.openURL(' -- AppPackage/Sources` | prints nothing (was present at the plan-time head) |
| acceptance: `grep -c openExternalLink` in `CommentsReducer.swift` and `TagDetailView.swift` | 1 and 1 (was 0 and 0) |
| acceptance: `grep -c 'public let openURL' ApplicationClient.swift` | 0 (was 1) |
| `xcodebuild build-for-testing ... -testPlan FeatureTests ... EhPanda iPhone Air ... dd-ios` | `TEST BUILD SUCCEEDED`, exit 0, no `warning:` or `error:` line |
| `xcodebuild test-without-building ... -only-testing:GalleryFeatureTests -only-testing:SettingFeatureTests` (under the shared lock) | `TEST EXECUTE SUCCEEDED`, exit 0; 35 cases of `ExternalLinkTests` ran and passed (7 test functions, with arguments), none failed |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | Ran 120 tests, OK |
| `public_api_check.py --platform ios --derived-data .capture/phase-21/21-30/dd-ios --output .capture/phase-21/21-30/api-ios` (after the build) | exit 0, "No public declaration of a shared module names a UIKit type on iOS.", `public-api-ios.txt` 0 lines |

The suite carries `@Suite(.isolatedAppStorage)` with `import TestingSupport`.

Not verified: macOS and visionOS builds (the plan's verify is the iOS build; the change touches no platform-specific code:
the allow-list is in the shared module, and the AppKit and UIKit twins keep building the client in-module). No UI test,
snapshot matrix or advisory report (the plan runs none: a refused link draws nothing).

## Deviations

1. **The initializer is not public.** The plan says "the public `init(openURL:...)` stays". `ApplicationClient` has no
   explicit initializer, only the compiler's memberwise one, which is internal (also while the properties were public). It
   did not change: the live values are built in-module and the tests use `@testable import ApplicationClient` (as
   `AppIconReducerTests` does), so `ExternalLinkTests` does too. No initializer was added, because no plan goal needs one.
2. **Mutex wait**: the test run waited for the capture priority hold and another holder before it took its own lock; it
   released it when the run ended.

## Next

21-36 (T-21-55).

## Self-Check: PASSED

- The code commit and this record are signed with a +0800 date.
- Every line this plan adds is free of em dashes and of the banned terms.
