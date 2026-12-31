---
phase: 28-selecting-several-galleries
plan: "04"
subsystem: downloads
tags: [selection, downloads, batch, confirmation, ios, ipados]

requires:
  - phase: 28-selecting-several-galleries
    provides: "Batch actions and their texts (28-02), the selection cells, bar and action row (28-01, 28-10, 28-03)"
provides:
  - "Select mode on Downloads with Pause, Resume and Delete"
  - "DownloadsSelectionReducer, which holds the selection and its batch actions for iOS and macOS"
affects: [28-07, 28-09]

key-files:
  created:
    - AppPackage/Sources/DownloadsFeature/DownloadsSelectionReducer.swift
    - AppPackage/Tests/DownloadsFeatureTests/DownloadsSelectionModeTests.swift
    - AppPackage/Tests/HostedViewTests/DownloadsSelectionViewTests.swift
  modified:
    - AppPackage/Sources/AppFeature/View/Library/LibraryView.swift
    - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift
    - AppPackage/Sources/DownloadsFeature/DownloadsView.swift
    - AppPackage/Sources/DownloadsFeature/Platform/MacMarqueeBackdrop+AppKit.swift
    - AppPackage/Sources/GalleryListComponents/Selection/GalleryListSelection.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionBarContent.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionToolbar.swift

key-decisions:
  - "The selection is a second reducer on the list's state and actions, not a child state: it reads and prunes against the list on screen"

requirements-completed: []

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 04: Selection on Downloads Summary

**Several downloads can be chosen on iPhone and iPad and paused, resumed or deleted, with the cells, bar and action row of Favorites.**

## Task Commits

1. **Shared pieces for a second page** - `3e4991171` (feat)
2. **Select mode and the reducer split** - `8ded6e833` (feat)
3. **Sidebar grid tests on iPad only** - `a080b16ae` (test)

`DownloadsReducer.swift` has 723 lines and `DownloadsSelectionReducer.swift` 346.

## Test Results

iPhone simulator, iOS 27.3:

- The downloads, favorites, app, tools and component test modules with the hosted selection, accessibility, anchor, toolbar and grid suites: 1,110 tests, 1,100 passed, 6 expected failures, 4 failed.
  - One new test sent actions before the reply arrived. Fixed in the test.
  - Two sidebar grid tests failed because an iPhone shows no sidebar. They now run on iPad only.
  - `MacRoutingReducerTests.archivesLoginDelegateOpensMacLoginWindowAcrossStacks` expects behavior that the source compiles on macOS only. Neither file changed from `develop`; it was not run there.
- After the fixes, `DownloadsFeatureTests`, `DownloadsSelectionViewTests` and `GalleryGridPositionTests`: 628 tests, no failure, the two grid tests skipped.
- SwiftLint, `check_repo.py`, the app storage isolation check and `check_catalogs.py` passed.

iPad and macOS tests and the macOS and visionOS builds were left to a second Mac.

## Live Check

iPhone and 11-inch iPad simulators on iOS 27.3, stubbed network, eight made-up downloads (five completed, three paused).

- iPhone list and grid match `Downloads-Selection-iPhone` and `Downloads-Grid-Selection-iPhone`: count, `Select All`, layout switch, confirm button, badges and rings, `Pause`, `Resume`, `Delete`. `Pause` is off here because nothing chosen was running.
- Confirmation: it points at `Delete`, as on `Downloads-BatchDelete-Confirmation-iPhone`. The text is the one for downloads that are not running; the board draws the one for active downloads. One chosen download gets `Delete Download?`.
- While the confirmation is open the layout switch is off, as it is outside select mode, and the system dims the confirm button.
- Delete of two: both leave the list and the folder, and the mode ends.
- Resume of two paused: the mode and the selection stay. The stubbed network then fails them, so they show as failed, with `Resume` on and `Pause` off.
- Forced refusal of Resume: one toast with the count, and the selection stays.
- `Select` sits in the More menu and, after `Read`, in its own section of the press-and-hold menu, which starts with that download chosen.
- Dark and the largest text size: list and confirmation show all of their text.
- iPad list compared with `Downloads-Selection-iPad`: bar, search field, sidebar and floating action row match. The board export is older than the tabs' own row, which the app shows as Favorites does.

Pictures: `.airbuild/jobs/phase-28/04/live/` (`sheet-iphone.png`, `sheet-ipad.png`).

## Open

- More button on an empty list: it stays enabled and `Select` is greyed inside. The designer confirmed this on 2026-12-31 and G-01 says so now.
- The empty title `Select Downloads` was cut on a 402 pt iPhone. One shorter title, `Select Items`, replaced it on 2026-12-31, with a hosted test for every language on a 375 pt window. It holds for five languages. German `Auswählen` does not fit beside `Alle auswählen`: the bar leaves it out at 375 pt, cuts it up to 390 pt and shows it whole from 393 pt. The test records this as a known issue.

## Deviations from Plan

- The reducer was split, so that `DownloadsReducer.swift` stays under the lint limit.
- `GalleryGridPositionTests`, from the grid fix, is now limited to iPad.
- No red run was made before the code. The new tests use the new state and actions, so they do not compile on the old tree.

## Not Verified

- A live Pause, and a Resume that ends in a running download: the stubbed network fails at once.
- The progress view of a running batch.
- VoiceOver, keyboard, pointer, Reduce Motion, a rotation or a narrow iPad window while selecting, and the iPad grid.
- macOS and visionOS builds, the macOS app, and any physical device.
