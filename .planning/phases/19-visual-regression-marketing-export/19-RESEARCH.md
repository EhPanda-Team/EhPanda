# Phase 19: Visual Regression & Daily Live-Parsing Check - Research

**Researched:** 2026-11-30 (regenerated for the 2026-11-30 amendment, D-29 to D-41; replaces the 2026-11-07 research)
**Domain:** deterministic PR checks (string catalogs, text measurement, hosted layout pins), nightly native policy UI tests, an advisory base-versus-head screenshot report built on the in-process capture harness (swift-snapshot-testing 1.19.6, app-hosted tests), a one-off per-language acceptance pass, removal of the stored-baseline gate, and the unchanged daily live-parsing check.
**Confidence:** HIGH for the removal list, the PR-check inventory, the nightly workflow and the record edits (read from this worktree and GitHub, this session). MEDIUM for the text-measurement design (no Swift was run; calibration is a Wave 0 task) and for advisory run times (hosted numbers are the committed model, not a measurement). LOW only where tagged `[ASSUMED]`.

**What changed against the 2026-11-07 research.** Sections 4 to 6, 9 and 11 of that file (parallel clones, 20 and 72 shards, retry rounds, baseline repository, fingerprints, approval packet, per-gate validation) are superseded and not carried. What carries forward is re-verified in Finding F10: capture method and tolerance (D-07 to D-10), inventory (D-12), full-page heights (D-08), the daily live check (D-20 to D-26), preview review (17-15) and Release isolation.

<user_constraints>
## User Constraints (from CONTEXT.md)

Copied verbatim from `19-CONTEXT.md` (the 2026-11-30 amendment is authoritative; D-01 to D-28 stay in the CONTEXT and are superseded or kept as it marks them: kept are D-07 to D-10 (capture method, tolerance), D-12 (inventory), D-20 to D-26 (live check), D-27 (carried rules), D-28 as amended; superseded in part are D-01, D-04, D-11, D-13 to D-19).

### Locked Decisions

- **D-29:** The stored-baseline screenshot gate is dropped. The owner's words: "even the pr gate, ~6,300 to 7,400 pics, is a huge number for snapshot tests because it became flaky after adopting liquid glass design language. and even running it weekly should be considered a heavy task", and "the result will be unreliable because i assume it will fail every week". The records add that the cost is upkeep more than random flakiness. Hosted runs A and B of one commit gave byte-identical pictures for 18,651 of 18,828 keys (99.06%), with 106 of 134 scenarios fully identical and 129 of the 177 differences in eight scenarios (`reader-controls`, `reader-slider-scrub` and the six first-launch pages on the iPad). But every UI change would need a new approval of the whole set, the baseline drifts with the hosted runner image, local runs (iOS 27.2) cannot reproduce hosted ones (iOS 27.0), and no full hosted run has ended green (run A failed; run B was cancelled and hit the gate's `--attempt 4` defect, leaving 22 coordinates with no result). Supersedes D-13 to D-17 and the gate parts of D-04, D-14 and D-15.
- **D-30:** What goes with the gate. The `pull_request` trigger of `.github/workflows/snapshot-gate.yml`, which today fails at once without `fingerprints.json`; the compare mode and the approved-baseline path (`fingerprints.json`, `Scripts/visual/snapshot_publish.py`, `Scripts/visual/snapshot_fetch.py`, their tests and `Scripts/visual/snapshot-repo-README.md`); the 72-shard every-PR plan as a gate input; `actions-tool/require-snapshot-gate.sh` and its tests; `GateOffTests` and the other gate-only workflow tests. Records that assume the gate are updated: `20-11-GATE.md` and the four accepted-deferred threats in `19-SECURITY.md`. The planner confirms the list by search at planning time and keeps anything the advisory report (D-34) or the acceptance pass (D-37) reuses; the `--attempt 4` defect is fixed only if the advisory runner keeps that retry path. Plans 19-12 and 19-13, the remaining tasks of 19-28 (the A-to-B classification and fixes) and all of 19-29 are superseded, not executed; their records stay as history.
- **D-31:** Every PR is gated by deterministic checks only, all blocking: the existing reducer and feature tests; the string catalog checks (every key filled for every locale, format arguments); the catalog text-measurement check (D-32); and the hosted layout tests in `AppPackage/Tests/HostedViewTests` as regression pins for defects already found. No PR check compares pixels or reads a stored picture. The hosted tests are not full-matrix coverage: they cost about 1.1 s per case (144 cases in 158 s, 19-31), so every scenario in every language and text size would take tens of hours; the locales a pin runs in come from D-32, not a hardcoded list.
- **D-32:** A catalog text-measurement check is added: a fast test, with no hosted view, that measures each string's rendered width per shipped locale at the text style its view uses, and picks for each key the widest locale and, once such languages ship, one right-to-left and one tall-script locale. The hosted pins and the advisory slices use those picks. How a key maps to its text style and how width is measured are for research and planning.
- **D-33:** The native visual policy tests (D-19) leave the gate and run nightly, non-blocking, in `.github/workflows/ui-tests.yml` on both iPhone and iPad, so AGENTS.md's standard, AX1, AX3 and AX5 checks keep running on both devices. `UITests-iPad.xctestplan` selects nine tests today and none of this class, so the class is added there. The gate job's single retry for a runner hang classed as the simulator's (`Scripts/visual/snapshot_infra.py`) moves with them; a real failure still fails the nightly run.
- **D-34:** Pixel capture becomes an advisory base-versus-head report that never blocks. One run builds the base commit (by default the merge base with `develop`) and the head commit, captures the same slice of both on the same simulator, discards a warm-up capture, captures head twice to measure the noise floor, and compares key by key under D-10. Keys present on only one side (added or removed scenarios) are listed as their own class, and the report warns when test-target sources differ between the two commits. The D-18 report shows only changed pictures, sorted by size of change. Nothing is stored between runs: no baseline, no approval, no fingerprints, and no environment pin across runs, because both sides share the run. `Scripts/visual/snapshot_variation.py` grows from its one-commit form, which exits 1 on a one-sided key and writes JSON only. It runs locally through `Scripts/visual/run-snapshot-local.sh` or by dispatch; it has no PR trigger. The full-page heights and the `page-height` check (D-08) carry over to these captures.
- **D-35:** An advisory slice is chosen per run by screen group. The default per scenario is English, Large, light, portrait on iPhone and on iPad, plus one stress coordinate that stacks the risky settings: German, AX5, dark, on iPhone. A run adds coordinates when the change needs them, such as a right-to-left language for a mirroring fix or landscape for a rotation fix. A change that can reach any screen takes every scenario at the default, about 391 coordinates per side.
- **D-36:** `[auto]` The advisory report runs on request, and the verification of every phase or quick task that changes UI must include one run over the screen groups it touched, with the report linked from that verification record. It is not triggered automatically on PRs. The alternative, an automatic run on every PR that touches views or catalogs (about 2 hours each), was not chosen because the owner ruled out heavy recurring runs (19-DISCUSSION-LOG.md).
- **D-37:** `[auto]` Before a new language ships, a one-off acceptance pass captures every scenario in that language at Large and AX5 (about 500 pictures; the devices and orientations are the planner's call), runs them through `Scripts/visual/snapshot_precheck.py`'s machine checks (truncated and untranslated text, `19-13-PRECHECK.md`), and the owner reviews the flagged pictures and decides whether the language ships. The pass for the first right-to-left language also checks mirrored layout. No picture is kept; the set lives only as that run's artifact. Adding languages is roadmap work outside this phase; this phase delivers the pass and its documented procedure.
- **D-38:** `[auto]` VIS-18-01, CAP-17-02 and CAP-17-03 are amended within v3, not moved out: they describe deterministic PR checks, nightly policy tests, the advisory report and the acceptance pass instead of a committed baseline and a full matrix on every PR and release. ROADMAP success criteria 1 to 4 are replaced by four that match D-31 to D-37 (the PR checks; the nightly policy tests on both devices; the advisory report with its noise floor, one-sided keys, test-code warning, a controlled one-point change it surfaces, and the UI-verification rule; the acceptance pass with the owner's recorded review). Criteria 5, 6 and 8 stay, and criterion 7 follows D-28's amendment. A Phase 19 plan edits ROADMAP.md and REQUIREMENTS.md.
- **D-39:** Phase 20's records are amended to match. Step (f) item 1's PAL store screenshots cannot come from a Phase 19 reference set: the baseline was 1x (420 by 912 on the iPhone, D-10), below App Store Connect's sizes (1179 by 2556 or 1206 by 2622 for the iPhone, 2064 by 2752 for a 13-inch iPad, a device this phase never captured). They are captured at store size through Phase 17's capture harness and kept in `ehpanda-assets`. Step (f) item 2 (the release relying on Phase 19's screenshot check) is removed, and Phase 20's "Depends on" line is relaxed accordingly. A Phase 19 plan edits the records only; the capture stays Phase 20 work.
- **D-40:** `EhPanda-Team/ehpanda-snapshot` is deleted after the gate and its publish and fetch scripts are gone (owner decision 2026-11-30, "Delete it later"). It never received a picture: three commits holding only its README, AGENTS, CLAUDE and `.gitignore` files. Deleting it is the phase's last step, with the owner's confirmation at that time, through the owner's own organisation-admin sign-in; the local checkout beside this repository goes with it.
- **D-41:** Not part of the redesign and unchanged: the daily live-parsing check (D-20 to D-26), the capture method and tolerance (D-07 to D-10), the scenario inventory (D-12), preview review (17-15) and Release isolation (D-27, success criterion 8). The fixes for the eight unstable scenarios named in D-29 are not planned for their own sake; they are taken up only if the advisory noise floor shows them getting in the way.

### Claude's Discretion

Within the decisions above: scenario file layout and naming; how a scenario declares its state; shard boundaries;
whether orientation, text size and appearance change in process or per test configuration (language changes per
process); the iPad model (pinned with the iPhone Air, runtime and Xcode build in the manifest; drift fails the run);
the manifest and report formats; the live check's schedule time, request pacing and issue wording within D-22.
Added 2026-11-30, within D-31 to D-37: whether the advisory run is a local script, a dispatched workflow or both;
how the report ranks a change by size; the text-measurement method of D-32; the devices and orientations of the
acceptance pass; and the order of the new plans, except that the repository deletion (D-40) comes last.

### Open questions for the owner (CONTEXT)

- **OQ-1, matrix size: resolved** (D-04; owner decision).
- **OQ-2, where the approved pictures are kept: resolved** (D-14; owner decision): a separate public repository,
  `EhPanda-Team/ehpanda-snapshot`.
- **OQ-6, the runner-IP probe's go-ahead** (D-25): next open item; asked, the owner's answer is pending.
- **OQ-4, how the owner reviews about 19,600 pictures** (low priority; *planning default, 2026-11-07:* the short
  packet below, which the owner may change at the approval checkpoint): a short packet (each screen and state once,
  plus everything agents flagged and the not-applicable list), the full report, or the designer first.
  Recommendation: the short packet. *Moot 2026-11-30 (D-29):* there is no baseline approval.
- **OQ-7, serial capture for the advisory and acceptance runs** (asked at the plan that builds the runner): AGENTS.md
  requires the owner's explicit approval for serialized tests, and D-11's approval covers the gate's captures only.
  Options: approve serial capture for these runs, scoped and documented the same way; or capture them with the
  default parallel testing and accept the measured overload risk (D-15's 2026-11-15 amendment). Recommendation:
  approve the scoped serial capture. Auto mode did not decide this, because only the owner can grant it.
- **OQ-3, if E-Hentai blocks GitHub's machines** (asked only if the probe shows a block): run the daily check on the
  owner's Mac on a timer, register that Mac as a GitHub runner, or keep only saved fixtures. Recommendation: the Mac
  timer.
- **OQ-5, which account the later sign-in secret uses** (later): a separate account made for the check, the owner's
  own account, or none. Recommendation: a separate account.

### Deferred Ideas (OUT OF SCOPE)

- The 384 marketing export, the final gallery selection, the iPad marketing set and the six-per-period Toplists
  fixtures (dropped, owner decision).
- The live check for signed-in pages, until the owner supplies the secret (D-24).
- Native tag management and tag context menus are future milestones (TAG-01, TAG-02), not covered until they exist.
- Added 2026-11-30: an automatic advisory run on every PR that touches views or catalogs (not chosen, D-36); a
  small pixel canary over the byte-stable scenarios as a later option only, since it would bring back baseline
  upkeep; adding new languages themselves (roadmap work after this phase).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description (REQUIREMENTS.md, as D-38 will amend it) | Research Support |
|----|-------------|------------------|
| VIS-18-01 | Complete snapshot regression (moved from Phase 17). Amended by D-38: deterministic PR checks, nightly policy tests, advisory base-versus-head report, per-language acceptance pass, instead of a committed baseline and a full matrix on every PR and release. | F2 (PR checks today), F3 (catalog text check), F4 (nightly policy), F5 (advisory report), F6 (acceptance pass), F1 (removal), Validation Architecture rows V-1 to V-14 |
| VIS-19-01 | Check the app's parsers against the live site once a day. Unchanged. | F10.1: `live-check.yml` ran green on `main` on 6 consecutive days; 27 offline tests pass; V-15 |
| CAP-17-02 | SnapshotTesting coverage for an explicit screen/state inventory. Amended by D-38 (the matrix is the menu advisory slices and acceptance passes choose from, no run captures all of it). | F10.2 (inventory, 134 scenarios, 19,296 coordinates), F5.3 (slices), V-9, V-10 |
| CAP-17-03 | Reviewed public-distributable snapshot baselines and the complete matrix on every PR and release. Amended by D-38: strict never-record comparison and the D-18 report stay; baselines and full matrix go. | F5 (report), F1 (what is removed), V-9 |
| CAP-17-01 (17-11 part) | Real-app dispatch: each scenario's real view and store in the app-hosted key window. Unchanged (D-08, D-41). | F10.2, V-10 |
| CAP-17-06 (17-09-T2, 17-15 parts) | Native visual policy tests (now nightly on both devices, D-33) and preview review documentation (unchanged, D-41). | F4, F10.5, V-7, V-8, V-16 |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

`./CLAUDE.md` (which points at AGENTS.md) was read; `AIRBUILD.md` was not read or followed; there is no `AGENTS.local.md` in this worktree. Directives that bind this phase:

- **Tests run in parallel by default.** Serial execution needs a concrete necessity, explicit owner approval, a written reason and approval immediately above the narrowest `// swiftlint:disable:next no_serialized_test`; "runner flags or single-worker caps" must not be used to bypass the policy; "A test runner that must control a specific simulator or capture session needs its own narrowly scoped, documented owner approval". (OQ-7 is this rule applied to the advisory and acceptance runs; see F9.)
- **Read the root `.swiftlint.yml` before writing Swift; never suppress a rule.** Rules that touch the new Swift in this phase (read from `.swiftlint.yml`): `force_unwrapping` and `force_try` (error), `multiline_function_chains`, `sorted_imports`, `line_length` 120, `file_length` 1000, `optional_try` (`try?` banned), `single_line_trailing_closure`, `labeled_tuple_elements`, `no_serialized_test`, `no_sceneless_window` (a test that needs a window belongs in `HostedViewTests`), `lifecycle_modifiers`, `no_geometry_reader`, `no_nslock`, `no_preconcurrency`, `no_unchecked_sendable`, `swiftlint_disable_requires_reason`, `unchecked_subscript_index_access` (excluded only for files matching `.*/[^/]*Tests\.swift$`).
- **New module needs `.swiftlint.yml`** with `parent_config` (`../../../.swiftlint.yml` under `AppPackage/Sources`); test targets each carry one too (`.planning/codebase/TESTING.md`: "each test target has its own `.swiftlint.yml` with `parent_config: ../../../.swiftlint.yml`").
- **Labeled localized-format arguments / non-translated keys need every locale filled / plural categories coherent** (`en` set equals `de` set; `ja`, `ko`, `zh-Hans`, `zh-Hant` are `other`-only): these are the rules the D-31 catalog check must encode (F2.3).
- **Simulators:** create only with the project prefix (`EhPanda ...`), delete only own. **No overlapping `xcodebuild`** on one host.
- **No em dashes** in user-facing strings; **no hard-wrapped developer docs** in README, AGENTS, CLAUDE (agent-only planning files may wrap). `Scripts/visual/README.md` is a README: keep each paragraph on one line.
- **Reducer naming `Feature` suffix; SSOT download manifest; folder invariant:** not touched by this phase.
- **GSD:** executor subagents follow the approved plan exactly and pause on any deviation; owner checkpoints and approval boundaries are preserved. Nothing is pushed and no hosted run starts without the owner's go-ahead (ROADMAP Phase 19 cross-cutting constraint).

## Summary

The amendment turns a heavy stored-baseline gate into five light parts, and almost all the machinery for them already exists in this tree. The in-process capture, the 134-scenario inventory, the 1x comparison under precision 0.9999 and the key-by-key pairing tool (`snapshot_variation.py` with the app-hosted `VariationComparisonTests`) stay. What goes is everything that exists to fetch, fingerprint, shard, retry and aggregate a 18,936-picture baseline: one 906-line workflow, a second measuring workflow the CONTEXT list does not name, eight Python tools, one shell runner, a 2,100-line shard plan, two release-gate files and their tests, plus a long tail of comments and records. The removal is not a plain deletion: three retained tools import gate modules (`snapshot_precheck.py` and `snapshot_variation.py` import `snapshot_fetch` and `snapshot_publish`; `snapshot_report.py` imports `snapshot_aggregate`), and `actions-tool/tests/test_workflows.py` reads a constant out of `test_snapshot_gate.py`. The helpers they use (`key_path`, `path_key`, `recorded_lines`, `unrecorded_lines`, the class scanner) must be moved first.

On the check side, two things D-31 calls "existing" do not exist. No script or test reads the string catalogs for completeness or format arguments (the only readers are `snapshot_precheck.py` and a comment in `ResourceStringSymbols.swift`), so the catalog check is new; a prototype run against the 1,077 keys shows the catalogs already satisfy every AGENTS.md catalog rule except two deliberate, documented exceptions. And no branch ruleset requires any status check (`required_status_checks` appears in neither ruleset), so "blocking" is true of the checks' failure but not enforced at merge; that is an owner setting, not a plan task. The hosted layout pins already run on every branch push through `FeatureTests` (`HostedViewTests`, 20 files, iPhone Air only).

The nightly move (D-33) is small: `NativeVisualPolicyUITests` is already inside the `UITests` plan, so the iPhone leg of `ui-tests.yml` already runs it; only `UITests-iPad.xctestplan` needs the class added. The catch is timing: `ui-tests.yml` is not on `main` yet, and a schedule runs only from the default branch, so the nightly does not exist until the next merge to `main`. The advisory report (D-34 to D-36) is a driver around tools that exist, plus three real gaps: no theme filter and no scenario filter in the runner, one-sided keys that make `snapshot_variation.py pairs` exit 1, and a report generator that reads the gate's `aggregate.json`. Recommended: local driver first, hosted variant deferred.

**Primary recommendation:** Plan in this order: (1) extract the retained helpers out of the gate modules; (2) add the catalog check and the measurement module/test; (3) move the policy class to the iPad plan; (4) delete the gate and re-home its five generic tests; (5) build the local advisory driver and the acceptance-pass procedure; (6) edit records and rewrite the README; (7) delete `EhPanda-Team/ehpanda-snapshot` last, with the owner's confirmation. Do not add any dependency.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| String-catalog completeness and format-argument check (D-31) | Repo scripts (Python, runs in `lint.yml` before the build) | PR branch push (`test.yml`/`lint.yml` triggers) | Pure JSON checks, no simulator; `lint.yml` finds every `test_*.py` directory without being told |
| Catalog text measurement and picks (D-32) | Package test target (Swift Testing, simulator process) | Hosted pins (`HostedViewTests`, app-hosted) consume the picks | Needs `UIFont`/CoreText, so a simulator process; no window, so a package target, not `HostedViewTests` |
| Hosted layout pins (D-31) | App-hosted test target `HostedViewTests` | `FeatureTests` plan on iPhone Air iOS 27.0 | A window belongs to a scene (`no_sceneless_window`) |
| Native visual policy tests (D-33) | Nightly workflow `ui-tests.yml`, iPhone and iPad legs | `UITests.xctestplan`, `UITests-iPad.xctestplan` | Transitions (cold entry, live text size, rotation) that no picture shows |
| Advisory base-versus-head report (D-34 to D-36) | Developer machine (local driver) | Optional dispatched hosted job (deferred) | Both sides share one run, so no environment pin across runs and no storage; local is cheapest |
| Acceptance pass per language (D-37) | Developer machine runs the capture, `snapshot_precheck.py` flags | Owner reviews flagged pictures | No picture is kept; the run's directory is the artifact |
| Live-parsing check (D-20 to D-26) | Hosted daily workflow `live-check.yml` on `main` | Local timer template (not used) | Unchanged |
| Release isolation (criterion 8) | `Scripts/visual/verify-release.py` against a Release build | | Unchanged; new test-only module must be added to its linkage list |
| Records, README, repository deletion (D-38 to D-40) | `.planning` and `Scripts/visual/README.md` | GitHub organisation admin (owner) | Deletion needs the owner's sign-in and a token scope the active one lacks |

## Standard Stack

No new library is recommended. Everything below is already in the tree.

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| swift-snapshot-testing | exact 1.19.6 `[VERIFIED: AppPackage/Package.swift:36 "https://github.com/pointfreeco/swift-snapshot-testing", exact: "1.19.6"]` | Image diffing under `.image(precision: 0.9999, perceptualPrecision: 1, scale: 1)` | Already linked by `VisualSnapshotSupport` only; D-07 |
| XCTest app-hosted `VisualSnapshotTests`, `HostedViewTests` | Xcode 27.2 local, 27.1 pinned hosted `[VERIFIED: xcodebuild -version; Scripts/visual/regression-environment.json toolchain "sdkVersion": "27.1"]` | Capture and layout pins | D-08 |
| Swift Testing (`import Testing`) | with Xcode 27 | The fast catalog text test (project convention: `.planning/codebase/TESTING.md`) | Package tests are Swift Testing |
| Python 3.10 `unittest`, stdlib only | 3.10.20 locally `[VERIFIED: python3 --version]` | Scripts and their tests; workflow YAML is read through Ruby Psych (`ruby -ryaml -rjson`) because PyYAML is not installed | Existing convention (`test_snapshot_gate.py` docstring, `test_workflows.py` `RUBY`) |
| GitHub CLI `gh` | authenticated, scopes `gist, read:org, repo, workflow` `[VERIFIED: gh auth status]` | Read-only repository facts now; deletion later needs `delete_repo` (F8) | |

### Supporting
| Tool | Purpose | When to Use |
|------|---------|-------------|
| `Scripts/visual/snapshot_variation.py` (270 lines) | `pairs`, `compare`, `report` key-by-key comparison via `VariationComparisonTests` | Grown for D-34 (F5) |
| `Scripts/visual/run-snapshot-local.sh` (212 lines) | One xcodebuild per invocation, one device, chosen classes and configurations | The capture primitive of the advisory driver and the acceptance pass |
| `Scripts/visual/snapshot_precheck.py` (345 lines) | Machine checks (`truncated`, `untranslated`, `real-content`, `uniform`, `placeholder`, `size-outlier`, `committed-height`, `same-as`, `same-in-both-themes`, `unreadable`) | D-37 (F6) |
| `Scripts/visual/snapshot_infra.py`, `hosted-simulator.sh` | Simulator-loss classification and hosted simulator setup | Already used by `ui-tests.yml`; keep |
| `Scripts/visual/snapshot_report.py` render helpers | Static offline HTML (D-18) | Re-targeted at the variation report (F5.5) |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Local advisory driver | Dispatched hosted workflow | Hosted costs one macOS slot for about 3 hours on a model estimate, must start from a `ci/` push until the file reaches `main`, and needs the owner's go-ahead per run; local needs none (F5.7) |
| Explicit text-role manifest | Static scan of `.font(...)` call sites | Only 156 `.font(` calls exist against 1,077 keys; inherited styles (Form, List, Section, navigation title, Menu, Label) cannot be read from source (F3.2) |
| Runtime-computed picks in a shared module | Committed generated picks JSON | A committed file goes stale on every catalog edit and needs a staleness test plus a regeneration path (F3.6) |

**Installation:** none. **Version verification:** nothing is installed, so `npm view`, `pip index` and `cargo search` do not apply.

## Package Legitimacy Audit

This phase installs no external package, so there is nothing to audit. `swift-snapshot-testing` is pre-existing at an exact pin (`AppPackage/Package.swift:36`) and is linked only by `VisualSnapshotSupport`. GitHub Actions already in use stay at their major tags (`actions/checkout@v7`, `actions/upload-artifact@v7`, `actions/download-artifact@v8`, `nick-fields/retry@v4`, `ALLOWED_ACTIONS` in `Scripts/visual/test_snapshot_gate.py:26`); a new advisory workflow, if the owner keeps the hosted variant, must reuse exactly those.

**Packages removed due to [SLOP] verdict:** none (none proposed). **Packages flagged as suspicious [SUS]:** none.

## Architecture Patterns

### System Architecture Diagram

```
                       developer pushes a branch
                                  |
        +-------------------------+--------------------------+
        |                                                    |
   test.yml (push, iPhone Air iOS 27.0)               lint.yml (push, macOS)
   FeatureTests plan                                  python3 -m unittest per dir that holds test_*.py
     |- package unit/reducer tests                      |- NEW Scripts/catalog tests: catalog completeness
     |- NEW CatalogTextTests (fast, no window) --picks--+   + format arguments (D-31)
     |- HostedViewTests pins (window, 20 files) <-picks-+- cookie audit, then build + SwiftLint
     '- VisualSnapshotTests unit classes
        (ScenarioInventoryTests, HostedWindowCaptureTests,
         VariationComparisonTests.testOutcomes)

   nightly (schedule on main) ui-tests.yml
     iPhone leg: UITests plan  (already includes NativeVisualPolicyUITests)
     iPad leg:   UITests-iPad  (ADD NativeVisualPolicyUITests)  -> job summary via Scripts/ui-tests/report.py

   on request, local (D-36: every UI phase or quick task verification links one report)
     advisory driver
       base = merge-base(HEAD, origin/develop) built in its own tree     head = this checkout
       passes on ONE simulator per device:  warm-up(head, discarded) -> base -> head#1 -> head#2
            each pass = run-snapshot-local.sh (candidate mode, slice of D-35) -> results.jsonl + PNGs
       pairs: head#1 vs head#2 (noise floor), base vs head#1 (change set), one-sided keys, unrecorded keys
       compare: VariationComparisonTests (HostedWindowCapture.compare, D-10)  -> outcomes.jsonl + difference PNGs
       report: static HTML, only changed pictures, sorted by size of change, noise and warnings (D-18, D-34)

   before a language ships (D-37)
     run-snapshot-local.sh (candidate) xx-large + xx-accessibility5, all scenarios
       -> snapshot_precheck.py (truncated, untranslated, real-content, ...) -> flags -> owner reviews flagged pictures

   daily (schedule on main) live-check.yml: guest GET-only parsers on live pages -> one issue per broken page
```

### Recommended Project Structure
```
Scripts/
  catalog/                       # NEW: check_catalogs.py, test_check_catalogs.py (found by lint.yml's find)
  visual/
    snapshot_matrix.py           # + key_path/path_key, class scanner (moved from fetch/shard)
    snapshot_results.py          # NEW (or inside snapshot_variation): recorded_lines, unrecorded_lines
    snapshot_variation.py        # grown: one-sided class, noise floor, two-commit driver entry
    snapshot_advisory.py         # NEW driver (name is the planner's)
    snapshot_report.py           # re-targeted: variation report + flagged-only acceptance view
    snapshot_precheck.py         # reads a run directory instead of an assembled set
    run-snapshot-local.sh        # + --root, --scenarios, --themes
    README.md                    # rewritten (D-28 amended)
AppPackage/
  Sources/CatalogTextSupport/    # NEW test-only module: catalog reader, text measurement, picks (+ .swiftlint.yml)
  Tests/CatalogTextTests/        # NEW fast Swift Testing target (+ .swiftlint.yml); manifest JSON resource
  Tests/HostedViewTests/         # pins take their locales from the picks
```

### Pattern 1: Retain-then-delete (extract before removal)
**What:** Move every helper a retained file imports out of a doomed module in its own commit, keep all tests green, then delete.
**When to use:** F1 items marked "extract".
**Example:**
```python
# Scripts/visual/snapshot_matrix.py already has Coordinate.baseline_path:
#   f'{self.family}/{self.locale}/{self.size}/{self.scenario}/{self.orientation}-{self.theme}.png'
# snapshot_fetch.key_path(key) is the same string built from a key; snapshot_fetch.path_key(path) is its inverse.
# Source: Scripts/visual/snapshot_fetch.py:45-57, Scripts/visual/snapshot_matrix.py (Coordinate.baseline_path)
def key_path(key):
    return snapshot_matrix.Coordinate(*key.split('__')).baseline_path
```

### Pattern 2: Candidate-mode captures, comparison after the fact
**What:** Every advisory pass records (`--mode candidate`) into its own directory; comparison is `snapshot_variation.py pairs` then `compare` (the app-hosted test applies `HostedWindowCapture.compare`). Nothing compares in process against references, so base and head, and head and head, are treated identically.
**Why:** It gives the noise floor for free (head against head) and reuses the one comparison D-10 names; the Swift `compare` mode stays only as a local aid (its never-record test is T-19-01).

### Pattern 3: Select by scenario ID, not by class name
**What:** `EHPANDA_SNAPSHOT_ONLY` (comma-separated scenario IDs) makes a test skip every other scenario (`SnapshotMatrixCase.swift:73-75`). A class name that the base commit does not have may make `-only-testing` fail `[ASSUMED]`; an unknown ID is a harmless skip. Derive the ID list from head's `scenarios.json` groups.

### Anti-Patterns to Avoid
- **Deleting `snapshot_fetch.py` or `snapshot_publish.py` before moving `key_path`, `path_key`, `recorded_lines`, `unrecorded_lines`:** the retained tools import them (`snapshot_precheck.py:46`, `snapshot_variation.py:47-48`), and `test_snapshot_variation.py:15` imports `snapshot_fetch`.
- **Pins that hard-code locales:** `FrontPageCellPageCountTests.swift:131` and `SlideshowInformationLayoutTests.swift:29` list `["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"]` by hand.
- **Gating on a screenshot comparison anywhere:** D-31 forbids it; the report never fails a run.
- **A third device or a new simulator name:** only `EhPanda ...` simulators, pinned models in `regression-environment.json`.

## Findings

### F1. D-30 removal list (exhaustive; searched with `git grep` for `fingerprints`, `snapshot-gate`, `ehpanda-snapshot`, `require-snapshot-gate`, `snapshot_publish`, `snapshot_fetch`, `snapshot-repo-README`, `snapshot-shards`, `snapshot-cost`, `snapshot_shard`)

Disposition key: **remove** (delete), **extract** (move named helpers out, then remove), **keep** (reused by D-34/D-37 or independent of the gate), **edit**.

**F1.1 Workflows (`.github/workflows/`)**

| Item | Evidence | Disposition |
|------|----------|-------------|
| `snapshot-gate.yml` (906 lines) | `pull_request:` at line 40 (`on:` lines 39-63: `pull_request`, `workflow_dispatch` (inputs `mode`, `shards`, `workers`), `workflow_call`, `push: branches: [ci/snapshot-gate]`); jobs `checks, build, shard, triage, retry, triage2, retry2, triage3, retry3, native-policy, aggregate`; `retry3` calls `run-shard.sh ... --attempt 4` at line 661 | **remove** whole file, after F4 has moved the policy tests |
| `snapshot-measure.yml` | header lines 1-21: measures shard cost for the gate; trigger `push: branches: [ci/snapshot-measure]`; runs `snapshot_measure.py` inputs; **not in D-30's list, found by search** | **remove** |
| `dependencies.yml` | `permissions` lines 6-10 include `actions: write` with the comment "# To start the screenshot check on the update branch (below)."; the last step (lines 64-68) runs `gh workflow run snapshot-gate.yml --ref update-dependencies -f mode=compare`. Run 46328024071 of that dispatch ended `failure` in 1m13s on 2026-11-30 `[VERIFIED: gh run list]` | **edit**: delete the step and the `actions: write` permission with its comment (least privilege; `test_workflows.py` `DependencyChangesTests` does not assert the permission) |
| `deploy.yml` (lines 58, 93, 381), `deploy-beta.yml` (line 37) | each holds "# Snapshot gate off for 3.0 (owner decision); restore by re-adding the snapshot-gate job and the require step" | **edit**: delete the four comments. No behaviour change: neither workflow has a job with `uses:` or a `needs` on a gate (`test_workflows.py` `GateOffTests` asserts this today) |
| `lint.yml` | comment line 28: "The screenshot check names its own files by pattern (snapshot-gate.yml)" | **edit** the comment |
| `ui-tests.yml` | header line 4 "the screenshot check runs one class"; comment before `DEVELOPER_DIR` "The screenshot check's Xcode (snapshot-gate.yml)" | **edit** comments; **keep** the pin `DEVELOPER_DIR: /Applications/Xcode_27.1.app/Contents/Developer` |
| `live-check.yml`, `runner-probe.yml`, `test.yml`, `publish-pal.yml`, `release-notes.yml` | no reference to the gate (grep) | **keep** |

**F1.2 `Scripts/visual/`**

| Item | Evidence | Disposition |
|------|----------|-------------|
| `snapshot_publish.py` (408) | `REPOSITORY = 'EhPanda-Team/ehpanda-snapshot'` (line 50); imported by `snapshot_variation.py:48` | **extract** `recorded_lines` (97-112), `unrecorded_lines` (115-129) and the `UNRECORDED = ('timeout', 'error')` constant, then **remove**. `choose` (145) and `attempts` (132) serve only gate artifact names `pictures-(shard\|retry\|retry2\|retry3)-sNN`; `snapshot_variation.flaky_keys` (121-132) uses `choose`, so rewrite it to read each run's own `results.jsonl` `flaky` and `attempts` fields. `PublishError` is caught at `snapshot_variation.py:263`: replace with `VariationError` |
| `snapshot_fetch.py` (150) | `key_path` (45), `path_key` (51) used by `snapshot_precheck.py:83`, `snapshot_publish.py`, `snapshot_variation.py:97`, `test_snapshot_variation.py:15` | **extract** both into `snapshot_matrix.py`, then **remove** |
| `snapshot-repo-README.md` (48) | first line "# ehpanda-snapshot" | **remove** |
| `run-shard.sh` (364) | usage line 4; serial comment lines 20-24; `case "$ATTEMPT" in 1 \| 2 \| 3) ;; *) usage ;; esac` at line 70 | **remove**. The `--attempt 4` defect (`19-27-VARIATION.md`) disappears with it; nothing in the advisory path needs a multi-round retry |
| `snapshot_shard.py` (280) | imports `snapshot_aggregate` (line 31); `CLASS`/`CAPTURE` regexes (33-34) and `classes(sources)` (75-86) map each matrix class to its scenario IDs | **extract** `classes()` into `snapshot_matrix.py` (it is how a screen group becomes a class list and how a base tree's own classes are read), **remove** the rest |
| `snapshot_shards.py` (241), `snapshot-shards.json` (2,100 lines), `snapshot-cost.json` (13 lines), `snapshot_aggregate.py` (343), `snapshot_measure.py` (318) | shard plan, cost table, gate aggregation and cost measurement; `snapshot_aggregate` is imported by `snapshot_report.py:24` and `snapshot_shard.py:31` | **remove** (D-30: shard plan and cost table as gate inputs). Cut `snapshot_report.py`'s dependency first (F5.5) |
| `snapshot_report.py` (241) | gate report from `aggregate.json`; uses `snapshot_aggregate.CLASSES` at lines 150 and 159 | **edit** into the D-18 report (F5.5); keep `STYLE`, `SCRIPT`, `AXES`, `figure`, `filters_html`, `not_applicable_html`, `parse_key` |
| `snapshot_variation.py` (270) | one-commit form: `pairs` raises `VariationError` and exits 1 on a one-sided key (lines 253-254), writes `missing.json` | **edit** (F5) |
| `snapshot_precheck.py` (345) | `import snapshot_fetch` (46); `--set` expects an assembled set with `SET/pictures/` (`main`, line 310 `root = args.set / 'pictures'`); docstring names `snapshot_publish.py assemble` | **edit** (F6): switch to `snapshot_matrix.path_key`, accept a run directory |
| `snapshot_infra.py` (119), `hosted-simulator.sh` (267), `regression-environment.json`, `snapshot_matrix.py` (165), `snapshot_heights.py` (383), `picture-probe.swift`, `contact-sheet.swift`, `run-snapshot-local.sh` (212) | `ui-tests.yml:153` calls `snapshot_infra.py --status`; `hosted-simulator.sh create` is used at `ui-tests.yml` "Create the simulator" | **keep** (`run-snapshot-local.sh` gets options, F5.3) |
| Tests: `test_snapshot_gate.py` (774; 49 tests, 126.6 s), `test_snapshot_fetch.py` (158), `test_snapshot_publish.py` (301), `test_run_shard.py` (365), `test_snapshot_aggregate.py` (524), `test_snapshot_shard.py` (246), `test_snapshot_shards.py` (242), `test_snapshot_measure.py` (239) | each tests one removed tool or the gate workflow | **remove**, after re-homing five generic tests (F1.4) |
| Tests kept and edited: `test_snapshot_variation.py` (imports `snapshot_fetch` at line 15; builds assembled-set fixtures), `test_snapshot_report.py`, `test_snapshot_precheck.py`, `test_snapshot_matrix.py` (`:37` asserts `len(snapshot_matrix.configurations()) == 18`) | | **edit** |
| `README.md` (1,216 lines) | sections: "Snapshot gate" 109, "Local runs" 217, "Baseline" 266, "Report" 304, "Candidates and approval" 318, "Daily live check" 345; intro table lines 3-11 and CI table lines 13-37 name the gate | **edit**: remove "Snapshot gate", "Baseline", "Candidates and approval"; rewrite "Report" and the intro and CI tables; add the advisory run and the acceptance pass; keep "Snapshot matrix", "Daily live check", "Preview review", "Selected UITests without retries", "Release isolation" and everything from "Rendering environment" on. One paragraph per line (project rule) |

**F1.3 `actions-tool/`**

| Item | Evidence | Disposition |
|------|----------|-------------|
| `require-snapshot-gate.sh` (about 120 lines) | header "Fails unless the screenshot check (Phase 19's snapshot-gate.yml) concluded `success` on <sha>." No workflow calls it (all `deploy*.yml` are gate-off) | **remove** |
| `tests/test_require_snapshot_gate.py` (272) | `SCRIPT = ... "require-snapshot-gate.sh"` | **remove** |
| `tests/test_workflows.py` | constants `GATE_CHECK`, `GATE_SCRIPT`, `GATE_MENTIONS` (lines 41-45); `test_the_screenshot_gate_is_off_for_3_0` (187-197, asserts the release job has no gate step and no `SNAPSHOT_GATE_CHECK` env); `class GateOffTests` (809-840: `test_no_release_workflow_calls_or_reads_the_gate`, `test_each_removal_site_says_why` which requires the string "Snapshot gate off for 3.0 (owner decision)" in both release workflows, `test_the_gate_and_its_script_stay_for_pull_requests_and_manual_runs`); `ActionPinTests.test_the_snapshot_gate_allows_the_versions_the_workflows_use` (883-905) reads `ALLOWED_ACTIONS` out of `Scripts/visual/test_snapshot_gate.py` | **edit**: delete `GateOffTests` and the constants; trim the structural asserts that remain meaningful (`self.assertEqual(list(self.deploy["jobs"]), ["Deploy", "AltStorePAL"])`) and drop the gate-name asserts; **delete** the allow-list test (the generic `test_every_action_is_pinned_to_a_major_version` stays) or re-home `ALLOWED_ACTIONS` beside it. `test_each_removal_site_says_why` must go together with the four comments or it fails |

**F1.4 Generic tests inside `test_snapshot_gate.py` worth re-homing** (they guard properties that outlive the gate)

| Test (line) | Property | Re-home to |
|-------------|----------|------------|
| `test_every_macos_job_selects_the_pinned_xcode` (394) | each macOS job sets `DEVELOPER_DIR` to `/Applications/Xcode_<sdkVersion>.app/Contents/Developer` from `regression-environment.json` | a `ui-tests.yml` test in `test_workflows.py` `UITestsWorkflowTests` (and any new advisory workflow) |
| `test_the_pinned_sdk_declares_every_api_the_app_checks_for` (407) | the pinned SDK is not older than any `#available(iOS x)` in the sources | `Scripts/visual/test_environment.py` (or a new small test) |
| `test_the_gate_never_runs_the_measuring_mode` and its mutation guard (349, 355) | no CI file selects `measure-heights` or `MODE=measure` (it would rewrite committed heights) | guard `ui-tests.yml` and the advisory driver |
| `test_every_job_has_minimal_explicit_permissions` (366) | `permissions: {}` at top, `contents: read` per job | `UITestsWorkflowTests` already asserts this for `ui-tests.yml` (`test_it_reads_the_repository_and_nothing_else`); extend to any new workflow |
| `test_only_the_actions_already_in_use` (371) | no new third-party action | covered by `ActionPinTests` once `ALLOWED_ACTIONS` is re-homed or dropped |

**F1.5 `AppPackage/` (Swift)**

| Item | Evidence | Disposition |
|------|----------|-------------|
| `AppPackage/Tests/VisualSnapshotTests/Baseline/` | does not exist (directory listing of `VisualSnapshotTests`: no `Baseline`) `[VERIFIED: ls]` | nothing to remove; `fingerprints.json` was never committed |
| `EHPANDA_SNAPSHOT_KEEP_CAPTURED` (`SnapshotMatrixCase.swift:96-103`, `:503` `var keepCaptured = false`, `:521`) | exists for the shard's in-job re-run | **remove** (gate-only); small Swift edit |
| `EHPANDA_SNAPSHOT_REFERENCES`, `SnapshotMode.compare`, `HostedWindowCapture.compare` | `VariationComparisonTests` calls `HostedWindowCapture.compare`; `HostedWindowCaptureTests.testComparePassLeavesTheReferenceDirectoryUnchanged` is T-19-01's evidence | **keep** (the compare mode becomes a local aid; the gate's *use* of it is what D-30 removes) |
| `EHPANDA_SNAPSHOT_SHIFT` (`SnapshotMatrixCase.swift:516`) | the controlled one-point change (`view.padding(.top, 1)` for the named scenario, line 318) | **keep**: it is the advisory report's controlled change (D-38 criterion) and needs no source edit to the app |
| `SnapshotConfiguration` / `SnapshotPins` / `ScenarioInventory` | `SnapshotMatrixCase.swift:527-` | **keep** |
| `AppPackage/Tests/SnapshotMatrix.xctestplan` | 18 configurations named `<locale>-<size>` (`en-xSmall`, `en-large`, `de-accessibility5` ...) | **keep** |

**F1.6 Records (`.planning/`) that assume the gate**

| Record | Edit |
|--------|------|
| `phases/20-.../20-11-GATE.md` | already carries the banner "Superseded 2026-11-11 (owner decision): the gate is off ..."; **edit** the banner to say the gate and `require-snapshot-gate.sh` were removed in Phase 19 (D-30); the body stays as history |
| `19-SECURITY.md` | CONTEXT D-30 says "the four accepted-deferred threats"; the file now holds **three** (`accepted_deferred: 3`; T-19-24 closed 2026-11-22; T-19-25, T-19-26, T-19-27 remain; Accepted Risks Log AR-19-04 to AR-19-06). **Edit**: close T-19-25 to T-19-27 as "not applicable: no baseline is published" with evidence of deletion (their "Close by" column says "before any baseline publication"); retire the gate's own threats (T-19-04, T-19-17 to T-19-23, T-19-28) as "removed with the gate"; set `accepted_deferred: 0`; add rows for the new surface (F8 and Security Domain below). ROADMAP line 1494 repeats "four threats accepted-deferred": fix in the same edit |
| `19-VALIDATION.md`, `19-VERIFICATION.md` | regenerated from this document's Validation Architecture |
| Plans `19-12`, `19-13`, `19-28`, `19-29` | stay as history; ROADMAP marks them superseded (F7). `19-12-CANDIDATE.md` records the repository creation: keep |
| `STATE.md` | line 1353 already says the four plans are superseded and replanning is next; update after planning |

**F1.7 Search results outside the list** (each reviewed): `AppPackage/Sources/AppModels/Support/ImagePlaceholderFingerprint.swift` matches `fingerprint` but is an unrelated image-placeholder hash: keep. `README.md:268`, `snapshot-repo-README.md`, `snapshot_publish.py:50`, `test_snapshot_fetch.py`, `test_snapshot_publish.py` are the only non-`.planning` hits for `ehpanda-snapshot`, plus nine `.planning` files (REQUIREMENTS, STATE, 19-10-SUMMARY, 19-12-CANDIDATE, 19-12-PLAN, 19-13-PLAN, 19-CONTEXT, 19-RESEARCH, 19-SECURITY) `[VERIFIED: git grep -l -i ehpanda-snapshot]`.

### F2. D-31 PR checks today

**F2.1 What runs on a branch push.** There is no `pull_request` workflow other than the gate.
- `test.yml`: `on: push: branches: ['**']` plus `workflow_dispatch` (lines 3-5); one job `Test` on `xcode-27`; `xcodebuild clean test ... -testPlan FeatureTests -destination 'platform=iOS Simulator,name=iPhone Air,OS=27.0'` (lines 28-31); skipped when the head commit message contains `[skip test]`. Recent runs: 37m28s, 45m31s and 1h12m15s `[VERIFIED: gh run list]`.
- `lint.yml`: same triggers; "Test the scripts" runs `python3 -m unittest discover -s "$directory" -p 'test_*.py'` for every directory that holds a `test_*.py` (`find Scripts actions-tool -name 'test_*.py' -exec dirname {} \; | sort -u`, lines 31-37), then the cookie-logging audit, then `Scripts/lint/lint_check.py` (clean build of every test plan's targets and SwiftLint, any warning or violation fails). Directories found today: `Scripts/lint`, `Scripts/live-check`, `Scripts/ui-tests`, `Scripts/visual`, `actions-tool/tests`. A new `Scripts/catalog/` with a `test_*.py` is picked up with no workflow change (guarded by `test_workflows.py` `ScriptTestsTests`).
- Branch rules: rulesets "develop branch" (id 27032783) and "main branch" (id 822192) hold `deletion`, `non_fast_forward`, `required_signatures` and a `pull_request` rule (1 approval, code-owner review, thread resolution); **neither has `required_status_checks`**, and `develop` has no classic branch protection (HTTP 404) `[VERIFIED: gh api repos/EhPanda-Team/EhPanda/rulesets/27032783, /822192, /branches/develop/protection]`. So `Test` and `Lint` failing does not stop a merge. Making them required is an owner repository setting (Open Question 2); the plan can state the checks, not enforce them.

**F2.2 Hosted pins.** `FeatureTests.xctestplan` lists `HostedViewTests` (app-hosted Xcode target `A18000000000000000000006`, `"parallelizable": true`, no skipped tests) and `VisualSnapshotTests` with `skippedTests: ["FullContentFeasibilityTests", "GeometryTests", "VisualMatrixTests"]` (lines 214-235), so the pins run in `test.yml` on iPhone Air iOS 27.0 only, never on an iPad. `AppPackage/Tests/HostedViewTests/` holds 20 Swift files: `AccessibilityElements`, `ActivityLogsTitleTests`, `ArchiveFileSizeTests`, `CommentAccessibilityActionsTests`, `FrontPageCellPageCountTests`, `GalleryListErrorViewTests`, `HeaderSectionActionSpacingTests`, `HeaderSectionDownloadLabelTests`, `HostedView`, `LaidOutElements`, `NewDawnLayoutTests`, `ReportFormCentredStateTests`, `RevealedCommentLineLayoutTests`, `RevealedContentTouchTests`, `RowConfirmationAnchorTests`, `SavedSearchEditorLayoutTests`, `SearchRootSparseHeightTests`, `SlideshowInformationLayoutTests`, `ToastPlacementTests`, `TorrentFileSizeTests`.
Cost: D-31 states "about 1.1 s per case (144 cases in 158 s, 19-31)" `[CITED: 19-CONTEXT.md D-31]`; I could not find the 158 s in `19-31-SUMMARY.md` or `19-31-INVESTIGATION.md` and did not run it (no xcodebuild), so treat it as unmeasured here: re-measure in Wave 0 (`xcodebuild test -testPlan FeatureTests -only-testing:HostedViewTests/FrontPageCellPageCountTests`).
Locale handling in the pins today: `FrontPageCellPageCountTests.swift:131` `@Test(arguments: ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"], TextEnvironment.all)`; `SlideshowInformationLayoutTests.swift:29` the same six; `:67` `["en", "de"]`; the rest pin `Locale(identifier: "en_US")` or `de_DE` (`LaidOutElements.swift:16`, `ArchiveFileSizeTests.swift:41` and others). No file sets `layoutDirection` `[VERIFIED: grep layoutDirection in HostedViewTests, no match]`. `HostedView.swift` settles with `RunLoop.main.run(until: .now.addingTimeInterval(0.2))`. `AccessibilityElements.swift` returns silently if `_AXSApplicationAccessibilitySetEnabled` is missing (`guard let library = dlopen(...), let symbol = dlsym(...) else { return }`). These are the points D-31/D-32 must handle where a pin runs in more than one locale.

**F2.3 String-catalog checks: none exist.** `git grep -l xcstrings` outside `.planning` and the catalogs themselves returns `AGENTS.md`, `AppPackage/Sources/Resources/ResourceStringSymbols.swift` (a header comment: "the compiler is the check" for key existence), `Scripts/visual/snapshot_precheck.py` and its test. So D-31's "every key filled for every locale, format arguments" is a new check. Facts measured this session by a throwaway script over the tree (`python3` reading the JSON, nothing written):

- 24 catalogs: 23 under `AppPackage/Sources/*/Resources/` (`Localizable.xcstrings` in 19 modules, `Constant.xcstrings` in 5; `AppModels` 488 keys, `SettingFeature` 158, `DetailFeature` 133, `Resources` 69) plus `App/InfoPlist.xcstrings` (2 keys): **1,077 keys**, all `sourceLanguage` `en`, all `extractionState: manual`.
- Every key has `localizations` for all of `en, de, ja, ko, zh-Hans, zh-Hant` (1,077 each); every `stringUnit` state is `translated` (6,422 units); 62 keys have `"shouldTranslate": false`; 240 localizations use `substitutions`; 28 use `variations`.
- Rules the check should encode (AGENTS.md "Programming Instructions"): (1) all six locales present, `state` `translated`, value non-empty; (2) `shouldTranslate: false` keys copy the English `stringUnit` into every locale; (3) specifier multiset per plural category identical across locales (positional `%1$@` forms normalised; plural-aware, because `en` has `one` and `other` where `ja` has `other` only: a naive whole-string compare flagged the `days`, `hours` and `minutes` keys of `Resources` falsely); (4) no bare numeric specifier (`%lld`, `%d`) in a module-local catalog's outer value or top-level plural variant (the shared `Resources` catalog is exempt: its labels are hand-written in `ResourceStringSymbols.swift`); (5) string arguments stay `%@`, never a substitution; (6) `en` plural category set equals `de`, and `ja`, `ko`, `zh-Hans`, `zh-Hant` are `other`-only.
- Current state against those rules (prototype): no violation of (1), (3), (5), (6); two deliberate exceptions the checker needs a documented allowlist for: `Resources/Resources/Constant.xcstrings` key `contact.privacy_policy` (`shouldTranslate: false` but a different URL per locale: `https://ehpanda.app/de/privacy/`, `.../ja/privacy/`, ...), and `ReadingSettingFeature/Resources/Constant.xcstrings` key `point_value` (`"%lldpt"`, a non-translated format with a bare numeric specifier in a module-local `Constant` catalog). Do not edit those catalogs to fit the checker; list them with their reasons in the checker's exception table.
- Whether Xcode already warns for missing translations during the Lint build is `[ASSUMED]` no (the catalogs have no gaps, so nothing in the history shows it); the Python check does not depend on the answer.

**F2.4 Recommendation.** A stdlib Python checker `Scripts/catalog/check_catalogs.py` with `Scripts/catalog/test_check_catalogs.py` (fixture cases for each rule plus one test that runs the checker over the real repository catalogs), run by `lint.yml` with no workflow edit. The locale list is read once (`snapshot_matrix.LOCALES` is the Python source today, `Scripts/visual/snapshot_matrix.py:20`; prefer the project's `knownRegions` or `CFBundleLocalizations` so adding a language edits one place `[ASSUMED]` readable from `EhPanda.xcodeproj/project.pbxproj`).

### F3. D-32 catalog text-measurement check

**F3.1 Where things are.** Catalogs: F2.3. The compiled strings are not needed: the `.xcstrings` JSON is read from the source tree by `#filePath`, as `SnapshotPins.repositoryRoot` already does (`SnapshotMatrixCase.swift:611`). Resolved values for plural and substitution keys come from the JSON: `variations.plural.<category>.stringUnit.value`, and `substitutions.<name>.variations.plural.<category>.stringUnit.value` where `%arg` stands for the number (example `app_activity_logs_view.run`: de value `"Sitzung %#@count@"`, substitution `count` with `"other": "%arg"`).

**F3.2 Mapping a key to its text style: what breaks with each approach.**

| Approach | What breaks |
|----------|-------------|
| Static scan of call sites (`Text(.key)` then the nearest `.font(...)`) | There are 156 `.font(` calls in `AppPackage/Sources` (`.subheadline` 29, `.caption` 23, `.title3` 14, `.footnote` 13, `.callout` 12, `.title2` 10, `.headline` 10, `.body` 10, `.system` 6, `.largeTitle` 4, `.title` 3, `.caption2` 3) against about 110 `Text(.x)` and 199 `Label/Button/Section/Toggle/Picker/TextField/navigationTitle(.x)` sites and 1,077 keys. Most text inherits its style from a container (Form row, List row, Section header, toolbar, Menu, `navigationTitle`, `Label`), which source text does not show; keys reached through `RLocalizable.x` forwarders, through enums, or used at two sites with two styles defeat a proximity rule; accessibility-only strings are never drawn |
| Explicit manifest keyed by `<catalog>/<key>` | Cost: a human-curated file that must track new keys. Mitigation: a default role (`body`) for every key not listed, plus a completeness test that fails on a manifest entry whose key no longer exists, so it cannot rot silently |
| Measure inside the real view (`UIHostingController.sizeThatFits`) | Right style by construction, but it needs every view's inputs; it is the hosted-pin and snapshot approach D-32 explicitly avoids ("no hosted view") |

**Recommendation: explicit role manifest with a default.** Reason: the picks only need a stable ranking of locales per key, and the ranking depends on script and glyph widths far more than on the style; the pins and the advisory slices then verify the real layout. File: `AppPackage/Tests/CatalogTextTests/Resources/catalog-text-roles.json` (the exact location is the planner's):
```json
{ "schema": 1,
  "defaultRole": "body",
  "roles": { "body": {"style": "body"}, "caption": {"style": "caption1"}, "title2Bold": {"style": "title2", "weight": "bold"} },
  "keys": { "SettingFeature/Localizable/app_activity_logs_view.run": "body" },
  "spoken": ["DetailFeature/Localizable/..."],
  "samples": { "%@": "Sample", "%lld": 88 } }
```
Seed it once with a throwaway scan of explicit `.font(.style)` neighbours of each `Text(.key)`; hand-correct the rest as pins reveal mismatches. `spoken` marks accessibility-only keys (skipped); `samples` fix the substitution arguments so every run resolves identically.

**F3.3 Measuring width quickly, with no window.** Use `UIFont.preferredFont(forTextStyle:compatibleWith: UITraitCollection(preferredContentSizeCategory:))` for the role's style and `NSAttributedString(string:attributes:[.font: font]).boundingRect(with: CGSize(width: .greatestFiniteMagnitude, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)`; or CoreText (`CTLineGetTypographicBounds`) directly. Both run in a package test process on the simulator (UIKit is available there); 1,077 keys times 6 locales times 2 sizes is about 13,000 measurements, expected well under 5 s `[ASSUMED]`. Wrapped height (line count) for multi-line roles is `boundingRect` with the container width, and the narrowest pinned container is the iPhone portrait window, 420 pt wide (`regression-environment.json` iphone portrait `"points": [420, 912]`). Calibration anchors already pinned in the repo: `regression-environment.json` records `.SFUI-Regular` 17 pt body with `lineHeight` 20.287109375, caption1 14.3203125, title1 33.4140625 at Large; a test should assert `UIFont.preferredFont(forTextStyle: .body).lineHeight` equals the pinned value on the pinned runtime, which proves the measurement environment, and cross-check five keys against a SwiftUI `Text` `sizeThatFits` within 1 pt. Both calibrations are Wave 0 (A1).
Caveat for CJK: CoreText picks the cascade font from the process language list, so measuring `ja` text in an `en` process may use a different CJK font than a `ja` process; set the CoreText language attribute (`kCTLanguageAttributeName`) per locale `[ASSUMED]`, and rely on the pins to confirm the real layout.

**F3.4 Dynamic Type sizes that matter.** Ranking is size-insensitive to first order (the same point size applies to every locale at a given style and category), so measure at **Large** and **AX5** (the matrix's default and extreme, D-04) and assert that the two rankings agree on the pick for at least the keys the pins use; add AX1 and AX3 only if that assertion fails (the policy tests check Large, AX1, AX3, AX5; the pins sweep all twelve sizes). Assertion of the size-insensitivity claim is a Wave 0 calibration (A2).

**F3.5 Picking locales.**
- `widest`: argmax of single-line width over a key's resolved variants (every plural category, with the `samples` number), ties broken by the order of `snapshot_matrix.LOCALES`.
- `tallest` (tall-script pick): argmax of single-line height at the role's style over the key's locales. Data-driven, so it needs no script table: today it selects among `ja`, `ko`, `zh-Hans`, `zh-Hant` versus `en`/`de` by measured height, and it picks Thai, Devanagari or Arabic automatically when they ship.
- `rtl`: the shipped locales whose `Locale(identifier:).language.characterDirection` is `.rightToLeft` (`Locale.Language` exposes `characterDirection`, WWDC22 session 10107; `Locale.LanguageDirection` documented at developer.apple.com/documentation/foundation/locale/languagedirection `[CITED]`; the exact property spelling is `[ASSUMED]` until compiled); the widest among them. **None of the six shipped locales is right-to-left, so today `rtl` is empty and `tallest` is the only non-width pick**; a test must state that, so adding Arabic or Hebrew changes the picks without a code change.
- Pins always include `en` (the source language) plus the picks, in `LOCALES` order, capped (e.g. 3 to 4), instead of the hand-written six.
- Pins that take an RTL pick must also set `.environment(\.layoutDirection, .rightToLeft)` (none sets it today).

**F3.6 How hosted pins consume the picks, and what the blocking assertions are.** Recommended shape: a test-only module `CatalogTextSupport` (reader, resolver, measurer, picks; computed at run time, so there is no committed generated file and no staleness) linked by a new fast test target `CatalogTextTests` and by `HostedViewTests`. Add the module as a package product linked to the `HostedViewTests` Xcode target the way `VisualSnapshotSupport` is (`EhPanda.xcodeproj/project.pbxproj:10,175,296`), give it `.swiftlint.yml`, and add its name to `FORBIDDEN_LINKAGE` in `Scripts/visual/verify-release.py:59` so a Release link of the module is caught (Pitfall 6). Pins change from `@Test(arguments: ["en", "de", ...], TextEnvironment.all)` to arguments `CatalogText.picks(for: Self.keys)` where `Self.keys` are the keys the pinned view renders (an explicit list per pin: planner's call).
What the check **fails on** (so it can gate, D-31): a manifest key that no longer exists or whose role is unknown; a key with no measurable text in a shipped locale (empty after resolution, or a `.notdef`/tofu glyph); non-deterministic picks (run twice, equal); an RTL locale shipped with no RTL pick; optionally per-role width budgets in points that the owner chooses (none exist today; do not invent any). Picks themselves are output, not failures.
Alternative if a shared module is judged too heavy: put the reader and measurer in `TestingSupport` (already linked by many test targets); `HostedViewTests` would still need the product link.

### F4. D-33 nightly policy tests

**F4.1 Today.** The gate's `native-policy` job (`snapshot-gate.yml:716-813`) runs on `xcode-27`, matrix `family: iphone` and `family: ipad`, `runs-on: xcode-27`, `timeout-minutes: 150`: it downloads the gate products, creates the pinned simulator (`hosted-simulator.sh create 'EhPanda policy' ...`), and runs `xcodebuild test-without-building -xctestrun "$XCTESTRUN" ... -parallel-testing-enabled NO ... -only-testing:EhPandaUITests/NativeVisualPolicyUITests` with `xcrun simctl ui "$UDID" content_size large` before each attempt. On a failure it asks `snapshot_infra.py --status "$status" "$RUNNER_TEMP/policy/xcodebuild-1.log"`; if the simulator was lost (`exit 0` and a reason), it prints a warning, runs `hosted-simulator.sh settings "$UDID"`, and runs attempt 2; when the log has `^Restarting after unexpected exit` it adds `-skip-testing:EhPandaUITests/NativeVisualPolicyUITests/$method` for every method whose line `Test Case '-[EhPandaUITests.NativeVisualPolicyUITests testX]' passed` appears (lines 787-802). A real test failure is not retried.
`NativeVisualPolicyUITests` has 10 tests (`testColdEntryAtLarge`, `testColdEntryAtAX1`, `testColdEntryAtAX3`, `testColdEntryAtAX5`, `testLiveTextSizeRouteReachesEverySize`, `testLiveTextSizeReachesLargeAfterSettingsQuitAtAX5`, `testSearchKeepsQueryFocusAndTabThroughSizesAndTurns`, `testSettingMarksAndTitleSurviveSizesAndTurns`, `testReaderToolbarKeepsPriorityAtEveryWidth`, `testDialogAndMenuStayAnchoredThroughTurns`) and `executionTimeAllowance = 1200`. Measured: 1,049 s on the iPhone and 1,329 s on the iPad, 10 of 10 passed, locally on iOS 27.2 `[CITED: 19-27-VARIATION.md "Native policy"]`; 13 to 15 minutes per device on the hosted runner `[CITED: 19-11-SUMMARY.md]`. Hosted history: run A had two failures (iPhone `testColdEntryAtAX1`, iPad `testColdEntryAtAX3`, the latter a runner hang at "Setting up automation session"), run B none (`19-27-VARIATION.md`).

**F4.2 The nightly.** `ui-tests.yml`: `on: schedule: - cron: '41 17 * * *'` (lines 27-29), `workflow_dispatch`, `push: branches: [ci/ui-tests]`; job `build` builds the `UITests` and `UITests-iPad` plans once; job `run` has matrix `include` `family: iphone, plan: UITests, accounting: --elsewhere UITests-iPad.xctestplan --local-only Scripts/ui-tests/local-only.json` and `family: ipad, plan: UITests-iPad, accounting: --expect UITests-iPad.xctestplan`, `timeout-minutes: 330`, tests step `timeout-minutes: 270` (lines 87-100, 135). It already retries once a run the simulator lost (`snapshot_infra.py --status`, then `hosted-simulator.sh clear-clones` and `settings`, then `attempt 2`, lines 130-160), runs with XCTest parallel testing as the plans set it (on), reports through `Scripts/ui-tests/report.py` and blocks nothing.
**`UITests.xctestplan` selects every `EhPandaUITests` test except three classes** (`skippedTests`: `AppshotCaptureUITests`, `CaptureIsolationUITests`, `MarketingCaptureUITests`), so the iPhone leg **already runs `NativeVisualPolicyUITests`** nightly. `UITests-iPad.xctestplan` `selectedTests` has nine entries (`AccessibilityAuditUITests/testPadSettingAndDetailModalsAudit()`, `DeepLinkPadUITests/testPadTabModalReplacedByDeepLink()`, four `LandscapePaneUITests/...`, two `ReadingOrientationUITests/...`, `ReportFormUITests/testThePadFormSheetAndCommandReturn()`), none from the policy class `[VERIFIED: UITests-iPad.xctestplan lines 25-36]`.

**F4.3 What D-33 takes.** (a) Add the class to the iPad plan. Use `"NativeVisualPolicyUITests"` (class name; class names are accepted by `Scripts/ui-tests/report.py` and `test_report.py` `assert_declared`, and by `skippedTests` in `UITests.xctestplan`; class-level `selectedTests` entries are `[ASSUMED]`, so either confirm with `xcodebuild test-without-building -testPlan UITests-iPad -enumerate-tests` `[ASSUMED]` in Wave 0 or list the ten methods as `NativeVisualPolicyUITests/testColdEntryAtLarge()` and so on, the form the plan already uses). Listing the methods makes `report.py --expect` exact; a class name also selects tests added later. (b) `Scripts/ui-tests/test_report.py` `RepositoryTests` validates the names against the sources. (c) Nothing else in the workflow changes: both legs, the infra retry, the summary and non-blocking behaviour exist. The iPad leg gains roughly 22 minutes (1,329 s local); the job allowance (270 min) is ample.
**What "moves with them" means.** `snapshot_infra.py` and its tests are kept (the nightly already calls it). The gate's refinement of skipping already-passed methods on attempt 2 is not in `ui-tests.yml` and is **not worth porting**: its sed pattern matches only the serial log form `Test Case '-[Class method]' passed`, and the nightly's parallel destinations print `Test case '...' passed on 'Clone N ...'` (the form `snapshot_infra.started` documents, lines 74-80); the nightly is non-blocking and attempt 2 only costs runner time. Say so in the plan rather than copying the sed.
**Serial or parallel.** The gate ran the class with `-parallel-testing-enabled NO`; no recorded owner approval exists for that (the only recorded approvals of `-parallel-testing-enabled NO` are the iPad turn call, 2026-11-22, `run-snapshot-local.sh:122-125`, and the capture runs). The nightly keeps parallel testing on, as `UITestsWorkflowTests.test_nothing_caps_parallel_testing` requires, and `19-27-VARIATION.md` records the `UITests` plan running the class "on one clone of each simulator, its tests one after another ... no difference in behaviour showed": XCTest hands a test class to one clone, so the class's tests stay sequential without any flag. No serial approval is needed. Residual risk: concurrent clones loaded the hosted runner for matrix captures (D-15 amendment); the nightly iPhone leg has never run on `main` (below), so there is no history. If the iPad leg flakes under clones, measure, then ask the owner (do not add a flag).
**Reach.** `main` carries `snapshot-gate.yml`, `live-check.yml`, `deploy*.yml`, `test.yml`, `dependencies.yml`, `runner-probe.yml`, `snapshot-measure.yml`, `release-notes.yml` and **neither `ui-tests.yml` nor `lint.yml`** `[VERIFIED: git ls-tree main .github/workflows]`. A schedule and a dispatch read the default branch's copy (header of `ui-tests.yml`), and the only recorded run of the workflow is a push to `ci/ui-tests` on 2026-11-16 that ended `failure` `[VERIFIED: gh run list --workflow ui-tests.yml]`. The nightly therefore starts only after the next `develop` to `main` merge; D-33's "run nightly" is a post-merge fact, so the verification must say it was proven by a `ci/ui-tests` push (owner go-ahead) and will run nightly from `main`.

### F5. D-34, D-35, D-36 advisory base-versus-head report

**F5.1 What exists.**
- `snapshot_variation.py pairs --a --b [--scenarios] --out` (a side is an assembled set or "a local run's output directory", `read_side`, lines 75-99): keys whose digests differ with absolute picture paths; unrecorded keys (`timeout`/`error` lines never recorded) form their own class; a key present on one side and not listed unrecorded on the other is written to `missing.json` **and raises `VariationError`, exit 1** (lines 111-113, 253-254).
- `compare --pairs --out DIR --simulator NAME` runs `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination platform=iOS Simulator,id=<udid> -only-testing:VisualSnapshotTests/VariationComparisonTests` with `TEST_RUNNER_EHPANDA_VARIATION_PAIRS` and `..._OUTPUT`, after waiting for any other `xcodebuild` (`wait_for_host`, line 179); it returns when `outcomes.jsonl` holds one line per pair.
- `VariationComparisonTests` classes each pair as `identical-pixels`, `within-tolerance`, `beyond-tolerance`, `size-differs`, `unreadable`, writes `region`, `largestStep`, `differingBytes` and `difference/<key>.png`; every verdict comes from `HostedWindowCapture.compare` (precision 0.9999, perceptual precision 1, scale 1: `HostedWindowCapture.swift:147-152`). `testOutcomes` runs in `FeatureTests`; `testComparesPairs` skips without its two variables.
- `run-snapshot-local.sh` options: `--device phone|pad`, `--config <locale>-<size>[,...]`, `--classes A,B`, `--mode candidate|compare` or `--measure-heights`, `--refs DIR`, `--orientation portrait|landscape`, `--workers N`, `--simulator NAME`, `--out DIR`. It finds the simulator by exact name (default `EhPanda iPhone Air` or `EhPanda iPad Pro 11-inch (M5)`; the simulators present on this host are named with a `(phase19)` suffix, so pass `--simulator`), runs `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan SnapshotMatrix` without `-derivedDataPath` from the script's own `ROOT` (lines 81-82, 159-161), with `-parallel-testing-enabled NO` unless `--workers` (lines 144-147), and on iPad first turns the device with `VisualCaptureOrientationUITests` under `-parallel-testing-enabled NO` (lines 124-127, "approved by the owner on 2026-11-22"). Results: `results.jsonl` lines `{key, status, attempts, flaky, seconds, settleSamples, bytes, sha256, reason}` with `status` in `passed, recorded, changed, missing-baseline, timeout, error, notApplicable` (the script's own `names` list, line 201) and PNGs at `<family>/<locale>/<size>/<scenario>/<orientation>-<theme>.png`.
- The in-process axes: both themes and (iPhone) both orientations are always captured; `EHPANDA_SNAPSHOT_ORIENTATIONS` narrows orientation (`SnapshotMatrixCase.swift:517-520`), `EHPANDA_SNAPSHOT_ONLY` narrows scenarios (514), `EHPANDA_SNAPSHOT_SHIFT` applies the controlled change (516). **There is no theme filter and the script passes neither `ONLY` nor `SHIFT`** (VARIABLES, lines 151-157).

**F5.2 Default slice (D-35) as a count.** From `snapshot_matrix.py` over `scenarios.json` (run this session): 134 scenarios, 19,296 coordinates, 360 not applicable, 18,936 expected; coordinates captured per default slice entry: iPhone `en` `large` `portrait` `light` 131; iPad the same 131; iPhone `de` `accessibility5` `portrait` `dark` 131; **393 per side** (CONTEXT says about 391; the difference is the not-applicable rules of the stress entry, taken here as the portrait choice). That is three invocations per pass: (`phone`, `en-large`, portrait), (`pad`, `en-large`, portrait), (`phone`, `de-accessibility5`, portrait).

**F5.3 What the runner needs (small edits to `run-snapshot-local.sh` and Swift).**
1. `--root DIR` (default the script's own repository): `cd "$ROOT"` already decides which project is built, so base and head share one script by passing the tree. A base commit's own copy of the script may be older and lack options.
2. `--scenarios IDS` mapped to `TEST_RUNNER_EHPANDA_SNAPSHOT_ONLY` (exists in Swift; unknown IDs on the base side skip). This is how a "screen group" (an inventory `group`, 20 of them, e.g. `settings-pages` 17 scenarios) becomes a slice.
3. A theme filter: `EHPANDA_SNAPSHOT_THEMES` read in `SnapshotRunEnvironment.current` and applied in `coordinates(scenario:...)` (`SnapshotMatrixCase.swift:372-383`, which iterates `SnapshotCoordinate.themes`). Head only; the base commit's test target has no such variable, so it captures both themes and the driver drops the unwanted keys by axis when pairing. (This is also one more reason the report warns when test-target sources differ.)
4. `--shift SCENARIO` optional pass-through of `EHPANDA_SNAPSHOT_SHIFT` for the controlled one-point change.
Orientation is already filterable (`--orientation`); on iPad `ORIENTATION` defaults to `portrait` and the iPad turn runs first.

**F5.4 Driver procedure (D-34), the part D-34 leaves to design.**
1. Base: `git merge-base HEAD origin/develop` by default (`origin/develop` exists `[VERIFIED: git branch -a]`; `dependencies.yml` checks out `ref: develop`), or `--base REV`. Head: the checkout the script runs in; report `dirty` if the tree has uncommitted changes.
2. Base tree: an exported copy of the base commit in a scratch directory (`git archive <rev> | tar -x`, or `git worktree add --detach`). Use one method for **both** sides' bundle identity: a `git archive` build and a working-tree build carry different bundle identifiers on this project (HEAD-archive builds `app.ehpanda`, working-tree builds `app.ehpanda.personal`, because the owner stages a `project.pbxproj` change; an older diagnostic build of the other id then answers a hard-coded launch id). Read the bundle id from the built app's `Info.plist` (`/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier'`) wherever a script launches an app, and prefer building head from an export too, or verify both ids are what the driver expects. `[ASSUMED]` that the harness (session) permits `git worktree add` from a worktree; `git archive` avoids the question.
3. Builds: two `xcodebuild build-for-testing` runs (SnapshotMatrix and UITests plans, `-derivedDataPath` per side, `-skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile`, as the removed gate's `build` job did, `snapshot-gate.yml:206-220`), never overlapping. The existing helper builds in place via `xcodebuild test`; for two trees prefer `build-for-testing` then `test-without-building -xctestrun` so a pass does not rebuild.
4. Passes on ONE simulator per device, in this order: warm-up (head, discarded), base, head#1, head#2. Evidence for the warm-up: "a fresh simulator's first iPad capture differs" (ROADMAP 19-18 line: `19-18-MOVE-PROOF.md`) and 99.06% byte identity between two whole runs with the 177 differences concentrated in `reader-controls`, `reader-slider-scrub` and six iPad first-launch pages `[CITED: 19-CONTEXT D-29]`. Alternating base/head (warm-up, base, head, head) keeps order effects out of the base-versus-head comparison; head twice gives the floor.
5. Comparison: `pairs` head#1 vs head#2 gives the noise floor (keys that differ with identical code), `pairs` base vs head#1 gives the change set; both through `compare`. A key in the change set that also differs in the floor is **noisy**, not changed: list it in its own class. Keys whose line in head's `results.jsonl` has `flaky: true` or `attempts > 1` are noise evidence too (`snapshot_variation.flaky_keys` today).
6. One-sided keys (D-34): replace the `missing` raise by a class: `added` (head only) and `removed` (base only), each listed with its picture (head or base), exit 0. Unrecorded keys (`timeout`, `error`) stay a class of their own. A `page-height` failure is a recorded `error` line: report it, do not fail the run (the `page-height` check runs in candidate mode, 19-CONTEXT D-08 amendment).
7. Test-target warning: `git diff --name-only <base> <head> -- AppPackage/Tests/VisualSnapshotTests AppPackage/Sources/VisualSnapshotSupport AppPackage/Tests/SnapshotMatrix.xctestplan Scripts/visual/regression-environment.json EhPanda.xcodeproj` non-empty puts a banner at the top of the report naming the files.
8. Size of change: sort by outcome class first (`size-differs`, `unreadable`, then `beyond-tolerance`), then `differingBytes` descending, then changed-region area (`region` is `pixels:x,y,wxh`), then key. `within-tolerance` and `identical-pixels` pairs are counted, not shown.

**F5.5 The D-18 report.** Reuse `snapshot_report.py`'s offline HTML pieces (`STYLE`, `SCRIPT`, `AXES` filters for language, text size, device, orientation, appearance, `figure`, `row_html`, `not_applicable_html`) and replace its input: today `render(document, baseline, out, packet, flags)` needs `aggregate.json` from `snapshot_aggregate.py` and shard directories. New input: the variation report JSON (`counts`, per-key outcome, `flaky`, `unrecorded`, one-sided lists), the three run directories and `difference/`. Row = key, class, size of change, base picture, head picture, difference picture, noise marker. Header = base and head commits, dirty flag, simulator names, Xcode, slice, noise-floor count, the test-target warning. No remote assets (guarded by `test_snapshot_report.py:70-82`, T-19-18). The controlled one-point change (`--shift`) must appear as changed keys for exactly that scenario (V-12).

**F5.6 Cost.** Model, not measured: `snapshot-cost.json` `"source": "model"`, `secondsPerPicture` iPhone 5.529, iPad 5.184, `invocationMinutes` 2.3 (hosted one-simulator, full-page heights). Per pass: 131 times 5.529 + 131 times 5.184 + 131 times 5.529 is 2,128 s (35.5 min) plus 3 invocations times 2.3 min, about 42 min; four passes about 2.8 h, plus two builds (hosted `build` job limit was 90 min). Locally the ratio should be better (hosted runners were about 2x slower than the spike machine, D-13) but no local full-page number exists: measure in Wave 0 `[ASSUMED]`.

**F5.7 Hosted variant: keep or not.** Recommendation: **build the local driver first and defer the dispatched workflow** (Claude's discretion, D-34). A hosted run holds a macOS slot about 3 to 4 hours on the model (5 concurrent macOS jobs on the free plan, shared with `Test` and `Lint`), needs the file on `main` for dispatch or a `ci/` branch push (each push needs the owner's go-ahead), and has to build two commits in one job. If it is built anyway, reuse: the build-and-tar step pattern (`snapshot-gate.yml:206-227`), `hosted-simulator.sh create`, the pinned `DEVELOPER_DIR` env, `snapshot_infra.py --status` for **one** whole-run retry, artifact upload with `retention-days: 7`. Do **not** reuse shard plan, `triage*`/`retry*` rounds, `snapshot_aggregate.py`, `run-shard.sh` or the worker-count dispatch input. The `--attempt 4` defect (`run-shard.sh:70` accepts `1 | 2 | 3`, `snapshot-gate.yml:661` passes 4) needs no fix: it vanishes with the gate.

**F5.8 D-36.** "Verification of every phase or quick task that changes UI must include one run over the screen groups it touched, with the report linked": this needs a line in the verification templates the owner uses (`19-VERIFICATION.md` for this phase; the GSD verify-work flow is outside the repository) and one sentence in `Scripts/visual/README.md`. The planner can write the rule into the README and the phase's own verification record; wiring it into the GSD tooling is out of scope.

### F6. D-37 acceptance pass

**F6.1 What `snapshot_precheck.py` checks** (`19-13-PRECHECK.md` and the docstring, lines 1-30): each picture is read once by `picture-probe.swift` (Vision text and pixel statistics, cached in `SET/probe.jsonl` by SHA-256) and checked for `unreadable`, `uniform` (luminance deviation under 2 or one colour over 99.5 %), `placeholder` (solid image-placeholder rectangle at least 40 px a side), `size-outlier` (file under half or over twice the median of the same screen in the other languages), `committed-height` (with `--heights FILE` from `snapshot_heights.py export`), `same-as`, `same-in-both-themes`, `truncated` (text with `…` that is not a catalog string), `untranslated` (an English catalog string as a whole line in a non-English picture whose language translates it, unless fixture text), `real-content` (text from the real parser fixtures). It writes `flags.json` (the shape `snapshot_report.py --flags` reads), `checks.json` and optional contact sheets. Per-language Vision recognition languages are `LANGUAGES = {'en': ['en-US'], 'de': ['de-DE', 'en-US'], 'ja': ['ja-JP', 'en-US'], 'ko': ['ko-KR', 'en-US'], 'zh-Hans': ['zh-Hans', 'en-US'], 'zh-Hant': ['zh-Hant', 'en-US']}` (`snapshot_precheck.py:54-55`): a new language needs an entry. Two checks cross languages (`size-outlier`, `same-as`) and are weaker for one language alone; `untranslated` and `truncated` work per picture.

**F6.2 Running one language over every scenario at Large and AX5.**
```
Scripts/visual/run-snapshot-local.sh --device phone --config xx-large,xx-accessibility5 \
  --classes <every matrix class> --mode candidate --orientation portrait --simulator '<name>' --out DIR
```
Several configurations run in one invocation, one after another (script header). Pictures per one language at Large plus AX5 over all scenarios, both themes: iPhone portrait 524, iPhone landscape 528, iPad portrait 524, iPad landscape 528, **2,104 for all four** (computed from `snapshot_matrix.coordinates`); D-37's "about 500" is one device and orientation. Recommendation (planner's call): iPhone portrait (narrowest, 420 pt) plus iPad portrait (regular width) as the standard pass, 1,048 pictures; add iPhone landscape for any language with taller glyphs or when the pass is for the first right-to-left language. All classes, in any order, come from `snapshot_matrix.classes()` (after the F1 extraction).
**A new language needs these edits first** (they are not automatic): `Scripts/visual/snapshot_matrix.py:20` `LOCALES`; `AppPackage/Sources/VisualSnapshotSupport/SnapshotCoordinate.swift:7` `public static let locales = ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"]` (a Python/Swift contract); two (or three) new configurations in `AppPackage/Tests/SnapshotMatrix.xctestplan` named `<locale>-large` and `<locale>-accessibility5` carrying `-AppleLanguages (xx)`, `-AppleLocale`, `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryL` or `...AccessibilityXXXL`, the same two environment variables and `SWIFT_DETERMINISTIC_HASHING` as the existing ones (`SnapshotMatrix.xctestplan` lines 5-35); `test_snapshot_matrix.py:37` (`18`); `snapshot_precheck.LANGUAGES`; and the catalogs filled. `SnapshotConfiguration.init?` accepts only `SnapshotCoordinate.locales` (`SnapshotMatrixCase.swift:535-541`), so the Swift edit is required. Write this as a checklist in the README procedure.

**F6.3 What must change in the tools.** `snapshot_precheck.py --set SET` reads `SET/pictures/` laid out as the baseline path and calls `snapshot_fetch.path_key` (`:83`); a run directory has the pictures directly beneath it with `results.jsonl`. Add `--run DIR` (or make `--set` accept both), and a flagged-only report: `snapshot_report.py` shows every recorded picture of a candidate run today (`report_keys` with `recorded`), which for 1,000+ pictures defeats D-37's "the owner reviews the flagged pictures"; add a mode that shows only keys in `flags.json` (the `--flags` file already exists and `render` already prints each flag as a note). `--heights FILE` (committed-height check) needs `snapshot_heights.py export --out FILE`.

**F6.4 The procedure document** goes in `Scripts/visual/README.md` as "Acceptance pass for a new language": the edit checklist above; the capture command; the precheck command; the report; the owner's decision recorded in a short record per language under the phase or milestone that adds the language (path is the planner's choice); the extra mirrored-layout checklist for the first RTL language (precheck cannot see mirroring; the matrix does not set `layoutDirection`); and that the run directory is deleted after the decision (no picture is kept). Public-repository note: the acceptance run's pictures are synthetic fixtures (`PublicVisualFixtures`) and must not be uploaded anywhere without `real-content` clean.

### F7. D-38, D-39 record edits (exact current text)

**ROADMAP.md, Phase 19 (lines 1465-1551)**
- Line 1467 **Goal**: names "strict never-record comparison and the review report, one owner-approved baseline, the full-matrix CI gate on every PR and release, preview review documentation and the `Scripts/visual/README.md` rewrite"; replace with the four parts of D-31 to D-37 and keep the live check sentence.
- Line 1468 **Depends on**: "Phase 18 and Phase 18.1 (every UI change, the native Report form included, lands before the one baseline approval)": drop "before the one baseline approval".
- Line 1471 `discussed, decisions D-01 to D-28` becomes D-01 to D-41; scope items 1, 2, 7, 8 (lines 1473, 1474, 1479, 1480) describe the baseline, the full check "up to 2 days" and the storage re-derivation: amend to say superseded by D-29 (D-38 says criteria 5, 6 and 8 stay, 7 follows D-28).
- Success criteria lines 1485 to 1488, **current text**:
  1. "The snapshot matrix covers every screen and state, the Phase 18 and 18.1 UI included, across six locales, three Dynamic Type sizes (xSmall, Large and AX5; owner decision), portrait and landscape, iPhone and iPad, and light and dark; each coordinate is captured, failed or justified not applicable. The matrix size and storage are re-derived in the discussion (scope item 8)."
  2. "Comparison is strict and never records; the screen-grouped baseline/actual/diff report is filterable, and a controlled regression proves detection."
  3. "One owner-approved baseline covers the complete set, including the landed layout (17-20 folded in)."
  4. "The complete matrix gates every PR and release in CI, with its runtime reported; the native visual policy tests (17-09-T2) run in it."
  Replace with D-38's four: (1) the PR checks (existing reducer/feature tests, the catalog checks, the catalog text-measurement check, the hosted layout pins) all deterministic and blocking in intent; (2) the native visual policy tests run nightly on iPhone and iPad, non-blocking; (3) the advisory report (noise floor, one-sided keys, test-code warning, a controlled one-point change it surfaces, the UI-verification rule); (4) the acceptance pass with the owner's recorded review. Criteria 5, 6, 8 (lines 1489, 1490, 1492) stay; criterion 7 (1491, "matches the reduced Phase 17 harness and this phase's regression runner") follows D-28's amendment.
- Line 1494 **Plans**: "27/31 plans executed; ... 19-12 and 19-13 are not executed ... security: four threats accepted-deferred ... success criteria 2, 3 and 4 are not proven until those run": rewrite counts, remove the "owed" claims, say three (not four) threats were deferred and now close.
- Plan lines: 19-10 (1524, "the green run is deferred and owed before release day"), **19-12 (1529)**, **19-13 (1533)**, 19-17 (1537, "controlled regression (deferred, owner decision) ... required check: not required"), **19-28 (1550)**, **19-29 (1551)**: mark 19-12, 19-13, 19-28 (remaining tasks) and 19-29 *superseded by D-29 and D-30 (owner decision 2026-11-30)* and 19-10/19-17's owed hosted items *closed by D-29*; append the new plans.
- Line 1501-onwards constraint "Cross-cutting constraints" (end of the Phase 19 block): "Scenario plans pass candidate then two compares in `en-large` ..." is history; leave.

**REQUIREMENTS.md**
- `CAP-17-02` (lines 104-106): "Implement SnapshotTesting coverage for an explicit current screen/state inventory across six locales, all twelve Dynamic Type sizes, portrait/landscape, iPhone/iPad and light/dark." with the sub-bullet "Account for all 576 requested coordinates per scenario as captured, failed or justified not applicable ..." (576 is the Phase 17 axis, already superseded by 144 in VIS-18-01): amend to the inventory as the menu from which advisory slices and acceptance passes choose (D-35, D-37).
- `CAP-17-03` (107-109): "Commit reviewed public-distributable snapshot baselines alongside tests and run the complete matrix on every PR and release." with "Routine comparisons never record or replace missing references. Explicit candidates receive complete agent visual review and final owner approval before promotion. Provide a screen-grouped, filterable baseline/actual/diff report ...": amend to "no baseline is stored; comparison is strict and never records; the report is base/head".
- `VIS-18-01` (lines 150-154): the sub-bullets "One owner baseline approval (from 17-13) ... The complete matrix gates every PR and release (from 17-14 T1/T3) ...", "Amended 2026-11-07 ... The approved baseline is kept in a separate public repository, `EhPanda-Team/ehpanda-snapshot`, ... the matrix runs on five parallel hosted shards ...": add an "Amended 2026-11-30 (owner decision)" bullet and retire the repository sentence. Mark the checkbox state per the verification result.
- Traceability rows: line 233 `| CAP-17-02 | Phase 19 (moved 2026-11-03; split 2026-11-05) | Pending |`, line 234 `| CAP-17-03 | ... | Pending |`, line 244 `| VIS-18-01 | Phase 19 | Pending |` (and 232, 237 for CAP-17-01 and CAP-17-06 only if their wording names the gate: both say "moved ... under VIS-18-01", no edit). Add a "Previously updated" footer line in the file's existing style.

**Phase 20 (`phases/20-.../20-CONTEXT.md` and ROADMAP)**
- `20-CONTEXT.md`: line 23-24 ("the PAL listing assets and store screenshots built from Phase 19's approved reference set ..., and the release's reliance on Phase 19's screenshot check"); **D-04** (lines 53-75: the bullet "**The PAL listing screenshot set:** built from Phase 19's approved reference set (D-14)"); D-14 (lines 151-154: items "1. the store screenshots built from Phase 19's approved reference set; 2. a release that relies on Phase 19's screenshot check"); step **(f)** (lines 336-340: "1. the PAL listing assets and store screenshots from Phase 19's approved reference set: sizes, iPad 13-inch, all-ages content ... 2. the release relying on Phase 19's screenshot check."); canonical reference lines 436-437; line 506 (`deploy.yml`: "later, the reliance on Phase 19's screenshot check (step (f))"). D-39 text: item 1 is captured at store size through Phase 17's capture harness and kept in `ehpanda-assets` (the baseline was 1x, 420 by 912 on the iPhone, below 1179 by 2556 or 1206 by 2622, and 2064 by 2752 for a 13-inch iPad); item 2 is removed. `20-11-GATE.md`: F1.6.
- `ROADMAP.md` Phase 20: line 1562 **Depends on**: "Phase 19, relaxed by an owner decision: only store screenshots from the approved reference set and the release's reliance on the screenshot check wait for it (product lead decision; CONTEXT D-13, D-14). Phases 18 and 18.1 are complete." becomes independent of Phase 19; line 1598 **(f)**: "**(f) Needs Phase 19** (D-14): PAL listing assets and store screenshots from the approved reference set (MKT-18-01 remaining part, from 17-22; ...)" (rename, drop item 2, store-size capture); line 1625 "**Wave 5** *(blocked on 20-03, 20-05, 20-09 and Phase 19)* - (f)" and the 20-10/20-11 plan lines 1627-1628 (both already closed; add the note, no re-open). `REQUIREMENTS.md` MKT-18-01 row (line 246) already says the PAL listing upload remains at 20-08: leave.
A Phase 19 plan edits these records only; the capture stays Phase 20 work (D-39).

### F8. D-40 repository deletion

References to `EhPanda-Team/ehpanda-snapshot` that must be gone first (code, docs, workflows): `Scripts/visual/snapshot_publish.py:50` (`REPOSITORY = 'EhPanda-Team/ehpanda-snapshot'`), `Scripts/visual/snapshot-repo-README.md` (its own README, line 44 a clone URL), `Scripts/visual/README.md:268` ("The approved pictures live in a separate public repository, `EhPanda-Team/ehpanda-snapshot`"), `Scripts/visual/test_snapshot_fetch.py:3,47,152-153`, `test_snapshot_publish.py:4,88,182`. No workflow, no Swift and no `AGENTS.md` mention it. Nine `.planning` files mention it (F1.7); they are history and stay, but REQUIREMENTS.md VIS-18-01 and STATE.md carry live statements to amend. Final check before deletion: `git grep -n -i ehpanda-snapshot -- . ':!.planning'` returns nothing.
The repository today: public, default branch `main`, 3 commits, size 3 (KB), last push 2026-11-29 `[VERIFIED: gh api repos/EhPanda-Team/ehpanda-snapshot]`; the local checkout sits beside this repository and goes with it. **The signed-in token has scopes `gist, read:org, repo, workflow` and no `delete_repo`** `[VERIFIED: gh auth status]`, so `gh repo delete` cannot work as is; D-40 already says deletion is through the owner's own organisation-admin sign-in: either the web UI or `gh auth refresh -s delete_repo` by the owner. Make it a checkpoint task, the last of the phase, with the owner's confirmation at that time; do not run it earlier ("no deletion now").

### F9. OQ-7: serial capture for the advisory and acceptance runs

**Where the approval is documented today.** The approval is a runner flag, not a Swift trait, so there is **no `// swiftlint:disable:next no_serialized_test` anywhere in the repository** (`git grep no_serialized_test` outside `.swiftlint.yml` and AGENTS.md: no hit). It lives in prose: the doc comment of `SnapshotMatrixCase` (`SnapshotMatrixCase.swift:23-29`: "Capture is serial, by the owner's approval for the screenshot runs only (D-11; owner decision) ... by the owner's decision of 2026-11-15 ... no serial trait is involved, and every other test stays parallel (AGENTS.md test parallelism)"), the `run-shard.sh` header (lines 20-24, "for the gate's capture invocations only"), `run-snapshot-local.sh:13-15` ("Several configurations run in one invocation ... --workers N runs the classes on N simulator clones; without it the run is not parallel, as on the hosted check") and line 122-125 for the iPad turn ("Serial for this one UI test only, approved by the owner on 2026-11-22"), and CONTEXT D-11's 2026-11-30 note ("the approval's recorded scope is 'the gate's capture invocations only' ... so it ends with the gate"). `SnapshotMatrixCase` does not use XCTest parallelism itself; it is "serial" because the invocation says `-parallel-testing-enabled NO` (`run-snapshot-local.sh:144`).
**What a new approval must cover** (owner decides; this is a recommendation): the local advisory runner and acceptance runner's capture invocations only (`xcodebuild test ... -testPlan SnapshotMatrix`), on one simulator per device; the reason (a capture session must control one simulator's settled window, and two parallel-testing clones overloaded the hosted runner, D-15 amendment 2026-11-15; locally clones add 40 to 50 s per invocation and the clone count is only a ceiling, `19-01-MEASURE.md`); the scope (not any other test; the existing iPad turn approval stays separate); the place it is written (the doc comment of `SnapshotMatrixCase`, the header of the advisory driver and of `run-snapshot-local.sh` immediately above the `-parallel-testing-enabled NO` array, and the README), and that `snapshot_variation.py compare` (a unit-sized test run) needs none.
**Alternative if the owner declines:** run the same passes with `-parallel-testing-enabled YES` and a worker count (`--workers N` exists). Facts to weigh: clones were no faster on the hosted runner (speed-up 0.82, run 42577585956) and overloaded it (D-15 amendment); an iPad landscape pass cannot use clones (clones boot in portrait, `run-snapshot-local.sh:72-75`); the three-class tracer used one clone whatever N (`19-01-MEASURE.md`). For a same-run base-versus-head comparison the head-twice noise floor absorbs clone variance provided every pass uses the same worker count; the pictures stayed identical across N=1..4 except one flaky coordinate (`19-01-MEASURE.md`). Do not decide: ask at the plan that builds the runner (OQ-7 as written), with the recommendation "approve the scoped serial capture".

### F10. Carried forward, re-verified against the current tree

**F10.1 Daily live check (D-20 to D-26) is delivered and healthy.** `live-check.yml`: `schedule: cron: '17 4 * * *'`, `workflow_dispatch`, `push: branches: [ci/live-check]`, `permissions: contents: read, issues: write, actions: read`, `concurrency: group: live-check`. The last six scheduled runs on `main` (2026-11-24 to 2026-11-29) are all `success`, 9 to 15 minutes `[VERIFIED: gh run list --workflow live-check.yml]`. The tests pass here: `python3 -m unittest discover -s Scripts/live-check -p 'test_*.py'`: 27 tests OK in 6.7 s `[VERIFIED: ran it]`. `FeatureTests` runs the offline part (`LiveCheckTests` skips `DailyLiveCheckTests`, `ProbeReportTests`, `RunnerProbeTests`, `FeatureTests.xctestplan` lines 205-212). Nothing to build; the amendment does not touch it (D-41). Unfinished by design: signed-in pages (D-24, OQ-5), OQ-3 only if blocked (not blocked: runs succeed).
**F10.2 Capture method and inventory (D-07 to D-10, D-12).** `swift-snapshot-testing` exact 1.19.6; `.image(precision: 0.9999, perceptualPrecision: 1, scale: 1)` at `HostedWindowCapture.swift:147-152`; `snapshot_matrix.py --totals` this session: 134 scenarios, 19,296 coordinates, 18,936 expected, 360 not applicable; constants `LOCALES = ('en', 'de', 'ja', 'ko', 'zh-Hans', 'zh-Hant')`, `SIZES = ('xSmall', 'large', 'accessibility5')`, `ORIENTATIONS = ('portrait', 'landscape')`, `FAMILIES = ('iphone', 'ipad')`, `THEMES = ('light', 'dark')` (`snapshot_matrix.py:20-24`); 20 inventory groups, 21 matrix test classes (`FirstLaunchSnapshotTests`, `ShellSnapshotTests`, `HomeSnapshotTests`, `FrontPageSnapshotTests`, `PopularSnapshotTests`, `WatchedSnapshotTests`, `ToplistsSnapshotTests`, `HistorySnapshotTests`, `CommentsSnapshotTests`, `ReportFormSnapshotTests`, `DetailPagesSnapshotTests`, `DetailPagesMoreSnapshotTests`, `ReaderSnapshotTests`, `SearchSnapshotTests`, `QuickSearchSnapshotTests`, `FavoritesSnapshotTests`, `DownloadsSnapshotTests`, `GalleryDetailSnapshotTests`, `SettingsSnapshotTests`, `SettingsPagesSnapshotTests`, `SettingsPagesMoreSnapshotTests`, `AppWideSnapshotTests`, plus three `Tracer*` classes). Not captured by design (`notCaptured`): keyboard, web content, share sheet, file importer.
**F10.3 Full-page heights (D-08 amendments).** Committed per view in the `heights:` argument; measuring mode `run-snapshot-local.sh --measure-heights` plus `snapshot_heights.py propose|apply|check-sources|export`; the `page-height` check runs in candidate mode only; 29 states are `.viewport(reason:)`. Both still true; the advisory driver must never select the measuring mode (re-home the guard, F1.4).
**F10.4 Preview review (17-15)** is `Scripts/visual/preview-review.md` (109 lines) with `validate-preview.py` and `test_preview.py`; all pass in the 534-test suite this session. Unchanged (D-41).
**F10.5 Native policy tests (17-09-T2)**: F4.
**F10.6 Release isolation (criterion 8)**: `Scripts/visual/verify-release.py` with `FORBIDDEN_CONTENT` (includes `b'SnapshotTesting'`, `b'EHPANDA_'`), `FORBIDDEN_PAYLOAD` (includes `scenarios\.json|manifest\.json`), `FORBIDDEN_LINKAGE = re.compile(r'SnapshotTesting|snapshot-testing|VisualSnapshotTests|Appshot|XCTest|XCUIAutomation|(^|[/(])Testing\.framework' r'|lib_TestingInterop|EhPandaUITests|FeatureTests', re.IGNORECASE)` (lines 59-62). It takes a Release build; `test_release.py` tests the script. A new test-only module must be added to that regex.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Pixel comparison and tolerance | A new differ or threshold | `HostedWindowCapture.compare` through `VariationComparisonTests` | D-10 and the 19-27 tool already do it; "this tool adds no tolerance, retry or skipped scenario of its own" (`snapshot_variation.py` docstring) |
| Text width | Character-count heuristics | `UIFont.preferredFont` plus `NSAttributedString.boundingRect` or CoreText | Glyph advances, CJK fallback and Dynamic Type scaling are not countable |
| Right-to-left detection | A hard-coded language list | `Locale.Language(...).characterDirection` | Covers every language Apple ships |
| Catalog parsing | Regex over `.xcstrings` | `json` | The format is JSON (`version` 1.0, `strings` object) |
| Hosted simulator setup and loss classification | New simctl wrappers | `hosted-simulator.sh`, `snapshot_infra.py` | Eight hosted runs of lessons are encoded there |
| Workflow YAML reading in tests | PyYAML | the existing `ruby -ryaml -rjson` loader | PyYAML is not installed |
| HTML report | A template engine or JS framework | the existing static page (`STYLE`, `SCRIPT`), no remote assets | D-18, T-19-18 |
| Key to path | A second path scheme | `Coordinate.baseline_path` | One contract shared with Swift `SnapshotCoordinate.baselinePath` |

**Key insight:** this phase mostly removes and rewires. Anything that needs "the same as the gate's" already exists in `snapshot_matrix.py`, `snapshot_variation.py` and `run-snapshot-local.sh`.

## Runtime State Inventory

This is a removal and migration phase for the gate, so each category is answered.

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | GitHub repository `EhPanda-Team/ehpanda-snapshot` (3 commits, 3 KB, README, AGENTS, CLAUDE, `.gitignore` only, no picture); a local checkout beside this repository; run artifacts from hosted runs 46152492425 (run A) and run B kept 7 days (expire by themselves); local `.capture/` directories in the worktrees (git-ignored) holding earlier candidate sets | Delete the repository last, with the owner (F8). Local `.capture/` and sets: owner's housekeeping, no repository change; nothing in git |
| Live service config | Repository rulesets (no required status checks, so nothing names the gate's `aggregate` check: `[VERIFIED: gh api rulesets]`); the `snapshot-gate.yml` workflow on `main` (`pull_request`, `workflow_dispatch`, push) stays active on `main` until the next merge removes it, and `dependencies.yml` on `main` keeps dispatching it weekly (the 2026-11-30 dispatch failed) | The removal merges to `develop`, then reaches `main` at the next release merge; state this in the verification. Ask the owner whether to disable the workflow on `main` earlier (Open Question 4); the plan must not change repository settings |
| OS-registered state | None for this phase: the daily check's launchd timer template (`Scripts/live-check/live-check.plist.template`) is an unused alternative; no scheduled local job exists for the gate | None, verified by reading `Scripts/live-check/` |
| Secrets and env vars | None used by the gate (`permissions: {}`, `contents: read`; the gate had no `secrets.`: 19-SECURITY "Checked and clean"); `GH_TOKEN` in the removed `dependencies.yml` step is the job token; `EHPANDA_SNAPSHOT_FAULT` must exist nowhere (`test_snapshot_gate.py` asserts it) | Keep a one-line guard that no workflow sets `EHPANDA_SNAPSHOT_FAULT` or drop it with the fault code in `snapshot_shard.py` (`fault()`, line 162) |
| Build artifacts / installed packages | Stale `Scripts/visual/*.pyc`/`__pycache__` (ignored); `Baseline/` never existed; simulators `EhPanda iPhone Air (phase19)` and `EhPanda iPad Pro 11-inch (M5) (phase19)` exist on this host (named with the project prefix) | None in git. The advisory runner must be given `--simulator` for these names; delete them when no task needs them (AGENTS.md) |

## Common Pitfalls

### Pitfall 1: The retained tools import the doomed ones
**What goes wrong:** deleting `snapshot_fetch.py` or `snapshot_publish.py` first breaks `snapshot_precheck.py`, `snapshot_variation.py` and their tests at import time; `snapshot_report.py` breaks on `snapshot_aggregate`.
**How to avoid:** F1 "extract" rows first, run `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` after each commit.
**Warning signs:** `ModuleNotFoundError` in `test_snapshot_precheck`/`test_snapshot_variation`.

### Pitfall 2: A test reads a constant out of another test file
**What goes wrong:** `actions-tool/tests/test_workflows.py:883-905` parses `Scripts/visual/test_snapshot_gate.py` with `ast` for `ALLOWED_ACTIONS`; deleting the file fails `ActionPinTests` with `StopIteration`.
**How to avoid:** delete or re-home that test in the same commit as the file.

### Pitfall 3: The weekly dependency run dispatches a workflow that no longer exists
**What goes wrong:** removing `snapshot-gate.yml` but not `dependencies.yml:64-68` fails the weekly job after it created the PR.
**How to avoid:** edit `dependencies.yml` in the same change; keep `test_workflows.py` `DependencyChangesTests` green.

### Pitfall 4: Nightly and schedule only run from `main`
**What goes wrong:** `ui-tests.yml` and `lint.yml` are absent from `main`; the schedule cannot start; a dispatch cannot be proven from a feature branch.
**How to avoid:** prove by a push to `ci/ui-tests` (owner go-ahead each time, ROADMAP cross-cutting constraint) and record that the nightly begins after the merge to `main`.

### Pitfall 5: The ui-tests report refuses an unaccounted skip or a stale name
**What goes wrong:** adding the class to the iPad plan with a name that matches no test, or a test that skips on iPad, fails the nightly report (`report.py`: "every test `--expect` selects must have run here"). `NativeVisualPolicyUITests` has no `XCTSkip` `[VERIFIED: grep XCTSkip returns nothing in the file]`.
**How to avoid:** `Scripts/ui-tests/test_report.py` after the plan edit; enumerate tests in Wave 0.

### Pitfall 6: A new test-only module that Release could link
**What goes wrong:** `CatalogTextSupport` linked into the app target ships catalog and measurement code; nothing flags it unless named.
**How to avoid:** add it to `FORBIDDEN_LINKAGE` (`verify-release.py:59`), link it only from test targets, run the Release scan (`Scripts/visual/verify-release.py`) at the phase gate.

### Pitfall 7: Two builds of two commits, two bundle ids, one simulator
**What goes wrong:** the base build (exported tree) and the head build (working tree) have different bundle ids on this project; a launch by a fixed id launches the wrong app and both columns measure the same build. Also: `xcodebuild` must not overlap (the script waits with `pgrep -x xcodebuild`), never `pkill -9` mid-launch.
**How to avoid:** read the id from the built app; build both sides the same way; keep the head-twice floor (it would show zero difference if both passes ran the same app).

### Pitfall 8: Selecting by class name across commits
**What goes wrong:** a class that exists only in head (or only in base) makes the other side's `-only-testing` fail `[ASSUMED]`.
**How to avoid:** `--scenarios` (`EHPANDA_SNAPSHOT_ONLY`) with the full class list of each side read from that side's own sources (`snapshot_matrix.classes(sources)`).

### Pitfall 9: Both themes are always captured
**What goes wrong:** the D-35 default is light for the `en` entries; without a theme filter the run captures dark too (double cost), and a base tree without the filter captures both regardless.
**How to avoid:** F5.3 item 3, plus filtering by axis when pairing.

### Pitfall 10: iPad landscape and clones
**What goes wrong:** an iPad landscape pass cannot use `--workers` (clones boot in portrait); the iPad needs the turn UI test first. The D-35 default is portrait only, so it avoids this; an added landscape slice for a rotation fix does not.

### Pitfall 11: A one-sided key must not fail the report
**What goes wrong:** `snapshot_variation.py pairs` exits 1 and raises on a key only one side holds; with an added or removed scenario the advisory run would "fail". D-34 says the report never blocks.
**How to avoid:** F5.4 item 6, with a test for both directions.

### Pitfall 12: Python and workflow tests that must keep passing
`python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` (534 tests, 172 s now; the gate's 49 tests take 126.6 s of it), `-s actions-tool/tests` (293 tests, 45.3 s), `-s Scripts/ui-tests` (21 tests, 0.013 s), `-s Scripts/live-check` (27 tests, 6.7 s), `-s Scripts/lint` (24 tests, 0.14 s) all pass on this tree today `[VERIFIED: ran them]`. `lint.yml` runs all of them on every branch push.

### Pitfall 13: Lint for new Swift and README rules
`SwiftLint` runs as a build tool plugin on package and Xcode targets (`Scripts/lint/lint_check.py`): new test targets and the new module need their `.swiftlint.yml`. `Scripts/visual/README.md` is a README: one paragraph or list item per line.

### Pitfall 14: Repository settings are not plan tasks
Required status checks, disabling the workflow on `main`, and `delete_repo` are owner actions (Open Questions 2, 4, 5).

## Code Examples

### The pairing step with one-sided keys as a class (shape, for `snapshot_variation.py`)
```python
# Source: derived from Scripts/visual/snapshot_variation.py:102-114 (pairs) and 253-254 (the raise to remove)
def pairs(side_a, side_b):
    a, b = side_a.pictures, side_b.pictures
    found = [{'key': key, 'a': str(a[key][1].resolve()), 'b': str(b[key][1].resolve())}
             for key in sorted(a.keys() & b.keys()) if a[key][0] != b[key][0]]
    one_sided = {'removed': sorted(a.keys() - b.keys() - side_b.unrecorded.keys()),
                 'added': sorted(b.keys() - a.keys() - side_a.unrecorded.keys())}
    return found, one_sided          # one_sided is reported, never raised
```

### The runner's new options (shape, for `run-snapshot-local.sh`)
```bash
# Source: derived from Scripts/visual/run-snapshot-local.sh:151-157 (VARIABLES)
[ -n "$SCENARIOS" ] && VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_ONLY="$SCENARIOS")
[ -n "$THEMES" ]    && VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_THEMES="$THEMES")
[ -n "$SHIFT" ]     && VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_SHIFT="$SHIFT")
```

### Adding the policy class to the iPad plan
```json
"selectedTests": [
  "AccessibilityAuditUITests/testPadSettingAndDetailModalsAudit()",
  "NativeVisualPolicyUITests"
]
```
(`UITests-iPad.xctestplan`; the class-name form is `[ASSUMED]` to be accepted in `selectedTests`; the nine existing entries use `Class/test()`.)

### Catalog resolution for measurement (shape)
```swift
// Source: shape of AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings key "app_activity_logs_view.run"
// de: stringUnit "Sitzung %#@count@", substitutions.count.variations.plural.other.stringUnit "%arg"
// Resolve a substitution by replacing %#@name@ with each plural category's value, then %arg / %lld with a sample number.
let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
let width = NSAttributedString(string: text, attributes: [.font: font])
    .boundingRect(with: CGSize(width: .greatestFiniteMagnitude, height: .greatestFiniteMagnitude),
                  options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).width
```
(Lint-conforming Swift: one chained call per line when it breaks; no `try?`; no force unwrap.)

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| 72-shard gate against a stored baseline on every PR | Deterministic checks plus an advisory base-versus-head report | 2026-11-30 (D-29) | No stored pictures, no fingerprints, no snapshot repository |
| Baseline per environment (runner image, iOS 27.0) | Both sides rendered in one run | D-34 | No environment pin across runs; local iOS 27.2 is usable |
| Native policy tests inside the gate | Nightly on both devices | D-33 | Non-blocking |
| `.xcstrings` unchecked beyond the compiler | Catalog check and text measurement | D-31, D-32 | Prevents silent catalog drift as languages grow toward 50 |

**Deprecated/outdated:** the 2026-11-07 research sections on clones, shards, baseline layout, fingerprints and the approval packet; CONTEXT's "about 391 coordinates" (393 by inventory count); CONTEXT's "four accepted-deferred threats" (three in the file).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `UIFont.preferredFont(forTextStyle:compatibleWith:)` plus `NSAttributedString.boundingRect` matches SwiftUI `Text` widths within about 1 pt, and runs under 5 s for about 13,000 measurements | F3.3 | Picks drift from real layouts; fix by CoreText or by calibrating |
| A2 | Locale ranking is stable between Large and AX5 and mildly sensitive to the style | F3.4 | More sizes to measure; manifest becomes mandatory per key |
| A3 | `selectedTests` accepts a class name in an `.xctestplan` | F4.3 | Use the ten method names instead |
| A4 | `-only-testing:Target/MissingClass` makes `xcodebuild` fail | Pitfall 8 | Slightly simpler driver if it only warns |
| A5 | Xcode does not warn on missing translations during the Lint build | F2.3 | The Python check would partly duplicate Xcode |
| A6 | A local advisory pass is faster than the hosted model (5.5 s/picture) | F5.6 | Longer verification runs |
| A7 | `Locale.Language.characterDirection` is the property spelling | F3.5 | A compile-time rename |
| A8 | CoreText language attribute makes CJK widths match a CJK-locale process | F3.3 | Slightly wrong widths; pins still verify layouts |
| A9 | Class-level nightly run under clones is as stable on the iPad as the gate's serial run | F4.3 | Needs owner approval for a serial flag, or fewer clones |
| A10 | `git worktree add` is allowed from inside a worktree-isolated session; `git archive` is not needed | F5.4 | Use `git archive` |
| A11 | The `knownRegions` of `project.pbxproj` can supply the shipped locales for the catalog check | F2.4 | Keep one Python list |
| A12 | The 144-case pin costs 158 s (CONTEXT D-31, not re-measured) | F2.2 | Plan budgets for pins |

## Open Questions

1. **OQ-7 (owner, open in CONTEXT): serial capture for the advisory and acceptance runs.** Known: AGENTS.md requires explicit approval; the old approval ends with the gate. Recommendation: approve scoped serial capture, written as in F9. Not decided here.
2. **Required status checks.** Neither ruleset requires `Test` or `Lint`; D-31 calls the checks "blocking". Recommendation: tell the owner; changing rulesets is the owner's. The plan should not claim merge enforcement.
3. **Which screens' catalog keys get a non-default text role** (F3.2): the planner's seed pass; an owner check is not needed.
4. **Should the old gate be disabled on `main` before the next merge?** The weekly `dependencies.yml` on `main` dispatches a gate that always fails and `pull_request` runs on release PRs fail without a baseline. Recommendation: no action; the next release merge removes it. Owner may disable the workflow in the UI.
5. **`delete_repo`:** the active token lacks the scope; the owner deletes through the web UI or `gh auth refresh -s delete_repo`.
6. **Hosted advisory workflow:** keep or defer. Recommendation: defer (F5.7).
7. **Acceptance pass devices and orientations:** planner's call; recommendation iPhone portrait plus iPad portrait, landscape added for tall or RTL scripts (F6.2).
8. **Two documented catalog exceptions** (`contact.privacy_policy`, `point_value`): confirm they are accepted as permanent exceptions in the checker's table (F2.3). Not a catalog edit.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Xcode | all Swift runs | yes | 27.2 (27B52); hosted pin 27.1 | none needed |
| Python 3 | scripts and tests | yes | 3.10.20 | none |
| Ruby | workflow tests (`test_workflows.py` skips without it) | yes | 4.0.7 | none |
| `gh` | read-only repository facts, later deletion | yes, scopes `gist, read:org, repo, workflow` | two accounts signed in | deletion needs `delete_repo` (owner) |
| Simulators | advisory, acceptance, nightly proof | yes: `EhPanda iPhone Air (phase19)`, `EhPanda iPad Pro 11-inch (M5) (phase19)` (Shutdown) | iOS 27.2 locally vs 27.0 hosted pin | pass `--simulator`; the script's default names (`EhPanda iPhone Air`) match none of them |
| `actionlint` | workflow edits | yes (`/opt/homebrew/bin/actionlint`) | | |
| `swiftlint` binary | standalone lint | no on PATH | | the plugin lints during the build (`Scripts/lint/lint_check.py`); standalone binary lives in DerivedData |
| Hosted macOS runner `xcode-27` | optional hosted advisory, nightly | yes (live check ran there) | 5 concurrent macOS jobs on the free plan | local driver |

**Missing dependencies with no fallback:** none. **With fallback:** `delete_repo` scope (owner), standalone `swiftlint` (plugin).

## Validation Architecture

Framework per layer: Python `unittest` for scripts and workflow YAML (read through Ruby), Swift Testing for the package tests, XCTest for app-hosted and UI tests. `.planning/config.json` does not exist, so Nyquist validation is treated as enabled. No test here may overlap another `xcodebuild`; run Swift commands one at a time.

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `unittest` (Scripts, actions-tool), Swift Testing (package targets), XCTest (`HostedViewTests`, `VisualSnapshotTests`, `EhPandaUITests`) |
| Config file | `AppPackage/Tests/FeatureTests.xctestplan`, `AppPackage/Tests/SnapshotMatrix.xctestplan`, `UITests.xctestplan`, `UITests-iPad.xctestplan`, `.swiftlint.yml`, `Scripts/visual/regression-environment.json` |
| Quick run command | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` (after the removal about 45 s: 172 s now minus the gate's 126.6 s `[ASSUMED]`); `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'` |
| Full suite command | the five Python directories (about 4 min now); then `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination 'platform=iOS Simulator,id=$PHONE'` (about 26 min test time, 37 to 72 min in CI with build) and `-testPlan UITests` on `$PHONE` and `UITests-iPad` on `$PAD` |

`$PHONE` and `$PAD` are the `EhPanda iPhone Air (...)` and `EhPanda iPad Pro 11-inch (M5) (...)` simulators of this host, resolved by exact name.

### Phase Requirements to Test Map

| Id | Requirement / decision | Behavior | Test Type | Automated Command | Expected runtime | Must exist first |
|----|------------------------|----------|-----------|-------------------|------------------|------------------|
| V-1 | D-30 | No file, import or doc line still needs the gate | repo grep + unit | `git grep -n -i -E 'fingerprints.json\|snapshot-gate\|require-snapshot-gate\|snapshot_publish\|snapshot_fetch\|ehpanda-snapshot' -- . ':!.planning' ':!.capture'` prints nothing; then all five Python directories pass | grep under 1 s; Python about 4 min now, about 2 min after | F1 extraction commits |
| V-2 | D-30 | Release workflows stay gate-free; action pins hold | unit | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` | 45 s (293 tests now) | `test_workflows.py` edited, `GateOffTests` removed, allow-list test removed or re-homed |
| V-3 | D-30 (generic guards) | pinned Xcode on every macOS job; SDK declares used APIs; measuring mode never selected in CI | unit | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` and `-s actions-tool/tests` | as above | the five tests re-homed (F1.4) |
| V-4 | D-31 | Every catalog key has six locales, `translated`, format-arg parity, plural coherence, non-translated copy rule, with the two documented exceptions | unit | `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'` (fixture cases and one over the real catalogs) | under 2 s | `Scripts/catalog/check_catalogs.py` and its test (Wave 0) |
| V-5 | D-31 | Reducer and feature tests still pass | unit | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination 'platform=iOS Simulator,id=$PHONE'` | about 26 min test time `[CITED: 19-VALIDATION.md "FeatureTests ~26 min per device"]` | the new targets listed in `FeatureTests.xctestplan` |
| V-6 | D-31, D-32 | Hosted pins pass in the picked locales; none hard-codes six | hosted unit | `... -testPlan FeatureTests -only-testing:HostedViewTests` on `$PHONE` | the 144-case pin was 158 s before (`[CITED D-31]`); with 3 to 4 picked locales about a third | `CatalogTextSupport` linked into the `HostedViewTests` Xcode target |
| V-7 | D-32 | Catalog text check: manifest complete, every locale measurable, picks deterministic, `rtl` empty today, ranking Large equals AX5 | unit (Swift Testing) | `... -testPlan FeatureTests -only-testing:CatalogTextTests` | about 5 s (A1) plus build | `Sources/CatalogTextSupport`, `Tests/CatalogTextTests`, `.swiftlint.yml` for both, `Package.swift` target and test target, `FeatureTests.xctestplan` entry |
| V-8 | D-32 calibration | `UIFont.preferredFont(.body).lineHeight` equals the pinned `20.287109375` at Large on the pinned runtime; five keys agree with SwiftUI `Text` within 1 pt | unit | same as V-7 | within V-7 | Wave 0 spike |
| V-9 | D-33 | The policy class runs on both devices, every test accounted for | UI + unit | `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`; `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan UITests-iPad -destination 'platform=iOS Simulator,id=$PAD' -only-testing:EhPandaUITests/NativeVisualPolicyUITests -collect-test-diagnostics never` | 0.013 s; about 1,329 s on the iPad and 1,049 s on the iPhone `[CITED 19-27-VARIATION.md]` | the class in `UITests-iPad.xctestplan`; `$PAD` booted at Large (`xcrun simctl ui $PAD content_size large`) |
| V-10 | D-33 (workflow) | `ui-tests.yml` unchanged in shape: schedule, both legs, no parallel cap, one infra retry | unit | `python3 -m unittest actions-tool.tests.test_workflows` equivalent: `-s actions-tool/tests` | 45 s | none |
| V-11 | D-33 (proof) | The workflow starts and the iPad leg ends green from a branch | hosted | push to `ci/ui-tests` (owner go-ahead) then `gh run list --workflow ui-tests.yml` | about 1 to 2 h | owner's go-ahead; nightly itself begins only from `main` |
| V-12 | D-34 | Pairing, noise floor, one-sided keys, unrecorded keys, test-target warning, size ordering | unit | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_variation.py'` and `test_snapshot_report.py` | under 10 s | edited tools with fixtures (no simulator) |
| V-13 | D-34, D-35 | A real advisory run over one screen group: base 3 passes plus warm-up, report produced; controlled one-point change (`--shift <scenario>` on head) appears as exactly that scenario's keys | local integration | `Scripts/visual/<advisory driver> --groups front-page --out DIR` then open `DIR/report/index.html` | estimated 30 to 60 min for one group `[ASSUMED]`; full default slice 65 to 170 min `[ASSUMED, A6]` | OQ-7 answered; `run-snapshot-local.sh` options; builds of both trees; `$PHONE` and `$PAD` |
| V-14 | D-34 (no gating) | The report never fails a run and never compares against stored pictures | unit | a test that feeds an `added` key and a `beyond-tolerance` key and asserts exit 0 | under 1 s | as V-12 |
| V-15 | D-37 | Precheck runs on a run directory and a flagged-only report lists only flagged pictures | unit + local | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_precheck.py'`; then one language, one device, Large and AX5, `snapshot_precheck.py --run DIR` | seconds; capture 524 pictures about 30 to 50 min `[ASSUMED]` | `--run` option; a language configuration (an existing language such as `ja` can serve as the rehearsal) |
| V-16 | D-38, D-39 | Record edits are consistent | grep | `git grep -n -E 'baseline approval\|full-matrix\|approved reference set' -- .planning/ROADMAP.md .planning/REQUIREMENTS.md .planning/phases/20-*/20-CONTEXT.md` shows only intended history lines | under 1 s | edits done |
| V-17 | D-40 | The repository is gone | gh | `gh api repos/EhPanda-Team/ehpanda-snapshot` returns 404 | 2 s | owner confirmation; `V-1` clean first |
| V-18 | D-36 | The UI-verification rule is written | grep | `grep -n -i 'screen groups' Scripts/visual/README.md` | under 1 s | README rewritten |
| V-19 | VIS-19-01 | Live check unchanged and healthy | unit + gh | `python3 -m unittest discover -s Scripts/live-check -p 'test_*.py'`; `gh run list --workflow live-check.yml --limit 3` | 6.7 s (27 tests) `[VERIFIED]`; 2 s | none |
| V-20 | CAP-17-02, CAP-17-01 | Inventory and factories agree | unit | `python3 Scripts/visual/snapshot_matrix.py --totals`; `... -only-testing:VisualSnapshotTests/ScenarioInventoryTests` | 1 s; seconds | none |
| V-21 | CAP-17-03 | Compare mode never writes into the references | unit | `... -only-testing:VisualSnapshotTests/HostedWindowCaptureTests` | seconds | none |
| V-22 | CAP-17-06 (17-15) | Preview review validators | unit | `python3 -m unittest discover -s Scripts/visual -p 'test_preview.py'` | under 5 s | none |
| V-23 | Success criterion 8 | Release isolation | build + script | Release build, then `python3 Scripts/visual/verify-release.py ...` (see `Scripts/visual/README.md` "Release isolation") ; `test_release.py` | the build, tens of minutes | the new module named in `FORBIDDEN_LINKAGE` |
| V-24 | Lint | 0 violations, 0 warnings | build | `python3 Scripts/lint/lint_check.py --output DIR` | the Lint workflow, about 12 minutes (run 46324340588 took 11m55s) | new `.swiftlint.yml` files |

### Sampling Rate
- **Per task commit:** the touched Python directory; for Swift edits the one touched target on `$PHONE`, one `xcodebuild` at a time.
- **Per wave merge:** all five Python directories, then `FeatureTests` on `$PHONE`.
- **Phase gate:** the five Python directories, `FeatureTests` on `$PHONE`, `UITests` on `$PHONE`, `UITests-iPad` on `$PAD`, lint at 0, the Release scan at 0 findings, one advisory run, one acceptance rehearsal, before `/gsd-verify-work`.

### Wave 0 Gaps
- [ ] `Scripts/catalog/check_catalogs.py` and `test_check_catalogs.py` (V-4)
- [ ] `AppPackage/Sources/CatalogTextSupport/` and `AppPackage/Tests/CatalogTextTests/` with `.swiftlint.yml`, `Package.swift` entries, the `FeatureTests.xctestplan` entry, the `HostedViewTests` product link (V-6 to V-8)
- [ ] The extraction of `key_path`, `path_key`, `recorded_lines`, `unrecorded_lines`, the class scanner (V-1)
- [ ] Re-homed generic tests (V-3)
- [ ] `run-snapshot-local.sh --root --scenarios --themes --shift`, the Swift theme filter, and tests of the shell script's argument handling (`test_run_snapshot_local.py`) (V-12, V-13)
- [ ] `snapshot_precheck.py --run`, flagged-only report (V-15)
- [ ] Measurements: the 144-case pin runtime, a local full-page seconds per picture, text-measurement calibration (V-6, V-8, A6)

## Security Domain

`security_enforcement` is absent from the repository's configuration, so it is treated as enabled; ASVS level 1 and block-on-high as in `19-SECURITY.md`.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V1 Architecture / V14 Configuration | yes | Workflows `permissions: {}` at the top and `contents: read` per job; no `pull_request_target`; no `secrets.` in any check; the gate's removal shrinks the surface (T-19-19 retires). The dependency workflow loses `actions: write` |
| V5 Input validation | yes | Catalog check and report generator read repository files and run-local files only; every artifact-derived string in the HTML report goes through `html.escape` (existing, T-19-18) |
| V8 Data protection | yes | Pictures are synthetic (`PublicVisualFixtures`); `real-content` precheck is the second layer (T-19-26) and runs in the acceptance pass; an advisory report or acceptance run directory is never published |
| V10 Malicious code / supply chain | yes | No new dependency; only the actions already pinned to majors; the Release scan names the new test-only module |
| V2, V3, V4, V6 | no | no authentication, sessions, access control or cryptography added |

### Known Threat Patterns for this stack

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| A removed workflow still referenced by a scheduled one (dispatch of a missing file) | Denial of service (weekly job fails) | Edit `dependencies.yml` in the same change (Pitfall 3) |
| Test-only code shipping in a Release build | Elevation of privilege | `verify-release.py` `FORBIDDEN_LINKAGE` includes the new module; Release scan at the gate (T-19-02, T-19-37) |
| Public artifacts or reports carrying real content | Information disclosure | Synthetic fixtures; `real-content` check before any upload; reports not uploaded by default (local) |
| Hosted advisory run executing a PR branch's code with a write token | Elevation of privilege | If ever built: `permissions: contents: read`, no secrets, dispatch by maintainers only, never `pull_request_target` |
| Repository deletion by the wrong actor or scope | Repudiation | Owner confirmation recorded; owner's own sign-in; not before V-1 is clean |
| Inferred owner approval for serial capture | Repudiation | OQ-7 recorded verbatim at the plan that builds the runner; no inference (T-19-27's lesson) |

Threat-register edits for `19-SECURITY.md`: F1.6.

## Sources

### Primary (HIGH confidence)
- This worktree (read this session): `.github/workflows/{snapshot-gate,snapshot-measure,ui-tests,test,lint,dependencies,deploy,deploy-beta,live-check}.yml`; `Scripts/visual/*` (variation, publish, fetch, precheck, report, shard, run-shard, run-snapshot-local, infra, matrix, hosted-simulator, verify-release, README); `actions-tool/require-snapshot-gate.sh` and `actions-tool/tests/test_workflows.py`; `AppPackage/Tests/{FeatureTests,SnapshotMatrix,VisualTests}.xctestplan`, `UITests.xctestplan`, `UITests-iPad.xctestplan`; `AppPackage/Tests/VisualSnapshotTests/**`, `HostedViewTests/**`; `AppPackage/Sources/VisualSnapshotSupport/**`; the 24 `.xcstrings` catalogs; `.swiftlint.yml`; `AGENTS.md`; planning records named in F1, F7.
- GitHub (read-only, `gh api` and `gh run list`): rulesets 27032783 and 822192; branch protection of `develop`; workflow runs of `live-check.yml`, `ui-tests.yml`, the 2026-11-30 gate and dependency runs; `EhPanda-Team/ehpanda-snapshot` metadata; `git ls-tree main .github/workflows`.
- Ran this session (read-only): `python3 -m unittest discover` for `Scripts/visual` (534 tests, 172.1 s), `actions-tool/tests` (293, 45.3 s), `Scripts/ui-tests` (21), `Scripts/live-check` (27), `Scripts/lint` (24); `snapshot_matrix.py` coordinate counts; a JSON prototype of the catalog rules.

### Secondary (MEDIUM confidence)
- Apple documentation: `Locale.LanguageDirection` (developer.apple.com/documentation/foundation/locale/languagedirection) and WWDC22 session 10107 for `Locale.Language` `[CITED]`.

### Tertiary (LOW confidence)
- Everything tagged `[ASSUMED]` in the Assumptions Log.

## Metadata

**Confidence breakdown:**
- Removal list and record edits: HIGH, read line by line, grep-checked.
- PR-check inventory and nightly: HIGH; the nightly's first real run does not exist yet.
- Text-measurement design: MEDIUM; no Swift was compiled or run in this research (read-only constraint), so calibrations are Wave 0.
- Advisory run cost and local speed: MEDIUM to LOW; hosted figures are the repository's own `source: model`.
- Pitfalls: HIGH where tied to a file and line, MEDIUM where `[ASSUMED]`.

**Research date:** 2026-11-30
**Valid until:** 2026-12-14 (the tree and the hosted runner image move quickly; re-check `git ls-tree main .github/workflows` and the rulesets before planning)
