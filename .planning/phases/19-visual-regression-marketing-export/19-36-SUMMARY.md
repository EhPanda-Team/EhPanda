---
phase: 19-visual-regression-marketing-export
plan: "36"
subsystem: planning-records
tags: [roadmap, requirements, phase-20, amendment, d-38, d-39]

requires:
  - phase: 19-27
    provides: "the run A and B evidence behind D-29"
provides:
  - "ROADMAP Phase 19 block amended to D-29 to D-41: list entry, goal, dependency, scope notes, four new success criteria, criterion 7, plans line, superseded and closed plan marks, plans 19-32 to 19-47 by wave, progress row"
  - "REQUIREMENTS VIS-18-01, CAP-17-02 and CAP-17-03 amended with dated notes, traceability cells and footer; all stay Pending"
  - "Phase 20's ROADMAP block and 20-CONTEXT.md free of any dependency on Phase 19's reference set or screenshot check"
affects: [19-37, 19-46]

actuals:
  tasks: 3
  commits: 3

plan_head_before: bce85ccccd93bae7a36879982c897e089aa8d902

key-files:
  modified:
    - .planning/ROADMAP.md
    - .planning/REQUIREMENTS.md
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md

key-decisions:
  - "Old wording is kept as dated history; only the four success criteria 1 to 4, the goal, step (f) of Phase 20 and the dependency lines are replaced, as 19-RESEARCH.md F7 says."
  - "The plan counts are written as the real count (31/47) because 19-32 to 19-35 are done; see Deviations."

requirements-completed: []
status: complete
---

# Phase 19 Plan 36: The records that D-38 and D-39 name Summary

**ROADMAP, REQUIREMENTS and Phase 20's context now describe the amended phase (deterministic PR checks, nightly policy tests, the advisory report, the acceptance pass), keep the old text as dated history, and no longer make Phase 20 wait for Phase 19.**

## Accomplishments

- **Task 1** (`a0574c104`, ROADMAP Phase 19): the phase list entry, goal, dependency and decisions line (D-01 to D-41); scope items 1, 2, 7 and 8 carry dated "superseded" notes after their old words; success criteria 1 to 4 are the plan's four, 5, 6 and 8 are byte-identical to HEAD (they are not in the diff), 7 follows D-28's amendment; the plans line says 19-12, 19-13, the remaining tasks of 19-28 and 19-29 are superseded and that three (not four) deferred threats close with the gate; 19-12, 19-13, 19-28 and 19-29 are marked superseded and the owed hosted items of 19-10 and 19-17 closed by D-29; plans 19-32 to 19-47 are listed under Waves 23 to 32; the progress row reads `31/47`, "In progress: amendment 19-32 to 19-47 (D-29 to D-41)".
- **Task 2** (`209fb5fbf`, REQUIREMENTS): "Amended 2026-11-30" notes on CAP-17-02, CAP-17-03 and VIS-18-01 (old text kept; the 2026-11-07 repository and shard sentences and the "single baseline approval" bullets carry "superseded" marks); traceability cells for the three rows say "amended 2026-11-30, D-38" and stay `Pending`; the footer has the new 2026-11-30 first line and the old first line is now a "Previously updated" line. VIS-19-01 is untouched.
- **Task 3** (`c06aa785a`, Phase 20): ROADMAP Phase 20 "Depends on" is independent of Phase 19 with an amendment note; step (f) is renamed "Store screenshots and listing assets", item 1 is captured at App Store Connect sizes (1179 by 2556 or 1206 by 2622 for the iPhone, 2064 by 2752 for a 13-inch iPad) through Phase 17's harness and kept in `ehpanda-assets`, item 2 is removed with a dated note; the Wave 5 line drops its block on Phase 19; the 20-11 line notes the gate was removed (D-30). `20-CONTEXT.md` has dated amendment notes at the scope list, D-04, D-14, step (f), the canonical reference and the `deploy.yml` integration point. The capture itself stays Phase 20 work.

## Probe divergence (recorded per the planning instructions)

The spec-less edge probe for this replan was fed the target wording of D-31 to D-37 (the requirements as this plan
amends them), not the current REQUIREMENTS.md wording of VIS-18-01, CAP-17-02 and CAP-17-03 (a committed baseline
and the full matrix on every PR and release). Its edge items (adjacency, empty, encoding, ordering, precision,
concurrency, boundary) are therefore authored against the amended requirements, in the `must_haves.truths` of
19-33, 19-34, 19-38 and 19-43. Task 2 copies this paragraph into the summary.

## Checks run

- Task 1 verify: the Phase 19 block lines claiming the baseline or full matrix without a note: 0 (HEAD 3); the phase list entry naming the baseline or gate: 0 (HEAD 1); unchecked 19-32 to 19-47 lines: 24 (the tool-kept `Plans:` list plus the wave list; at least 16); `D-01 to D-41`: 1.
- Task 2 verify: unnoted baseline-approval or full-matrix claims in REQUIREMENTS: 0 (HEAD 1); footer 2026-11-30 line: 1; "Amended 2026-11-30" notes: 3.
- Task 3 verify (V-16 over the three records): unnoted lines 0 (HEAD 11); "Needs Phase 19": 0 (HEAD 1).
- No new em dash, no absolute home path and no person's name in the new text (the only em dashes in the diff are separators of two existing lines that were edited in place).

## Deviations from Plan

- **Plan counts.** The plan says `27/47` and "27 of 47". Plans 19-32 to 19-35 are done and the tool-kept counter already read 31, so Task 1 wrote `31/47`. The Plans line keeps the `N/M plans executed` form that `roadmap update-plan-progress` rewrites, not "27 of 47". The tool then rewrote both counts from disk as `32/43` (43 plan files and 32 summaries exist for the phase, not 47) and set the status to "In Progress: amendment 19-32 to 19-47 (D-29 to D-41)"; that is left as the tool wrote it. Technical choice.
- **State commands.** `state advance-plan` refused (`plan_position_unreadable`) and `state update-progress` skipped (milestone `v3.0.0` against a ROADMAP with no milestone headings), as expected for this worktree; neither was worked around and STATE.md was not hand-edited. `state record-metric`, `state record-session` and `roadmap update-plan-progress` ran. `requirements mark-complete` was not run: VIS-18-01, CAP-17-02 and CAP-17-03 stay Pending by the plan.
- **Wave-list checkbox.** `roadmap update-plan-progress` ticked 19-36 only in the bare `Plans:` list; the Wave 23 line for 19-36 stays `[ ]` because the tool does not maintain that list and ROADMAP is not hand-edited after the tool ran.
- **Done plans in the new wave list.** 19-32 to 19-35 are written as `[x]` in the Wave 23 list (the plan says unchecked), because they are done. The "at least 16 unchecked" verify therefore counts the tool-kept `Plans:` list too (24 unchecked lines in total, 12 of them in the wave list).
- **Two lists.** The ROADMAP already carried a bare `Plans:` list for 19-32 to 19-47 that `roadmap update-plan-progress` keeps; it was left alone and the wave list was added after 19-29 as the plan says.
- **Phase 20 inline markers.** In `20-CONTEXT.md` four lines that matched the V-16 search carry a short inline "amended 2026-11-30" marker in addition to the full note, so that the search sees them noted on the same line.
- ROADMAP list entry for Phase 19 stays `[x]`; closing and re-opening a phase is left to the GSD commands.

## Out of scope, noted

- VIS-18-01, CAP-17-02 and CAP-17-03 stay Pending: they are verified by the later plans (19-37 to 19-46).
- The 20-10 plan line ("from Phase 19's approved references") was not edited; it already says the plan no longer depends on Phase 19.

## Auth gates

None.

## Known Stubs

None.
