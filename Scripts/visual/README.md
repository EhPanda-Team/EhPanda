# Screenshot harness

This directory holds the tooling for EhPanda's screenshots, in four parts:

| Part | What it does | Where |
|---|---|---|
| Deterministic checks (Phase 19) | The checks that run on every push and are meant to block, and the policy tests that run nightly on both devices | "PR checks", "Nightly policy tests" |
| Screenshot review (Phase 19) | Draws the app's own screens in process; an advisory base-versus-head report on request; a one-off acceptance pass before a new language ships. No picture is kept between runs | "Snapshot matrix", "Local runs", "Advisory report", "Report", "Acceptance pass for a new language" |
| Rendering and capture harness (Phase 17) | The rendering pin, real marketing fixtures, capture launches and the Release isolation scan | "Selected UITests", "Release isolation", "Rendering environment" and the sections after it |
| Daily live check (Phase 19) | Runs the app's parsers on the live pages once a day | "Daily live check" |

Preview review by an agent is a separate aid and never an acceptance: see `preview-review.md`.

# Test plans and CI

`FeatureTests` runs the package tests and the app-hosted tests that need no capture coordinate. Among the latter is the `HostedViewTests` target: every test that lays a view out in a window lives there, because a window belongs to a scene and only a process inside the app has one (the `no_sceneless_window` lint rule). `UITests` runs the UI tests; it skips the capture-only suites (`CaptureIsolationUITests`, `MarketingCaptureUITests`), whose inputs a plain run does not have. `UITests-iPad` selects the cases only an iPad runs and sets `EHPANDA_IPAD_UI_TESTS`, which one of their classes waits for. `VisualTests` holds the app-hosted `VisualSnapshotTests` target's feasibility and geometry probes (`FullContentFeasibilityTests`, `GeometryTests`), driven by the native scripts below. `SnapshotMatrix` is the snapshot matrix (see "Snapshot matrix"); it is run locally and no workflow selects it. `LiveCheck` is the daily live check's test target; `FeatureTests` runs that target's offline tests (`LiveCheckOfflineTests`) as well, and skips its classes that wait for the opt-in. No assertion is disabled in any of them.

CI workflows:

| Workflow | Runs | When |
|---|---|---|
| `test.yml` | `FeatureTests` without command-line exclusions | push, dispatch |
| `lint.yml` | the tests of every script directory (found, not listed), including the catalog check, and the cookie-logging audit; then a clean build of every test plan's targets and SwiftLint over every module: a compiler warning or error, or a lint violation of any severity, fails it, except a warning located inside a third-party package (`Scripts/lint/lint_check.py`); a break of the app-storage isolation rule fails it too (`Scripts/lint/app_storage_isolation.py`) | push, dispatch (as `test.yml`) |
| `platforms.yml` | the package and the app built for macOS and for the visionOS Simulator, in two jobs, `Build macOS` and `Build visionOS` (`Scripts/lint/platform_build_check.py`): a build error or a compiler warning in this repository's code fails a job, and a warning inside a third-party package is listed and allowed; it builds only, no test runs on either platform, and no commit message skips it | push, dispatch, and every `pull_request` (a pull request from a branch of this repository is built by its push run and again by its `pull_request` run) |
| `ui-tests.yml` | the UI tests: `UITests` on the iPhone and `UITests-iPad` on the iPad, which include the native visual policy tests. It reports and blocks nothing; a test runs once, except that a failure of XCTest's own app-lifecycle operations alone gets one rerun (`Scripts/ui-tests/lifecycle_rerun.py`); its summary lists the tests that passed it and fails on a skip nobody accounted for (`Scripts/ui-tests/report.py`) | nightly, dispatch, push to `ci/ui-tests` |
| `live-check.yml` | the daily live check | daily, dispatch, push to `ci/live-check` |

Phase 17's manually dispatched capture workflow and its per-coordinate regression flow are gone: the snapshot matrix and the advisory report replaced them. No workflow captures or compares pictures.

# PR checks

Every push to a branch runs `test.yml`, `lint.yml` and `platforms.yml`. Together they are the checks that are meant to block a merge, and none of them compares pixels or reads a stored picture:

- **Platform builds.** `platforms.yml` builds the package and the app for macOS and for the visionOS Simulator, one job each, named `Build macOS` and `Build visionOS`. A job fails when the SDK of its platform is missing from the runner image, when a build fails, or when the build prints a compiler warning in this repository's code. No test runs on those platforms. The job names are the required check names of the `develop` and `main` rulesets and must not change. The workflow has no filter on the paths of a change, no cancelling group and no commit-message skip, so a required check always reports. Neither job has a condition: a job that a condition skips reports success for a required check, so every pull request builds, and one from a branch of this repository is built twice, by its push run and by its `pull_request` run, on purpose.
- **Reducer and feature tests.** `test.yml` runs the `FeatureTests` plan: the package tests, the app-hosted `HostedViewTests` pins and the catalog text measurement below.
- **String catalog check.** `Scripts/catalog/check_catalogs.py` reads every `.xcstrings` catalog and the locales the project ships (`knownRegions`), and reports one line per broken rule: `missing-locale`, `non-translated`, `not-translated`, `empty-value`, `specifier-mismatch`, `bare-numeric`, `string-substitution` and `plural-categories`. It exits 0 when clean, 1 on a problem and 2 when it cannot read the catalogs, so it cannot pass by not having looked. It has no list of skipped keys, catalogs or locales. `lint.yml` runs it through `Scripts/catalog/test_check_catalogs.py`, which includes a test over the real repository.
- **Catalog text measurement.** `CatalogTextTests` (a test-only module, `CatalogTextSupport`, and no hosted view) measures the single-line width and height of every catalog string in every shipped locale at the text style its view uses, at Large and at accessibility5, and picks for each key the widest locale, the tallest and, once such a language ships, the widest right-to-left one. The text style of a key is its role in `Scripts/catalog/catalog-text-roles.json`: `body` unless the manifest says otherwise (`caption`, `subheadline`, `footnote`, `headline` and `title2Bold` are the other roles). The test fails on a manifest entry whose key, role, style or weight does not exist. `CatalogTextCalibrationTests` hosts five keys in all six locales as a real `Text` and fails when the measurement is more than 1 pt off.
- **Hosted layout pins.** The tests of `AppPackage/Tests/HostedViewTests` pin layout defects already found. A pin that runs in more than one locale takes its locales from `CatalogText.pinLocales(for:)`: `en` and then the picks of the keys the view shows, four at most (a key whose picks do not fit fails its own test, naming the key). A pin reads its edges in the locale's reading direction (`LeadingEdge`). The pins are not full coverage: a hosted case costs about 1.1 s.

That these checks must pass before a merge is a repository setting (branch protection) that the owner controls; nothing in the repository sets it.

# Nightly policy tests

`NativeVisualPolicyUITests` holds the native visual policy checks that snapshots cannot make because they are transitions: cold entry and live text size changes at Large, AX1, AX3 and AX5, search focus, query and tab through sizes and turns, the setting marks and title, the reader toolbar's priority at every width, and the anchoring of dialogs and menus through turns.

- **Where they run.** `ui-tests.yml` runs them nightly on both devices: the iPhone leg runs the whole `UITests` plan and the iPad leg runs `UITests-iPad`, which selects each of the ten methods by name. A repository test (`test_the_ipad_plan_selects_every_native_visual_policy_test` in `Scripts/ui-tests/test_report.py`) fails when a method is missing from the iPad plan, and the iPad leg's accounting (`report.py --expect`) fails the job when a selected test does not run.
- **Blocking.** They block nothing: no branch rule reads the workflow and no release waits for it. A failed night fails the job, and GitHub notifies whoever it notifies for a scheduled run.
- **One retry.** A run the simulator lost before its tests (`Scripts/visual/snapshot_infra.py`: a runner that never launched, a clone that did not boot) is made once more on fresh clones. A run whose tests failed is never run again, and no test is run a second time.
- **Parallelism.** XCTest's parallel testing stays as the plans set it: on.

# Snapshot matrix

The matrix draws each scenario's real view, with its real reducer and the app's preview dependencies, inside the app-hosted test's real key window (Path B, "in-process"). The test waits until the window has been unchanged for 500 ms, draws it with `window.drawHierarchy(afterScreenUpdates: true)` and compares the image with swift-snapshot-testing's `.image` strategy. Content is the synthetic public fixture set (`PublicVisualFixtures`, `FixtureArtwork`): no real gallery, title or account detail.

- **Inventory.** `AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json` (schema 2) lists every scenario and its not-applicable rules, each with a reason. `python3 Scripts/visual/snapshot_matrix.py --totals` prints the current totals: 177 scenarios, 25,488 coordinates, 360 not applicable (five by-design rules, 72 each), 25,128 expected pictures. `ScenarioInventoryTests` fails on any inventory ID without a factory. What a process cannot draw is listed under `notCaptured`: the keyboard, live web content, the share sheet and the file importer.
- **Coordinates.** Six languages (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) times three text sizes (`xSmall`, `large`, `accessibility5`) make the **18 configurations** of `AppPackage/Tests/SnapshotMatrix.xctestplan`, named `<locale>-<size>`, for example `en-large`. A configuration carries the language and size for its process. Inside the process each scenario is drawn in portrait and landscape and in light and dark, on iPhone Air and on iPad Pro 11-inch (M5): 144 pictures per scenario. iPadOS refuses an in-process turn, so an iPad process captures one orientation, and the device is turned first with `VisualCaptureOrientationUITests`.
- **Per-view snapshot files.** Each view declares its states in its own `AppPackage/Tests/VisualSnapshotTests/Snapshots/<View>ViewSnapshot.swift`, an `enum` that conforms to the test-only `SnapshotProvider` protocol (shaped like `PreviewProvider`; previews stay `#Preview`). A `SnapshotState` holds the scenario ID (unchanged, so keys and picture paths do not change), its `heights` (`PageHeights`) and the `ScenarioFactory` that builds the real view, signs in, loads artwork and performs its steps. The steps are of two kinds, each marked by its argument label: `still:` for a step that only lets the page finish and hold still (it stops a spinner or a caret's blink, or waits for a keyboard, an alert or a glass shadow the state brought up) and `interact:` for a step that operates the page (a tap, a menu or confirmation dialog opened, scrolling, typing). Swift has no type discovery, so `ScenarioCatalog.providers` lists the providers, and `ScenarioInventoryTests` fails until that list and `scenarios.json` agree. Nothing here reaches Release.
- **Tall window and check.** After the turn, each picture is taken in the key window resized to the scene's width and the committed height of its coordinate (`PageHeights`: one value per device, orientation and text size, the tallest of the six languages and both themes; `.screen` keeps the device height for a page that never scrolls or fits; `.viewport(reason:)` keeps it, without the `page-height` check, for a page the owner exempted from the full-page rule, with their words as the reason). The height is fixed in the source and never measured or changed during a run. The window keeps the viewport's status bar (a companion window), safe area and size classes, and the viewport sampling is frozen and verified against the native read; a picture above 8191 device pixels is composed from native-size reads. In candidate mode a page whose scroll content needs more fails as `page-height: needs <n> pt, committed <m> pt` and keeps its picture, and that failure is not retried; when the scroll view that sets the need avoids a keyboard that is up, the reason ends `, cannot-cover:keyboard` (a classification: no height covers such a page, and the picture is kept); when a popover's source lies outside the scene's bounds (which stay at the screen's size while the window is taller, so UIKit draws no arrow for it), the reason ends `, cannot-cover:popover` (`page-height: needs <n> pt, committed <m> pt, cannot-cover:popover`, also when the need is not above the committed height), after `, cannot-cover:keyboard` where both hold. Compare mode compares the pictures only and runs no `page-height` check . A page shorter than the screen keeps the screen height. The order of a tall picture is: host, `still` (at screen size), native settle, freeze and verify, grow, `interact` (in the grown window, so a popover anchors on its control), settle, capture, check. On the screen-sized path `still` and `interact` run back to back, still first.
- **Comparison.** Strict: pictures are 1x, precision 0.9999, perceptual precision 1, applied everywhere (`HostedWindowCapture`). The advisory report and the acceptance pass record pictures in candidate mode and compare them afterwards with the same settings; compare mode (`--mode compare --refs DIR`) checks a local run against pictures an earlier local run recorded. A picture that differs or times out is captured and compared once more before it counts as failed, and a picture that passed only on the retry is marked `flaky` in `results.jsonl`.
- **Results.** Each run writes `results.jsonl`, one line per coordinate with its status (`passed`, `recorded`, `changed`, `missing-baseline`, `timeout`, `error` or `notApplicable`), attempts, seconds and flake flag. The key is `scenario__locale__size__orientation__family__theme`. A line whose attempt failed has a reason: the last attempt's, then the first attempt's (`attempt 1: …`, kept on a picture that passed on the retry too), then which of its test's pictures it was (`picture 1 of 2`). A user step's own reason names the check it failed and ends with `waited=<s>s turned=<s>s polls=<n> [stall=<s>s/<kind>] process=<s>s`: how long the attempt waited, how long the process's main run loop turned meanwhile, how many times it looked, the longest stretch in which the main thread did not come back (`blocked`: held while the process ran; `frozen`: the process itself was not run), and how long the test process had run. The advisory report lists the reason beside an unrecorded key.
- **Step waits.** A user step waits for a real condition, and its allowance is counted in time the main run loop turned, not on the wall clock: a stretch without a turn counts for at most one second, and no step waits more than 120 s of wall clock (`StepBudget`). A hosted runner stopped the main thread for 15 to 172 s inside such waits (run 43621303643), and a wall-clock deadline ran out before the step could look again.
- **Stalls.** Each matrix process writes every stretch of more than 2 s in which its main thread did not turn, with the coordinate it was capturing and the main thread's stack sampled by a watchdog thread during it, to `logs/main-thread-<pid>.log`, and the call stack of every text field or view that ended editing.
- **Pins.** Rendering follows `regression-environment.json` (below), which pins the devices and their sizes. No picture is compared with one from another run: the advisory report compares two sides captured in one run on the same simulators.

# Local runs

`run-snapshot-local.sh` runs chosen matrix classes on the local simulator in one configuration and mode:

```sh
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> \
  --mode candidate --out DIR
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> \
  --mode compare --refs DIR --out DIR2
```

- `--device` is `phone` or `pad`: the `EhPanda iPhone Air` and `EhPanda iPad Pro 11-inch (M5)` simulators, found by exact name. `--simulator NAME` names another for either device, never a prefix match, because other sessions on the host keep their own `EhPanda iPhone Air (<suffix>)`.
- `--config` is one or more `<locale>-<size>` configurations, comma separated, run one after another in one invocation. `--classes` names the matrix classes to run (`snapshot_matrix.classes()` lists them all).
- `--mode candidate` records every picture and compares nothing. `--mode compare --refs DIR` compares the pictures with those an earlier local run recorded.
- `--orientation` selects one orientation. An iPad process captures one orientation (iPadOS refuses an in-process turn), so on the iPad the script turns the device first with `VisualCaptureOrientationUITests`; the iPhone captures both in process.
- `--scenarios IDS` captures only those scenarios (comma separated IDs), and `--themes light|dark|light,dark` only those appearances. An empty list, an empty element or an unknown theme is a usage error (exit 2).
- `--shift SCENARIO` offsets that scenario's root by one point: a controlled change for proving that a report shows what it should.
- `--root DIR` builds and runs the capture in the project tree at DIR, which must hold `EhPanda.xcodeproj` and `AppPackage/Tests/SnapshotMatrix.xctestplan` (exit 2 otherwise). It lets one script capture two commits' trees; the iPad turn still runs from the script's own checkout.
- `--workers N` (1 to 9) runs the classes on N parallel-testing clones. An iPad landscape run takes no `--workers`: clones boot in portrait.
- Capture is serial. Without `--workers`, the capture runs one class at a time on one simulator (`-parallel-testing-enabled NO`). This is the owner's decision of 2026-11-30 (OQ-7), in the owner's words "One at a time", and it is scoped to the advisory and acceptance capture invocations (the SnapshotMatrix test run) only: every other test stays parallel, and the iPad turn keeps its own approval of 2026-11-22.
- Every capture carries a per-test allowance of 300 s (600 s at most), which ends a process that never comes back.

Runs on different simulators may overlap: the iPhone and the iPad at once, or two configurations on two simulators named with `--simulator`, each run with its own `--out`. A run holds its simulator from start to end, so a second run on the same simulator waits for the first. Builds go one at a time, and each run tests its own copy of the products (`<out>/products`, removed when the run ends). No run waits for an `xcodebuild` outside this script.

The script fails on a failed or empty run or on any changed, missing (compare), timeout or error picture. Every local result is advisory: nothing it records is kept, approved or compared with a run on another Mac.

**Committed heights.** The heights of the tall window come from measurement, never by hand and never from a comparison. `--measure-heights` (instead of `--mode`) runs the chosen classes in the measuring mode: no picture is taken, and each coordinate gets one line in `<out>/heights.jsonl` with the window height its page needs as `measured`, or `cannot-cover`, `did-not-converge`, `error` or `notApplicable`. The page is hosted again at each taller height, in the capture's order (a fresh hosting, `still` at screen size, the window grown, `interact`, settle, the need read), the window's own height first and at most 12 taller hostings. `cannot-cover` covers a scroll view that keeps its height while the window grows (`cannot-cover:<class>`), one that avoids a keyboard that is up (`cannot-cover:keyboard`, found at the first hosting) and a popover whose source lies outside the scene's bounds (`cannot-cover:popover`, found at the first taller hosting). The run fails on a missing or empty file or on an `error` or `did-not-converge` line. Measuring runs over every language, both themes and both devices are turned into heights in four steps:

```sh
Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> --measure-heights --out DIR
python3 Scripts/visual/snapshot_heights.py propose --runs DIR... --out PROPOSAL.json
python3 Scripts/visual/snapshot_heights.py apply --proposal PROPOSAL.json [--only ID,ID]
git diff AppPackage/Tests/VisualSnapshotTests/Snapshots   # review, then commit
python3 Scripts/visual/snapshot_heights.py check-sources
```

`propose` takes, per scenario, device, orientation and text size, the tallest need over the six languages and both themes, rounded up to whole points and never under the device height; it refuses a group with a missing coordinate and lists `cannot-cover`, `did-not-converge` and `error` lines as findings, whose groups get no value. `apply` writes the canonical layout into the `heights:` argument of each named state (and `import CoreGraphics` where a file commits heights), and refuses a scenario whose twelve values are not all in the proposal. `check-sources` fails on a value under the device height, a non-integer, a literal that is not the canonical layout, a duplicate ID or an ID set unlike `scenarios.json`. When a view later outgrows its height, the capture fails that picture as `page-height: needs <n> pt, committed <m> pt` and the advisory report lists the key as unrecorded; raising the value is a source change.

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

# Report

`snapshot_report.py` writes a static offline HTML page: no stylesheet, script, font or image leaves the report directory, every text goes through `html.escape`, and only the pictures it shows are copied under `img/`. It has two modes.

- **Advisory.** `--advisory FILE --out DIR` renders the document that `snapshot_variation.py advisory` writes; `snapshot_advisory.py` does both (see "Advisory report"). Only changed pictures are shown, each as base, head and difference, largest change first, and a key that exists on one side only shows its one picture.
- **Flagged only.** `--run DIR [--run DIR ...] --flags FILE --flagged-only --out DIR` shows only the pictures that `snapshot_precheck.py` flagged in capture runs, each with its flag notes, in key order, with the flags counted by check and the pictures checked. An empty flags file renders a "nothing flagged" section. It is the report of the acceptance pass (see "Acceptance pass for a new language"). A flagged key that no run recorded, a run without `results.jsonl` and a key recorded by two runs exit 1.

```sh
python3 Scripts/visual/snapshot_report.py --advisory DIR/advisory.json --out DIR/report
python3 Scripts/visual/snapshot_report.py --run RUN_A --run RUN_B --flags CHECK/flags.json --flagged-only --out DIR/report
```

# Acceptance pass for a new language

Before a new language ships, one pass captures every scenario in that language at Large and AX5, runs the machine checks over the pictures, and puts the flagged pictures in front of the owner, who decides whether the language ships. No picture is kept: the run directory is deleted after the decision. The pictures are synthetic fixtures (`PublicVisualFixtures`) and the run stays local; upload nothing from it. The pass was rehearsed on Japanese (`19-44-ACCEPTANCE-REHEARSAL.md` in the Phase 19 planning directory): iPhone and iPad portrait, Large and AX5, 1,044 of 1,048 pictures recorded, 92 flagged, and the owner's answer recorded verbatim, so that record is the model for a new one.

**Edits a new language needs first.** None of them is automatic, and the capture fails or silently skips the language until all are made:

1. `LOCALES` in `Scripts/visual/snapshot_matrix.py`.
2. `SnapshotCoordinate.locales` in `AppPackage/Sources/VisualSnapshotSupport/SnapshotCoordinate.swift` (a Python and Swift contract: `SnapshotConfiguration` accepts only the locales listed there).
3. Two configurations in `AppPackage/Tests/SnapshotMatrix.xctestplan`, `<locale>-large` and `<locale>-accessibility5`, copied from an existing pair and carrying the new language's `-AppleLanguages` and `-AppleLocale`, `-UIPreferredContentSizeCategoryName` `UICTContentSizeCategoryL` or `UICTContentSizeCategoryAccessibilityXXXL`, and the same four environment variables (`EHPANDA_UITEST_STUB_NETWORK`, `EHPANDA_VISUAL_TEST_HOST`, `EHPANDA_SNAPSHOT_CONFIGURATION` set to the configuration's name, and `SWIFT_DETERMINISTIC_HASHING`). Add `<locale>-xSmall` too when the language is to join advisory slices at that size: `snapshot_matrix.configurations()` lists all three sizes.
4. The configuration count in `Scripts/visual/test_snapshot_matrix.py`: the assertion of 18 configurations becomes 21, and the 144 coordinates per scenario in the test above it become 168.
5. The pre-check's `LANGUAGES` in `Scripts/visual/snapshot_precheck.py`: the Vision recognition languages of the new locale, then English.
6. The catalogs: every key filled in the new locale, and the region known to the project, so that `Scripts/catalog/check_catalogs.py` checks it. The check must pass before the pass starts.

**Capture.** On the two simulators, one `run-snapshot-local.sh` run per device, every class of `snapshot_matrix.classes()`, both configurations in one invocation, portrait. `<locale>` is the new locale and `W` a directory inside `.capture/`:

```sh
CLASSES=$(python3 -c "import sys; sys.path.insert(0, 'Scripts/visual'); import snapshot_matrix; print(','.join(snapshot_matrix.classes()))")
Scripts/visual/run-snapshot-local.sh --device phone --config <locale>-large,<locale>-accessibility5 \
  --classes "$CLASSES" --orientation portrait --mode candidate --out "$W/iphone"
Scripts/visual/run-snapshot-local.sh --device pad --config <locale>-large,<locale>-accessibility5 \
  --classes "$CLASSES" --orientation portrait --mode candidate --out "$W/ipad"
```

That is 1,048 pictures for one language (524 per device), captured serially. Add landscape (`--orientation landscape`, into its own output directory) for a language with tall glyphs or a right-to-left script, where it brings the total to 2,104. A picture that ends as `page-height: needs <n> pt, committed <m> pt` means the new language needs a taller window than the committed one: measure the heights again (see "Committed heights") before the pass. A capture that exits 1 with error lines still records the rest; the error keys are listed in the record and not retried.

**Pre-check.** The machine checks read the recorded pictures of every run directory (`--run` is repeatable; a key recorded in two runs is an error):

```sh
python3 Scripts/visual/snapshot_precheck.py --run "$W/iphone" --run "$W/ipad" --out "$W/check"
```

It writes `flags.json`, `checks.json` and the probe cache under `--out`. The checks are `uniform`, `placeholder`, `size-outlier`, `same-as`, `same-in-both-themes`, `truncated`, `untranslated`, `real-content` and `unreadable`, and `committed-height` when given `--heights FILE` from `snapshot_heights.py export --out FILE`. `size-outlier` and `same-as` compare languages and are weaker for one language alone. In dark pictures `placeholder` has a known false positive: the raised background has the placeholder's colour. A picture taller than its device's screen is read in screen-high bands. `--sheets DIR` also draws contact sheets of 16 pictures each.

**Report.** The owner sees only the flagged pictures:

```sh
python3 Scripts/visual/snapshot_report.py --run "$W/iphone" --run "$W/ipad" --flags "$W/check/flags.json" --flagged-only --out "$W/report"
```

**Decision.** The owner reviews the flagged report and decides whether the language ships and which pictures need a fix. A real defect is fixed at its cause and the pass is run again for the fixed part; nothing is waved through. The owner's answer is recorded verbatim, with its date, in a short record under the phase or milestone that adds the language, beside the command, the counts and the flags. No answer is ever written on the owner's behalf.

**Right-to-left languages.** For the first right-to-left language the pass adds a manual check of mirrored layout over every scenario, because the pre-check cannot see mirroring: leading and trailing edges, directional icons, text alignment, the order of numbers and Latin runs, and scroll and page direction cues. Capture landscape as well, and review the pictures themselves, not only the flagged ones. The Front Page cell is not right-to-left safe yet (its fields are placed from the left edge and do not mirror), so the hosted pin of that cell will fail for the first right-to-left language, and that cell needs its fix first.

**Cleanup.** After the decision, delete the run directories, the check output and the report (`rm -r "$W"`), and make sure nothing of the run was committed, pushed or attached.

## Representative stress subset (`LOCALE-08`)

Shipping 47 app languages does not multiply the 6-locale pixel-comparison baseline (`SnapshotMatrix.xctestplan` keeps its 18 `<locale>-<size>` configurations and 144 coordinates per scenario in `snapshot_matrix.py` and `contracts.py`). Instead, `LOCALE-08` exercises a representative 10-locale stress subset (`STRESS_LOCALES` in `snapshot_precheck.py` and `snapshot_advisory.py`):

- **RTL scripts (3):** `ar` (Arabic cursive), `he` (Hebrew), `ur` (Urdu Nastaliq vertical ascent/descent)
- **Long European text (3):** `de` (German), `ru` (Russian), `el` (Greek)
- **Tall Indic / Southeast Asian scripts (2):** `ml` (Malayalam), `th` (Thai stacked marks without word spaces)
- **CJK baseline coverage (2):** `ja` (Japanese), `zh-Hans` (Simplified Chinese)

Targeted RTL and longest-text verification combines three tools without inflating the pixel baseline:

1. **Advisory `--with-picks`:** `snapshot_advisory.py --with-picks` invokes `CatalogTextTests` to identify the widest, tallest, and widest-RTL catalog picks at `accessibility5`. Baseline-covered locales (such as `de` or `ja`) join the advisory slice automatically; picks outside the 18 baseline configurations (such as `ar`, `ur`, or `ml`) are reported transparently under `header.skippedPicks` so they can be inspected via targeted UI or hosted stress runs.
2. **Precheck OCR hints:** `snapshot_precheck.LANGUAGES` provides Vision OCR language hints for every locale in `STRESS_LOCALES`, enabling `truncated` and `untranslated` checks on any stress-locale capture directory.
3. **UI & hosted stress launches:** `EhPandaUITests/Support/LocalizedLaunch.swift` exposes `LocalizedLaunch.StressLanguage` and `LocalizedStressLaunch` across all 10 `STRESS_LOCALES`, complementing `HostedViewTests` (`RTLAndTallScriptLayoutTests`) and `CatalogTextTests` (all 47 locales `usesLastResort == false`).

# Daily live check

`.github/workflows/live-check.yml` runs `Scripts/live-check/run-live-check.sh --mode hosted` once a day (04:17 UTC), on dispatch, and on a push to `ci/live-check`. `DailyLiveCheckTests` (the `LiveCheck` plan; its guard-free `LiveCheckTests` target skips unless `EHPANDA_LIVE_CHECK=1`) reads as a guest, with GET only and 5 seconds apart, the front page, search, Popular, Toplists, a gallery, its reader page and first image, tag suggestions and the Report form page, and runs the app's own parsers on them. Watched, Favorites and ExHentai are skipped until the owner supplies a sign-in secret. Each page is classified `ok`, `unreachable` (a Cloudflare challenge, an IP ban page, a timeout or a 5xx: never a parser failure) or `parser` (a fixed expectation ID). `results.json` (schema 1) holds fixed enums only.

`report_issues.py` opens one `Live check: <Page> parser` issue per broken page, comments while it stays broken and closes it on the next `ok`; three unreachable runs in a row open `Live check: cannot reach the site`. The repository is public, so issues and logs carry page names, statuses and fixed sentences, never a URL, title, gallery ID, header or body. The runner is GitHub's hosted Mac (owner decision; the probe found the site reachable). A `launchd` template for a Mac runner is `Scripts/live-check/live-check.plist.template` (not installed). Tests:

```sh
python3 -B -m unittest discover -s Scripts/live-check -p 'test_*.py'
```

GitHub runs scheduled workflows only from the default branch and turns a public repository's schedules off after 60 days without repository activity: re-enable it from the Actions page ("Enable workflow") or with any push. The first scheduled run, the previous-results path and the first real issue can be confirmed only after the merge to `main` (`19-16-DEPLOY.md`, "Pending after merge").

# Preview review

An agent can look at an existing preview with Xcode's preview tools; the procedure, its limits and the validator (`validate-preview.py --response PATH --expected-environment PATH --output DIR`, tests in `test_preview.py`) are in `preview-review.md`. A preview render is evidence of nothing in the snapshot check: it never replaces snapshot acceptance.

# Selected UITests without retries

Use the same native Gate for individual Phase 17 validation selections:

```sh
python3 -B Scripts/visual/run-single-pass.py --device "$PHONE_UDID" \
  --only-testing EhPandaUITests/VisualCaptureOrientationUITests/testRotateToPortrait \
  --output .capture/single-pass-phone
```

Run the tablet command afterward with its current UDID and a new output directory. Repeat `--only-testing` to combine selectors. Each invocation builds for a generic simulator, copies the built xctestrun through `Gate.single_pass_run`, enumerates the actual compiled selection, and executes those methods once through `Gate.run`. No source test plan is changed. Enumeration errors, zero or duplicate tests, a disabled requested method, an unmatched selector, failures, skips, repetitions, unexpected test identities or a different count fail the run. Required capture fixtures and scene context still belong to the producer task; use the native capture runners for their scene preparation.

Test discovery and execution wait for other `xcodebuild`/`xctest` processes, without signaling them; the generic build can proceed independently. The command restores the original content size and Booted/Shutdown ownership. Commands, logs, exit codes, build/test result bundles, enumeration and expected identities remain in the new output directory. The build must have zero warnings/errors. `--output` defaults to `.capture/single-pass/<timestamp>`; `--derived-data` defaults to `<output>/DerivedData`, or can name a dedicated directory reused by serial invocations. Build and test logs stay in the specified directories.

# Release isolation

`verify-release.py` proves a Release build ships, links and activates no capture, UI-test or snapshot facility. Build the Release simulator app with link maps in a new DerivedData directory, keeping the full log:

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

Keep `CLANG_COVERAGE_MAPPING=NO`: the scheme's test plans gather coverage, so a plain `build` inherits `CLANG_COVERAGE_MAPPING = YES` and compiles Release with profile counters, which the shipped archive does not carry (`-enableCodeCoverage` is refused outside testing). Build the Debug control the same way with `-configuration Debug` into its own DerivedData directory and log.

Pass `--link-map` for the final binaries: `EhPanda-LinkMap-normal-<arch>.txt` and `ShareExtension-LinkMap-normal-<arch>.txt` under `Intermediates.noindex/EhPanda.build`, each architecture. A package target's own link map is a partial link that the app's map already lists. The scanner fails on:

- a bundle file named like a test bundle, fixture, snapshot reference, `.debug.dylib` or HTML page;
- any bundle file holding a capture, UI-test or snapshot string: an `EHPANDA_` or `APPSHOT_` key, `capture_diagnostics`, `EhPandaCapture`, a capture or UI-test type name, `SnapshotTesting` or `XCUI`;
- a linked object file or library of a test or snapshot framework (`XCTest`, `Testing`, `XCUIAutomation`, SnapshotTesting), or a live (not dead-stripped) symbol naming one of those types; an empty object file of a DEBUG-only source is not linkage;
- a log without `** BUILD SUCCEEDED **`, without a target dependency graph, with a Debug product path, with a forbidden target in the graph, or with a compiler invocation that defines `DEBUG` or instruments coverage.

`XCTest` text alone is not a finding. swift-issue-reporting and swift-case-paths keep strings such as `XCTestConfigurationFilePath` in Release to detect a test host at run time; linking XCTest is what would ship it.

`UITestAutomation` is the one capture-side name Release keeps: an inert shell whose `shouldDetectClipboardURL` is `false` and whose `prepareIfNeeded` is empty outside DEBUG, because Release call sites read them. Its name is moved to `accepted` (kind `inert-shell`) only while every live symbol carrying it is the shell's type metadata or those two members. Any other member, such as `prepare(environment:)`, fails the scan, and so does the name without link-map evidence.

The log's resolved-package list covers the whole project, test targets included, so a package such as `swift-snapshot-testing` there is recorded as `resolutionOnly`, never a finding by itself: the graph and link map decide linkage.

With `--device`, the scanner installs the app and launches it with every capture and UI-test key set to a value a DEBUG build refuses (`PROBE_ENVIRONMENT`). The Release process must still run after `--wait` seconds. With `--debug-control`, the same launch of a Debug app must end, which proves the probe would activate capture if Release read it. The launch talks to the app's normal servers, so keep no screenshot of it. The report is `release-isolation.json` in `--output`; the exit is 1 on any finding.

# Rendering environment

`regression-environment.json` is the tracked, immutable rendering contract shared by the snapshot matrix, CI and marketing. It was authored from successful real measurements after 17-24 Task 1 committed its producer. Validation never regenerates or rewrites the pin. Run-local `environment.json` files are observations, not alternative pin inputs.

## Measure the current environment

From the repository root, select Xcode and run:

```sh
export DEVELOPER_DIR="/Applications/<pinned Xcode>.app/Contents/Developer"  # the pin's toolchain.xcode
python3 -B -m unittest discover -s Scripts/visual -p test_environment.py
python3 -B Scripts/visual/environment.py measure --output .capture/environment-measurement
```

Use a new output directory for each run. `--derived-data PATH` is optional; by default the command queries the project's simulator build settings for its normal DerivedData directory. The command resolves current simulator IDs from the model and runtime metadata and the visual simulators' names: exactly one available simulator named `EhPanda Visual iPhone Air` and one named `EhPanda Visual iPad Pro 11-inch (M5)`, each of its model on that runtime. Simulators of the same model under other names are ignored. It never uses a historical UDID or a previous `.capture/` directory to select a destination.

`GeometryTests.swift` belongs to the existing app-hosted **VisualSnapshotTests** target in **VisualTests.xctestplan**. The probe creates a full-size real window through FullContentHost, waits for stable native geometry and records actual points, pixels, safe areas, scale, size classes, appearance and system font metrics. It rejects a hardware rectangle mismatch rather than resizing the window to an expected value. The rectangles are 1260×2736 pixels for iPhone Air and 1668×2420 for iPad Pro 11-inch (M5), with axes exchanged in landscape.

The command reuses the verified native invocation and simulator lifecycle code in `Scripts/verify-full-content-capture.py`. It builds VisualTests and UITests, then runs phone followed by tablet, one xcodebuild at a time. A native UI test rotates the device before each hosted geometry invocation; another restores portrait afterward. Test repetition policies are removed from run-local xctestrun copies. Missing, failed, skipped, repeated or misattributed tests/attachments fail the command. Original text size and Booted/Shutdown ownership are restored, including on errors.

Each successful run retains four named `phase17-geometry` JSON attachments and their xcresults, plus six rotation/restore results, complete logs, commands, source hashes and simulator lifecycle records. `environment.json` separates public rendering characteristics from local destination IDs and evidence paths. It records exact Xcode/Swift and SDK versions, runtime identifier/build, model/hardware identifiers, both orientations and deterministic reference settings. Its source digests identify the measurement producer; its timestamps are run metadata and do not enter the pin.

## Validate the tracked pin

```sh
python3 -B Scripts/visual/environment.py validate \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/environment-pin-check
```

Validation reads the explicitly supplied pin, resolves fresh IDs by its model and runtime and the visual simulators' names, measures both families and orientations again, and compares every pinned characteristic. The output records the original pin bytes' SHA-256 as `pinSHA256`. Success requires the input bytes to remain unchanged. A mismatch produces a separate failed observation with an actionable field path; it never repairs or updates the pin. A run-local observations file is rejected when supplied as `--environment`.

If validation fails, inspect its error and retained results. Select the pinned Xcode, install the matching runtime, and ensure each visual simulator exists exactly once (see below). Correct configuration drift before retrying into a new output directory. A deliberate rendering-contract change requires explicit new measurement, review and a separate tracked pin edit; ordinary validation and CI do not perform that edit.

The current reference settings are English (`en_US`), GMT, fixed fixture date 2025-01-01T00:00:00Z, system fonts, Large Dynamic Type, light appearance and disabled animations. The text size comes from the simulator/app setting, not a window override. Font names, point sizes and line heights for body, caption1 and title1, Bold Text, legibility weight and display gamut are observed and pinned. The locale, appearance and Dynamic Type matrix axes are later capture inputs; validating this reference environment does not reduce their approved coverage.

Reduce Motion is pinned on (owner approval, 2026-10-06). Disabling UIView animations does not reach time-driven Metal animation such as the dark Home card's gradient, which the app freezes only under Reduce Motion; without it a capture can race the gradient's bloom.

Visual runs use two simulators of their own on the pinned runtime, named so that no other work on this host shares their settings or adds an ambiguous match (owner decision, 2026-10-08). Create them once:

```sh
xcrun simctl create "EhPanda Visual iPhone Air" \
  com.apple.CoreSimulator.SimDeviceType.iPhone-Air com.apple.CoreSimulator.SimRuntime.iOS-27-3
xcrun simctl create "EhPanda Visual iPad Pro 11-inch (M5)" \
  com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M5-12GB com.apple.CoreSimulator.SimRuntime.iOS-27-3
```

The pin also depends on device settings that a new or erased simulator does not have. Validation detects each one; set them on the visual simulators instead of editing the pin:

| Setting | Pinned value | Set on a booted simulator |
|---|---|---|
| Reduce Motion (both) | on | `xcrun simctl spawn <udid> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true` |
| iPhone system appearance | dark | `xcrun simctl ui <udid> appearance dark` |
| iPad multitasking (bottom safe area 25 pt) | Full Screen Apps | `xcrun simctl spawn <udid> defaults write com.apple.springboard SBMedusaMultitaskingEnabled -bool NO`, then reboot |
| Text size of marketing captures (both) | Large | `xcrun simctl ui <udid> content_size large` |

Read each setting back after a reboot: a simulator's first boot can reset Reduce Motion, so set it again if it reads 0. Return each simulator to its original power state afterwards; the runner restores only the state it found.

Measured native geometry at the initial pin:

| Family | Orientation | Points | Pixels | Insets top/left/bottom/right | H/V size class |
|---|---|---|---|---|---|
| iPhone Air | Portrait | 420×912 | 1260×2736 | 68/0/34/0 | compact/regular |
| iPhone Air | Landscape | 912×420 | 2736×1260 | 0/68/20/68 | regular/compact |
| iPad Pro 11-inch (M5) | Portrait | 834×1210 | 1668×2420 | 32/0/25/0 | regular/regular |
| iPad Pro 11-inch (M5) | Landscape | 1210×834 | 2420×1668 | 32/0/25/0 | regular/regular |

These are measurements, not library presets or new window-size axes. The pin has no host-specific UDIDs or paths. The snapshot matrix tools and the marketing capture runners read this same unchanged pin. Its measurement tooling approves no screenshot: no picture is approved or stored between runs.

# Real marketing fixtures

Marketing captures show real galleries. `acquire-fixtures.py` saves a declared selection's pages and images once, with provenance and checksums, so capture runs replay them offline without an account or a personal library. Synthetic public fixtures for snapshot tests are separate; real assets stay in the git-ignored `.capture/marketing/` and never become public baselines.

The owner supplies every gallery identifier for both content sets (decision of 2026-10-07, recorded in `17-03-PLAN.md`). The agent selects no real gallery.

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
- Each gallery URL has the canonical form `https://e-hentai.org/g/<gid>/<token>/` and an explicit `set`, `nonexplicit` or `explicit`. Set labels are never derived from gallery categories.
- `scenes` holds one scene per declared content set. Every slot names a gallery of that set, and every declared gallery appears in at least one slot.
- The flow gallery is the Detail, Comments and Reading gallery, and the `liveText` gallery the Live Text one. Each `pages` lists every reader page the reader builds on its screen (the page it shows and the pages it lays out beside it), in ascending order, and includes the flow's `readerPage` or the Live Text `page`. The vertical reader lays out pages well past the screen before it knows their sizes (on the iPhone, the three pages below the shown one in the 2026-10-13 runs), and every page it builds prefetches its own window.
- Download `status` is a `DownloadDisplayStatus` case. `completed` and `updateAvailable` carry no `completedPages`; the other statuses require it.
- A download entry may add two flags, each only ever `true`. `"mockPages": true` marks a complete entry as a mock: its folder holds its record, status and cover but none of its page images, so nothing of its pages is acquired (owner decision). No reader or gallery screen of the scene may open a mocked gallery. `"allowedRepeat": true` declares that the gallery may also be visible on another screen of the set (owner decision). An entry without `mockPages` keeps every page it holds real.
- A screen never repeats a gallery, including across Home's hero, frontpage and Toplists sections, except a gallery Home's optional `allowedRepeats` names: Home lists it exactly twice, once out of sight (owner decision). The same gallery may appear on different screens.

Validation here covers the schema, references and repetition. The marketing composition (slot counts per section and display order) is checked by `selection-review.py`.

## Acquire

```sh
python3 -B Scripts/visual/acquire-fixtures.py --selection PATH --output .capture/marketing
```

For every gallery, in declaration order, acquisition saves the detail page the app requests (`<gallery URL>?hc=1`) and its cover. For each gallery a reader opens, the flow's and the Live Text one, it also saves the detail page's preview images and what the app's reader requests for the declared pages. Each page the reader builds loads its image and prefetches a window around it: with the default preload limit of 10, pages `p-7` to `p-2` and `p+2` to `p+7`, clipped to the gallery, with a side that clips to a single page skipped, the way `ReadingReducer` computes it. The reader resolves image URLs a batch at a time, so acquisition saves the preview page `?p=<n>` of every batch that holds a loaded page (the app's `PreviewConfig` page number), every reader page that preview page lists, and the image of each loaded page. For each download entry it saves the image of every page the entry's folder holds: all pages of a `completed` or `updateAvailable` entry, and the first `completedPages` pages of any other. A download resolves each page on its own, so acquisition saves the preview page of every batch that holds one of those pages and those pages' reader pages. An incomplete entry must hold fewer pages than its gallery has, or acquisition fails. Pages come only from `e-hentai.org`; images only from `ehgt.org` hosts or `*.hath.network`, over HTTPS, without redirects. Requests are at least one second apart.

Acquisition is anonymous. It reads no credentials and sends only the app's `nw=1` content preference cookie, and only to `e-hentai.org`. A response that shows an account session fails acquisition. Galleries that need an account, and the multi-page viewer, are rejected explicitly. Before a page is stored, the values that grant access are zeroed in place: the API key, the reader's show key, the image server's `keystamp`, preview path keys, original-image keys and static-link tokens. The manifest records the same scrubbed URLs, so replay still matches.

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

`manifest.json` has `purpose: marketingReal`, the selection identity and digest, generator source digests and an `assets` list in path order. Each entry records `kind`, `gid`, `index` (the preview page number, preview ordinal or reader page, otherwise null), the scrubbed source `url`, relative `path`, `mime`, `bytes`, `sha256` and `retrievedAt`. The version is content-addressed: the aggregate digest covers the selection bytes and every entry except its timestamp. Acquiring unchanged content again therefore keeps the same version, while any change to content or configured order produces a new one. Earlier versions are kept.

A record is made rather than fetched, so its entry has a null `url`. A Live Text record holds what the app's own Live Text found on a scene's Live Text page: every group and line with its ID, text and four normalized corners, the page image's SHA-256, the recognition languages and the recording simulator's model and runtime build. `record-live-text.py` makes it (see Record Live Text) and `fixtures.publish_records` publishes a new version with the record added, keeping every other file and the acquisition time; its entry's `retrievedAt` is when it was recorded. A fixture holds each scene's record or none, so a version acquired again holds no record until the page is recorded again.

An output that already has `current` is not acquired again unless `--refresh` is given.

`--replay VERSION`, repeatable, rebuilds a selection offline from published versions: each URL is answered with the bytes, media type and retrieval time a source manifest lists for it, and a URL no source holds fails acquisition instead of reaching the network.

## Integrity

`fixtures.validate_fixtures(PATH)` accepts a version directory or the `current` link. It repeats the resource derivation over the stored files and rejects:

- missing, extra or relocated files, and checksum or length mismatches;
- malformed manifest entries, such as an unsupported media type;
- symbolic links, links that leave `versions/`, and path traversal;
- disallowed hosts and replay URLs that differ from the stored pages;
- unscrubbed values and account sessions;
- a selection that changed after acquisition;
- an aggregate digest or directory name that does not match the version;
- a record of a page that no scene shows Live Text on, recognized on other bytes than that page's image, or holding no groups, a line without text, a missing, malformed or repeated ID, or a line whose corners have no extent or lie outside the page (a corner slightly past the edge, as Vision can place one, is kept).

Acquisition writes into a fresh `.staging-*` directory and holds an exclusive lock on the output, so a second writer fails at once. It verifies the staged files completely, then renames them into `versions/` and replaces `current` atomically. An interrupted or failed run publishes nothing, and a staging directory left by a killed run is removed by the next writer. Inside the repository, the output must be git-ignored.

A published version directory never changes, but a later acquisition can repoint `current` at any moment. A reader therefore resolves the path once with `fixtures.resolve_fixtures(PATH)` and reads only the returned version directory, as `selection-review.py` does.

Tests use synthetic responses and the repository's saved parser responses, and never touch the network:

```sh
python3 -B -m unittest discover -s Scripts/visual -p test_fixtures.py
```

## Review a selection

```sh
python3 -B Scripts/visual/selection-review.py --fixtures .capture/marketing/current --output DIR
```

The review validates the fixture's integrity first, then writes `review.json`, `review.html` and a `.gitignore` that ignores the directory itself, because the ledger quotes real titles and comments. `DIR` must not exist yet. Images are referenced in place, never copied. The same fixture always produces byte-identical output.

`review.json` records:

- the fixture version and the selection's identity, status and authority;
- every gallery occurrence by content set and screen, each with its source URL, title and cover;
- Home's hero, frontpage pairs and Toplists rankings in configured order;
- the flow gallery's reader pages and its saved comments;
- the Live Text gallery's pages and its language;
- downloads with status, progress, page count and display priority;
- the unresolved final inputs and the Phase 17 closure checkpoint.

`review.html` lays out the same content as a contact sheet for visual review.

Composition checks apply to the proposed populated marketing scenes, not to the app in general. Each content set needs:

- at least three hero galleries, with a neighbor on each side of `selectedIndex`;
- exactly sixteen frontpage galleries, eight pairs, so the list runs past the iPad's screen too (owner decision, 2026-10-13);
- at least three galleries in each Toplists period;
- a readable saved comment on the flow gallery;
- a Live Text gallery other than the flow gallery, whose language is English and not a translation (owner decision, 2026-10-13);
- exactly seven downloads, so the list runs past the iPad's screen too (owner decision, 2026-10-13), in an order the app would display unchanged.

The app lists downloads by status priority (active, queued, update available, error, inactive, completed), so equal statuses keep their configured order and capture must give them descending download dates in that order. Any problem is listed in the ledger and on standard error, and the command then exits with status 1. Integrity failures write nothing.

The review approves nothing. A provisional selection, or a content set without a scene, stays listed as unresolved until the owner supplies the final selection before Phase 17 closes.

```sh
python3 -B -m unittest discover -s Scripts/visual -p test_selection_review.py
```

# Capture launches

A capture launch runs the actual app on one validated fixture version, offline and isolated from the device's own account, settings, caches and downloads. Only Debug builds have it; Release builds cannot start one.

## Launch keys

The app reads exactly two environment keys:

- `EHPANDA_CAPTURE_CONFIGURATION`: one JSON object with exactly the keys `purpose` (`marketingReal` or `regressionPublic`), `scenarioID` and `fixtureID`. Both identifiers match `[a-z][a-z0-9-]*`, for example `{"purpose":"marketingReal","scenarioID":"home","fixtureID":"nonexplicit"}`.
- `EHPANDA_CAPTURE_FIXTURES`: the absolute path of one fixture version directory, never a link to one. Resolve `current` once and pass the version it names.

A capture takes no other `EHPANDA_` key: setting one beside these two, or setting only one of them, refuses the launch. `purpose` decides which fixture schema is accepted, so a marketing configuration cannot read a public fixture or the reverse. A public configuration validates its fixture and is then refused until 17-11 adds public scenes.

For marketing, `fixtureID` names a selection set and `scenarioID` names one of eight screens, which the launch opens through the app's own navigation:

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

One more `scenarioID`, `live-text-recording`, exports no screen: it opens the reader as `reading-live-text` does but lets the reader's own Live Text recognize the page, so `record-live-text.py` can save what it found (see Record Live Text below).

Before the app builds any state, the launch verifies the whole fixture as `fixtures.validate_fixtures` does: exact file set, lengths, SHA-256 digests, canonical paths, no links, media types, the selection digest and identity, and the aggregate digest and version. It also checks that the scene can be shown as configured, for example that the hero's `selectedIndex` is Home's starting card, 1, that the Live Text record belongs to the Live Text gallery's page, its image and the languages the reader asks for, and that every download can be shown as its entry says. Any failure ends the launch with a message that names the check and the fixture-relative path or identifier involved, never file contents.

## Isolation

A capture launch replaces, before the first store exists:

- settings and other app storage with fresh in-memory stores, so nothing reads or writes the device's own values;
- cookies, analytics, clipboard and logs with inert clients, and downloads with a client that only lists the scene's seeded download folders and changes nothing;
- the clock with 2025-01-01T00:00:00Z and identifiers with an incrementing sequence;
- the settings with the app's defaults, except that the network bypass is on; the reader is the default vertical one (owner decision, 2026-10-13);
- Home's gallery client with the selection's galleries in configured order, parsed by the app's own parser from the saved detail pages;
- every HTTP(S) request with an exact replay of the fixture: a `GET` of a listed URL gets that file's verified bytes and recorded media type, and anything else fails and is recorded;
- on `reading-live-text`, the reader's Live Text with the fixture's record of the page: the reader starts with Live Text on, shows the record's groups on that page through its own overlay, and runs no recognition, so Vision never replaces or competes with what the capture shows.

The reader cache, both image libraries' caches and the scene's download folders live in `EhPandaCapture` under the app's temporary directory, and the caches' memory and background purges act on those copies. Every capture launch empties that directory first and touches nothing else, so each launch starts cold, apart from the download covers below, and a capture never reads or removes a user's cached files.

A `downloads` scene seeds `EhPandaCapture/Downloads/Default/` with one folder per download entry, as a download leaves it: the cover, the page files the entry holds (every page of a complete entry, the first `completedPages` of another) and a manifest that records each held page's SHA-256 as the app computes it from the written file, with every other page blank. A `mockPages` entry's folder holds no page file while its manifest marks every page with a hash no bytes can match, so its row reads as complete; a scene that would open a mocked gallery fails to launch. The app's own scan then reads the folders back. Completeness comes from the manifest alone, as in the app; only being downloaded (`active`) or waiting (`queued`) comes from the simulated queue, and the active row shows its run's progress. Entries must come in the order the screen lists them, by status, and each folder is dated an hour before the one above it, so the app's newest-first order keeps theirs. An `error` entry cannot be captured, because a capture has no failure to show. Each folder's cover is also stored in Kingfisher's capture cache under the key its row asks for.

## Diagnostics

UI tests read the capture's state from one invisible accessibility element, identified `capture_diagnostics`, present only in capture launches. Its value is JSON, computed when read:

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

The screen comes from the app's navigation state, never from the configuration, so a route that lands elsewhere reads as that other screen. A screen is `ready` once its content has arrived, every image it must show is in an image cache (the reader's own cache included), no delivered image waits for a cache and nothing failed:

- Home waits for all of its lists and the current card's cover, and in dark appearance for that cover's color analysis, which the card's gradient shows.
- Detail waits for its detail, its cover and every preview the fixture holds.
- Comments are readable at once, from the top, with no comment highlighted.
- The reader waits until it shows its current page's image. In a launch with Live Text it reads as `reading-live-text` once it shows the page's Live Text, and fails on Live Text of another gallery or page, or a recognition that found no text.
- Downloads waits for its rows and every row's cover. Each launch preloads the covers into the image cache, so a row shows its cover on its first render, even a row below the screen (owner decision, 2026-10-13).
- Filters must show the app's defaults, and Laboratory the network bypass on.
- A sheet that leaves its tab visible around it also waits for that tab.

A screen is `failed` as soon as a load fails, the replay refuses a request or the screen shows something other than its configured state, because it can then never be complete.

## Isolation test

`CaptureIsolationUITests` launches the app on a real fixture, waits for Home, compares the diagnostics with the selection (screen, selection, version, gallery order, no pending image, no refused request), and repeats this after a relaunch, which resets the capture's storage. Each launch attaches its diagnostics and a screenshot to the result bundle. The test copies the fixture into its own temporary directory and removes the copy when it ends.

The fixture holds real content, so the runner names it through an environment variable instead of the repository. Without it the test fails rather than skip. The UITests plan skips this suite and `MarketingCaptureUITests`, so an ordinary plan run needs no capture inputs; the single-pass copy of the plan's test run removes those two skips and records it in `UITests-single-pass.json`. Run on a visual simulator, one destination at a time, and return each simulator to the power state you found:

```sh
TEST_RUNNER_EHPANDA_CAPTURE_SOURCE="$PWD/.capture/marketing/current" \
  python3 -B Scripts/visual/run-single-pass.py --device "$UDID" \
  --only-testing EhPandaUITests/CaptureIsolationUITests \
  --output .capture/capture-isolation-once
```

The result bundle quotes real content: keep it under `.capture/` and never commit it.

# Marketing captures

## Capture one coordinate in a UI test

`MarketingCaptureUITests/testCaptureCoordinate` captures one coordinate on the actual app. A coordinate is one JSON object with exactly five keys:

```json
{"screen":"home","set":"nonexplicit","locale":"en","theme":"dark","family":"iphone"}
```

`screen` is a marketing `scenarioID`, `set` a selection set, `locale` one of `en`, `de`, `ja`, `ko`, `zh-Hans` and `zh-Hant`, `theme` `light` or `dark`, and `family` `iphone` or `ipad`, which must match the destination. Every marketing capture is portrait at the Large text size. The launcher sets the coordinate's appearance and portrait orientation on the simulator, launches the app in the coordinate's language and formatting locale with dates in UTC, and verifies the text size instead of setting it: a text size the app overrides for its window, while the system setting differs, renders some toolbar glyphs at the system's size. Set the simulator to Large first with `xcrun simctl ui "$UDID" content_size large`.

The test passes only when the diagnostics are exactly what the selection expects for the coordinate: its screen, selection, set, fixture version, galleries and page, ready with no pending image, refused request or blocker, in the coordinate's rendering, with each gallery shown once. On `reading-live-text` the Live Text must be exactly the fixture's record, each ID once. On `downloads` each row must have its entry's status, count its entry's pages as downloaded (every page for a complete entry) and hold that many page files, none for a `mockPages` entry. The diagnostics report the screenshot pixels of the sheet the screen shows in, and there must be one exactly when the coordinate's screen is a sheet: Filters always, and on iPad Detail, Comments and Laboratory. It then takes the system's screenshot of the screen, `XCUIScreen.main.screenshot()`, a second apart until the renders remain byte-identical for three consecutive intervals, and fails if they never do. Either way it attaches the diagnostics and that screenshot's PNG, and `capture-<key>-covers`: the gallery covers in sight (any cover whose frame reaches the window; a Home front page cell counts as its cover), which must each show once and which a set's cross-screen check compares. iPhone captures are portrait and iPad captures landscape (owner decision); the system screenshot of a landscape screen is the display's portrait framebuffer, turned upright afterwards without re-rendering. The runner names the coordinate and the fixture version through environment variables:

```sh
TEST_RUNNER_EHPANDA_CAPTURE_SOURCE="$PWD/.capture/marketing/current" \
TEST_RUNNER_EHPANDA_CAPTURE_COORDINATE='{"screen":"home","set":"nonexplicit","locale":"en","theme":"dark","family":"iphone"}' \
  python3 -B Scripts/visual/run-single-pass.py --device "$UDID" \
  --only-testing EhPandaUITests/MarketingCaptureUITests/testCaptureCoordinate \
  --output .capture/marketing-once
```

No plan retries a failed test, and a result with repetitions counts as failed all the same. The native runner below runs each launch once.

## Capture natively

Capture launches hide persistent system overlays, including the home indicator, through the native SwiftUI visibility preference. The DEBUG-only capture environment carries that preference into presented readers, including readers whose controls are visible. Ordinary launches keep each screen's own visibility policy. Verify the home indicator is absent in every exported screenshot; stable frames alone do not prove that system chrome has disappeared. Separately presented NavigationStacks, including Filters, consume the capture preference at their own presentation root instead of relying on the app root's system-overlay preference to propagate.

`capture-native.py` records the frame a marketing image is made from: the actual app's screen with the system's own status bar, at the device's native size, identical across independent cold launches. It takes the tracked rendering pin, the same file the regression runner takes:

```sh
python3 Scripts/visual/capture-native.py \
  --coordinate .capture/<run inputs>/coordinate.json \
  --fixtures .capture/marketing/current \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/<new run directory>
```

The output must be a new directory, separate from the coordinate, the pin and the fixture version. The runner then:

1. reads the coordinate, which has exactly its five keys with known values, and validates the fixture version, whose selection must hold the coordinate's set;
2. validates the pin against fresh measurements on both visual simulators, as `environment.py validate` does, into `environment-check/`, whose `environment.json` records the pin's SHA-256. A measurement report is not a pin and is refused, and any difference in toolchain, runtime, model, geometry or scale stops the run before the app launches. The pin is only read;
3. on the coordinate's device, as that validation resolved it, overrides the status bar: 9:41, Wi-Fi with 3 bars, cellular with 4 bars, and the battery at 100% and not charging (simctl's `discharging`; its `charged` draws the charging bolt). It then opens Settings, waits until two screenshots a second apart are identical and quits it: the first app the system shows after a boot draws iPad's Wi-Fi glyph half a point left of where every later app draws it, so no capture launch may be that first app;
4. launches the test cold twice, each launch once without retries. Each launch must pass exactly one test, with no repetition, skip, warning or diagnostic, on the pinned model and runtime. The runner then takes the test's two attachments from the result bundle: the diagnostics must name the coordinate, and the screenshot, the launch's frame, must be a complete 8-bit RGB PNG at the pin's portrait pixel size;
5. clears the status bar, puts back the appearance, portrait orientation, text size and power state it found, and checks that the sources, the pin and the fixture version did not change.

The coordinate is captured only when both launches recorded the same bytes, or, for a screen in a sheet, the same pixels within the sheet, which both launches must show in the same place within the frame. The dimmed screen around a sheet is not what the capture shows and is not compared: its Liquid Glass rims can differ by one level between cold launches (owner decision, 2026-10-13). `outcomes.json` then names the first launch's whole frame as `capture`, and the sheet, if any, as `sheet`. A failed run still writes `outcomes.json`, with its error and each launch's result bundle, attachments and, once checked, diagnostics and frame.

A frame is the screenshot the system renders, not the display's framebuffer that `simctl io screenshot` reads. The framebuffer keeps Liquid Glass as the display last composed it, so one screen's glass could differ by a level between cold launches; the system renders a screenshot whole, so one screen gives the same bytes every time. The screenshot carries the overridden status bar and no Dynamic Island capsule, and differs from the framebuffer only by a level on some glass pixels (owner decision, 2026-10-09). The runner still uses simctl for the Settings launch, which only has to be shown.

simctl freezes the status bar's date only for a full ISO time, `2026-01-01T09:41:00.000` with the host's offset, which it reads in the host's time zone like the bar itself, so the bar shows 9:41 on any host. It derives the weekday as if the year were 2000, so iPad's bar reads "9:41 Sat Jan 1" (the owner's choice of date). The marketing chrome stays in this runner and its outcomes, outside the shared pin. A simulator whose status bar already carries overrides is refused, since clearing the runner's own would remove them.

| Output | Contents |
|---|---|
| `outcomes.json` | Status, coordinate, pin SHA-256, fixture version, device, chrome, launches, `sheet` and `capture` |
| `environment-check/` | The pin validation's measurements and attachments |
| `settle/` | The screenshots of the Settings launch before the captures |
| `native/` | Each invocation's command, log, result bundle, attachments and the simulator's lifecycle |
| `launches/<n>/` | Launch n's frame, `frame.png`, the screenshot the test attached |

Every frame and result bundle shows real content: keep the output under `.capture/` and never commit it.

## Record Live Text

`record-live-text.py` saves the Live Text the `reading-live-text` screen shows. It runs `MarketingCaptureUITests/testRecordLiveText` once on the pinned iPhone, in English and light appearance, with the `live-text-recording` scenario: the app opens the fixture's saved page in the reader and runs Live Text through its own recognizer, request settings and grouping. The test passes once the reader shows its recognition of the scene's Live Text page, with text, and attaches the diagnostics, whose `liveText` carries every group and line:

```sh
python3 Scripts/visual/record-live-text.py \
  --fixtures .capture/marketing \
  --set nonexplicit \
  --environment Scripts/visual/regression-environment.json \
  --output .capture/<new run directory>
```

`--fixtures` is the fixture output, not a version: the runner records the version `current` names and publishes the record into the same output. As `capture-native.py` does, it validates the pin against fresh measurements first, runs the test once without retries on the pinned model and runtime, checks the attached diagnostics name the coordinate, and puts back the appearance and portrait orientation it found. It then builds the record with the page image's SHA-256 and the pinned model and runtime build, validates it as the fixture tools do, and publishes it with `fixtures.publish_records`, unless the sources, the pin or the current version changed meanwhile. `outcomes.json` names the published version. Record again after every acquisition, which starts a version without a record.

### Recorded translation review

A Live Text record may additionally contain `translation`, with `sourceLanguage`, `targetLanguage` and `entries`. Each entry has `id` (the recognized group UUID), `source` (the normalized text sent to translation) and `target` (the recorded model response). The reader validates complete, unique coverage of the translatable groups and exact normalized source text before replay. Original recognition-only records remain valid for recording and diagnostics.

Translated captures reuse the normal image sampling, lettering removal, text fitting and Canvas renderer. Readiness stays pending until that layout is installed; no translation model runs during replay. Save genuine model responses and their recording evidence locally, and publish a new fixture version through `fixtures.publish_records`. Use a coordinate whose language matches the record's target. The current recording command still records recognition only; automatic translation recording and locale-specific fixture selection for final generation are separate work.

## Standalone appshot path

The app exposes `AppshotCapture.xctestplan` to a private capture tool. The public source tree has no dependency on that tool. Its actual SDK integration is available only in an explicitly prepared local snapshot; the canonical checkout and public builds stay independent of private files.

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

Build the ordinary UI-test bundle with the shared `UITests` plan when that plan is declared by the scheme. Run the app-hosted unit tests separately with the project's configured simulator destination.

### Explicit local capture

Set `CAPTURE_SDK` to an owner-supplied checkout containing `Package.swift`, `CAPTURE_CLI` to its independently supplied executable, and `CAPTURE_FIXTURES` to an existing licensed fixture version. Fixture and output paths passed to the runner must be absolute because the CLI runs with the copied snapshot as its working directory.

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

The explicit snapshot composes the real SDK into both the Swift package and Xcode UI-test target. It preserves the adapter's offline fixture validation, probe isolation, geometry checks and content verification. Snapshot contents reflect the source tree at preparation time; after editing sources, prepare a new output directory and build from that snapshot. The canonical manifest and project are never rewritten by snapshot generation. Capture inputs, generated projects and evidence remain local under ignored `.capture/` output.

### Approved website fixtures and manual image comment

The private fixture repository's `active-fixtures.json` points to the current index, `website-capture-20261104.json`, via `websiteCaptureIndex` (owner-approved 2026-11-04). It supersedes `website-capture-20261102.json`, which was removed with the fixture versions the new set does not use (owner decision). Use the index for the approved 192-image matrix (two groups, six locales, two appearances, eight screens), served by 118 files from **11 fixture versions**, all under `fixtures/versions/`. Resolve its fixture paths against the private repository root: `routing[set][screen]` names the fixture behind each served file, and Reading and Live Text name one per locale. Validate the selected immutable fixture with this repository's fixture validator before capture.

**The third image comment is manually inserted screenshot data, not a comment posted on the website.** Both groups use gallery 2758456 with its 13 original comments plus this synthetic comment. The private `overrides/website-comments-20261102/override.json` records the exact HTML, source/edited image files, hashes and reconstruction steps. Position three counts the uploader's comment as position one. Keep comment ID `9000000001`, author `CedarComet91` and timestamp fixed; the author was randomly chosen once, not on every capture.

The image came from gallery 4236534, comment 8715661. Its embedded Chinese subtitle was removed with image generation at the owner's request. Replay maps the original image URL to the approved edited PNG (`commentImage`, gallery 2758456, index 0, MIME `image/png`). Do not fetch that URL again or regenerate the image when reproducing these screenshots.

Prefer the frozen fixtures. On an explicitly requested source refresh, insert the saved HTML before the third original comment, or verify the existing synthetic ID instead of inserting a duplicate. Preserve all original comments, include the edited image replay asset, and select `commentsGallery` 2758456. Create and validate a new content-addressed version rather than editing an existing version. Capture Comments at its initial scroll position; check that the third image is fully visible and comment text, names and the image contain no Chinese. UI labels still follow the selected locale.

Only these captures select Japanese titles for ja/ko/zh-Hant/zh-Hans; en/de use original titles. Reading and Live Text share the same source book: en and de use the Japanese gallery 4217037, the other locales the English gallery 4223235 (the index's `translationSource` names each locale's source language). Live Text replays recorded Apple Translation results into the app's renderer for the selected target locale; it is not evidence of an end-to-end live translation-button interaction. The index records every approved image hash; screenshot files and review sites remain local.

Capture tooling belongs in this app repository; static inputs, the original acquisition archive and the manual-comment override belong in the private fixture repository. Use an ignored local output directory for captures and review sites.
