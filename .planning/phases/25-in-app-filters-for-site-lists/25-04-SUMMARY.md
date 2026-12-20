---
phase: 25-in-app-filters-for-site-lists
plan: "04"
type: execute
subsystem: gallery-list-components
tags: [filters, swiftui, accessibility, reduce-motion, gallery-list, string-catalog]
requires:
  - phase: 25-01
    provides: SiteListFilter, SiteListSkip and FilteredEmptyKind
provides:
  - FilteredEmptyView (eye.slash, No Visible Galleries, the more-available or end-of-list description, one capsule glass Load More or Reload button)
  - FetchMoreFooter skip-capped state (footnote over a full-width Load More button)
  - GalleryList filteredEmptyState, isSkipCapped, loadMoreAction and refilterValue parameters, with a Reduce Motion gated re-filter animation
  - GalleryScrollAnchor.focusReplacement and in-place re-anchoring on GalleryAnchoredList, with VoiceOver focus moved off a hidden gallery
  - Shared strings gallery_list.filtered_empty.title, .more_available and .end_of_list, gallery_list.load_more, gallery_list.skip_cap.footer_note and reload in 6 locales
affects: [25-06, 25-07, 25-08, 25-10, 25-13]
actuals:
  tokens: 10813
  tasks: 3
  commits: 2
  plan_head_before: 0e9c20aea9d7280fd27e32e5b476ae0d8140a419
  plan_head_after: ffedb333c1ae4ad3189f6f2043af86a6159b3867
tech-stack:
  added: []
  patterns:
    - "Lists opt in to filtered states through defaulted GalleryList parameters, so lists that pass none render as before"
key-files:
  created:
    - AppPackage/Tests/HostedViewTests/FilteredEmptyStateTests.swift
    - AppPackage/Tests/GalleryListComponentsTests/GalleryListRefilterTests.swift
  modified:
    - AppPackage/Sources/AppComponents/StateViews.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Sources/GalleryListComponents/GalleryScrollAnchor.swift
    - AppPackage/Sources/GalleryListComponents/GalleryAnchoredList.swift
    - AppPackage/Sources/Resources/ResourceStringSymbols.swift
    - AppPackage/Sources/Resources/Resources/Localizable.xcstrings
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
key-decisions:
  - "FilteredEmptyView takes an AccessibilityFocusState binding for its heading, so GalleryList can move VoiceOver to it when the focused gallery and every other one are hidden"
  - "The skip-capped footer's note is hidden from VoiceOver and read as the Load More button's hint, so the footer is one element"
requirements-completed: [FILTER-06, FILTER-10, FILTER-12]
coverage:
  - id: D1
    description: "Filtered-empty view in place of Not Found, with Not Found kept for a list the site returned empty"
    requirement: FILTER-06
    verification:
      - kind: unit
        ref: "HostedViewTests/FilteredEmptyStateTests (7 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Skip-capped footer"
    requirement: FILTER-10
    verification:
      - kind: unit
        ref: "HostedViewTests/FilteredEmptyStateTests skip-capped footer tests"
        status: pass
    human_judgment: false
  - id: D3
    description: "In-place re-filtering keeps the anchor and moves VoiceOver focus; motion gated by Reduce Motion"
    requirement: FILTER-12
    verification:
      - kind: unit
        ref: "GalleryListComponentsTests/GalleryListRefilterTests (7) and AppToolsTests/ReduceMotionGatingSourceTests (5)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Unfiltered Front Page unchanged on iPhone, AX5 and iPad"
    verification:
      - kind: automated_ui
        ref: ".capture/phase-25/25-04/shots/front-page*.png"
        status: pass
    human_judgment: false
duration: 30min
completed: 2026-12-20
status: complete
---

# Phase 25 Plan 04: Shared Filtered-Empty View, Skip-Cap Footer and In-Place Re-Filtering Summary

**`GalleryList` can show a filtered-empty view instead of Not Found, a skip-capped footer with Load More, and re-filter in place with the scroll anchor and VoiceOver focus kept and the motion gated by Reduce Motion; lists that pass no filter state render as before.**

## Performance

- **Duration:** about 30 min
- **Completed:** 2026-12-20T17:39:11+08:00 (commits), gates and Device MCP after
- **Tasks:** 3
- **Files modified:** 9

## Accomplishments

- `FilteredEmptyView` in `StateViews.swift`: `eye.slash`, No Visible Galleries, the more-available or end-of-list description and one capsule glass button (Load More or Reload). VoiceOver reads heading, description, button.
- `FetchMoreFooter(loadingState:isSkipCapped:retryAction:loadMoreAction:)`: when capped and idle it shows the footnote over a full-width Load More button with the footnote as its hint; loading and failed states keep their existing look.
- `GalleryList` shows the filtered-empty overlay only when idle and not failed, picks Load More for `.moreAvailable` and Reload for `.endOfList`, shows the capped footer after the last row and under the grid, and animates `refilterValue` changes with `.default` (nil under Reduce Motion).
- `GalleryScrollAnchor.focusReplacement` moves VoiceOver focus from a hidden gallery to the next, then the previous, then the filtered-empty heading; `GalleryAnchoredList` re-anchors in place when rows above the anchor change.
- Six-locale strings in the Resources catalog.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `3cb0da99f` | `feat(25-04): show a filtered-empty view instead of Not Found` |
| Task 2 | `ffedb333c` | `feat(25-04): add the skip-cap footer and keep the anchor on live re-filtering` |
| Task 3 | none | Device MCP check and gates (no code) |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- Test job `01-a` (see 25-01-SUMMARY): HostedViewTests 111 of 112 (FilteredEmptyStateTests 7 of 7), GalleryListComponentsTests 23 of 23 (GalleryListRefilterTests 7, GalleryScrollAnchorTests 7), AppToolsTests 73 of 73 (ReduceMotionGatingSourceTests 5), AppComponentsTests 8 of 8. The one failure is the pre-existing `ReportFormCentredStateTests/theSentMessageScrollsWhenItDoesNotFit()` (25-01-SUMMARY).
- Gates on the wave 2 head `ffedb333c` (Plans 25-01, 25-02 and 25-04 together): app storage isolation exit 0; `check_catalogs.py` 0 problems in 25 catalogs, 1176 keys; macOS and visionOS `platform_build_check.py` (AppFeature and EhPanda) exit 0 with no compiler warning in repository code, no public API naming a UIKit or AppKit type and the right Info.plist keys. `lint_check.py` built all 7 test plans with 0 warnings and 0 errors; its SwiftLint step did not run on that pass (relative `--cloned-packages` path) and a rerun was stopped for disk space, so the full lint gate runs with the wave 3 gate (see 25-03-SUMMARY). SwiftLint over every file the three plans changed exits 0.
- Design: the FetchMoreFooter-Spec board (light and dark, large, AX3, AX5) exported from the design file and opened; the skip-capped state is the footnote over a tinted Load More with `arrow.down.circle`, as built.
- Device MCP (stubbed launch, `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)`), each shot opened:
  - `front-page.png`: Front Page at Large, rows as before (title, uploader, rating, pages, category, date).
  - `front-page-end.png`: scrolled to the end of the single fixture page; no footer, since the stub has no next page, as before.
  - `front-page-ax5.png`: AX5, rows stack the title, uploader, stars, pages and category vertically as before.
  - `front-page-ipad.png`: iPad, the full-width row layout as before.

## Deviations from Plan

### Auto-fixed Issues

**1. Heading focus parameter**
- **Issue:** moving VoiceOver to the filtered-empty heading needs a focus binding the list owns.
- **Fix:** `FilteredEmptyView` gained a `headingFocus:` parameter.
- **Committed in:** `3cb0da99f`

**2. Downloads re-anchoring**
- `GalleryAnchoredList` is shared with Downloads, so Downloads gets the same in-place re-anchoring when rows above the anchor change. Its list content does not change.

**3. Hint resource**
- `accessibilityHint` takes the string resource directly.

**4. Commit split**
- `StateViews.swift` and `GalleryList.swift` hold both the filtered-empty view and the capped footer, so they land whole in Task 1; Task 2 carries the anchor and focus work and the Reduce Motion census.

**5. Gates batched**
- The plan's gates ran once for Plans 25-01, 25-02 and 25-04 on the wave 2 head.

**Total deviations:** 5. **Impact:** no scope change.

## Issues Encountered

- `check_catalogs.py` needs Python 3.10 (`Counter <=`); under the system Python 3.9 it raises. The gate runs it with the project's mise Python 3.10.
- `lint_check.py --cloned-packages` needs an absolute path, because SwiftLint runs from each module's directory.

## User Setup Required

None.

## Next Phase Readiness

- Plans 25-06 to 25-08 pass `filteredEmptyState`, `isSkipCapped`, `loadMoreAction` and `refilterValue` from their reducers.

## Self-Check: PASSED

---
*Phase: 25-in-app-filters-for-site-lists*
*Completed: 2026-12-20*
