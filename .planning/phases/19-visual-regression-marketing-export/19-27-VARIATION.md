# 19-27 Run-to-run variation

The record of 19-27: the tracer's parity with the earlier hand count, the native policy record, the cost at full height, the owner's go-ahead and run A. Evidence is in `$W` (`.capture/agent-work/phase19-27` of the worktree, ignored by git); the earlier sets are `$AW/baseline1/set` (run 44025665174) and `$AW/baseline2/set` (run 44137794244, `ce3732a89`).

## Tracer parity

Commands (Task 1 step 3), the six scenarios `search-results-list`, `report-form-error-alert`, `report-form-ready`, `search-root-empty`, `favorites-signed-out` and `search-typing-suggestions`:

1. `snapshot_variation.py pairs --a "$AW/baseline1/set" --b "$AW/baseline2/set" --scenarios <the six> --out "$W/tracer/pairs.jsonl"`: 43 pairs differ, no key on one side only.
2. `snapshot_variation.py compare --pairs "$W/tracer/pairs.jsonl" --out "$W/tracer" --simulator 'EhPanda iPhone Air (phase19)'`: `compare.xcresult` `Passed`, 2 tests, 0 failed; 43 outcome lines, one per pair, in order; 22 difference pictures.
3. `snapshot_variation.py report ... --artifacts-a "$AW/baseline1/artifacts" --artifacts-b "$AW/baseline2/artifacts" --scenarios <the six> --out "$W/tracer/report.json"`.

Totals over the six scenarios: 821 identical digests; of the 43 pairs, 2 identical pixels, 19 within tolerance, 22 beyond tolerance, 0 size differs, 0 unreadable. Flaky keys (the chosen attempt took more than one try): `search-typing-suggestions__en__large__landscape__iphone__light` in A, `search-typing-suggestions__en__xSmall__landscape__iphone__light` in B; neither is a differing pair.

| Scenario | Hand count | Beyond tolerance (D-10) | Changed pictures | Changed, more than 9 bytes |
| --- | ---: | ---: | ---: | ---: |
| `search-results-list` | 15 | 6 | 15 | 15 |
| `report-form-error-alert` | 10 | 5 | 12 | 10 |
| `report-form-ready` | 5 | 5 | 5 | 5 |
| `search-root-empty` | 4 | 3 | 4 | 4 |
| `favorites-signed-out` | 3 | 1 | 5 | 3 |
| `search-typing-suggestions` | 2 | 2 | 2 | 2 |

The `beyond` counts are `6 5 5 3 1 2`, not the hand count's `15 10 5 4 3 2`. The hand count is reproduced exactly by a different reading: the pairs whose pictures differ in more than 9 channel bytes (the outcome lines' `differingBytes`). So the hand count of 2026-11-18 sized its groups by visible change, not by the matrix's verdict, and its "beyond" label for those groups does not hold under D-10:

- `search-results-list`: all 15 pairs differ only at the search field's clear button (a 17 to 46 pixel box, channel steps 10 to 80), as the hand count describes. The comparison's byte budget is `(1 - 0.9999)` of the picture's bytes, 153 bytes on the iPhone (420 x 912) and 403 on the iPad (834 x 1210) at the device height. The 9 iPad pairs with 310 to 397 differing bytes pass it; the iPhone pairs (450 to 569 bytes) and the iPad pairs at 405 and 963 bytes fail it.
- `report-form-error-alert` and `favorites-signed-out`: the hand count left out the identical-pixels pair and the pair of 5 or 9 differing bytes, and counted the rest, of which the comparison passes 5 and 2 with one-step differences.
- `search-root-empty`: one iPad pair of 257 one-step bytes is within the budget.

The comparison is the matrix's own: `VariationComparisonTests` calls `HostedWindowCapture.compare`, unchanged since `e3eb937c8` (2026-11-08), before the hand count was taken, and its file holds no precision of its own. The tool is therefore taken as correct and the hand count as a description of the changed pictures, and Task 2 goes ahead on that basis (orchestrator decision within the approved plan, 2026-11-28; no owner decision is reopened). The variation to be fixed at its cause is both columns: the 22 beyond-tolerance pairs fail a compare today, and the 19 within tolerance are the same causes (the clear button, the glass at the alert and the toolbar) caught under the budget.

Deviations in Task 1:

1. The first tracer comparison read every pair as `unreadable`: `pairs` wrote the paths as given (relative), and the test process runs from another working directory. `pairs` now writes absolute paths, and a picture file that cannot be read at all fails the comparison instead of being classed `unreadable` (which now means only a file that is not a picture); both have tests (`test_paths_are_absolute_when_the_sides_are_named_relatively`, `testOutcomes`'s absent file).
2. `report` takes `--scenarios` too, so its identical-digest count covers the same keys as the pairs.
3. `missing.json` is written beside the pairs file.
4. The outcome lines' `largestStep` and `differingBytes` describe a difference; every verdict comes from `HostedWindowCapture`.
5. `search-typing-suggestions` left the inventory in 19-26 (`812f16b60`), but both earlier sets hold it, so the tracer compares it as the plan names it.
6. The Task 1 verify's six counts are `6 5 5 3 1 2`, its `fails_when` value being `15 10 5 4 3 2`; the reason is above.

## Native policy

Run 44279625701 (`84c9c00bd`, 2026-11-18): both `native policy` jobs ended `failure` (`gh run view 44279625701 --json jobs`, read only). The four failed tests, from `$AW/run-44279625701/iphone-tests.json`, `ipad-tests.json` and the artifacts' `xcodebuild-1.log`, each with the change of `cff4defa6` (2026-11-18, "visual: harden policy menu dismiss and scroll", an ancestor of this commit) that answers it:

| Device | Test | Failure | Answered by `cff4defa6` |
| --- | --- | --- | --- |
| iPhone | `testReaderToolbarKeepsPriorityAtEveryWidth` | `NativeVisualPolicyUITests.swift:467`: `XCTAssertEqual failed: ("XCTWaiterResult(rawValue: 2)") is not equal to ("XCTWaiterResult(rawValue: 1)") - The window did not turn.` (43 s in, at the first turn after the reader opened cold) | `EhPandaUITests/NativeVisualPolicyUITests.swift` `turn(_:to:)`: the window is polled with `Polling.wait` and counts as turned only when its frame is not empty (`!frame.isEmpty && ...`), where an `XCTNSPredicateExpectation` had read the frame through a 10 s waiter; with `resetOrientation()`, which sets portrait only when the device is turned |
| iPad | `testColdEntryAtAX3` | `Test crashed with signal term.`: the runner hung at `Setting up automation session` for Xcode's runner bootstrap allowance and was restarted (`Restarting after unexpected exit, crash, or test timeout`), with no test step run | `Scripts/visual/snapshot_infra.py` `SIGNATURES` `service-hub`: a restart after `Setting up automation session` with no test step classes as the simulator's, and `.github/workflows/snapshot-gate.yml` job `native-policy` runs attempt 2 with `-skip-testing:` for every test attempt 1 passed; `reported_every_test` counts an execution-time overrun as a real failure, so a hang is never classed infra (tests in `test_snapshot_infra.py`, the run's own log lines as the fixture) |
| iPad | `testDialogAndMenuStayAnchoredThroughTurns` | `NativeVisualPolicyUITests.swift:540`: `XCTAssertTrue failed - More did not open.` (Quick Search did not appear within 5 s of the tap on the results page's More) | `testDialogAndMenuStayAnchoredThroughTurns`: waits for the results page's heading before tapping More; `checkAnchorThroughTurns(of:from:isDialog:named:outside:in:)` and `dismissPopover(in:outside:until:)` close the menu with a tap on that inert heading, since iPadOS passes a tap outside a context menu to the gallery row under it; the item waits are 15 s |
| iPad | `testSettingMarksAndTitleSurviveSizesAndTurns` | `exceeded execution time allowance of 20 minutes` (at 1,200 s, in the Settings route at `Larger Text`) | `revealElement(_:in:)`: the scroll host is chosen once, before scrolling, and a row not yet built costs one `exists` look per swipe instead of a hittability wait of its own (`downwardScrolls` 4, `maximumScrolls` 10, was 12); `testSettingMarksAndTitleSurviveSizesAndTurns` waits 15 s for Appearance after each turn |

The 2026-11-18 local runs of those tests after `cff4defa6` passed, 2 on the iPhone and 4 on the iPad, as `19-27-PLAN.md` (Task 2 step 1) records them from `local-verify/iphone-1.log` and `ipad-1.log`. Those logs existed only in the main checkout's `.capture` and were lost in the 2026-11-24 wipe, so the plan is the only record of them.

Local run at `11ee0eb61` (Task 2 step 2), on each phase simulator in turn, iOS 27.2, after `xcrun simctl ui <udid> content_size large`, with 19-11's command (`xcodebuild test ... -testPlan UITests -only-testing:EhPandaUITests/NativeVisualPolicyUITests -collect-test-diagnostics never`), each waiting for every other `xcodebuild` on the host:

| Device | Bundle | Result | Tests | Failed | Skipped | Wall time |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| iPhone Air | `$W/policy-phone.xcresult` | Passed | 10 | 0 | 0 | 1,049 s |
| iPad Pro 11-inch (M5) | `$W/policy-pad.xcresult` | Passed | 10 | 0 | 0 | 1,329 s |

Every test passed at its first and only run, with no warning in either log, so nothing in `NativeVisualPolicyUITests.swift` needed a change. The UITests plan ran the class on one clone of each simulator, its tests one after another, as the hosted job's `-parallel-testing-enabled NO` runs them on one simulator; no difference in behaviour showed.

## Cost at full height

The projection (Task 2 step 3): `$W/projected-cost.json` is the committed `snapshot-cost.json` (run 43681082788, `measured`) with every `secondsPerPicture` times its device's ratio from `19-26-HEIGHTS.md` "The timing ratio" (iPhone 2.89, iPad 1.13, ratio of medians), `source: model`; `snapshot_shards.py --costs "$W/projected-cost.json" --output "$W/projected-shards.json"` plans it. Both plans keep the same 72 shards with the same runs: every shard is one process (one configuration in one orientation), so no table can cut them finer.

| | Committed plan | Projected plan |
| --- | ---: | ---: |
| iPhone seconds per picture | 2.85 | 8.237 |
| iPad seconds per picture | 3.2 | 3.616 |
| iPhone shards (s01 to s36), estimated minutes | 23.7 to 23.8 | 47.3 to 47.5 |
| iPad shards (s37 to s72), estimated minutes | 25.3 to 25.4 | 27.1 to 27.2 |
| Timeout minutes (committed) | iPhone 48, iPad 51 | |
| Bound, `min(timeoutMinutes - 5, 30)` | 30 | 30 |

The rule (Task 2 step 4) fails: all 36 iPhone shards are over both bounds (47.5 against 30, and against the shard's own budget of 43); the 36 iPad shards fit. A re-cut cannot help, since each shard is a single unit, so the iPhone needs a finer unit, which the plan leaves to the owner as a design change. Work stopped here for the owner's decision, before any push or hosted run.

What the measured ratio rests on (`$W/cost/time-vs-height.py` and `tall-model.py`: 19-26's verification sample against 19-18's after-sample, key by key; `project-cost.py` and `model-cost.py` write the two tables and apply the rule):

- On the iPhone a page that keeps the screen height costs what it did (ratio 0.99, 50 keys), and every taller page costs about 2 s more whatever its height: ratio 2.75 at up to twice the screen (46 keys), 2.48 at two to four times (40), 3.92 above four times (32). The extra cost is mostly fixed per tall picture, not proportional to its height.
- The iPad's 1.13 comes from a sample of which 40 of 42 keys keep the screen height (iPad portrait at three configurations); its two tall keys gave 2.93 and 3.06. So 1.13 understates the iPad's matrix.
- Weighted by the committed heights instead (`snapshot_heights.py export`: 398 of 804 iPhone coordinates and 224 of 804 iPad coordinates are taller than the screen, counted per coordinate, not per picture), the ratios are iPhone 1.94 and iPad 1.62 (`$W/modelled-cost.json`, `$W/modelled-shards.json`): iPhone shards 35.4 to 35.6 minutes and iPad shards 33.9 to 34.1, every shard over the 30-minute target and under its own budget (43 and 46).

Either way the committed plan does not stand at full height, and all of these figures are local (one Mac, iOS 27.2); the hosted runner's cost is unmeasured.

### Owner decision (2026-11-28)

Asked in Taiwanese Mandarin, with the four ways on: finding the cause of the fixed cost first, a finer unit, a longer target, or a hosted measurement first. The owner chose 「先查固定成本（建議）」: find, locally, why a page taller than the screen costs about 2 s more a picture, fix it at its cause, then project the cost again, as its own step, with no push and no hosted run in the meantime. The committed plan and cost table stay unchanged until then.

### The fixed cost, measured by stage (2026-11-28)

A scratch copy of `11ee0eb61` (`$W/probe/src`, never the tracked tree) timed each stage of every attempt into the main-thread watch log, keyed by the picture, and took 19-26's iPhone timing sample again (en-large and ja-accessibility5, 168 keys, all `recorded`; `$W/probe/out-phone`; `$W/cost/stage-breakdown.py`). Its taller pages cost 2.92 times their 19-18 time at the median, as 19-26 measured (2.91), so the timers changed nothing. Median seconds per stage:

| Stage | Screen height (50 keys) | Taller than the screen (118 keys) |
| --- | ---: | ---: |
| Settle at native size before the freeze (`freezeAtNativeSize`, first `settleRead`) | | 0.974 |
| Settle again with the viewport frozen (the freeze check, second `settleRead`) | | 0.870 |
| Resize and one sample | | 0.119 |
| The picture's own settle | 0.972 | 1.056 |
| Slicing above the render limit (mean, the pages that need it) | | 0.474 |
| Whole picture | 1.11 | 3.79 |

The fixed cost is the two full settles at native size before the window grows: 1.84 s at the median, about half of a tall picture. The picture's own settle costs what a screen-height one does, and the user step, fitting, encoding and disposal add almost nothing. No defect is involved: the first settle makes the page still before its viewport is frozen, and the second shows that freezing changed nothing (19-30's tall path; 19-26's freeze rule, 「改用靜止判斷的規則」).

Projected shard minutes for the largest shard (264 pictures) under each change to those settles (`$W/cost/options.py`; the iPhone measured per key, the iPad modelled with the iPhone's tall ratio and its own share of tall coordinates):

| Tall path | iPhone shard | iPad shard |
| --- | ---: | ---: |
| As committed | 35.7 | 34.1 |
| The freeze check by one read instead of a second settle | 31.3 | 31.3 |
| No freeze check at all | 30.6 | 30.9 |
| Neither native settle | 25.4 | 27.6 |

Only a tall path without both native settles brings a shard under 30 minutes, which would need a new way to keep the freeze sound. Removing the freeze check alone does not.

### Owner decision: the target (2026-11-28)

Asked in Taiwanese Mandarin with the measured cause and three ways on (a 40-minute target, a new tall path without the two native settles, a finer unit): the owner chose 「目標改成 40 分鐘（建議）」. The rule the 30 came from stands: the target is the shortest a shard can be, one process. At the committed heights one process is about 36 minutes, so the target is 40; the capture is unchanged, and run A's measurement corrects the table.

Applied (one commit):

- `snapshot_shards.py` `TARGET_MINUTES` 40 on either device, with the owner's words, and its docstring.
- `snapshot-cost.json` becomes the full-height model of `$W/modelled-cost.json` (`source: model`, `runId` 43681082788 kept for the measured part and the worker count): iPhone 5.529 and iPad 5.184 seconds per picture. A new target alone would not do: on the device-height table two processes estimate about 37 minutes, under 40, so the planner would have joined them into shards of about an hour at full height.
- `snapshot-shards.json` planned again: still 72 single-process shards with the same runs, iPhone 35.4 to 35.6 estimated minutes (timeout 72), iPad 33.9 to 34.1 (timeout 69), every one within `min(timeoutMinutes - 5, 40)`; the jobs' own limit is 150 minutes.
- `test_snapshot_shards.py` and `README.md` say the same.

Deviations from the plan, by this decision: the must-have "the committed shard plan is kept only when the projected cost fits ... otherwise the work stops for a hosted measurement before any hosted candidate run" and Task 2's acceptance check that `snapshot-cost.json` and `snapshot-shards.json` are unchanged since `START` no longer hold. The owner chose to run run A on the modelled plan and to correct the table from run A's measurement (`snapshot_measure.py`), not to measure first. Task 2's verify reads its `over` line against a 30-minute bound and the plan's projected table (2.89, 36 shards over); under the owner's target the committed plan has 0 shards over.

## Run A

Pre-push checks (Task 3 step 1), over the 115 commits from `git merge-base HEAD origin/develop` (`908194a5c`) to `b71acbd93`: every signature `G`; every author and committer offset `+0800`; author and committer addresses the same as `git config user.email`; the added-line count for `/Users/` is 8, all of them the bare string `/Users/` inside the plans' own check commands (19-18, 19-20, 19-27, 19-29 and 19-30 plans and the 19-20 summary: `grep -c '/Users/' ...`), with no home directory named (`grep -oE "/Users/[A-Za-z0-9._-]*"` finds only `/Users/`), so no path or identifier would go public (orchestrator decision; nothing rewritten). The remote held `claude/phase19-deferred-0c4fb6` up to `497e222ac`, `develop` and `main`; `fix/snapshot-scenarios` no longer exists there, so no choice needed a force push.

The owner's answer (2026-11-28), to the plan's question asked in Taiwanese Mandarin with the commit count, the head commit and the remote branches: 「推到現有分支並跑 run A（建議）」, the option "推到 claude/phase19-deferred-0c4fb6（快轉，不強制推送），推送後對 b71acbd93 執行一次完整的候選錄製 run A".

- Push: `git push origin HEAD:refs/heads/claude/phase19-deferred-0c4fb6`, a fast-forward `497e222ac..b71acbd93` (13 commits), no force.
- Run A: `gh workflow run snapshot-gate.yml --ref claude/phase19-deferred-0c4fb6 -f mode=candidate`, run 46152492425, `workflow_dispatch`, `headSha` `b71acbd93ebe643284453908c01c076d354f67eb` (the pushed `HEAD`). Nothing else is pushed to that branch until 19-28's run B has started.

### The run (2026-11-28 14:01 to 2026-11-29 04:58 UTC)

Conclusion `failure`: "Snapshot gate failed: aggregate exit 1, native policy failure." Nothing was cancelled or re-run by hand. GitHub ran 4 to 5 macOS jobs at a time, so the 72 shards and their retries took about 15 hours.

- Shards: all 72 brought results back. 12 were retried by the gate (s06, s10, s13, s15, s19, s22, s42, s45, s48, s51, s52, s59); s45 needed `retry2`, and `retry3` had nothing to run. Every shard's final class is `none`. The first-round losses were the runners', not the budgets': six jobs ended "The operation was canceled." 8 to 47 minutes into a 68- to 72-minute step (s42 after 8 minutes of 69), and s22's runner "lost communication with the server".
- Native policy, iPhone (job failure, exit 65): `testColdEntryAtAX1` "Test crashed with signal term." in its first launch; xcodebuild restarted ("Restarting after unexpected exit, crash, or test timeout"), and the other 9 tests passed. For 19-28, not re-run.
- Native policy, iPad (job failure, exit 65): `testColdEntryAtAX3` failed, "Failed to get matching snapshots: Timed out while evaluating UI query." (339 s); the other 9 passed. For 19-28, not re-run.
- Counts per status (the aggregate, each coordinate's final attempt): recorded 18,878, notApplicable 360, timeout 49, error 9. Flake log: 44 coordinates recorded only on their second picture attempt, all `settle-timeout:pixels` on the first.
- The 58 that ended unrecorded: 49 `timeout`, every one `settle-timeout:pixels` in `reader-controls` or `reader-slider-scrub` (the box is the reader's bottom bar or slider, for example `0,310,912x110` in iPhone landscape, `405,810,15x79` in iPhone portrait, `811,1100,23x110` in iPad portrait), the states 19-26 listed as moot at screen height; 9 `error`, all `render-server:readChanged(sliceIndex: 13)` (iPad landscape) or `(sliceIndex: 5)` (iPad portrait) in `favorites-grid` and `downloads-grid` at accessibility5, a slice of a tall page reading differently between two reads.
- `page-height` failures: none (0 lines in every attempt's results and in the aggregate).

### Assembling (deviations)

1. Step 4's `gh run download <id> --dir ...` downloads every artifact, but `assemble` takes picture artifacts only (its docstring and the README download with `--pattern 'pictures-*'`), and failed on `native-policy-ipad`. Rather than download 7.2 GB again, the 88 other artifacts were moved to `$W/run-A/other` (orchestrator decision).
2. `assemble` then refused the set: 55 expected coordinates were not recorded, and neither `assemble` nor `snapshot_variation.py pairs` can take a run that misses any. The plan's "Run A exists, is complete and comparable" could not hold. Asked in Taiwanese Mandarin with the 58 coordinates and their two causes, the owner chose 「把沒錄到的列成一類（建議）」: "在本機替 assemble 和 pairs 加一個明確選項（預設仍嚴格，先寫測試）：沒錄到的畫面逐一列成「未錄製」一類，不當成失敗，也不藏起來。Run A 照現況成立，run B 只比對兩邊都錄到的畫面，19-28 把未錄製的畫面也當成一種不穩定原因來分類。只在本機 commit，不推送，不用再跑雲端。"
3. `5afbf0514` (local, not pushed; run B still runs on `b71acbd93`, the tools run only here): `assemble --unrecorded` lists an expected coordinate whose latest line ended as `timeout` or `error` in `SET/unrecorded.json` (`artifact`, `status`, `reason`) instead of failing; a coordinate with no line at all still fails; `plan` and `push` refuse such a set, so it never becomes a baseline. `snapshot_variation.py` reads each side's unrecorded keys (a set's file, or a local run's `timeout` and `error` lines), writes them to `unrecorded.json` beside the pairs, fails only on a key one side lacks without listing it, and `report` lists them by scenario with their reasons. Tests first; 534 Python tests pass.

`assemble --unrecorded` assembled **18,881 pictures, 55 coordinates unrecorded** (48 `timeout`, 7 `error`), `$W/run-A/set` (5.9 GB). The set holds 3 more pictures than the aggregate's recorded count: `reader-slider-scrub__en__xSmall__landscape__iphone__dark` (s06), `downloads-grid__zh-Hant__accessibility5__landscape__ipad__light` and `favorites-grid__zh-Hant__accessibility5__landscape__ipad__dark` (s52) were recorded by the shard's first attempt and ended `timeout` or `error` in its retry; `assemble` takes the latest attempt that recorded a key, as for every set. Download: 7.2 GB (pictures 6.3 GB, the rest 0.9 GB).

### Cost check (step 5)

From every attempt's `shard.json` (`$W/run-A/cost.txt`): iPhone 41 attempts, wall minutes median 40.2 (27.4 to 62.0 for complete attempts) against a planned estimate of 35.6; iPad 43 attempts, median 42.3 (up to 64.8) against 34.1. 15 attempts had an invocation stopped by the budget and finished their classes in the re-run pass: s01, s04, s07, s10 (attempt 2), s13 (attempt 2), s22 (attempt 2), s28, s34, s52, s55, s58, s60, s61, s64, s70, at 47.4 to 64.8 minutes; none ran past its limit less 5 minutes without the budget stopping it. Each timed-out picture spent its full settle before it was given up (44 to 140 s per picture in the flake log), on top of the tall pages' two native settles.

The plan says to stop here: the cost table needs a hosted measurement. Orchestrator decision: run A is that measurement, and the owner's decision of 2026-11-28 already says to correct the table from it. Run B must run the same commit (`b71acbd93`), so the table is corrected after run B has started, not before; run B is expected to stop at the budget in about the same shards, which the re-run pass absorbs as it did here. No result was lost to the budget in run A (no shard ended `timeout` at shard level).

## Run B

19-28 starts on `5554ce1ab` (`START`). The owner's answer (2026-11-29), to the plan's Task 1 question asked in Taiwanese Mandarin with run A's ID, commit, duration (about 15 hours), assembled count and native policy results: 「同意跑 run B（建議）」, the option "確認遠端分支仍是 b71acbd93 後，對 claude/phase19-deferred-0c4fb6 觸發一次完整的候選錄製 run B，不推送、不取消、不重跑。"

- Remote head before the dispatch: `git ls-remote origin refs/heads/claude/phase19-deferred-0c4fb6` gave `b71acbd93ebe643284453908c01c076d354f67eb`, run A's commit; nothing was pushed between the runs.
- Run B: `gh workflow run snapshot-gate.yml --ref claude/phase19-deferred-0c4fb6 -f mode=candidate` at 2026-11-29 06:31:57 UTC, run 46233897815, `workflow_dispatch`, `headSha` `b71acbd93ebe643284453908c01c076d354f67eb`, equal to run A's.

### The run (2026-11-29 06:32 to 21:30 UTC)

Run conclusion `cancelled`, the aggregate "Snapshot gate failed: aggregate exit 1, native policy success." Nothing was cancelled or re-run by hand. GitHub cancelled 6 `shard` jobs and `retry s13` mid-step, as in run A's losses; why the run-level conclusion reads `cancelled` here and `failure` in run A, which had cancelled jobs too, is not known.

- Native policy, iPhone: `success`, all 10 tests. Native policy, iPad: `success`, all 10 tests. Run A's two failures (`testColdEntryAtAX1` on the iPhone, `testColdEntryAtAX3` on the iPad) did not recur; neither reproduced locally either (3 of 3 passes each on iOS 27.2, `$W/policy/notes.md`).
- Shards: 72; retried s07, s13, s16, s17, s25, s44, s55, s56, s61, s67; s07 and s13 needed `retry2` and ended in `retry3`.
- Counts per status (the aggregate): recorded 18,868, notApplicable 360, timeout 40, error 6, and 22 `missing-result` (s07 4, s13 18: Watched classes the shard's third attempt left unfinished at its budget). Flake log: 40 coordinates recorded only on a second picture attempt.
- Unrecorded with a line: 40 `settle-timeout:pixels` in `reader-controls` (21) and `reader-slider-scrub` (19), and 6 `render-server:readChanged` (3 `favorites-grid`, the rest in the iPad accessibility5 grids), the same two causes as run A.
- `page-height` failures: none.

**A gate defect (not fixed; work paused by the owner).** `retry3` runs `run-shard.sh --attempt 4` (`snapshot-gate.yml`, the fourth attempt the workflow's header describes), but `run-shard.sh` accepts only `--attempt 1|2|3` and printed its usage and exited 2 in 21 and 35 seconds on both shards. The fourth attempt has never run; run A needed none. So s07 and s13 kept their third attempt's results, and the 22 coordinates that attempt did not reach have no result line at all.

**Assembling.** Downloaded with `--pattern 'pictures-*'` (6.5 GB, 83 artifacts) and the shard, retry and policy artifacts separately (126 MB). `assemble --unrecorded` fails on the 22 `missing-result` coordinates (no line in any attempt, which 19-27's option rightly does not list as unrecorded), for example `watched-list__zh-Hans__accessibility5__landscape__iphone__dark`; no set was written. Run B is therefore not yet comparable with run A over the whole matrix.

**Cost check.** From every attempt's `shard.json` (`$W/run-B/cost.txt`): iPhone 43 attempts, wall minutes median 39.8 (planned 35.6), up to 67.2; iPad 40 attempts, median 43.6 (planned 33.9), up to 64.1. 18 attempts were stopped by the budget (s01, s04, s07 twice, s10, s13 attempt 3, s16, s22, s25, s28, s31, s44, s55 twice, s61, s64, s67, s70); s07 and s13 lost classes to it, unlike run A.

Paused here by the owner (2026-11-29: "pause and commit when B finished"); Task 1's assembled set, Task 2 and Task 3 wait.
