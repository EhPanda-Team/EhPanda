# Screenshot harness

This directory holds the tooling for EhPanda's screenshots, in three parts:

| Part | What it does | Where |
|---|---|---|
| Snapshot check (Phase 19) | Draws the app's own screens in process and compares them with one approved baseline, on every pull request and release | "Snapshot matrix", "Snapshot gate", "Baseline", "Report", "Candidates and approval" |
| Rendering and capture harness (Phase 17) | The rendering pin, real marketing fixtures, capture launches and the Release isolation scan | "Selected UITests", "Release isolation", "Rendering environment" and the sections after it |
| Daily live check (Phase 19) | Runs the app's parsers on the live pages once a day | "Daily live check" |

Preview review by an agent is a separate aid and never an acceptance: see `preview-review.md`.

# Test plans and CI

`FeatureTests` runs the package tests and the app-hosted tests that need no capture coordinate. Among the latter is
the `HostedViewTests` target: every test that lays a view out in a window lives there, because a window belongs to
a scene and only a process inside the app has one (the `no_sceneless_window` lint rule). `UITests` runs the
UI tests; it skips the capture-only suites (`CaptureIsolationUITests`, `MarketingCaptureUITests`), whose inputs a
plain run does not have. `UITests-iPad` selects the cases only an iPad runs and sets `EHPANDA_IPAD_UI_TESTS`, which
one of their classes waits for. `VisualTests` holds the app-hosted `VisualSnapshotTests` target's feasibility and
geometry probes (`FullContentFeasibilityTests`, `GeometryTests`), driven by the native scripts below.
`SnapshotMatrix` is the snapshot matrix (next section). `LiveCheck` is the daily live check's test target;
`FeatureTests` runs that target's offline tests (`LiveCheckOfflineTests`) as well, and skips its classes that wait
for the opt-in. No assertion is disabled in any of them.

CI workflows:

| Workflow | Runs | When |
|---|---|---|
| `test.yml` | `FeatureTests` without command-line exclusions | push, dispatch |
| `lint.yml` | the tests of every script directory (found, not listed) and the cookie-logging audit; then a clean build of every test plan's targets and SwiftLint over every module: a compiler warning or error, or a lint violation of any severity, fails it, except a warning located inside a third-party package (`Scripts/lint/lint_check.py`) | push, dispatch (as `test.yml`) |
| `ui-tests.yml` | the UI tests: `UITests` on the iPhone and `UITests-iPad` on the iPad. It reports and blocks nothing; its summary lists retried tests and fails on a skip nobody accounted for (`Scripts/ui-tests/report.py`) | nightly, dispatch, push to `ci/ui-tests` |
| `snapshot-gate.yml` | the screenshot check, below | pull requests, manual dispatches and dependency updates (`dependencies.yml`); the release workflows do not call it for 3.0 (owner decision) |
| `live-check.yml` | the daily live check | daily, dispatch, push to `ci/live-check` |

Phase 17's manually dispatched capture workflow and its per-coordinate regression flow are gone: the snapshot matrix
and the gate replaced them.

# Snapshot matrix

The matrix draws each scenario's real view, with its real reducer and the app's preview dependencies, inside the
app-hosted test's real key window (Path B, "in-process"). The test waits until the window has been unchanged for
500 ms, draws it with `window.drawHierarchy(afterScreenUpdates: true)` and compares the image with
swift-snapshot-testing's `.image` strategy. Content is the synthetic public fixture set (`PublicVisualFixtures`,
`FixtureArtwork`): no real gallery, title or account detail.

- **Inventory.** `AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json` (schema 2) lists every scenario and
  its not-applicable rules, each with a reason. `python3 Scripts/visual/snapshot_matrix.py --totals` prints the
  current totals: 134 scenarios, 19,296 coordinates, 360 not applicable (five by-design rules, 72 each), 18,936
  expected pictures. `ScenarioInventoryTests` fails on any inventory ID without a factory.
  What a process cannot draw is listed under `notCaptured`: the keyboard, live web content, the share sheet and the
  file importer.
- **Coordinates.** Six languages (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) times three text sizes (`xSmall`,
  `large`, `accessibility5`) make the **18 configurations** of `AppPackage/Tests/SnapshotMatrix.xctestplan`, named
  `<locale>-<size>`, for example `en-large`. A configuration carries the language and size for its process. Inside
  the process each scenario is drawn in portrait and landscape and in light and dark, on iPhone Air and on iPad Pro
  11-inch (M5): 144 pictures per scenario. iPadOS refuses an in-process turn, so an iPad process captures one
  orientation, and the device is turned first with `VisualCaptureOrientationUITests`.
- **Per-view snapshot files.** Each view declares its states in its own
  `AppPackage/Tests/VisualSnapshotTests/Snapshots/<View>ViewSnapshot.swift`, an `enum` that conforms to the test-only
  `SnapshotProvider` protocol (shaped like `PreviewProvider`; previews stay `#Preview`). A `SnapshotState` holds the
  scenario ID (unchanged, so keys and baseline paths do not change), its `heights` (`PageHeights`) and the
  `ScenarioFactory` that builds the real view, signs in, loads artwork and performs its steps. The steps are of two
  kinds, each marked by its argument label: `still:` for a step that only lets the page finish and hold still (it
  stops a spinner or a caret's blink, or waits for a keyboard, an alert or a glass shadow the state brought up) and
  `interact:` for a step that operates the page (a tap, a menu or confirmation dialog opened, scrolling, typing).
  Swift has no type discovery, so `ScenarioCatalog.providers` lists the providers, and `ScenarioInventoryTests` fails until that list and
  `scenarios.json` agree. Nothing here reaches Release.
- **Tall window and check.** After the turn, each picture is taken in the key window resized to the scene's width and
  the committed height of its coordinate (`PageHeights`: one value per device, orientation and text size, the tallest
  of the six languages and both themes; `.screen` keeps the device height for a page that never scrolls or fits; `.viewport(reason:)` keeps it, without the `page-height` check, for a page the owner exempted from the full-page rule, with their words as the reason). The
  height is fixed in the source and never measured or changed during a run. The window keeps the viewport's status
  bar (a companion window), safe area and size classes, and the viewport sampling is frozen and verified against the
  native read; a picture above 8191 device pixels is composed from native-size reads. In candidate mode a page whose scroll content
  needs more fails as `page-height: needs <n> pt, committed <m> pt` and keeps its picture, and that failure is not
  retried; when the scroll view that sets the need avoids a keyboard that is up, the reason ends `, cannot-cover:keyboard`
  (a classification: no height covers such a page, and the picture is kept); when a popover's source lies outside the
  scene's bounds (which stay at the screen's size while the window is taller, so UIKit draws no arrow for it), the
  reason ends `, cannot-cover:popover` (`page-height: needs <n> pt, committed <m> pt, cannot-cover:popover`, also when
  the need is not above the committed height), after `, cannot-cover:keyboard` where both hold. Compare mode compares the pictures only and runs no `page-height` check (owner decision in 19-26: the check helps decide a baseline and is no gate). A page shorter than the
  screen keeps the screen height. The order of a tall picture is: host, `still` (at screen size), native settle, freeze and verify, grow,
  `interact` (in the grown window, so a popover anchors on its control), settle, capture, check. On the screen-sized
  path `still` and `interact` run back to back, still first.
- **Comparison.** Strict and never recording: pictures are 1x, precision 0.9999, perceptual precision 1, applied
  everywhere (`HostedWindowCapture`). A picture that differs or times out is captured and compared once more
  before it counts as failed; every such retry goes into the flake log. Recording happens only in an explicit
  candidate run.
- **Results.** Each run writes `results.jsonl`, one line per coordinate with its status (`passed`, `recorded`,
  `changed`, `missing-baseline`, `timeout`, `error` or `notApplicable`), attempts, seconds and flake flag. The key
  is `scenario__locale__size__orientation__family__theme`. A line whose attempt failed has a reason: the last
  attempt's, then the first attempt's (`attempt 1: …`, kept on a picture that passed on the retry too), then which
  of its test's pictures it was (`picture 1 of 2`). A user step's own reason names the check it failed and ends with
  `waited=<s>s turned=<s>s polls=<n> [stall=<s>s/<kind>] process=<s>s`: how long the attempt waited, how long the
  process's main run loop turned meanwhile, how many times it looked, the longest stretch in which the main thread did
  not come back (`blocked`: held while the process ran; `frozen`: the process itself was not run), and how long the
  test process had run. The aggregate summary shows the reason beside an infrastructure error and in the flake log.
- **Step waits.** A user step waits for a real condition, and its allowance is counted in time the main run loop
  turned, not on the wall clock: a stretch without a turn counts for at most one second, and no step waits more than
  120 s of wall clock (`StepBudget`). A hosted runner stopped the main thread for 15 to 172 s inside such waits (run
  43621303643), and a wall-clock deadline ran out before the step could look again.
- **Stalls.** Each matrix process writes every stretch of more than 2 s in which its main thread did not turn, with the
  coordinate it was capturing and the main thread's stack sampled by a watchdog thread during it, to
  `logs/main-thread-<pid>.log`, and the call stack of every text field or view that ended editing. Beside each
  invocation's xcodebuild log, `run-shard.sh` writes `<log>-host.log`: the runner's load, memory, paging and busiest
  processes every 10 s.
- **Pins.** Rendering follows `regression-environment.json` (below). On a Mac or runner that does not match it the
  run records `drift` and captures nothing.

# Snapshot gate

`.github/workflows/snapshot-gate.yml` is the full screenshot check. One build-for-testing job feeds the shards of
`snapshot-shards.json`: planned as 20 shards (owner decision), re-planned from the hosted runs' measured costs
(run 42577585956) to 27 of up to 84 estimated minutes, and cut again after run 43298876957, where the runner cut 13 of
those 27 jobs at random times ("The operation was canceled", 18 to 93 minutes in; 3 of their 13 retries went the same
way): a cut shard is run again from its start, so shards are now as short as the cost table allows. There are **72**:
36 iPhone shards (one configuration in one orientation, about 36 estimated minutes, step limit 72) and 36 iPad shards
(one configuration in one orientation, about 34 estimated minutes, step limit 69), at the committed full-page heights.
The targets are in `snapshot_shards.py` (`TARGET_MINUTES`: 40 on either device, owner decision 2026-11-28, where 30
admitted one process at the device height); a shard cannot be shorter than its fixed cost (11.3 minutes) plus one
process, and more, shorter shards cost more shard-minutes in total. Until a hosted run measures the full-height cost,
`snapshot-cost.json` is a model (`source: model`): run 43681082788's measured seconds per picture scaled by the local
timing at the committed heights (19-27). An iPhone shard of one
orientation sets `EHPANDA_SNAPSHOT_ORIENTATIONS` for the matrix process, which turns the iPhone itself; an iPad
process is turned beforehand. The shard plan is deterministic and balanced by cost:
`python3 Scripts/visual/snapshot_shards.py --check` fails when it is stale.

**One simulator per shard.** Every invocation captures on the shard's one prepared simulator, one test class after
another, with XCTest's parallel testing off: the plan's worker count is 1 (the owner's decision of 2026-11-15, for
the gate's capture runs only; every other test stays parallel). The gate used to give each shard two
parallel-testing clones, which the hosted runner could not carry. In run 43670819839 (ten shards, two clones) the
runner's load average was 320 or more when the tests began and reached 570 to 1,000, the second clone ran under a
quarter of the tests in 9 of 10 shards, the app's main thread stood still for about 7,400 s in all, two jobs were
cancelled and three tests ran out of their time allowance. Run 43681082788 captured the same ten shards on one
simulator each: every shard passed at its first attempt, the main thread stood still for 835 s, and the shards took
216 runner minutes instead of 379. The cost table (`snapshot-cost.json`) holds the one-simulator figures: 2.85 s per
iPhone picture and 3.2 s per iPad picture.

Each shard is `run-shard.sh` on its own macOS job. In order, it checks the rendering pin, fetches and verifies its
baseline slices (compare mode), makes the pinned simulator with `hosted-simulator.sh`, runs the shard's invocations
and re-runs once the classes a crash or the budget left without results. Jobs:

- **`checks`** tests the gate's scripts, checks the shard plan and decides the mode.
- **`build`** builds the `SnapshotMatrix` and `UITests` products once.
- **shards** `s01` to `s72`, with `fail-fast` off and `continue-on-error`: one shard never cancels another.
- **`triage`** lists the shards with a shard-level infrastructure error: a crash, a timeout, a lost runner or missing
  results. One picture's `timeout` or `error` is reported, never retried at shard level, and a picture change never
  triggers a retry.
- **`retry`** runs exactly those shards once more in the same run (attempt 2).
- **`triage2`** lists, after `retry`, the shards whose latest artifact is still a shard-level error
  (`snapshot_aggregate.py --triage --attempt 3`): a retry that failed, one that left no `shard.json`, and one that was
  cut with no artifact at all. **`retry2`** runs exactly those again (attempt 3, artifacts `retry2-<shard>`).
  **`triage3`** and **`retry3`** do the same once more (`--attempt 4`, artifacts `retry3-<shard>`): four attempts in
  all. A shard still lost after the fourth is reported as an infrastructure error, never retried again.
- **`native-policy`** runs `NativeVisualPolicyUITests` on both devices (cold entry and live text-size changes,
  turns, toolbar priority, dialog and menu anchoring). These are transitions, which snapshots do not test.
- **`aggregate`** takes each shard's latest attempt, up to attempt 4 (a retry without `shard.json` keeps the latest
  earlier attempt that has one and is reported as `retry-lost`), requires a line for every expected coordinate (a missing one is an infrastructure
  error, never a pass), names the four failure classes (picture changes, infrastructure errors, drift, baseline
  mismatches) in the run summary, writes the report and is the run's verdict, together with `native-policy`.

A newer push to the same pull request cancels the superseded run; a release, dispatch or dependency run is never
cancelled. The release workflows (`deploy.yml`, including its AltStore PAL job, and `deploy-beta.yml`) do not call the gate or read its `aggregate` check for 3.0 (owner decision); restore by re-adding the `snapshot-gate` job and the `require-snapshot-gate.sh` step (see git history).

**Restricting a candidate run.** A `workflow_dispatch` of mode `candidate` takes an optional `shards` input,
comma-separated shard IDs of `snapshot-shards.json` (`s05,s19`; empty runs all). `checks` refuses an ID the plan does
not have and any restriction on a compare run (a partial run is never a verdict). The matrix, the triage rounds and the
aggregate (`--only`) then cover only those shards, the summary says "Restricted to N of 72 shards", and
`native-policy`, which belongs to no shard, is skipped. Shard IDs change when the plan is re-cut: use the IDs of the
committed plan (the 72-shard plan renumbered the 27 of run 43298876957; the one-simulator plan of 2026-11-15 kept the
iPhone IDs and swapped the iPad halves, so landscape is now `s37` to `s54` and portrait `s55` to `s72`).

**Another worker count.** A `workflow_dispatch` of mode `candidate` also takes an optional `workers` input: the
number of simulators each shard captures on, instead of the plan's one. With `2` or more, an invocation runs its
classes on that many parallel-testing clones, except an iPad landscape invocation (see iPad orientation below).
`checks` refuses anything but a positive whole number, and any named count on a compare run: such a run is a
measurement, and the plan, its estimates and its step limits stay those of one simulator. `shard.json` records the
count the shard ran on (`EHPANDA_SHARD_WORKERS`, read by `snapshot_shard.py`). The input ran the proof above
(`workers=1`, while the plan still said 2) and stays for measuring clones again, on another runner image for
instance.

**Modes.** Compare checks every picture against the approved baseline. Candidate records every picture and compares
nothing. Pull requests compare; a dispatch or a call chooses (compare by default); a push to `ci/snapshot-gate`
records a candidate while there is no `fingerprints.json` and compares once there is.

**Red until a baseline exists.** Compare mode needs
`AppPackage/Tests/VisualSnapshotTests/Baseline/fingerprints.json`. Until the owner approves the first baseline,
every compare run fails at once with "no approved baseline yet": pull requests, manual compare dispatches and dependency updates
alike. This is by design; releases no longer depend on it (owner decision).

**Status.** The gate is built and its scripts are tested. A green hosted run, the candidate run, the approved
baseline and the controlled regression (a one-point layout change that must turn the gate red on exactly the
changed coordinates, then green again) are **not done yet**: they are deferred items (owner decision; the
planning records are `19-10-SUMMARY.md`, `19-12`, `19-13` and `19-17-SUMMARY.md` in the phase directory). Neither
3.0 nor the AltStore PAL build can ship before a passing `aggregate` check exists.

**Hosted runner limits and cost.** GitHub's standard hosted runners run at most **5 macOS jobs at once** on the
Free, Pro and Team plans; more needs GitHub Enterprise (50) or a limit increase through GitHub support, and the
rest of the jobs queue. The plan sums to about 2,500 estimated shard-minutes (2,013 before run 43298876957's
re-plan), so the first pass is about 8.3 hours at 5 at a time before the build and the two native-policy jobs, about
9 to 9.5 hours with them (run 43298876957 took 7.5 hours for its first pass). Each retry round runs only the shards
still lost, so it is shorter, but it adds at least one shard's length: at the observed cut rate (about 0.8% a minute) a
run should need about 18 shards in round two (about 2 hours), 5 in round three (about 1 hour) and 1 or 2 in round four
(about 40 to 50 minutes), so 12 to 13 hours end to end (run 43298876957 took 11.2 hours for two rounds and ended with
three shards lost). A run with no cuts is unaffected: a round with nothing to run is skipped. It holds every macOS slot the account has for that
time: `test.yml`, `lint.yml`, the deploys and other gate runs queue behind it. This is accepted and written down
(19-RESEARCH Pitfall 9; T-19-21). Hosted runs of a public repository are not billed.

**iPad orientation.** `run-shard.sh` turns the device with `VisualCaptureOrientationUITests`. The
`hosted-simulator.sh settings` step runs before the turn and again after it:
- Before: it boots the device and waits for it to settle. A turn on a device that its own xcodebuild had just booted
  was lost before the capture.
- After: it sets the app accessibility runtime again, because the UI test run turns it off.

Parallel-testing clones always boot in portrait, so even on a run that names more workers an iPad landscape
invocation runs on the turned device itself, without clones.

# Local runs

`run-snapshot-local.sh` runs chosen matrix classes on the local simulator in one configuration and mode:

```sh
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> \
  --mode candidate --out DIR
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> \
  --mode compare --refs DIR --out DIR2
```

`--device` is `phone` or `pad` (the `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` simulators, found by
exact name; `--simulator NAME` names another, never a prefix match), `--orientation` selects one iPad orientation,
and `--workers N` runs the classes on N parallel-testing clones (the hosted check uses none). It waits for any
other `xcodebuild` first, and fails on a failed or empty run or on any changed, missing (compare), timeout or error
picture. Local results are advisory: only the pinned hosted runner
records and compares the baseline. `run-shard.sh` records `drift` and captures nothing unless the Mac matches the
pin. The fault switch `EHPANDA_SNAPSHOT_FAULT` is for the hosted proof on `ci/snapshot-gate` only and exists nowhere
else.

**Committed heights.** The heights of the tall window come from measurement, never by hand and never from the gate.
`--measure-heights` (instead of `--mode`) runs the chosen classes in the measuring mode: no picture is taken, and
each coordinate gets one line in `<out>/heights.jsonl` with the window height its page needs as `measured`, or
`cannot-cover`, `did-not-converge`, `error` or `notApplicable`. The page is hosted again at each taller height, in the
capture's order (a fresh hosting, `still` at screen size, the window grown, `interact`, settle, the need read), the
window's own height first and at most 12 taller hostings. `cannot-cover` covers a scroll view that keeps its height
while the window grows (`cannot-cover:<class>`), one that avoids a keyboard that is up (`cannot-cover:keyboard`,
found at the first hosting) and a popover whose source lies outside the scene's bounds (`cannot-cover:popover`, found
at the first taller hosting). The run fails on a missing or empty file or on an
`error` or `did-not-converge` line. Measuring runs over every language, both themes and both devices are turned into
heights in four steps:

```sh
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> --measure-heights --out DIR
python3 Scripts/visual/snapshot_heights.py propose --runs DIR... --out PROPOSAL.json
python3 Scripts/visual/snapshot_heights.py apply --proposal PROPOSAL.json [--only ID,ID]
git diff AppPackage/Tests/VisualSnapshotTests/Snapshots   # review, then commit
python3 Scripts/visual/snapshot_heights.py check-sources
```

`propose` takes, per scenario, device, orientation and text size, the tallest need over the six languages and both
themes, rounded up to whole points and never under the device height; it refuses a group with a missing coordinate and
lists `cannot-cover`, `did-not-converge` and `error` lines as findings, whose groups get no value. `apply` writes the
canonical layout into the `heights:` argument of each named state (and `import CoreGraphics` where a file commits
heights), and refuses a scenario whose twelve values are not all in the proposal. `check-sources` fails on a value
under the device height, a non-integer, a literal that is not the canonical layout, a duplicate ID or an ID set unlike
`scenarios.json`. When a view later outgrows its height, the gate fails with the needed value; raising it is a source
change that the next baseline approval covers.

# Baseline

The approved pictures live in a separate public repository, `EhPanda-Team/ehpanda-snapshot`, laid out as
`<family>/<locale>/<size>/<scenario>/<orientation>-<theme>.png`, one commit per device-and-language slice and an
approval commit that adds `baseline.json` and the tag `baseline-<n>`. The app repository pins the approved set in two
files under `AppPackage/Tests/VisualSnapshotTests/Baseline/`:

- `fingerprints.json` (schema 1): `repository`, `commit`, `tag`, `count` and `pictures: {key: SHA-256}`.
- `manifest.json`: the environment pins, tolerances (precision 0.9999, perceptual precision 1, scale 1), worker
  count and its measurement, cost table and inventory digests, every not-applicable coordinate with its reason, and
  the owner's approval record.

Runners keep nothing between runs, so each shard fetches only its slices at the pinned commit with
`snapshot_fetch.py` (a blobless, sparse, depth-1 clone), hashes every file and compares the set with the
fingerprints. A picture whose hash differs, a missing one and an unlisted file all fail the shard as
`baseline-mismatch`, naming the key; a baseline edited in the snapshot repository therefore never reaches a
comparison. Exit status: 0 match, 3 mismatch, 4 no approved baseline yet, 1 the fetch itself failed.

**Publishing.** `snapshot_publish.py` turns a candidate run's `pictures-*` downloads into an approved set and puts it
in a local clone of the snapshot repository. It never pushes; each push needs the owner's go-ahead.

```sh
gh run download RUN --repo EhPanda-Team/EhPanda --pattern 'pictures-*' --dir ARTIFACTS
python3 Scripts/visual/snapshot_publish.py assemble --artifacts ARTIFACTS --out SET
python3 Scripts/visual/snapshot_publish.py plan --set SET
python3 Scripts/visual/snapshot_publish.py push --set SET --repo CLONE --tag baseline-1 --approval APPROVAL.json
python3 Scripts/visual/snapshot_publish.py pin --set SET --repo CLONE --tag baseline-1 \
  --out AppPackage/Tests/VisualSnapshotTests/Baseline/fingerprints.json
```

`assemble` takes each coordinate's picture from the latest attempt that recorded it, checks it against its result
line and fails on any key outside the inventory or any expected coordinate without a picture. `plan` lists the 12
device-and-language commits and fails on one over 1.8 GB. `push` makes those commits and the approval commit with
`baseline.json` and the tag, dated `+08:00`, and prints the push commands. `pin` checks that the tagged commit holds
exactly the set and writes the pinned fingerprints. The snapshot repository's README is `snapshot-repo-README.md`.

**Status.** The repository and the two pinned files do not exist yet (the baseline was deferred, owner decision).

# Report

`snapshot_report.py` writes a static offline HTML page from the aggregate (`aggregate.json`): no stylesheet, script,
font or image leaves the report directory. It shows every failing coordinate with its baseline, actual and difference
side by side, grouped by the inventory's group and then by scenario, with filters for language, text size, device,
orientation and appearance, the not-applicable rules with their reasons and the flake log. A compare run's report is
the `snapshot-report` artifact (kept 7 days). `--packet` writes the owner's short review packet instead: one picture
per scenario (the `en-large` iPhone portrait light coordinate) plus every flagged key.

```sh
python3 Scripts/visual/snapshot_aggregate.py --results RESULTS --retry RETRY --out OUT
python3 Scripts/visual/snapshot_report.py --aggregate OUT/aggregate.json --pictures BASELINE_SLICE --out OUT/report
```

# Advisory report

`snapshot_advisory.py` answers one question for a change to the UI: which pictures does it alter. It exports the base commit and the head commit (`HEAD`) with `git archive`, captures the same slice of both trees on the same two simulators, compares the pictures key by key and writes an offline report. It never blocks anything, stores no picture between runs (no baseline, no approval, no fingerprint) and has no pull request trigger and no workflow: it runs on request, on the local Mac. Commit the change first: the head is the commit, and the report header records whether the working tree was dirty.

```sh
python3 Scripts/visual/snapshot_advisory.py --groups settings-pages --phone 'EhPanda iPhone Air' --pad 'EhPanda iPad Pro 11-inch (M5)' --out .capture/advisory/settings-pages
```

**What it compares.** The passes run in a fixed order: a warm-up capture of the head tree (the first selected scenario, once per device, discarded), then base, head and head again. The second head pass measures the noise floor: a key that differs between the two head passes, or whose line was flaky or needed a second attempt, is listed as noisy and never as changed. The comparison is the matrix's own (precision 0.9999, perceptual precision 1) and the tool adds no threshold, retry or skipped scenario of its own. Pairs with equal digests are never compared.

**The default slice.** For each selected scenario: iPhone and iPad at `en-large`, portrait, light, and one stress coordinate that stacks the risky settings, the iPhone at `de-accessibility5`, portrait, dark. A change that can reach any screen takes every scenario at this default (`--all`, 393 coordinates per side today); a change to one area takes the screen groups it touched.

- `--groups G[,G]` selects the scenarios of those groups of `scenarios.json` (`settings-pages`, `reader`, `front-page` and so on); an unknown group is refused with the list of known ones.
- `--scenarios IDS` selects scenarios by ID, and `--all` selects every scenario. Exactly one of the three is required.
- `--base REV` names the base commit; the default is the merge base of `HEAD` and `origin/develop`.
- `--add family:config:orientation:theme` adds a coordinate when the change needs one, for example `iphone:ja-accessibility5:landscape:dark` for a rotation fix or the first right-to-left language for a mirroring fix. It can be repeated; an entry given twice is captured once, and an iPad landscape entry cannot be combined with `--workers`.
- `--with-picks` adds the iPhone portrait dark `accessibility5` coordinates of the locales that the catalog text measurement picks: the locale most often the widest, the tallest and the right-to-left one. A pick that has no configuration in `SnapshotMatrix.xctestplan` is listed in the header as skipped and not captured.
- `--shift SCENARIO` offsets that scenario's root by one point on the head passes only. It is a controlled change that proves the report shows what it should: the scenario's keys must appear as changed, and nothing else.
- `--phone NAME` and `--pad NAME` name the two simulators, found by exact name. Both are required.
- `--workers N` runs the captures of every pass on N parallel-testing clones. Without it the capture is serial, one class at a time on one simulator, which is the owner's recorded approval of 2026-11-30 for these captures only; every other test stays parallel.
- `--out DIR` must lie inside this repository's `.capture/` directory, which git ignores.

**The output.** Under `--out`: `trees/` (the exported trees, one tree when base and head are one commit), `passes/<warmup|base|head1|head2>/<entry>/` (each capture's `results.jsonl` and pictures), `compare/change` and `compare/noise`, `advisory.json`, `run.log` and `report/index.html`. The pictures are synthetic fixtures, but the directory stays local: attach or push nothing from it.

**Reading the report.** The header names both commits, the dirty flag, the simulators, Xcode, the slice, the passes, the worker count and the noise-floor count. Only changed pictures are shown, each as base, head and difference, the largest change first. The other classes are listed with their reasons and no picture.

- Changed: the picture differs beyond the tolerance (`beyond-tolerance`), has another size (`size-differs`) or cannot be read (`unreadable`). Check each one against the change you made.
- Noisy: the key is unstable on this run, so a difference there says nothing; explain it at its cause before trusting it.
- Added and removed: a scenario or key that only the head (added) or only the base (removed) has.
- Unrecorded: a capture that ended as a timeout or an error, such as a page that outgrew its committed height (`page-height: needs <n> pt, committed <m> pt`). The key has no picture to compare, so it is listed, never dropped, and never fails the run.
- Not applicable: a coordinate the inventory marks as not applicable, with its reason.
- Test-target warning: a banner names the test-target files that differ between the two commits. The pictures may then differ for a reason that is not the app's, so read the changes with that in mind.

The exit status is 0 whenever a report is written, 1 when none can be produced (a pass without results, a failed comparison) and 2 for a usage error or an empty selection.

**The rule for UI changes.** The verification of every phase or quick task that changes UI includes one advisory report run over the screen groups it touched, and the verification record links the report. The run is on request and never automatic on pull requests, and it never blocks and stores nothing.

# Candidates and approval

1. **Candidate run.** Pictures are recorded only by an explicit candidate run of the gate on the hosted runner (the
   one that will compare later), started with the owner's go-ahead by pushing `ci/snapshot-gate` with no
   `fingerprints.json`. Nothing is published; pictures stay as `pictures-*` artifacts for 7 days, so the approval
   follows the run within that window.
2. **Run-to-run variation.** Two candidate runs of one commit must take the same pictures. `assemble --unrecorded` each run into its own set: a coordinate the run could not record (its latest line ended as `timeout` or `error`) is listed in `SET/unrecorded.json` with that line's status and reason instead of failing the set, a coordinate with no line at all still fails it, and `plan` and `push` refuse such a set, so it never becomes a baseline. Then `snapshot_variation.py pairs --a SET_A --b SET_B --out PAIRS` (the keys whose digests differ, with each side's unrecorded keys in `unrecorded.json` beside `PAIRS`; a key one side lacks without listing it unrecorded fails), `compare --pairs PAIRS --out DIR --simulator NAME` (each pair through the matrix's own comparison in `VariationComparisonTests`, with a difference picture per key beyond the tolerance) and `report --a SET_A --b SET_B --pairs PAIRS --outcomes DIR/outcomes.jsonl --out REPORT` (counts per class, the keys beyond the tolerance by scenario, each side's unrecorded keys by scenario with their reasons, and the flaky keys with `--artifacts-a`/`--artifacts-b`). An unrecorded key is variation too, explained at its cause like a `beyond-tolerance` one. A `beyond-tolerance` key is a defect, fixed at its cause; nothing loosens the comparison, retries a key or skips a scenario to make two runs agree.
3. **Agent pre-check.** Machine checks on every picture (blank or near-uniform image, missing-image placeholder, size
   outlier, identical hash between states that must differ, truncation or untranslated text, real-content marker)
   and an agent visual pass over contact sheets. A real UI or scenario defect is fixed and the shards re-recorded
   before approval, never waved through. `snapshot_precheck.py --set SET --sheets DIR` runs the checks and draws
   the sheets, 16 pictures each; `picture-probe.swift` reads each picture's text with Vision and its pixel statistics,
   `contact-sheet.swift` draws the sheets. Both are compiled on the first run (macOS only); the probe's results are
   kept in `SET/probe.jsonl`, so a re-run reads only new pictures. A full set takes about 15 minutes on 8 processes.
   With `--heights FILE`, the file `snapshot_heights.py export --out FILE` writes from the committed sources
   (`.screen` resolved to the device heights), it also flags `committed-height`: a picture whose pixel size is not the
   pinned width of its device and orientation by the committed height of its coordinate.
4. **Owner approval.** The owner reviews and approves the whole set once, against the final UI, in the format he
   chooses (the planning default is the short packet beside the full report). Silence, a partial answer or the
   approval of a sample is not approval. The approval is recorded with the run ID and the
   fingerprints' digest.
5. **Push and pin.** After a separate go-ahead for the push series, the approved set is pushed to the snapshot
   repository and pinned by `fingerprints.json` and `manifest.json`. A compare run on the hosted runner must then
   pass with 0 picture changes, 0 infrastructure errors, 0 drift and 0 baseline mismatches.
6. **Changing a picture later.** Any intended UI change makes the gate red on the affected coordinates; a new
   candidate run, a new pre-check and a new owner approval replace those pictures. Nothing records automatically.

# Daily live check

`.github/workflows/live-check.yml` runs `Scripts/live-check/run-live-check.sh --mode hosted` once a day (04:17 UTC),
on dispatch, and on a push to `ci/live-check`. `DailyLiveCheckTests` (the `LiveCheck` plan; its guard-free
`LiveCheckTests` target skips unless `EHPANDA_LIVE_CHECK=1`) reads as a guest, with GET only and 5 seconds apart, the
front page, search, Popular, Toplists, a gallery, its reader page and first image, tag suggestions and the Report
form page, and runs the app's own parsers on them. Watched, Favorites and ExHentai are skipped until the owner
supplies a sign-in secret. Each page is classified `ok`, `unreachable` (a Cloudflare challenge, an IP ban page, a
timeout or a 5xx: never a parser failure) or `parser` (a fixed expectation ID). `results.json` (schema 1) holds
fixed enums only.

`report_issues.py` opens one `Live check: <Page> parser` issue per broken page, comments while it stays broken and
closes it on the next `ok`; three unreachable runs in a row open `Live check: cannot reach the site`. The repository
is public, so issues and logs carry page names, statuses and fixed sentences, never a URL, title, gallery ID, header
or body. The runner is GitHub's hosted Mac (owner decision; the probe found the site reachable). A `launchd` template
for a Mac runner is `Scripts/live-check/live-check.plist.template` (not installed). Tests:

```sh
python3 -B -m unittest discover -s Scripts/live-check -p 'test_*.py'
```

GitHub runs scheduled workflows only from the default branch and turns a public repository's schedules off after 60
days without repository activity: re-enable it from the Actions page ("Enable workflow") or with any push. The
first scheduled run, the previous-results path and the first real issue can be confirmed only after the merge to
`main` (`19-16-DEPLOY.md`, "Pending after merge").

# Preview review

An agent can look at an existing preview with Xcode's preview tools; the procedure, its limits and the validator
(`validate-preview.py --response PATH --expected-environment PATH --output DIR`, tests in `test_preview.py`) are in
`preview-review.md`. A preview render is evidence of nothing in the snapshot check: it never replaces snapshot
acceptance.

# Selected UITests without retries

Use the same native Gate for individual Phase 17 validation selections:

```sh
python3 -B Scripts/visual/run-single-pass.py --device "$PHONE_UDID" \
  --only-testing EhPandaUITests/VisualCaptureOrientationUITests/testRotateToPortrait \
  --output .capture/single-pass-phone
```

Run the tablet command afterward with its current UDID and a new output directory. Repeat
`--only-testing` to combine selectors. Each invocation builds for a generic simulator, copies the
built xctestrun through `Gate.single_pass_run`, enumerates the actual compiled selection, and
executes those methods once through `Gate.run`. No source test plan is changed. Enumeration errors,
zero or duplicate tests, a disabled requested method, an unmatched selector, failures, skips,
repetitions, unexpected test
identities or a different count fail the run. Required capture fixtures and scene context still
belong to the producer task; use the native capture runners for their scene preparation.

Test discovery and execution wait for other `xcodebuild`/`xctest` processes, without signaling them;
the generic build can proceed independently. The command restores the
original content size and Booted/Shutdown ownership. Commands, logs, exit codes, build/test result
bundles, enumeration and expected identities remain in the new output directory. The build must
have zero warnings/errors. `--output` defaults to `.capture/single-pass/<timestamp>`;
`--derived-data` defaults to `<output>/DerivedData`, or can name a dedicated directory reused by
serial invocations. Build and test logs stay in the specified directories.

# Release isolation

`verify-release.py` proves a Release build ships, links and activates no capture, UI-test or
snapshot facility. Build the Release simulator app with link maps in a new DerivedData directory,
keeping the full log:

```sh
xcodebuild build -project EhPanda.xcodeproj -scheme EhPanda -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath .capture/release/DerivedData \
  CODE_SIGN_IDENTITY=- CLANG_COVERAGE_MAPPING=NO LD_GENERATE_MAP_FILE=YES \
  > .capture/release/build.log 2>&1
python3 -B Scripts/visual/verify-release.py \
  --app .capture/release/DerivedData/Build/Products/Release-iphonesimulator/EhPanda.app \
  --build-log .capture/release/build.log \
  --link-map PATH --output .capture/release/scan \
  --device "$UDID" --debug-control PATH/Debug-iphonesimulator/EhPanda.app
```

Keep `CLANG_COVERAGE_MAPPING=NO`: the scheme's test plans gather coverage, so a plain `build`
inherits `CLANG_COVERAGE_MAPPING = YES` and compiles Release with profile counters, which the
shipped archive does not carry (`-enableCodeCoverage` is refused outside testing). Build the Debug
control the same way with `-configuration Debug` into its own DerivedData directory and log.

Pass `--link-map` for the final binaries: `EhPanda-LinkMap-normal-<arch>.txt` and
`ShareExtension-LinkMap-normal-<arch>.txt` under `Intermediates.noindex/EhPanda.build`, each
architecture. A package target's own link map is a partial link that the app's map already lists.
The scanner fails on:

- a bundle file named like a test bundle, fixture, snapshot reference, `.debug.dylib` or HTML page;
- any bundle file holding a capture, UI-test or snapshot string: an `EHPANDA_` or `APPSHOT_` key,
  `capture_diagnostics`, `EhPandaCapture`, a capture or UI-test type name, `SnapshotTesting` or
  `XCUI`;
- a linked object file or library of a test or snapshot framework (`XCTest`, `Testing`,
  `XCUIAutomation`, SnapshotTesting), or a live (not dead-stripped) symbol naming one of those
  types; an empty object file of a DEBUG-only source is not linkage;
- a log without `** BUILD SUCCEEDED **`, without a target dependency graph, with a Debug product
  path, with a forbidden target in the graph, or with a compiler invocation that defines `DEBUG`
  or instruments coverage.

`XCTest` text alone is not a finding. swift-issue-reporting and swift-case-paths keep strings such
as `XCTestConfigurationFilePath` in Release to detect a test host at run time; linking XCTest is
what would ship it.

`UITestAutomation` is the one capture-side name Release keeps: an inert shell whose
`shouldDetectClipboardURL` is `false` and whose `prepareIfNeeded` is empty outside DEBUG, because
Release call sites read them. Its name is moved to `accepted` (kind `inert-shell`) only while every
live symbol carrying it is the shell's type metadata or those two members. Any other member, such
as `prepare(environment:)`, fails the scan, and so does the name without link-map evidence.

The log's resolved-package list covers the whole project, test targets included, so a package such
as `swift-snapshot-testing` there is recorded as `resolutionOnly`, never a finding by itself: the
graph and link map decide linkage.

With `--device`, the scanner installs the app and launches it with every capture and UI-test key
set to a value a DEBUG build refuses (`PROBE_ENVIRONMENT`). The Release process must still run
after `--wait` seconds. With `--debug-control`, the same launch of a Debug app must end, which
proves the probe would activate capture if Release read it. The launch talks to the app's normal
servers, so keep no screenshot of it. The report is `release-isolation.json` in `--output`; the
exit is 1 on any finding.

# Rendering environment

`regression-environment.json` is the tracked, immutable rendering contract shared by the snapshot
gate, CI and marketing. It was authored from successful real measurements after
17-24 Task 1 committed its producer. Validation never regenerates or rewrites the pin.
Run-local `environment.json` files are observations, not alternative pin inputs.

## Measure the current environment

From the repository root, select Xcode and run:

```sh
export DEVELOPER_DIR="/Applications/<pinned Xcode>.app/Contents/Developer"  # the pin's toolchain.xcode
python3 -B -m unittest discover -s Scripts/visual -p test_environment.py
python3 -B Scripts/visual/environment.py measure --output .capture/environment-measurement
```

Use a new output directory for each run. `--derived-data PATH` is optional; by default the
command queries the project's simulator build settings for its normal DerivedData directory.
The command resolves current simulator IDs from the model and runtime metadata and the
visual simulators' names: exactly one available simulator named `EhPanda Visual iPhone Air`
and one named `EhPanda Visual iPad Pro 11-inch (M5)`, each of its model on that runtime.
Simulators of the same model under other names are ignored. It never uses a historical UDID
or a previous `.capture/` directory to select a destination.

`GeometryTests.swift` belongs to the existing app-hosted **VisualSnapshotTests** target in
**VisualTests.xctestplan**. The probe creates a full-size real window through FullContentHost,
waits for stable native geometry and records actual points, pixels, safe areas, scale,
size classes, appearance and system font metrics. It rejects a hardware rectangle mismatch
rather than resizing the window to an expected value. The rectangles are 1260×2736 pixels
for iPhone Air and 1668×2420 for iPad Pro 11-inch (M5), with axes exchanged in landscape.

The command reuses the verified native invocation and simulator lifecycle code in
`Scripts/verify-full-content-capture.py`. It builds VisualTests and UITests, then runs
phone followed by tablet, one xcodebuild at a time. A native UI test rotates the device
before each hosted geometry invocation; another restores portrait afterward. Test repetition
policies are removed from run-local xctestrun copies. Missing, failed, skipped, repeated or
misattributed tests/attachments fail the command. Original text size and Booted/Shutdown
ownership are restored, including on errors.

Each successful run retains four named `phase17-geometry` JSON attachments and their
xcresults, plus six rotation/restore results, complete logs, commands, source hashes and
simulator lifecycle records. `environment.json` separates public rendering characteristics
from local destination IDs and evidence paths. It records exact Xcode/Swift and SDK versions,
runtime identifier/build, model/hardware identifiers, both orientations and deterministic
reference settings. Its source digests identify the measurement producer; its timestamps
are run metadata and do not enter the pin.

## Validate the tracked pin

```sh
python3 -B Scripts/visual/environment.py validate \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/environment-pin-check
```

Validation reads the explicitly supplied pin, resolves fresh IDs by its model and runtime and
the visual simulators' names, measures both families and orientations again, and compares
every pinned characteristic.
The output records the original pin bytes' SHA-256 as `pinSHA256`. Success requires the
input bytes to remain unchanged. A mismatch produces a separate failed observation with
an actionable field path; it never repairs or updates the pin. A run-local observations
file is rejected when supplied as `--environment`.

If validation fails, inspect its error and retained results. Select the pinned Xcode,
install the matching runtime, and ensure each visual simulator exists exactly once (see
below). Correct configuration drift before retrying into a new output directory.
A deliberate rendering-contract change requires explicit new measurement, review and a
separate tracked pin edit; ordinary validation and CI do not perform that edit.

The current reference settings are English (`en_US`), GMT, fixed fixture date
2025-01-01T00:00:00Z, system fonts, Large Dynamic Type, light appearance and disabled
animations. The text size comes from the simulator/app setting, not a window override.
Font names, point sizes and line heights for body, caption1 and title1, Bold Text,
legibility weight and display gamut are observed and pinned. The locale, appearance and
Dynamic Type matrix axes are later capture inputs; validating this reference environment
does not reduce their approved coverage.

Reduce Motion is pinned on (owner approval, 2026-10-06). Disabling UIView animations does
not reach time-driven Metal animation such as the dark Home card's gradient, which the app
freezes only under Reduce Motion; without it a capture can race the gradient's bloom.

Visual runs use two simulators of their own on the pinned runtime, named so that no other work
on this host shares their settings or adds an ambiguous match (owner decision, 2026-10-08).
Create them once:

```sh
xcrun simctl create "EhPanda Visual iPhone Air" \
  com.apple.CoreSimulator.SimDeviceType.iPhone-Air com.apple.CoreSimulator.SimRuntime.iOS-27-0
xcrun simctl create "EhPanda Visual iPad Pro 11-inch (M5)" \
  com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M5-12GB com.apple.CoreSimulator.SimRuntime.iOS-27-0
```

The pin also depends on device settings that a new or erased simulator does not have.
Validation detects each one; set them on the visual simulators instead of editing the pin:

| Setting | Pinned value | Set on a booted simulator |
|---|---|---|
| Reduce Motion (both) | on | `xcrun simctl spawn <udid> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true` |
| iPhone system appearance | dark | `xcrun simctl ui <udid> appearance dark` |
| iPad multitasking (bottom safe area 25 pt) | Full Screen Apps | `xcrun simctl spawn <udid> defaults write com.apple.springboard SBMedusaMultitaskingEnabled -bool NO`, then reboot |
| Text size of marketing captures (both) | Large | `xcrun simctl ui <udid> content_size large` |

Read each setting back after a reboot: a simulator's first boot can reset Reduce Motion, so set
it again if it reads 0. Return each simulator to its original power state afterwards; the
runner and gate restore only the state they found.

Measured native geometry at the initial pin:

| Family | Orientation | Points | Pixels | Insets top/left/bottom/right | H/V size class |
|---|---|---|---|---|---|
| iPhone Air | Portrait | 420×912 | 1260×2736 | 68/0/34/0 | compact/regular |
| iPhone Air | Landscape | 912×420 | 2736×1260 | 0/68/20/68 | regular/compact |
| iPad Pro 11-inch (M5) | Portrait | 834×1210 | 1668×2420 | 32/0/25/0 | regular/regular |
| iPad Pro 11-inch (M5) | Landscape | 1210×834 | 2420×1668 | 32/0/25/0 | regular/regular |

These are measurements, not library presets or new window-size axes. The pin has no
host-specific UDIDs or paths. The snapshot gate (`run-shard.sh`) and the marketing capture runners read this
same unchanged pin. Its measurement tooling approves no screenshot baseline: only the owner's approval of a
candidate run does (see "Candidates and approval").

# Real marketing fixtures

Marketing captures show real galleries. `acquire-fixtures.py` saves a declared selection's pages
and images once, with provenance and checksums, so capture runs replay them offline without an
account or a personal library. Synthetic public fixtures for snapshot tests are separate; real
assets stay in the git-ignored `.capture/marketing/` and never become public baselines.

The owner supplies every gallery identifier for both content sets (decision of 2026-10-07,
recorded in `17-03-PLAN.md`). The agent selects no real gallery.

## Selection

The input is a JSON file with exactly these keys:

```json
{
  "schemaVersion": 1,
  "selectionID": "marketing-final",
  "selectionStatus": "provisional",
  "selectionAuthority": "owner",
  "galleries": [{"url": "https://e-hentai.org/g/<gid>/<token>/", "set": "nonexplicit"}],
  "scenes": {
    "nonexplicit": {
      "home": {
        "hero": {"galleries": ["<gid>", "<gid>", "<gid>"], "selectedIndex": 1},
        "frontpage": ["<gid>", "<gid>"],
        "toplists": {"yesterday": ["<gid>"], "pastMonth": ["<gid>"], "pastYear": ["<gid>"], "allTime": ["<gid>"]}
      },
      "flow": {"gallery": "<gid>", "readerPage": 4, "pages": [3, 4, 5]},
      "liveText": {"gallery": "<gid>", "page": 10, "pages": [9, 10, 11]},
      "downloads": [{"gallery": "<gid>", "status": "active", "completedPages": 12},
                    {"gallery": "<gid>", "status": "completed"}]
    }
  }
}
```

- `selectionStatus` is `provisional` or `final`; a final selection requires `selectionAuthority: owner`.
- Each gallery URL has the canonical form `https://e-hentai.org/g/<gid>/<token>/` and an explicit
  `set`, `nonexplicit` or `explicit`. Set labels are never derived from gallery categories.
- `scenes` holds one scene per declared content set. Every slot names a gallery of that set, and
  every declared gallery appears in at least one slot.
- The flow gallery is the Detail, Comments and Reading gallery, and the `liveText` gallery the
  Live Text one. Each `pages` lists every reader page the reader builds on its screen (the page it
  shows and the pages it lays out beside it), in ascending order, and includes the flow's
  `readerPage` or the Live Text `page`. The vertical reader lays out pages well past the screen
  before it knows their sizes (on the iPhone, the three pages below the shown one in the
  2026-10-13 runs), and every page it builds prefetches its own window.
- Download `status` is a `DownloadDisplayStatus` case. `completed` and `updateAvailable` carry no
  `completedPages`; the other statuses require it.
- A download entry may add two flags, each only ever `true`. `"mockPages": true` marks a complete
  entry as a mock: its folder holds its record, status and cover but none of its page images, so
  nothing of its pages is acquired (owner decision). No reader or gallery screen of the scene may
  open a mocked gallery. `"allowedRepeat": true` declares that the gallery may also be visible on
  another screen of the set (owner decision). An entry without `mockPages` keeps every page
  it holds real.
- A screen never repeats a gallery, including across Home's hero, frontpage and Toplists sections,
  except a gallery Home's optional `allowedRepeats` names: Home lists it exactly twice, once out of
  sight (owner decision). The same gallery may appear on different screens.

Validation here covers the schema, references and repetition. The marketing composition (slot
counts per section and display order) is checked by `selection-review.py`.

## Acquire

```sh
python3 -B Scripts/visual/acquire-fixtures.py --selection PATH --output .capture/marketing
```

For every gallery, in declaration order, acquisition saves the detail page the app requests
(`<gallery URL>?hc=1`) and its cover. For each gallery a reader opens, the flow's and the Live
Text one, it also saves the detail page's preview images and what the app's reader requests for
the declared pages. Each page the reader
builds loads its image and prefetches a window around it: with the default preload limit of 10,
pages `p-7` to `p-2` and `p+2` to `p+7`, clipped to the gallery, with a side that clips to a
single page skipped, the way `ReadingReducer` computes it. The reader resolves image URLs a
batch at a time, so acquisition saves the preview page `?p=<n>` of every batch that holds a
loaded page (the app's `PreviewConfig` page number), every reader page that preview page lists,
and the image of each loaded page. For each download entry it saves the image of every page the
entry's folder holds: all pages of a `completed` or `updateAvailable` entry, and the first
`completedPages` pages of any other. A download resolves each page on its own, so acquisition
saves the preview page of every batch that holds one of those pages and those pages' reader
pages. An incomplete entry must hold fewer pages than its gallery has, or acquisition fails.
Pages come only from `e-hentai.org`; images only from `ehgt.org` hosts or `*.hath.network`, over
HTTPS, without redirects. Requests are at least one second apart.

Acquisition is anonymous. It reads no credentials and sends only the app's `nw=1` content
preference cookie, and only to `e-hentai.org`. A response that shows an account session fails
acquisition. Galleries that need an account, and the multi-page viewer, are rejected
explicitly. Before a page is stored, the values that grant access are zeroed in place: the API
key, the reader's show key, the image server's `keystamp`, preview path keys, original-image keys
and static-link tokens. The manifest records the same scrubbed URLs, so replay still matches.

## Output and versions

```text
.capture/marketing/
  current -> versions/marketing-<16 hex>
  versions/marketing-<16 hex>/
    selection.json  manifest.json
    responses/<gid>/detail.html  thumbnails-<n>.html  pages/<page>.html
    assets/<gid>/cover.<ext>  previews/<i>.<ext>  pages/<page>.<ext>
    records/<gid>/liveText/<page>.json
```

`manifest.json` has `purpose: marketingReal`, the selection identity and digest, generator
source digests and an `assets` list in path order. Each entry records `kind`, `gid`, `index` (the
preview page number, preview ordinal or reader page, otherwise null), the scrubbed source `url`,
relative `path`, `mime`, `bytes`, `sha256` and `retrievedAt`. The version is content-addressed:
the aggregate digest covers the selection bytes and every entry except its timestamp. Acquiring
unchanged content again therefore keeps the same version, while any change to content or
configured order produces a new one. Earlier versions are kept.

A record is made rather than fetched, so its entry has a null `url`. A Live Text record holds what
the app's own Live Text found on a scene's Live Text page: every group and line with its ID, text
and four normalized corners, the page image's SHA-256, the recognition languages and the
recording simulator's model and runtime build. `record-live-text.py` makes it (see Record Live Text)
and `fixtures.publish_records` publishes a new version with the record added, keeping every other
file and the acquisition time; its entry's `retrievedAt` is when it was recorded. A fixture holds
each scene's record or none, so a version acquired again holds no record until the page is recorded
again.

An output that already has `current` is not acquired again unless `--refresh` is given.

`--replay VERSION`, repeatable, rebuilds a selection offline from published versions: each URL is
answered with the bytes, media type and retrieval time a source manifest lists for it, and a URL no
source holds fails acquisition instead of reaching the network.

## Integrity

`fixtures.validate_fixtures(PATH)` accepts a version directory or the `current` link. It repeats
the resource derivation over the stored files and rejects:

- missing, extra or relocated files, and checksum or length mismatches;
- malformed manifest entries, such as an unsupported media type;
- symbolic links, links that leave `versions/`, and path traversal;
- disallowed hosts and replay URLs that differ from the stored pages;
- unscrubbed values and account sessions;
- a selection that changed after acquisition;
- an aggregate digest or directory name that does not match the version;
- a record of a page that no scene shows Live Text on, recognized on other bytes than that page's
  image, or holding no groups, a line without text, a missing, malformed or repeated ID, or a
  line whose corners have no extent or lie outside the page (a corner slightly past the edge,
  as Vision can place one, is kept).

Acquisition writes into a fresh `.staging-*` directory and holds an exclusive lock on the output,
so a second writer fails at once. It verifies the staged files completely, then renames them
into `versions/` and replaces `current` atomically. An interrupted or failed run publishes
nothing, and a staging directory left by a killed run is removed by the next writer. Inside the
repository, the output must be git-ignored.

A published version directory never changes, but a later acquisition can repoint `current` at
any moment. A reader therefore resolves the path once with `fixtures.resolve_fixtures(PATH)` and
reads only the returned version directory, as `selection-review.py` does.

Tests use synthetic responses and the repository's saved parser responses, and never touch the
network:

```sh
python3 -B -m unittest discover -s Scripts/visual -p test_fixtures.py
```

## Review a selection

```sh
python3 -B Scripts/visual/selection-review.py --fixtures .capture/marketing/current --output DIR
```

The review validates the fixture's integrity first, then writes `review.json`, `review.html` and a
`.gitignore` that ignores the directory itself, because the ledger quotes real titles and
comments. `DIR` must not exist yet. Images are referenced in place, never copied. The same
fixture always produces byte-identical output.

`review.json` records:

- the fixture version and the selection's identity, status and authority;
- every gallery occurrence by content set and screen, each with its source URL, title and cover;
- Home's hero, frontpage pairs and Toplists rankings in configured order;
- the flow gallery's reader pages and its saved comments;
- the Live Text gallery's pages and its language;
- downloads with status, progress, page count and display priority;
- the unresolved final inputs and the Phase 17 closure checkpoint.

`review.html` lays out the same content as a contact sheet for visual review.

Composition checks apply to the proposed populated marketing scenes, not to the app in general.
Each content set needs:

- at least three hero galleries, with a neighbor on each side of `selectedIndex`;
- exactly sixteen frontpage galleries, eight pairs, so the list runs past the iPad's screen too
  (owner decision, 2026-10-13);
- at least three galleries in each Toplists period;
- a readable saved comment on the flow gallery;
- a Live Text gallery other than the flow gallery, whose language is English and not a
  translation (owner decision, 2026-10-13);
- exactly seven downloads, so the list runs past the iPad's screen too (owner decision,
  2026-10-13), in an order the app would display unchanged.

The app lists downloads by status priority (active, queued, update available, error, inactive,
completed), so equal statuses keep their configured order and capture must give them descending
download dates in that order. Any problem is listed in the ledger and on standard error, and the
command then exits with status 1. Integrity failures write nothing.

The review approves nothing. A provisional selection, or a content set without a scene, stays
listed as unresolved until the owner supplies the final selection before Phase 17 closes.

```sh
python3 -B -m unittest discover -s Scripts/visual -p test_selection_review.py
```

# Capture launches

A capture launch runs the actual app on one validated fixture version, offline and isolated from
the device's own account, settings, caches and downloads. Only Debug builds have it; Release
builds cannot start one.

## Launch keys

The app reads exactly two environment keys:

- `EHPANDA_CAPTURE_CONFIGURATION`: one JSON object with exactly the keys `purpose`
  (`marketingReal` or `regressionPublic`), `scenarioID` and `fixtureID`. Both identifiers match
  `[a-z][a-z0-9-]*`, for example
  `{"purpose":"marketingReal","scenarioID":"home","fixtureID":"nonexplicit"}`.
- `EHPANDA_CAPTURE_FIXTURES`: the absolute path of one fixture version directory, never a link to
  one. Resolve `current` once and pass the version it names.

A capture takes no other `EHPANDA_` key: setting one beside these two, or setting only one of
them, refuses the launch. `purpose` decides which fixture schema is accepted, so a marketing
configuration cannot read a public fixture or the reverse. A public configuration validates its
fixture and is then refused until 17-11 adds public scenes.

For marketing, `fixtureID` names a selection set and `scenarioID` names one of eight screens,
which the launch opens through the app's own navigation:

| `scenarioID` | Route |
|---|---|
| `home` | Home, the first tab |
| `detail` | The selection's flow gallery, opened from Home |
| `comments` | The flow gallery's comments, from its detail once it loads, as Show All opens them |
| `filters` | Filters, from the Search tab, at the app's defaults |
| `reading` | The reader on the flow's `readerPage`, from the detail, as a preview tap opens it, with its control panel shown, as a tap on the page shows it |
| `reading-live-text` | The reader on the Live Text gallery's `page` with Live Text on, as the reader's Live Text button leaves it, showing the fixture's Live Text record of that page with the control panel hidden |
| `downloads` | The Downloads tab, listing the selection's downloads from capture-owned folders |
| `laboratory` | Laboratory, from the Setting tab |

One more `scenarioID`, `live-text-recording`, exports no screen: it opens the reader as
`reading-live-text` does but lets the reader's own Live Text recognize the page, so
`record-live-text.py` can save what it found (see Record Live Text below).

Before the app builds any state, the launch verifies the whole fixture as
`fixtures.validate_fixtures` does: exact file set, lengths, SHA-256 digests, canonical paths, no
links, media types, the selection digest and identity, and the aggregate digest and version.
It also checks that the scene can be shown as configured, for example that the hero's
`selectedIndex` is Home's starting card, 1, that the Live Text record belongs to the Live Text
gallery's page, its image and the languages the reader asks for, and that every download can be
shown as its entry says. Any failure ends the launch with a message that names the check and the
fixture-relative path or identifier involved, never file contents.

## Isolation

A capture launch replaces, before the first store exists:

- settings and other app storage with fresh in-memory stores, so nothing reads or writes the
  device's own values;
- cookies, analytics, clipboard and logs with inert clients, and downloads with a client that only
  lists the scene's seeded download folders and changes nothing;
- the clock with 2025-01-01T00:00:00Z and identifiers with an incrementing sequence;
- the settings with the app's defaults, except that the network bypass is on; the reader is the
  default vertical one (owner decision, 2026-10-13);
- Home's gallery client with the selection's galleries in configured order, parsed by the app's
  own parser from the saved detail pages;
- every HTTP(S) request with an exact replay of the fixture: a `GET` of a listed URL gets that
  file's verified bytes and recorded media type, and anything else fails and is recorded;
- on `reading-live-text`, the reader's Live Text with the fixture's record of the page: the reader
  starts with Live Text on, shows the record's groups on that page through its own overlay, and
  runs no recognition, so Vision never replaces or competes with what the capture shows.

The reader cache, both image libraries' caches and the scene's download folders live in
`EhPandaCapture` under the app's temporary directory, and the caches' memory and background purges
act on those copies. Every capture launch empties that directory first and touches nothing else, so
each launch starts cold, apart from the download covers below, and a capture never reads or
removes a user's cached files.

A `downloads` scene seeds `EhPandaCapture/Downloads/Default/` with one folder per download entry,
as a download leaves it: the cover, the page files the entry holds (every page of a complete
entry, the first `completedPages` of another) and a manifest that records each held page's
SHA-256 as the app computes it from the written file, with every other page blank. A `mockPages`
entry's folder holds no page file while its manifest marks every page with a hash no bytes can
match, so its row reads as complete; a scene that would open a mocked gallery fails to launch. The app's own
scan then reads the folders back. Completeness comes from the manifest alone, as in the app; only
being downloaded (`active`) or waiting (`queued`) comes from the simulated queue, and the active
row shows its run's progress. Entries must come in the order the screen lists them, by status,
and each folder is dated an hour before the one above it, so the app's newest-first order keeps
theirs. An `error` entry cannot be captured, because a capture has no failure to show. Each
folder's cover is also stored in Kingfisher's capture cache under the key its row asks for.

## Diagnostics

UI tests read the capture's state from one invisible accessibility element, identified
`capture_diagnostics`, present only in capture launches. Its value is JSON, computed when read:

| Field | Meaning |
|---|---|
| `screenID` | The screen shown, one of the eight `scenarioID` values, or absent for any other screen |
| `selectionID` | The selection the fixture was acquired from |
| `setID` | The selection set the scene shows |
| `fixtureVersion` | The fixture version directory name |
| `galleryIDs` | The galleries the screen shows, in display order |
| `page` | The reader page shown; absent outside the reader |
| `showsPanel` | Whether the reader shows its control panel; absent outside the reader |
| `readiness` | `loading`, `ready` or `failed` |
| `pendingImages` | Images the replay delivered that no image cache holds yet |
| `unknownRequests` | Requests the replay refused, as `METHOD URL` |
| `blockers` | What the screen still waits for, and what makes it fail; empty once it is ready |
| `rendering` | The app's own `language`, `locale`, `appearance`, `textSize` and device `family` |
| `liveText` | The Live Text the reader shows on the Live Text page: `gid`, `page`, `source` (`fixture` or `recognition`), `recognitionLanguages` and every group and line; absent until it shows any |
| `downloads` | Each Downloads row: `gid`, `status`, the `completedPages` its badge counts, `pageCount` and the `pageFiles` its folder holds; absent on other screens |

The screen comes from the app's navigation state, never from the configuration, so a route that
lands elsewhere reads as that other screen. A screen is `ready` once its content has arrived,
every image it must show is in an image cache (the reader's own cache included), no delivered
image waits for a cache and nothing failed:

- Home waits for all of its lists and the current card's cover, and in dark appearance for that
  cover's color analysis, which the card's gradient shows.
- Detail waits for its detail, its cover and every preview the fixture holds.
- Comments are readable at once, from the top, with no comment highlighted.
- The reader waits until it shows its current page's image. In a launch with Live Text it reads
  as `reading-live-text` once it shows the page's Live Text, and fails on Live Text of another
  gallery or page, or a recognition that found no text.
- Downloads waits for its rows and every row's cover. Each launch preloads the covers into the
  image cache, so a row shows its cover on its first render, even a row below the screen
  (owner decision, 2026-10-13).
- Filters must show the app's defaults, and Laboratory the network bypass on.
- A sheet that leaves its tab visible around it also waits for that tab.

A screen is `failed` as soon as a load fails, the replay refuses a request or the screen shows
something other than its configured state, because it can then never be complete.

## Isolation test

`CaptureIsolationUITests` launches the app on a real fixture, waits for Home, compares the
diagnostics with the selection (screen, selection, version, gallery order, no pending image, no
refused request), and repeats this after a relaunch, which resets the capture's storage. Each
launch attaches its diagnostics and a screenshot to the result bundle. The test copies the fixture
into its own temporary directory and removes the copy when it ends.

The fixture holds real content, so the runner names it through an environment variable instead of
the repository. Without it the test fails rather than skip. The UITests plan skips this suite and
`MarketingCaptureUITests`, so an ordinary plan run needs no capture inputs; the single-pass copy
of the plan's test run removes those two skips and records it in `UITests-single-pass.json`. Run
on a visual simulator, one destination at a time, and return each simulator to the power state you
found:

```sh
TEST_RUNNER_EHPANDA_CAPTURE_SOURCE="$PWD/.capture/marketing/current" \
  python3 -B Scripts/visual/run-single-pass.py --device "$UDID" \
  --only-testing EhPandaUITests/CaptureIsolationUITests \
  --output .capture/capture-isolation-once
```

The result bundle quotes real content: keep it under `.capture/` and never commit it.

# Marketing captures

## Capture one coordinate in a UI test

`MarketingCaptureUITests/testCaptureCoordinate` captures one coordinate on the actual app. A
coordinate is one JSON object with exactly five keys:

```json
{"screen":"home","set":"nonexplicit","locale":"en","theme":"dark","family":"iphone"}
```

`screen` is a marketing `scenarioID`, `set` a selection set, `locale` one of `en`, `de`, `ja`,
`ko`, `zh-Hans` and `zh-Hant`, `theme` `light` or `dark`, and `family` `iphone` or `ipad`, which
must match the destination. Every marketing capture is portrait at the Large text size. The
launcher sets the coordinate's appearance and portrait orientation on the simulator, launches the
app in the coordinate's language and formatting locale with dates in UTC, and verifies the text
size instead of setting it: a text size the app overrides for its window, while the system setting
differs, renders some toolbar glyphs at the system's size. Set the simulator to Large first with
`xcrun simctl ui "$UDID" content_size large`.

The test passes only when the diagnostics are exactly what the selection expects for the coordinate:
its screen, selection, set, fixture version, galleries and page, ready with no pending image,
refused request or blocker, in the coordinate's rendering, with each gallery shown once. On
`reading-live-text` the Live Text must be exactly the fixture's record, each ID once. On `downloads`
each row must have its entry's status, count its entry's pages as downloaded (every page for a
complete entry) and hold that many page files, none for a `mockPages` entry. The diagnostics report the screenshot pixels of the
sheet the screen shows in, and there must be one exactly when the coordinate's screen is a sheet:
Filters always, and on iPad Detail, Comments and Laboratory. It then takes the system's screenshot
of the screen, `XCUIScreen.main.screenshot()`, a second apart until the renders remain byte-identical
for three consecutive intervals, and fails if they never do. Either way it attaches the diagnostics and that
screenshot's PNG, and `capture-<key>-covers`: the gallery covers in sight (any cover whose frame reaches
the window; a Home front page cell counts as its cover), which must each show once and which a set's
cross-screen check compares. iPhone captures are portrait and iPad captures landscape (owner decision);
the system screenshot of a landscape screen is the display's portrait framebuffer, turned upright
afterwards without re-rendering. The runner names the coordinate and the fixture version through environment
variables:

```sh
TEST_RUNNER_EHPANDA_CAPTURE_SOURCE="$PWD/.capture/marketing/current" \
TEST_RUNNER_EHPANDA_CAPTURE_COORDINATE='{"screen":"home","set":"nonexplicit","locale":"en","theme":"dark","family":"iphone"}' \
  python3 -B Scripts/visual/run-single-pass.py --device "$UDID" \
  --only-testing EhPandaUITests/MarketingCaptureUITests/testCaptureCoordinate \
  --output .capture/marketing-once
```

No plan retries a failed test, and a result with repetitions counts as failed all the same. The native
runner below runs each launch once.

## Capture natively

Capture launches hide persistent system overlays, including the home indicator, through the native
SwiftUI visibility preference. The DEBUG-only capture environment carries that preference into
presented readers, including readers whose controls are visible. Ordinary launches keep each
screen's own visibility policy. Verify the home indicator is absent in every exported screenshot;
stable frames alone do not prove that system chrome has disappeared.
Separately presented NavigationStacks, including Filters, consume the capture preference at their
own presentation root instead of relying on the app root's system-overlay preference to propagate.

`capture-native.py` records the frame a marketing image is made from: the actual app's screen with
the system's own status bar, at the device's native size, identical across independent cold
launches. It takes the tracked rendering pin, the same file the regression runner takes:

```sh
python3 Scripts/visual/capture-native.py \
  --coordinate .capture/<run inputs>/coordinate.json \
  --fixtures .capture/marketing/current \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/<new run directory>
```

The output must be a new directory, separate from the coordinate, the pin and the fixture
version. The runner then:

1. reads the coordinate, which has exactly its five keys with known values, and validates the
   fixture version, whose selection must hold the coordinate's set;
2. validates the pin against fresh measurements on both visual simulators, as
   `environment.py validate` does, into `environment-check/`, whose `environment.json` records
   the pin's SHA-256. A measurement report is not a pin and is refused, and any difference in
   toolchain, runtime, model, geometry or scale stops the run before the app launches. The pin is
   only read;
3. on the coordinate's device, as that validation resolved it, overrides the status bar: 9:41,
   Wi-Fi with 3 bars, cellular with 4 bars, and the battery at 100% and not charging (simctl's
   `discharging`; its `charged` draws the charging bolt). It then opens Settings, waits until
   two screenshots a second apart are identical and quits it: the first app the system shows
   after a boot draws iPad's Wi-Fi glyph half a point left of where every later app draws it, so
   no capture launch may be that first app;
4. launches the test cold twice, each launch once without retries. Each launch must pass exactly
   one test, with no repetition, skip, warning or diagnostic, on the pinned model and runtime. The
   runner then takes the test's two attachments from the result bundle: the diagnostics must name
   the coordinate, and the screenshot, the launch's frame, must be a complete 8-bit RGB PNG at the
   pin's portrait pixel size;
5. clears the status bar, puts back the appearance, portrait orientation, text size and power
   state it found, and checks that the sources, the pin and the fixture version did not change.

The coordinate is captured only when both launches recorded the same bytes, or, for a screen in a
sheet, the same pixels within the sheet, which both launches must show in the same place within the
frame. The dimmed screen around a sheet is not what the capture shows and is not compared: its
Liquid Glass rims can differ by one level between cold launches (owner decision, 2026-10-13).
`outcomes.json` then names the first launch's whole frame as `capture`, and the sheet, if any, as
`sheet`. A failed run still writes `outcomes.json`, with its error and each launch's result bundle,
attachments and, once checked, diagnostics and frame.

A frame is the screenshot the system renders, not the display's framebuffer that
`simctl io screenshot` reads. The framebuffer keeps Liquid Glass as the display last composed it,
so one screen's glass could differ by a level between cold launches; the system renders a
screenshot whole, so one screen gives the same bytes every time. The screenshot carries the
overridden status bar and no Dynamic Island capsule, and differs from the framebuffer only by a
level on some glass pixels (owner decision, 2026-10-09). The runner still uses simctl for the
Settings launch, which only has to be shown.

simctl freezes the status bar's date only for a full ISO time, `2026-01-01T09:41:00.000` with the
host's offset, which it reads in the host's time zone like the bar itself, so the bar shows 9:41
on any host. It derives the weekday as if the year were 2000, so iPad's bar reads "9:41 Sat Jan 1"
(the owner's choice of date). The marketing chrome stays in this runner and its outcomes, outside
the shared pin. A simulator whose status bar already carries overrides is refused, since clearing
the runner's own would remove them.

| Output | Contents |
|---|---|
| `outcomes.json` | Status, coordinate, pin SHA-256, fixture version, device, chrome, launches, `sheet` and `capture` |
| `environment-check/` | The pin validation's measurements and attachments |
| `settle/` | The screenshots of the Settings launch before the captures |
| `native/` | Each invocation's command, log, result bundle, attachments and the simulator's lifecycle |
| `launches/<n>/` | Launch n's frame, `frame.png`, the screenshot the test attached |

Every frame and result bundle shows real content: keep the output under `.capture/` and never
commit it.

## Record Live Text

`record-live-text.py` saves the Live Text the `reading-live-text` screen shows. It runs
`MarketingCaptureUITests/testRecordLiveText` once on the pinned iPhone, in English and light
appearance, with the `live-text-recording` scenario: the app opens the fixture's saved page in the
reader and runs Live Text through its own recognizer, request settings and grouping. The test
passes once the reader shows its recognition of the scene's Live Text page, with text, and attaches
the diagnostics, whose `liveText` carries every group and line:

```sh
python3 Scripts/visual/record-live-text.py \
  --fixtures .capture/marketing \
  --set nonexplicit \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/<new run directory>
```

`--fixtures` is the fixture output, not a version: the runner records the version `current` names
and publishes the record into the same output. As `capture-native.py` does, it validates the pin
against fresh measurements first, runs the test once without retries on the pinned model and
runtime, checks the attached diagnostics name the coordinate, and puts back the appearance and
portrait orientation it found. It then builds the record with the page image's SHA-256 and the
pinned model and runtime build, validates it as the fixture tools do, and publishes it with
`fixtures.publish_records`, unless the sources, the pin or the current version changed meanwhile.
`outcomes.json` names the published version. Record again after every acquisition, which starts a
version without a record.

### Recorded translation review

A Live Text record may additionally contain `translation`, with `sourceLanguage`, `targetLanguage`
and `entries`. Each entry has `id` (the recognized group UUID), `source` (the normalized text sent
to translation) and `target` (the recorded model response). The reader validates complete, unique
coverage of the translatable groups and exact normalized source text before replay. Original
recognition-only records remain valid for recording and diagnostics.

Translated captures reuse the normal image sampling, lettering removal, text fitting and Canvas
renderer. Readiness stays pending until that layout is installed; no translation model runs during
replay. Save genuine model responses and their recording evidence locally, and publish a new fixture
version through `fixtures.publish_records`. Use a coordinate whose language matches the record's target.
The current recording command still records recognition only; automatic translation recording and
locale-specific fixture selection for final generation are separate work.

## Standalone appshot path

The app exposes `AppshotCapture.xctestplan` to a private capture tool. The public source tree has no
dependency on that tool. Its actual SDK integration is available only in an explicitly prepared local
snapshot; the canonical checkout and public builds stay independent of private files.

### Public build

Create a self-contained snapshot with no capture SDK edges, then build from that source tree:

```sh
python3 -B Scripts/visual/prepare-local-capture.py --output .capture/public-build
xcodebuild -resolvePackageDependencies \
  -project .capture/public-build/EhPanda.xcodeproj -scheme EhPanda
swift package --package-path .capture/public-build/AppPackage resolve
xcodebuild build -project .capture/public-build/EhPanda.xcodeproj -scheme EhPanda \
  -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
xcodebuild build -project .capture/public-build/EhPanda.xcodeproj -scheme EhPanda \
  -configuration Release -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

Build the ordinary UI-test bundle with the shared `UITests` plan when that plan is declared by the
scheme. Run the app-hosted unit tests separately with the project's configured simulator destination.

### Explicit local capture

Set `CAPTURE_SDK` to an owner-supplied checkout containing `Package.swift`, `CAPTURE_CLI` to its
independently supplied executable, and `CAPTURE_FIXTURES` to an existing licensed fixture version.
Fixture and output paths passed to the runner must be absolute because the CLI runs with the copied
snapshot as its working directory.

```sh
python3 -B Scripts/visual/prepare-local-capture.py \
  --output .capture/local-build --sdk "$CAPTURE_SDK"
xcodebuild -resolvePackageDependencies \
  -project .capture/local-build/EhPanda.xcodeproj -scheme EhPanda
swift package --package-path .capture/local-build/AppPackage resolve
xcodebuild build-for-testing -project .capture/local-build/EhPanda.xcodeproj \
  -scheme EhPanda -testPlan AppshotCapture -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO

CAPTURE_FIXTURES=/absolute/path/to/fixtures/version
CAPTURE_OUTPUT=/absolute/path/to/new/capture-output
(cd .capture/local-build && \
  "$CAPTURE_CLI" capture \
    --filter 'device=iphone,locale=en,screen=home,appearance=light,set=nonexplicit' \
    --input "fixtures=$CAPTURE_FIXTURES" --output "$CAPTURE_OUTPUT")
```

The explicit snapshot composes the real SDK into both the Swift package and Xcode UI-test target.
It preserves the adapter's offline fixture validation, probe isolation, geometry checks and content
verification. Snapshot contents reflect the source tree at preparation time; after editing sources,
prepare a new output directory and build from that snapshot. The canonical manifest and project are
never rewritten by snapshot generation. Capture inputs, generated projects and evidence remain local
under ignored `.capture/` output.

### Approved website fixtures and manual image comment

The private fixture repository's `active-fixtures.json` points to the current index,
`website-capture-20261104.json`, via `websiteCaptureIndex` (owner-approved 2026-11-04). It supersedes
`website-capture-20261102.json`, which was removed with the fixture versions the new set does not use
(owner decision). Use the index for the approved 192-image matrix (two groups, six locales, two appearances, eight
screens), served by 118 files from **11 fixture versions**, all under `fixtures/versions/`. Resolve its fixture
paths against the private repository root: `routing[set][screen]` names the fixture behind each served file, and
Reading and Live Text name one per locale. Validate the selected immutable fixture with this repository's fixture
validator before capture.

**The third image comment is manually inserted screenshot data, not a comment posted on the
website.** Both groups use gallery 2758456 with its 13 original comments plus this synthetic
comment. The private `overrides/website-comments-20261102/override.json` records the exact
HTML, source/edited image files, hashes and reconstruction steps. Position three counts the
uploader's comment as position one. Keep comment ID `9000000001`, author `CedarComet91` and
timestamp fixed; the author was randomly chosen once, not on every capture.

The image came from gallery 4236534, comment 8715661. Its embedded Chinese subtitle was
removed with image generation at the owner's request. Replay maps the original image URL to
the approved edited PNG (`commentImage`, gallery 2758456, index 0, MIME `image/png`). Do not
fetch that URL again or regenerate the image when reproducing these screenshots.

Prefer the frozen fixtures. On an explicitly requested source refresh, insert the saved HTML
before the third original comment, or verify the existing synthetic ID instead of inserting a
duplicate. Preserve all original comments, include the edited image replay asset, and select
`commentsGallery` 2758456. Create and validate a new content-addressed version rather than
editing an existing version. Capture Comments at its initial scroll position; check that the
third image is fully visible and comment text, names and the image contain no Chinese. UI
labels still follow the selected locale.

Only these captures select Japanese titles for ja/ko/zh-Hant/zh-Hans; en/de use original titles.
Reading and Live Text share the same source book: en and de use the Japanese gallery 4217037,
the other locales the English gallery 4223235 (the index's `translationSource` names each locale's
source language). Live Text replays recorded Apple Translation results into the app's renderer for the
selected target locale; it is not evidence of an end-to-end live translation-button interaction.
The index records every approved image hash; screenshot files and review sites remain local.

Capture tooling belongs in this app repository; static inputs, the original acquisition archive
and the manual-comment override belong in the private fixture repository. Use an ignored local
output directory for captures and review sites.
