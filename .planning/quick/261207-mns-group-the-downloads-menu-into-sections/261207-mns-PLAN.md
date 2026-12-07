---
quick_id: 261207-mns
type: quick
files_modified:
  - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadsSwipeActionSourceTests.swift
---

# Quick 261207-mns: group the Downloads context menu into sections

Design: the app snapshot `1796435169-76f7`, section Downloads (`Downloads-List-iPhone`, `Downloads-Grid-iPhone`,
`Downloads-List-iPad`) and `app/behavior/10-downloads.md`. The behavior file lists the menu's items and not their
groups or the queue operations (Update, Pause or Resume, Download Now, Download Next, Reorder); the grouping below is
the designer's and is not yet written into the behavior file.

The context menu keeps its items and its order and gains section breaks: plain `Section`s, no headers, so no new
strings.

1. Open: Detail, Read (list rows only).
2. This download: Download Status, Move to Folder (a submenu of the other folders, when there is one).
3. Queue: Update, Pause or Resume, Download Now, Download Next, Reorder (a submenu).
4. Delete, on its own, red.

The grid cell uses the same management menu, so it gets sections 2 to 4. A section with nothing in it is not emitted:
the queue section sits inside `if hasQueueSection`, so a finished download with no update and no queue action shows
three sections in the list (two in the grid) with no gap and no doubled divider. Swipe actions and the
VoiceOver actions are not touched.

## Task 1: the sections

`DownloadGalleryItem.swift`: `openSection` (Detail, Read) in front of `managementMenu` in the list row's menu;
`managementMenu` becomes the three sections, the queue one guarded by `hasQueueSection`
(`canTriggerUpdate || canTogglePause || !queueOperations.isEmpty`, the exact set of items the section renders).

## Task 2: the pin

`DownloadsSwipeActionSourceTests`: the management menu holds three sections in order; the queue section is rendered
only inside its guard and holds exactly the queue items; the guard names every item the section can render; each
section holds its own items; only the list row opens with the open section. The existing region checks stay as they
are.

verify: `DownloadsFeatureTests` (the source suite and the rest), the repository's lint gate (`Scripts/lint/lint_check.py`),
and pictures of the opened menu on iPhone and iPad before and after, with the empty-section case and the grid cell.
