---
phase: 19-visual-regression-marketing-export
plan: "50"
subsystem: ui-tests-workflow
tags: [ui-tests, hosted-runner, shards, simulator, v-11, diagnostics]

requires:
  - phase: 19-46
    provides: "the recorded hosted runs and their diagnosis (R1 to R4)"
  - phase: 19-49
    provides: "the Detail loading stage"
provides:
  - "the iPhone leg as three shards on three runners, balanced by recorded class times"
  - "the busiest processes in runner.log, a simulator that is waited for and quieted before the first test"
  - "terminate latency and lifecycle rerun counts in the job summary and the artifacts"
  - "the CoreSimulator logs, crash and spin reports and a spindump of a lost simulator or runner"
affects: [19-46]

actuals:
  tasks: 3
  commits: 1

key-files:
  created:
    - Scripts/ui-tests/shards.py
    - Scripts/ui-tests/class-durations.json
    - Scripts/ui-tests/terminate_latency.py
    - Scripts/ui-tests/quiet-simulator.sh
    - Scripts/ui-tests/quiet-services.json
  modified:
    - .github/workflows/ui-tests.yml
    - Scripts/ui-tests/report.py
    - actions-tool/tests/test_workflows.py

key-decisions:
  - "The S1 lifecycle rerun is unchanged: the same class, at most 3 tests, one extra attempt, never after a lost-simulator retry. No retry flag, no raised limit."
  - "The run step's limit is lowered from 275 to 180 minutes: a shard is about a third of the old iPhone leg."
  - "Services are switched off only through launchctl run by simctl spawn, never by editing the simulator's files, and only four, each with its measurement."
  - "Scripts/visual/hosted-simulator.sh is not edited: the quieting is its own script, run after `create`."

requirements-completed: []
status: partial
---

# 19-50 summary: stabilizing the nightly UI tests on the hosted runner

## R1: what changed in `ui-tests.yml`

- **(d) Shards.** The iPhone leg is `iphone 1 of 3` to `iphone 3 of 3`, each on its own runner, each set up the same way
  (one job definition, a matrix of four entries). `Scripts/ui-tests/shards.py` finds the plan's test classes in the sources
  (every `XCTestCase` of `EhPandaUITests` minus the plan's `skippedTests`), weighs each by the seconds the three recorded
  iPhone legs spent in it (`class-durations.json`; a class with no record weighs the median), and places them heaviest first
  onto the lightest shard: 42, 43 and 43 minutes of recorded test time, against 97 to 150 minutes on one runner (the
  classes add up to 128). A shard runs its classes with `-only-testing:EhPandaUITests/<Class>` in its first attempt and in
  the retry of a lost one; the lifecycle rerun names single tests. `report.py --shard-classes` accounts for a shard's own
  skips and names (a name of another shard's class is not "a name that matches nothing") and fails a class of the shard that
  ran nothing. The build job runs `shards.py check` (whole, disjoint, no stale record) and puts the table in its summary.
  The iPad leg is one runner. The step limit is 180 minutes (it was 275 for the one iPhone runner); the job stays at 360.
- **(a) Busiest processes.** `runner.log` lines end with `busiest <name> <cpu>% ...`, the three processes with the most CPU
  from the second sample of `top -l 2 -n 3 -o cpu`, read together with the idle share.
- **(b) Boot.** `hosted-simulator.sh create` boots the device and waits with `bootstatus -b`; the new step
  `Wait for the simulator's boot and quiet its services` waits with `bootstatus -b` again (an event, returning at once
  when the boot is over) before the first test and logs how long it waited. This step relies on `create` having booted
  the device, as it does today, and on nothing it writes: `hosted-simulator.sh` is not changed by this plan (its own
  settle sleep after `bootstatus` is still there; it belongs to the screenshot setup).
- **(c) Quieted services.** `Scripts/ui-tests/quiet-simulator.sh` runs `launchctl disable` and `launchctl bootout`
  through `simctl spawn` for the four services of `quiet-services.json`: `com.apple.chronod` (widgets), 
  `com.apple.PosterBoard` (lock screen posters), `com.apple.familycircled` (Family) and `com.apple.healthappd` (Health).
  Each entry says what in the recorded runner logs put it there. In the five hosted legs recorded, 67 to 132 of the 165 to
  348 app and extension exits the simulator reported were widget or poster extensions; NewsToday2, WidgetRenderer,
  ShortcutsWidgetE and NewsTag are among the three largest processes in 30 readings, PosterBoard 324 MB in the first
  reading of the leg that lost its simulator, Family 311 to 339 MB, healthappd in 9. Measured here on two fresh iPhone Air
  simulators booted together, one quieted right after `bootstatus -b`: five minutes after boot 414 CPU seconds over 172
  processes against 362 over 165 (12.6% less); the four services' own processes had used 32 CPU seconds. Not switchable
  by a launchd job, so left on: the Spotlight and Calendar apps (the two largest in 54 and 43 readings), which the system
  starts for itself. The services the app, Safari, Settings, the share sheet, the keyboard and the accessibility services
  use are not listed, and a test pins that none is. A service that does not switch off is a log line, not a failure.
  The local runs of `DeepLinkSchemeUITests` and the accessibility test in 19-49 ran on simulators quieted this way.
- **(e) A lost simulator.** The run step writes `lost=true` when a failed attempt's log says the runner restarted,
  the device was not booted or the session was unknown (or when the simulator-loss retry applied), and the step `Collect
  the logs of a lost simulator` then copies `CoreSimulator.log`, the lost device's log folder, the last 8 hours' crash and
  spin reports and a `spindump` of the runner into `lost/`, uploaded with the other logs.
- **(f) Terminate latency.** `terminate_latency.py` reads xcodebuild's own lines (`t = 79.47s Terminate app.ehpanda:28921`
  to the next line with a clock; an `error: ... Failed to terminate` between them marks it failed). On the recorded iPad
  logs of 47717628573 it finds 58 terminations, median 2.2 s, the failed one at 71.8 s, and counts the one lifecycle rerun.
  The job summary gets that account, and `terminate-latency.json` goes to the artifacts, so the S1 reruns a run used are
  counted and visible.

## R3: render load of the iPad tests

None qualifies. The test that failed to terminate, `testColdEntryAtLarge`, turns nothing: it launches, reads the title and
terminates for each root. The tests that rotate or change sizes say so in their names and assert exactly that:
`testPadHomeKeepsSinglePaneAcrossRotationAndTextSizes`, `testWideSlideshowReveals...AcrossRotation`,
`testSearchKeeps...ThroughSizesAndTurns`, `testSettingMarks...SurviveSizesAndTurns`, `testDialogAndMenuStay...ThroughTurns`
(a dialog and a menu must stay anchored upright, turned and upright again), `testReaderToolbarKeepsPriorityAtEveryWidth`
(the returning turn repeats a width, but the test's own comment names "upright again" as the thing checked) and the
reading orientation tests. Removing a turn would remove a stated assertion, so none is removed.

## R4

Not part of this plan: it is a merge of develop to `main`, which carries the workflow that runs on schedule.

## Verification

| Check | Result |
|-------|--------|
| `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'` | 115 tests OK (22 before this plan) |
| `python3 -m unittest actions-tool.tests.test_workflows` | 164 tests OK, six new for this plan |
| `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` | 473 tests OK, `hosted-simulator.sh` untouched |
| `quiet-simulator.sh` on the iPhone and iPad simulators | the four services switched off, 0 left on |
| `shards.py check --shards 3` | exit 0 |
| the added lines | no `makeKey`, `RunLoop`, `.windows`, retry flag or raised limit; `sleep` only in the limit watchdog of `quiet-simulator.sh` |

## What only a hosted run can prove

All of this is written and tested against fakes and recorded logs; none of it has run on a hosted runner.

- That `launchctl disable` and `bootout` through `simctl spawn` work on the hosted image's simulator as they did locally
  (iOS 27.2, same runtime build), and that the tests are as green on a quieted simulator.
- That three shards on three runners stop the CPU starvation, the lost simulator and the lost runner, and that each shard
  stays well inside its 180 minutes. The recorded numbers are test times; setup and the build are extra.
- That the unchanged run step, the report with `--shard-classes`, the `lost` output, the new steps and the job summary
  behave on GitHub as the workflow tests say.
- What `busiest` shows during a leg, and whether a simulator is lost again and what the collected logs say.

## Deviations

- The plan listed `Scripts/visual/hosted-simulator.sh` as a file to change. It is not changed (another branch changes it);
  the quieting is `Scripts/ui-tests/quiet-simulator.sh`, so there is a dependency to note when the branches meet: both
  call `simctl bootstatus -b`, and this one needs only that `create` left the device booted.
- Task 3 asked for the iPad tests' unneeded turns to be removed "only if a specific test" has them: none does.

## Self-Check: PARTIAL

The commit is signed with a +08:00 date. V-11 is not green: it needs the hosted run above.
