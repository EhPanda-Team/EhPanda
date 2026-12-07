---
quick_id: 261207-mns
status: complete
commits:
  - 2be5642ef
---

# Quick 261207-mns: group the Downloads context menu into sections

The row and grid context menu keeps its items and its order and gains section breaks (plain `Section`s, no headers, so
no new strings): Open (Detail, Read; list rows only), This download (Download Status, Move to Folder), Queue (Update,
Pause or Resume, Download Now, Download Next, Reorder), and Delete on its own, red as before. The grid cell shares
`managementMenu`, so it has the last three. Swipe actions and the VoiceOver actions are unchanged.

## Changes

- `DownloadGalleryItem.swift`: `openSection` in front of `managementMenu` in the list row's menu. `managementMenu` is
  three sections; the queue one sits inside `if hasQueueSection` (`canTriggerUpdate || canTogglePause ||
  !queueOperations.isEmpty`, the exact set of items it renders), so an empty section is never emitted and a finished
  download shows no gap and no doubled divider.
- `DownloadsSwipeActionSourceTests.swift`: six source checks beside the existing region checks (three sections in order;
  the queue section only inside its guard and holding exactly the queue items; the guard names every item it can render;
  each section holds its own items; only the list row opens with the open section). Sections are counted by whole
  line, because the guard's own name ends in `Section`.

## Decisions

- The empty section is left out with an `if`, not left for SwiftUI to collapse.
- Design: app snapshot `1796435169-76f7`. Its Downloads behavior file (`10-downloads.md`) lists the menu's items but
  neither the grouping nor the queue operations; the grouping built here is the designer's brief and still has to be
  written into the behavior file.

## Verification

- `DownloadsFeatureTests` on an iPhone Air simulator (iOS 27.2), `FeatureTests` plan, `-only-testing:DownloadsFeatureTests`:
  562 passed, 0 failed, 0 skipped (568 counted by the result bundle), including the whole source suite.
- `python3 Scripts/lint/lint_check.py` (clean build of every plan, SwiftLint over every module, app-storage rule):
  no warning and no violation, exit 0. A first run of the tests failed two of the new checks (the guard's name matched
  the section token) and the lint caught two long lines; both fixed before the commit.
- Pictures (iPhone Air and iPad Pro 11-inch, light, English), the list row's menu before and after on a paused download
  (all four sections), a finished download's menu after (no queue section), and the grid cell's menu. They were drawn by
  a temporary UI test through the Library UI tests' own mechanism (`EHPANDA_UITEST_DOWNLOAD_ROOT` with manifest folders),
  not committed.

## Not shown

- Update and Reorder in a picture. A download that has an update needs the coordinator's in-memory update set, and a
  queued one is started by the scheduler as soon as the app launches (the stubbed network fails it within seconds), so
  neither can be held still on screen by that mechanism. Both sit in the same queue section as the items that were
  shown, behind the same guard.
- The advisory snapshot report: the matrix draws views in process and does not open a context menu.
