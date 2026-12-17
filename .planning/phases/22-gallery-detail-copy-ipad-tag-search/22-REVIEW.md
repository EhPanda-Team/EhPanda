---
phase: 22-gallery-detail-copy-ipad-tag-search
reviewed: 2026-12-17T16:25:38Z
depth: standard
iteration: 2
files_reviewed: 7
files_reviewed_list:
  - .planning/phases/22-gallery-detail-copy-ipad-tag-search/22-03-SUMMARY.md
  - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
  - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
  - AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift
  - AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift
  - AppPackage/Tests/HostedViewTests/GallerySheetSizingBridgeTests.swift
  - AppPackage/Tests/HostedViewTests/HostedView.swift
findings:
  critical: 0
  high: 0
  medium: 0
  low: 0
  info: 1
  total: 1
status: clean
---

# Phase 22: Code Review Report (iteration 2)

**Reviewed:** 2026-12-17T16:25:38Z
**Depth:** standard (fix-commit delta review)
**Range:** `ffd7f19bb..3ff264166` (`bd6ea529b`, `3ff264166` on branch `develop`; builds on iteration 1 review of `ecd75522b..ffd7f19bb` at `2026-12-17T15:57:44Z`)
**Files Reviewed:** 7 changed/added files (6 in `bd6ea529b`, 1 in `3ff264166`) plus referenced context in `TagTranslation+Markdown.swift`, `MarkdownUtil.swift`, `SheetFitting.swift`, and `Package.swift`
**Status:** clean

## Summary

**Verdict: Approved (no blocking findings; zero new defects introduced).**

All 8 targeted iteration-1 findings (`HI-01`, `ME-01`, `ME-02`, `LO-01`, `LO-02`, `LO-03`, `LO-04`, and `IN-02`) are cleanly resolved across `bd6ea529b` and `3ff264166`. Only the pre-existing optional, non-blocking `IN-01` informational item remains open.

## Iteration 1 Finding Resolution

| ID | Severity | Status | Commit | Verification Notes |
| --- | --- | --- | --- | --- |
| `HI-01` | High | **Resolved** | `bd6ea529b` | `sheetContext()` now walks `parent` checking `let presenter = controller.presentingViewController`, `presenter.presentedViewController === controller`, and `controller.activePresentationController as? UISheetPresentationController`, returning a `SheetContext` keyed to `sheet.presentedViewController`. Child VCs that forward the enclosing presentation are skipped, and sibling bridge controllers resolve the actual sheet root so `firstNavigationController(in:)` observes the `UINavigationController`'s `transitionCoordinator`. Non-sheet modals (e.g. a full-screen cover above a sheet) stop at `parent == nil` instead of matching an ancestor sheet. |
| `ME-01` | Medium | **Resolved** | `bd6ea529b` | All reads of lazily-allocating `sheetPresentationController` and non-optional-bridged `sheet.presentingViewController` are removed. `sheetContext()` uses `activePresentationController` (available on the package's `.iOS(.v27)` target) after confirming presentation via `presentingViewController`, and `finishShrinkIfStillNeeded` reads the optional `presented.presentingViewController`. |
| `ME-02` | Medium | **Resolved** | `bd6ea529b` | **Cancelled pop:** `finishShrinkIfStillNeeded` increments `shrinkGeneration`, sets `shrinkSuppressedAfterCancel = true`, and stores `weak var cancelledCoordinator` (captured weakly in `attachShrinkCompletion`). `activeTransitionCoordinator(in:)` rejects `coordinator === cancelledCoordinator` so re-entrant updates during the completion callback cannot re-attach. Subsequent `wantsLarge == false` updates suppress the `DispatchQueue.main.async` fallback shrink until `wantsLarge` returns to `true`, the host leaves `.regular`, `stopObservingPresenter()` runs, or a distinct non-nil coordinator begins. **Dismissal:** `!isBeingDismissed` is now guarded in `syncSheetSizing()`, inside the `DispatchQueue.main.async` re-check (clearing `pendingShrinkGeneration`), and in `finishShrinkIfStillNeeded`. |
| `LO-01` | Low | **Resolved** | `bd6ea529b` | `observePresenterIfNeeded(presenter)` runs before the `!hasAppliedInitialState` block, which now returns early when `presenter.traitCollection.horizontalSizeClass == .unspecified`. Initial sizing is not latched until a concrete size class arrives (or `viewWillAppear` re-syncs), preventing a spurious animated initial grow. |
| `LO-02` | Low | **Resolved** | `bd6ea529b` | `HeaderSection.japaneseTitle` now computes `galleryDetail.title.isEmpty ? gallery.jpnTitle : galleryDetail.jpnTitle`, matching `originalTitle` and preventing stale `gallery.jpnTitle` values from surfacing after `galleryDetail` loads. |
| `LO-03` | Low | **Resolved** | `bd6ea529b` | `copiedTranslation(for:)` guards `if translation.valueImageURL != nil && translation.valuePlainText == nil { return nil }` before falling back to `translation.value`, disabling `Copy Translation` for image-only markdown entries while keeping plain-text and image+text entries intact. (Whitespace-only `valuePlainText` still collapses to `nil` on the following trim guard; inline-only emphasis like `*foo*` remains aligned with `TagTranslation.displayValue`.) |
| `LO-04` | Low | **Resolved** | `bd6ea529b` | Added `AppPackage/Tests/HostedViewTests/GallerySheetSizingBridgeTests.swift` (8 tests, `#if os(iOS)`-guarded) covering unpresented no-op without materializing a sheet, initial `wantsLarge == true` on regular presenter, `.unspecified` trait wait, sibling bridge sheet-root resolution and pop-transition completion wait, cancelled-pop suppression until new transition or `wantsLarge == true`, and skipping both shrink and grow while dismissing. Also added 2 tests in `GalleryCopyAccessibilityActionsTests.swift` for `LO-02` and `LO-03`. `HostedView.foregroundScene` was widened from `private` to `internal` (`static`) within the test target only. *(Note: the double-nested `search -> gallery -> search` UI path remains covered at the reducer level in `GalleryCopyAndSheetSearchTests` rather than `GallerySheetResizePadUITests.swift`.)* |
| `IN-02` | Info | **Resolved** | `3ff264166` | Updated the two stale references in `.planning/phases/22-gallery-detail-copy-ipad-tag-search/22-03-SUMMARY.md` to the landed hashes `586a62ca6` (Task 1) and `a27609ff9` (Task 2). Both were confirmed via `git show --no-patch`; no other commit hashes remain in the file. |

## New Findings

None.

- **Retain cycles / concurrency:** All closures in `GallerySheetSizingBridge.swift` capture weakly (`[weak self]`, `[weak self, weak sheetController, weak sheet]`, `[weak self, weak sheet, weak coordinator]`); `observedPresenter` and `cancelledCoordinator` are `weak`. `SheetContext` is `private` inside `#if os(iOS)` and used strictly synchronously on `@MainActor`.
- **Minor non-blocking observation:** `GallerySheetSizingBridgeTests` exercises cancelled-pop suppression after clearing `stubCoordinator = nil`, without an explicit assertion for a re-entrant `update(wantsLarge: false)` while `stubCoordinator === cancelled` (the production guard `coordinator !== cancelledCoordinator` handles it directly). Also, there is no blank line between `GallerySheetSizingBridge`'s closing brace and `private struct SheetContext` (`GallerySheetSizingBridge.swift:267-268`).

## Remaining Info (Carried Over from Iteration 1)

### IN-01: Minor unit-test edge-case gaps in `22-01` and `22-02`

**File:** `AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift`, `AppPackage/Tests/AppModelsTests/TagCopyTests.swift`
**Category:** test coverage
**Status:** open (optional, non-blocking)
**Issue:**
- `GalleryCopyAccessibilityActionsTests` does not cover:
  - `showsImages: true` vs `false` emoji stripping or mixed image+text stripping in `copiedTranslation`.
  - Signed-in tag already in the selected `MyTagSet` or already voted (`Withdraw Vote`).
  - Signed-out tag *with* non-image `translation.detail` keeping `Details` + `Divider` + `Copy` submenu (note: the new `imageOnlyMarkdownTranslationOmitsCopyTranslation` test implicitly exercises `translation.detail != nil` via `valueImageURL`).
  - `HeaderSection` `Copy Original Title` fallback when `galleryDetail.title` is empty (`GalleryDetail.empty`).
  - Direct `.contextMenu` structure (submenu vs flat top-level rows, `.disabled(true)` rows, `Divider` presence).
- `TagCopyTests` does not cover a byte `< 0x10`, `~` (`%7E`), or an embedded `:` inside `text` (`%3A`), though `phpURLEncoded` handles all three.
- Separately, `22-02-SUMMARY.md` records a pre-existing unrelated failure in `HostedViewTests/ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit`.

## Not Checked

- **Builds, linters, and test suites:** No `xcodebuild` or lint commands were executed in this strictly read-only iteration-2 review (per task constraint, an advisory visual snapshot run is active on the host). Compilation and runtime execution of `GallerySheetSizingBridge.swift`, `GallerySheetSizingBridgeTests.swift`, and the updated `GalleryCopyAccessibilityActionsTests.swift` were verified by code inspection only.
- **Physical iPad D-17 checks and visual snapshot advisory:** Unchanged from iteration 1 (deferred to physical iPad UAT / active advisory run).
