---
phase: 19-visual-regression-marketing-export
plan: "47"
subsystem: records
tags: [repository-deletion, security-records, simulators]

requires:
  - phase: 19-46
    provides: "the phase gate and the closing records, with the Per-Task Verification Map rows 19-47-01 to 19-47-03"
provides:
  - "19-47-DELETION.md: the state shown, the owner's confirmation, the owner's own deletion and the 404"
  - "T-19-89 and T-19-90 registered and closed in 19-SECURITY.md"
  - "map rows 19-47-01 to 19-47-03 set in 19-VALIDATION.md, with the V-1 finding"
  - "the two phase simulators deleted"
affects: []

actuals:
  tasks: 3
  commits: 4

plan_head_before: 0b9c964cb

key-files:
  created:
    - .planning/phases/19-visual-regression-marketing-export/19-47-DELETION.md
  modified:
    - .planning/phases/19-visual-regression-marketing-export/19-SECURITY.md
    - .planning/phases/19-visual-regression-marketing-export/19-VALIDATION.md

key-decisions:
  - "Phase 19 stays open: 19-46 still has open items (V-11 stabilization of the hosted UI tests, V-19 live check). Phase verification was not run and the phase was not closed."
  - "No requirement is marked complete: VIS-18-01 rests on 19-46's open V-11."

requirements-completed: []
status: complete
---

# Phase 19 Plan 47: Delete the snapshot repository Summary

**`EhPanda-Team/ehpanda-snapshot` is deleted: the owner confirmed on the state shown to him, deleted it with his own sign-in, and `gh api` answers 404. Its local checkout was already gone when the plan reached it. The two phase simulators are deleted. T-19-89 and T-19-90 are closed. The V-1 extended search is not empty on this tree (7 unmarked lines in one test file, none naming the repository); recorded, not fixed.**

## What was done, by task

- **Task 1** (confirmation, `453751ffe`): `19-47-DELETION.md` "## Confirmation" holds the state shown (public, 3 commits, 4 text files, never a picture, no reference in code or documents, local copy clean and pushed, irreversible) and the owner's verbatim answer "Delete it".
- **Task 2** (the owner deletes, `ab4bd2c61`): "## Owner deletion" holds the owner's verbatim report "deleted the snapshot repo." and the 404 read one minute later. No agent ran a deleting command or touched the session's scopes (`gist`, `read:org`, `repo`, `workflow`; no `delete_repo`).
- **Task 3** (result and records, `b0295e6de`): "## Result" holds a fresh 404, the local folder's state, the V-1 search run again and the simulators; 19-SECURITY.md gains T-19-89 and T-19-90 (63 threats, 63 closed, none open); 19-VALIDATION.md sets rows 19-47-01 to 19-47-03 and adds a note on V-1. Then the two simulators were deleted by exact name and UDID: `EhPanda iPhone Air (phase19)` and `EhPanda iPad Pro 11-inch (M5) (phase19)`; the other `EhPanda ` simulator count was 1 before and 1 after.

## Acceptance criteria

| Criterion | Status |
|-----------|--------|
| Task 1: `grep -c '^## Confirmation' 19-47-DELETION.md` prints 1 | met |
| Task 2 / V-17: the repository answers 404; no `delete_repo` scope in `gh auth status` | met |
| Task 3: the two threat rows exist (`grep -c -E '^\| T-19-(89\|90) '` prints 2) | met |
| Task 3: no `(phase19)` simulator remains; the other `EhPanda ` simulators are unchanged | met (0 left; 1 other before and after) |
| Task 3: the local folder is gone | met, but it was already gone (see Deviations) |
| V-1 prints nothing | **not met**: 7 lines, see Deviations |

## Deviations from Plan

- **The question was asked in English**, not in the plan's Chinese wording; same content and options. Recorded in `19-47-DELETION.md`.
- **The local checkout was already absent** when Task 3 began, so step 1 (print `$SNAP`, `rm -rf`) did not run and nothing was listed or copied. The state shown to the owner was clean and fully pushed. Any untracked or ignored file it held (for example a local instructions file) was not preserved by this plan, and who removed the folder is not known. The path expression was resolved and checked to end in `/ehpanda-snapshot`; no folder of that name exists beside the main checkout.
- **The V-1 extended search is not empty.** Run again at `0b9c964cb` with the pattern of plan 19-45, it prints 7 lines in `actions-tool/tests/test_workflows.py` (lines 43, 46, 1921, 1922, 1937, 1944, 1945), all comments and absence assertions about `snapshot-gate.yml` and `require-snapshot-gate` that carry no `v1-absence-guard` marker. None names `ehpanda-snapshot`. The lines come from plan 19-39 (`13671cca6`). 19-45's and 19-46's records called V-1 clean; whether the search differed then is not established. Not fixed: the file is outside this plan's list. Row 19-47-03 and the note under the map say so.
- **The extended V-1 output as shown to the owner was not kept**, so the Confirmation section cannot quote it; it says so.
- **Four commits**: one per task (Task 2 changed a tracked file, because the owner's report is recorded then) and a fourth for this summary and the roadmap and state updates.
- **`requirements-completed` is empty**: VIS-18-01 rests on 19-46's open V-11.

## Phase status

Phase 19 stays open. 19-46 still has open items: V-11 (stabilization of the hosted UI tests) and V-19 (the live check). No phase verification was run and the phase was not marked complete.

## Auth gates

The owner's deletion (Task 2) was the plan's one gate; it was answered. No `delete_repo` scope was requested.

## Known Stubs

None.

## Threat Flags

None new. T-19-89 holds: nothing was deleted before the confirmation, and the owner deleted with his own sign-in. T-19-90 holds: no scope was added, `gh repo delete` was never run, and the only deletions this plan made were the two exact-UDID simulators.

## Self-Check: PASSED with the V-1 finding

The three task commits are in the history, signed (`G`) with +08:00 dates; the 404, the threat rows and the simulator check pass; the V-1 search is open as stated above.
