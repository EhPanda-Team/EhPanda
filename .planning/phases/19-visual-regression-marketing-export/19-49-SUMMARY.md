---
phase: 19-visual-regression-marketing-export
plan: "49"
subsystem: ui-tests
tags: [ui-tests, accessibility, voiceover, detail, hosted-runner]

requires:
  - phase: 19-46
    provides: "the hosted failure of DeepLinkSchemeUITests (run 47717628573)"
provides:
  - "requireLoadedGalleryDetail: Detail presented, loaded, then its title, one wait and one failure message each"
  - "the answer to whether VoiceOver can reach Detail's hidden loading and error views: it cannot"
  - "DetailOverlayAccessibilityTests, a hosted test of the real Detail screen in its three states"
affects: [19-46]

actuals:
  tasks: 3
  commits: 2

key-files:
  created:
    - EhPandaUITests/Support/GalleryDetailRoute.swift
    - AppPackage/Tests/HostedViewTests/DetailOverlayAccessibilityTests.swift
  modified:
    - EhPandaUITests/Support/ColdReaderRoute.swift
    - EhPandaUITests/DeepLinkSchemeUITests.swift
    - EhPandaUITests/DeepLinkEntryUITests.swift
    - EhPandaUITests/DeepLinkSmokeUITests.swift
    - EhPandaUITests/LibraryPresentationUITests.swift

key-decisions:
  - "The app is not changed: the hidden overlays are not reachable by assistive technologies, so there is no defect to fix."
  - "The stage that waits for the load reads whether Detail's content takes touches, because an element query cannot tell a hidden overlay from a visible one."
  - "No wait is lengthened; the new stage has the suite's 15 s budget for one transition, and the title keeps the 5 s it had."

requirements-completed: []
status: partial
---

# 19-49 summary: Detail's loading stage, and the hidden overlays

## R2: the stage

`DeepLinkSchemeUITests` (cold and warm) waited for `detail_view` as a scroll view and then gave the fixture's title 5 s.
`detail_view` exists as soon as Detail is pushed, and on the hosted run Detail showed "Loading…" for 6 s after that
(47717628573), so the 5 s began before the load did.

`requireLoadedGalleryDetail` makes three stages, each with its own wait and failure message: the Detail screen
(`detail_view` as a scroll view, 15 s, the suite's budget for one transition), its gallery loaded (the content takes
touches, 15 s, a stage of its own), and the title (5 s, unchanged). The failure names the stage and the seconds each took.
`DeepLinkSchemeUITests`, `DeepLinkEntryUITests.testClipboardGalleryLinkColdLaunchLandsOnDetail`, `DeepLinkSmokeUITests`
and `LibraryPresentationUITests` (the four places that gave the title 5 s) use it. The tests that already gave the title 10
to 15 s (share sheet, first launch, navigation title, audit) are left as they were: their wait is the budget of a transition.
`ColdReaderRoute`'s failure text reported "Detail still shows its loading state" from whether the loading indicator
exists, which is always true (see below); it now reads whether the indicator takes touches.

Measured on the local iPhone Air (iOS 27.2) with a throwaway stub that answers the gallery page after 8 s (not committed):

| Time since launch | Detail scroll view | Loading indicator | Title |
|---|---|---|---|
| 11.3 s, Detail pushed, loading | exists, `isHittable` false | exists, hittable | none |
| 18.3 s, loaded | exists, hittable | **exists**, not hittable | exists |

So the signal that loading ended is the content taking touches (`revealed(_:)` turns hit testing on with the data), and
the loading indicator's existence is no signal at all.

Red and green with that stub, the two gallery tests of `DeepLinkSchemeUITests`: the old test body fails both (27 s,
"The gallery marker title did not render from the hermetic fixture.", the hosted message); the new body passes both
(cold 34.9 s, warm 40.7 s; stages at 12.7, 21.1 and 30.0 s). The stub is not in the commit: no hook for a slow Detail
exists in the app's test support, and adding one was out of this plan's scope.

## The app-side check: can VoiceOver reach the hidden loading and error views?

**No. There is no defect and the app is not changed.**

- The hosted test `DetailOverlayAccessibilityTests` hosts the real `DetailView` (an empty reducer, the cookie and launch
  automation clients inert) and reads the accessibility elements UIKit hands to assistive technologies, the same walk
  `AccessibilityElements` makes for the other hosted tests. Loading: one element, "In progress, Loading…", with the
  `detail_view` identifier; no error view, no content. Loaded: the content (title, Read, Download, ratings, Comments and
  so on, 38 elements) and neither the loading view, "Unknown Error" nor "Retry"; `detail_view` is on the scroll view.
  Failed: "Unknown Error", the description and "Retry", each carrying `detail_view`; no loading view, no content.
- The hierarchy captured from the failed UI test did list the hidden views. That is the XCUITest element query, which
  enumerates what `accessibilityHidden` removed from the tree (16-SWEEP, P-VO2 measured the same with a VoiceOver walk
  against a query). The capture of 47717628573 shows Home's hidden "Unknown Error", "Retry" and "In progress" too, with
  Home loaded; the local run shows the same after Detail loads.
- Red and green of the test itself, on the iPhone: the real screen passes 4 of 4. With the loading overlay forced visible
  (`visible(true)`) it fails 3 of 4 ("VoiceOver can reach the hidden loading view"). With `visible(_:)` not writing
  `accessibilityHidden` at all it still passes 4 of 4: a view at opacity 0 is not exposed by itself either, so the test
  pins the outcome and not the mechanism, which is what a VoiceOver user meets.
- The one `detail_view` identifier stays outside the overlays. It is harmless to a VoiceOver user. It means a UI test
  cannot tell a hidden overlay from a visible one by an identifier query, which the stage above accounts for.

## Verification

| Check | Result |
|-------|--------|
| `DetailOverlayAccessibilityTests`, iPhone Air iOS 27.2 (services quieted by 19-50) | 4 of 4 passed |
| the same, iPad Pro 11-inch (M5) iOS 27.2 | 4 of 4 passed |
| `DeepLinkSchemeUITests`, the whole class, iPhone | 8 of 8 passed (10.7 to 16.6 s each) |
| the same, iPad | 8 of 8 passed (10.7 to 18.3 s each) |
| the added lines | no `makeKey`, `RunLoop`, `sleep`, `.windows`, retry or raised wait (the new 15 s stage is a wait that did not exist) |

## What only a hosted run can prove

That `DeepLinkSchemeUITests` passes on the hosted runner under load: the stage waits for what the hosted log showed
(Detail on "Loading…" for 6 s), so it should, but the local runs are fast and quiet. Run UI tests on the branch's head.

## Deviations

The brief asked for a UI test of the hidden overlays; the check is a hosted test (`FeatureTests` plan) because it reads
the tree assistive technologies read, which an XCUITest cannot (an XCUITest query enumerates the hidden views). It was run
on the iPhone and the iPad simulators.

## Self-Check: PARTIAL

Both commits are signed with +08:00 dates. The hosted result is not known.
