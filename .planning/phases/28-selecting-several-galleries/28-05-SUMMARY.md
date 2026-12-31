---
phase: 28-selecting-several-galleries
plan: "05"
subsystem: app
tags: [selection, navigation, menu, macos, ios, ipados]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Selection on Favorites and Downloads with its `endSelection` action (28-03, 28-04)"
provides:
  - "A selection ends when its page is left"
  - "Edit > Select All reaches Favorites and Downloads on macOS wherever the focus is"
affects: [28-07, 28-09]

key-files:
  created:
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer+Selection.swift
    - AppPackage/Tests/AppFeatureTests/SelectionClearingTests.swift
  modified:
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
    - AppPackage/Sources/AppFeature/DataFlow/AppReducer+MacCommands.swift
    - AppPackage/Sources/AppFeature/View/Mac/MacWindowBridge.swift
    - AppPackage/Sources/AppFeature/View/Mac/Platform/MacSelectAllMonitor.swift
    - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift

key-decisions:
  - "One rule in the app reducer watches which selection page is shown, so every route that leaves a page ends its selection"
  - "Edit > Select All: the monitor view is the first responder while the menu bar is open on these two pages"

requirements-completed: []

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 05: Selection and the App Around It Summary

**A selection no longer outlives its page, and the macOS Edit menu selects everything on Favorites and Downloads.**

## Task Commits

1. **Leaving the page ends the selection** - `e6e13ccbf` (feat)
2. **Select All from the menu on macOS** - `dd95c3a51` (feat)

## How Select All Works

The Edit menu asks the first responder. A grid's backdrop is that only after a click on it, and a focused sidebar
takes `selectAll:` for itself. On Favorites and Downloads the view of `MacSelectAllMonitor` therefore becomes the
first responder when the menu bar opens and hands the focus back when it closes. Every command other than Select All
and Copy goes on to whoever had the focus. A text field is never replaced. Copy from the menu follows Command-C, so it
now works on these two pages wherever the focus is.

While a batch confirmation, a sheet or the reader is open, Select All is off, and Command-A outside a text field is
dropped. The other browse pages behave as before.

## Test Results

- Task 1, before the code: 5 of 7 new tests failed. After: `SelectionClearingTests` and `LibraryNavigationTests`,
  16 of 16 on the iPhone simulator.
- Task 2, before the code: the new confirmation test failed for both pages. After: `MacCommandsTests` 9 of 9 on the
  iPhone simulator.
- macOS: `platform_build_check.py --platform macos` passed with no warning or error in repository code, and the test
  bundles compile. The macOS tests were not run here.
- SwiftLint, `check_repo.py` and the app storage isolation check passed.

## Live Check

iPhone and 11-inch iPad simulators on iOS 27.3, stubbed network. No board shows these steps; the check is of behavior.

- iPad, Favorites with two chosen: a second tap on the Library tab keeps them and reloads nothing. Choosing a
  download folder and coming back shows Favorites with no selection and no selection bar.
- iPad, Downloads with two chosen: the same with a Favorites category and back.
- iPhone, Favorites with two chosen, then a gallery link: the gallery opens in a sheet over the page. After closing
  it, the two are still chosen. The plan counts a sheet as not leaving; the expected line of its live check reads as if
  the selection should be gone. On iPhone and iPad a link only leaves the page when something in that sheet goes to
  another tab.

Pictures: `.airbuild/jobs/phase-28/05/live/`.

## Deviations from Plan

- `TabBarReducer.swift` and `MacMarqueeBackdrop+AppKit.swift` did not need changes. The clearing rule is in
  `AppReducer+Selection.swift`, because `AppReducer.swift` is close to the lint limit, and the menu work is in the
  monitor.

## Not Verified

- The macOS app: Edit > Select All and Command-A with a real menu bar, focus on the sidebar, the search field or an
  alert, and the focus returning when the menu closes. Opening the app would put a window on the owner's screen. The
  new hosted tests cover the responder steps in a window that is never shown, and have not run.
- That the menu bar posts its begin-tracking notification before it validates the Edit menu. It is what the design
  relies on.
- Command-A with a confirmation open in the running app.
- visionOS build, and any physical device.
