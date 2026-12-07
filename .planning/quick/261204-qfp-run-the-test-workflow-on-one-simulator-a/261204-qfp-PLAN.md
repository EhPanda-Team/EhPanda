---
quick_id: 261204-qfp
mode: quick
description: Run the Test workflow on one simulator at a time, pending the owner's approval
---

# Run the Test workflow's tests one at a time on the hosted runner

Test run 46906890459, at `5d3c04167`: the FeatureTests plan ran on two clones of the iPhone Air simulator. At 15:36
xcodebuild was "unable to connect" to clone 2's lockdown service; testing ended at 15:53 (3154 seconds of testing)
and the three tests clone 2 had left failed at 0.000 seconds (`RevealedContentTouchTests`,
`GalleryListErrorViewTests`, `SavedSearchEditorLayoutTests`). In run 46829626732 (quick task 261202-oxt) clone 2
could not launch the test runner again ("(ipc/mig) server died"). Base is `5d3c04167`.

## Diagnosis and decision (recorded before planning)

- The hosted runner is a 3-core, 7 GB virtual Mac. The UI tests workflow ran its tests one at a time
  (`-parallel-testing-enabled NO`, quick task 261202-sr1) with the owner's approval and went from 22 failures and a
  cancelled job to one failure per device, with no lost clone.
- The owner has not approved this for the Test workflow (AGENTS.md, "Test parallelism"). The change is prepared with
  its reason and an approval line that reads `pending`, to be filled in once the owner approves.
- `xcodebuild test -parallel-testing-enabled NO` overrides the plan's setting for that invocation only: the tests run
  on the destination itself, with no clones, and Swift Testing runs its cases one at a time too. The plan keeps
  `parallelizable` on for every target.
- Time, measured:
  - Locally (Xcode 27.2, a fresh iPhone Air on iOS 27.2, deleted after), the whole plan with the switch: 733 seconds
    of testing, 884 with the build; 2306 tests, none failed. In parallel it took 447 seconds (261202-oxt).
  - On the runner with two clones, the XCTest cases of VisualSnapshotTests, which a clone runs one after another,
    took 2.25 times their local serial time (166 cases: 976 s against 433 s). With the UI tests, one simulator
    instead of two roughly halved each test's time on the runner.
  - So one at a time the runner should test for about 25 to 30 minutes (733 s at 2 to 2.25 times), about 45 to 50
    with the 18.5-minute build. At the whole run's ratio (3154 s of testing against 447 s locally, 7.1 times,
    including the 17 minutes the lost clone hung) it would be about 90 minutes, about 110 with the build.

## Task 1: The Test workflow on one simulator

- "Run tests": `-parallel-testing-enabled NO`, nothing else (no worker cap, no plan change).
- A header states the serial run, its reason, and `# Approval: pending`, the line to fill in after the owner
  approves.
- Limits: the run step 180 minutes (1.6 times the slow estimate), the upload 15, the job 210, so the steps' limits
  leave the job a quarter of an hour; the job was unbounded (GitHub's 360).
- The workflow has no progress or health lines and no clone-only logic, so nothing else changes.
- `actions-tool/tests/test_workflows.py`: the switch once, in the run step, before the result bundle; the header's
  reason; exactly one approval line, `pending` or the approved form; no worker cap; every FeatureTests target still
  parallelizable; the limits.

## Task 2: Memory in the UI tests' runner line (separate commit)

The triage of UI tests run 46906890149 put both failures at the job's lowest free memory, with the kernel's
compressor busy and SimRenderServer at 1.3 GB. The per-minute runner line in `ui-tests.yml` (the Test workflow has
none) also prints the compressor's size and the pages it compressed and decompressed since the previous reading
(`vm_stat`), and SimRenderServer's footprint (`footprint`). No retry and no limit changes; the workflow test that
covers the line checks the new readings.

Done when the workflow tests and the `Scripts/ui-tests` tests pass.
