---
phase: 21-platform-foundation
plan: "28"
type: execute
subsystem: visual-review
tags: [advisory-report, visual-parity, ios]
requires:
  - phase: 21-platform-foundation
    provides: the committed phase tree (21-27)
provides:
  - the D-15 advisory report over every scenario, base versus phase head

affects: [21-29]
actuals:
  tokens: 1200
  tasks: 2
  commits: 1
key-files:
  created: []
  modified: []

key-decisions:
  - "The base is the parent of the first commit of 21-01, given explicitly, because the phase is committed on the working branch"

requirements-completed: [PLAT-01, PLAT-02]
coverage:
  - id: D1
    description: "One advisory report compares every scenario of the default slice between the commit before the phase and the phase's last code commit"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "snapshot_advisory.py --all, base 4be470bb7, head bccdc46c6, both named simulators, serial: 0 changed pictures (.capture/advisory/phase-21/report/index.html)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Every changed, noisy or unrecorded key in the report is explained"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "Keys listed in the tables below; 0 changed, 0 noisy, 3 within tolerance, 12 unrecorded on every side"
        status: pass
    human_judgment: true
    rationale: "Whether a picture change is acceptable is a visual judgment the report leaves to a person (AGENTS.md 'Visual review of UI changes'); the report is linked for that read"
duration: 84min
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 28: The D-15 advisory report

**The advisory report over all 134 scenarios of the default slice lists no changed picture between the commit before the phase and the phase's last commit: the iOS and iPadOS pictures are the same.**

## Accomplishments

- Ran `Scripts/visual/snapshot_advisory.py --all` with the base `4be470bb7` (the parent of the first commit of 21-01, written to `.capture/phase-21/21-28/base-rev`), the head `bccdc46c6`, `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)`, serially.
- The report: **[`.capture/advisory/phase-21/report/index.html`](../../../.capture/advisory/phase-21/report/index.html)** with `advisory.json` beside it (local, ignored by git, never pushed).

## Run record

| Item | Value |
|---|---|
| Base / head | `4be470bb7` / `bccdc46c6` (the head is the commit of the 21-27 summary, which contains every code change of the phase) |
| Dirty flag in the header | true: `.planning/ROADMAP.md` carried the uncommitted plan-progress update while the run took its trees with `git archive`, so the pictures come from the committed head |
| Selection | 134 scenarios of the inventory; slices: iPhone and iPad at `en-large`, portrait, light, and the iPhone at `de-accessibility5`, portrait, dark; passes warmup, base, head1, head2 |
| Duration | 84 min of capture (about 5050 s), after the wait for the shared build lock |
| Test-target banner | shown, as expected: this phase changes `EhPanda.xcodeproj/project.pbxproj` |

Counts per class: identical digest 378, identical pixels 0, within tolerance 3, beyond tolerance 0, noise floor 0, changed 0, noisy 0, added 0, removed 0, size differs 0, unreadable 0, not applicable 9, unrecorded 36 (12 keys on each of base, head1 and head2).

## Listed keys

| Key | Class | Cause |
|---|---|---|
| `agewall-ticked__en__large__portrait__ipad__light` | within tolerance (3 bytes, largest step 1, `pixels:500,1090,174x26`) | one rendering level on a small region; the head1 versus head2 comparison shows the same kind of difference on keys this phase did not touch (`analytics-choice-basic` and `-minimal`, one pixel, step 1), so it is the run-to-run noise of one simulator, not a change |
| `analytics-choice-minimal__en__large__portrait__ipad__light` | within tolerance (1 byte, step 1, `pixels:673,1143,1x1`) | the same one-pixel noise; it appears between head1 and head2 as well |
| `reader-slider-scrub__de__accessibility5__portrait__iphone__dark` | within tolerance (72 bytes, step 1, `pixels:406,802,13x90`) | the slider thumb region, where the baseline run of 21-26 also needed a retry; a step of one level in the settle region |
| `analytics-choice-{none,minimal,basic,full}__de__accessibility5__portrait__iphone__dark` | unrecorded on base, head1 and head2 | `page-height: needs 3805 pt, committed 3631 pt`: a committed height that is too small before and after the phase |
| `comments-posting-warning__de__accessibility5__portrait__iphone__dark`, `__en__large__portrait__iphone__light`, `__en__large__portrait__ipad__light` | unrecorded on all three sides | `interaction:caret-not-focused`, the 21-01 baseline error |
| `reader-settings-sheet__en__large__portrait__iphone__light` and `__de__accessibility5__portrait__iphone__dark` | unrecorded on all three sides | page height needs 1012 pt (3370 pt) against 960 pt (3277 pt) committed: the 21-01 baseline error, here with the accessibility value |
| `settings-pages-reading__en__large__portrait__iphone__light` and `__de__accessibility5__portrait__iphone__dark` | unrecorded on all three sides | page height needs 972 pt (3330 pt) against 920 pt (3237 pt): the 21-01 baseline error |
| `settings-pages-site-settings-error__de__accessibility5__portrait__iphone__dark` | unrecorded on all three sides | `needs 914 pt, committed 912 pt`: two points short, before and after |
| nine keys | not applicable | by design: `favorites-category-menu`, `gallery-detail-sheet`, `reader-two-page-spread`, `shell-library-sidebar` and `shell-library-title-menu` in the slices where the scenario does not exist |

Every unrecorded key is unrecorded on the base as well as on both heads with the same reason, so none comes from this phase. The four `analytics-choice` page-height errors and the `settings-pages-site-settings-error` one at `de-accessibility5` are not in the 21-01 baseline list (which ran `en-large` only); they are listed for the owner as existing page-height pins that need a larger committed height, not as regressions.

## Verification

| Check | Result |
|---|---|
| `advisory.json` is readable and has the sections changed, noisy, added, removed, unrecorded, notApplicable | yes |
| Changed pictures | 0; no fix and no rerun were needed |

## Task Commits

None: the plan makes no source change.

## Deviations from Plan

- None. A `--groups` rerun was not needed because no picture changed.

## Issues Encountered

None.

## Next Phase Readiness

21-29 is the owner's wave: the push, the hosted checks, the rulesets and the cleanup.

## Self-Check: PASSED
