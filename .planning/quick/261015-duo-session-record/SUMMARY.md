---
type: retrospective-summary
recorded: 2026-10-15
implementation_commits: 21
decision_records: 62
---

# Delivery and commit ledger

> **Image evidence availability:** Image files were removed from this repository history at the owner's request. Screenshot descriptions, filenames and earlier visual checks below are historical records, not currently available image evidence. Written findings, measurements and source artifacts remain; visual review requires fresh captures.

This session extends measured/window-based routing with Duo Home panes, native opposite-side
presentations, independent title behavior, persistent reader controls and configurable orientation
automation. Later owner choices extend landscape panes to fully open Duo and eligible iPad,
with distinct separators and movable reader controls. The app-wide Library follow-up now proposes
combining Favorites/Downloads around management; its internal design and Search remain unresolved.

The first four commits were inherited from the supplied handoff; the remaining seventeen were
created during this session. Implementation references below point to the replayed commits. MIGRATION.md retains the explicit
old→new mapping. Historical test results belong to original source trees, not these integrated trees.

| Commit | Responsibility | Decisions |
|---|---|---|
| `f810722f07` | Seed reader pager from measured container | D03 |
| `36c38fdea5` | Route host Detail and Setting by both size classes | D01–D02 |
| `2be928b784` | Local size-class layout and native search suggestion placement | D01 |
| `71cb454fe6` | Horizontal safe areas for prose | D04 |
| `4d81131e4a` | Scoped native toolbar probes and persistent reader indicator | D06, D24, D45 |
| `ba8b6a106f` | Split Home, six rankings, opposite-side lists/details, native tab compression | D15–D17, D21 |
| `647001f6da` | Independent pane navigation preserves left title during right scroll | D18 |
| `ef28217e2d` | Owner-selected soft crease B | D19 |
| `65d133c7df` | Landscape-only Home splitting; initial toolbar policy later corrected | D20, D22 |
| `999057ff90` | Configurable automatic reader orientation and all-device landscape dual-page menu | D25–D27 |
| `bf8ec06175` | Preview lifetime follows the complete slider touch | D29 |
| `1dc71b132c` | Cover-display orientation driver and actual page-pixel assertions | D44–D45 |
| `bff5b0d8ca` | Owner-selected 50% sun in wide NewDawn sheet | D28 |
| `2eb2b97b5f` | Restore side tabs and retain full host for pushed pages | D22 |
| `eb7c29ab70` | Whole-Home refresh in side toolbar | D23 |
| `3ee6f53dbe` | Right-half reader controls and no duplicate Duo landscape Close | D30 |
| `e0c578e222` | Fully open Duo/iPad landscape panes and movable half controls | D31–D34 |
| `780b121d9d` | Opposite move button, animation, iPad Close above slider | D35–D37 |
| `18391dda95` | Plain iPad divider; crease only on Duo | D38 |
| `cbdc3b2cf4` | Top-boundary divider treatment and narrower iPad Toplists cells | D39–D40 |
| `c7abd10177` | Final 2 pt iPad divider | D41 |

## Final implementation boundaries

- Ordinary navigation still follows window size classes. Home's special opposite-side presentation
  policy applies to eligible split Home and its nested lists/details; there is no all-tab sheet rewrite.
- Split Home is landscape-only, root-only, and preserves a full navigation host for pushed pages.
  iPad additionally needs top tabs and at least 640 pt content width. Duo cover remains single-pane.
- Physical placement accounts for asymmetric safe areas and stays physical left/right in RTL.
  A native presentation owner handles the nested sheet composition that failed in the SwiftUI experiment.
- Reader auto-orientation is a persistent, default-enabled capability policy for iPad/Duo, including
  first entry. Ordinary iPhones gain the manual landscape control, not automatic direction changes.
- The final production layouts use shared measured geometry. Arrangement feasibility does not mean
  the app switched to a 27.1-only arrangement implementation; deployment remains compatible with 27.0.
- The divider, controls and proposal prototypes do not change the download manifest authority.

## Documentation recovery

The missing record is supplied as CONTEXT, DISCUSSION-LOG, SUMMARY, VERIFICATION and LEARNINGS,
with historical evidence reports and the final screenshot proposal. Original reports are retained
as historical snapshots with their obsolete statements clearly subordinate to the final decision log.
This is not a claim that all historical tests were rerun during documentation recovery.

Tracked neutral screenshots make the approved visual choices and pending proposal review durable.
Raw live-content screenshots, simulator logs and build products remain local. Migration preserved
the useful ignored evidence and existing preview, then removed the old checkout and branch.

## Phase 17 integration follow-up

`73e6277c14` aligns 17 files with Phase 17's explicit/public-import requirements and synchronizes
one Reduce Motion source-inventory test with the approved Home extraction and slider animation.
No production behavior was added in this follow-up. Fresh build/lint/test evidence, D55's simulator
isolation authorization and exact migration state are in [Migration](MIGRATION.md).

## App-wide design follow-up

D56–D58 expand the discussion beyond Duo and propose merging Favorites/Downloads into Library.
[Library direction](LIBRARY-DIRECTION.md) distinguishes the owner's rationale from the assistant's
suggested hierarchy and the unanswered shared-entry versus unified-collection choice. The earlier
A/B screenshots are comparison material, not an approved merged-Library design.

D59–D61 replace the global detail/thumbnail direction with independent row/grid choices for six
named lists. Grid is the proposal's regular aligned grid, replacing waterfall. This is an accepted
design clarification, with rendering, persistence defaults and migration still to be implemented.

## Workspace rebuild

D62 rebuilds this session on `agent/app-design` from the latest `feature/gsd-phase-17` base
`344ac0e20c`. The Library/per-list design record was carried forward as `ef95567ed8`; earlier Duo
implementation and rewritten SHA references come directly from the new base. See
[Workspace rebuild](WORKSPACE-REBUILD.md) for preservation and cleanup evidence.
