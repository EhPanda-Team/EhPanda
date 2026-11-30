# Phase 19: Visual Regression & Daily Live-Parsing Check - Pattern Map (amendment, plans 19-32 onward)

**Mapped:** 2026-11-30
**Files analyzed:** 22 (create, modify or delete)
**Analogs found:** 17 / 22 (the rest are deletions, records or have no analog)

All analog paths below were confirmed git-tracked (`git ls-files`), none is a gitignored mirror. Line numbers are from the current worktree head.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `.github/workflows/snapshot-gate.yml` (drop `pull_request`, compare mode, shard retry chain; D-30) | config (workflow) | batch | itself, lines 1-60 (the `on:` block and mode inputs) | modify |
| `.github/workflows/ui-tests.yml` (nightly policy tests, add class; D-33) | config (workflow) | batch | itself (`run` job, lines 95-185) | exact |
| `UITests-iPad.xctestplan` (add `NativeVisualPolicyUITests`; D-33) | config (test plan) | n/a | itself (`selectedTests`) | exact |
| `UITests.xctestplan` (iPhone: confirm the class is selected or not skipped) | config | n/a | `UITests-iPad.xctestplan` | exact |
| `Scripts/ui-tests/report.py` accounting arguments (`--elsewhere`, `--expect`) | utility | transform | `.github/workflows/ui-tests.yml` matrix `accounting` (lines 99-111) | role-match |
| `Scripts/visual/snapshot_variation.py` (grow to base-versus-head; D-34) | utility (CLI) | batch / transform | itself, plus `Scripts/visual/run-snapshot-local.sh` | exact |
| `Scripts/visual/test_snapshot_variation.py` (extend) | test | transform | itself (`VariationCase`, lines 1-40) | exact |
| `Scripts/visual/run-snapshot-local.sh` (two-commit local run; D-34) | script | batch | itself (header lines 1-40) | exact |
| new advisory workflow (dispatch only; D-34, D-36) | config (workflow) | batch | `.github/workflows/ui-tests.yml` (build job + simulator creation + `snapshot_infra.py` retry) | role-match |
| `Scripts/visual/snapshot_report.py` (changed-only, sorted by size; D-34) | utility | transform | itself | modify |
| `Scripts/visual/snapshot_precheck.py` (acceptance pass; D-37) | utility | transform | itself (already reads `.xcstrings`) | exact |
| new catalog text-measurement test (D-32) | test | transform | `AppPackage/Tests/HostedViewTests/FrontPageCellPageCountTests.swift` for measuring; `Scripts/visual/snapshot_precheck.py` for catalog reading | partial |
| new/extended hosted layout pins (D-31) | test | request-response | `AppPackage/Tests/HostedViewTests/FrontPageCellPageCountTests.swift`, `ToastPlacementTests.swift` | exact |
| string catalog checks (D-31) | test | transform | none in Swift or Python besides `snapshot_precheck.py` | no analog |
| Gate removal: `snapshot_publish.py`, `snapshot_fetch.py`, `test_snapshot_publish.py`, `test_snapshot_fetch.py`, `snapshot-repo-README.md` (D-30) | utility | delete | n/a | delete |
| `actions-tool/require-snapshot-gate.sh`, `actions-tool/tests/test_require_snapshot_gate.py` (D-30) | utility | delete | n/a | delete |
| `Scripts/visual/test_snapshot_gate.py`, `Scripts/visual/run-shard.sh`, `test_run_shard.py`, `snapshot_shard.py`/`snapshot_shards.py`/`snapshot_aggregate.py` and tests (gate-only; keep what the advisory run reuses) | utility | delete / keep | n/a | delete |
| `actions-tool/tests/test_workflows.py` (gate-only assertions, lines 38-44, 825-893, 992-993) | test | transform | itself | modify |
| `.github/workflows/dependencies.yml` line 68, `deploy.yml` 58/93/381, `deploy-beta.yml` 37, `lint.yml` 28 (stale gate mentions) | config | n/a | themselves | modify |
| `19-SECURITY.md`, Phase 20 `20-11-GATE.md`, Phase 20 CONTEXT/ROADMAP, `REQUIREMENTS.md`, `ROADMAP.md` (D-30, D-38, D-39) | record | n/a | the files' existing sections | modify |
| `Scripts/visual/README.md` and the acceptance procedure doc (D-37) | doc | n/a | `Scripts/visual/README.md` | modify |
| `EhPanda-Team/ehpanda-snapshot` deletion (D-40) | owner action | n/a | none | no analog |

## Pattern Assignments

### `.github/workflows/ui-tests.yml` (workflow, batch): nightly native policy tests on both devices (D-33)

**Analog:** itself. It already runs nightly on iPhone (`UITests` plan) and iPad (`UITests-iPad` plan) with the infra-retry that D-33 says must move over.

**Trigger and non-blocking posture** (lines 22-30): `schedule` cron, `workflow_dispatch`, `push: branches: [ci/ui-tests]`, `permissions: {}`, per-ref concurrency. Keep. Add no `pull_request`.

**Matrix and accounting** (lines 99-111):
```yaml
matrix:
  include:
    - family: iphone
      plan: UITests
      accounting: --elsewhere UITests-iPad.xctestplan --local-only Scripts/ui-tests/local-only.json
    - family: ipad
      plan: UITests-iPad
      accounting: --expect UITests-iPad.xctestplan
```
If the policy class is added to `UITests-iPad.xctestplan`, the iPhone's `--elsewhere` accounting would treat those tests as iPad-only skips. Check whether `NativeVisualPolicyUITests` must run on both devices: the iPad plan selects tests by name, the iPhone plan runs the whole class. The planner must make the iPhone run still execute the class and the iPad plan select it too (the report's skip accounting fails a job on an unaccounted skip).

**Simulator-lost retry (copy as is, lines 146-174):**
```bash
status=0
attempt 1 || status=$?
if [ "$status" != 0 ] &&
  reason=$(python3 Scripts/visual/snapshot_infra.py --status "$status" "$RUNNER_TEMP/ui/xcodebuild-1.log")
then
  echo "::warning::UI tests (${{ matrix.family }}): attempt 1 lost to the simulator ($reason); once more"
  Scripts/visual/hosted-simulator.sh clear-clones 'EhPanda UI tests' || true
  Scripts/visual/hosted-simulator.sh settings "$UDID" || true
  status=0
  attempt 2 || status=$?
fi
exit "$status"
```
The workflow already carries this retry, so D-33's "moves with them" is mostly satisfied; the work is deleting the copy in `snapshot-gate.yml` (lines 770-800 run `-only-testing:EhPandaUITests/NativeVisualPolicyUITests`) and keeping `snapshot_infra.py` and `hosted-simulator.sh` (both reused here). `actions-tool/tests/test_workflows.py` lines 992-993 pin the retry order; keep that test.

**Header comment** (lines 1-21) says "the screenshot check runs one class"; after D-33 that sentence is stale and must be rewritten.

---

### `UITests-iPad.xctestplan` (config)

**Analog:** itself. `selectedTests` entries are `"Class/testName()"` strings (nine today, none of `NativeVisualPolicyUITests`). Add the class's tests in the same sorted, `Class/method()` form. `NativeVisualPolicyUITests` lives in `EhPandaUITests/NativeVisualPolicyUITests.swift`. A plan-versus-sources test (`Scripts/ui-tests/test_*.py`, run by ui-tests.yml "Test the report") checks the names, so run it after editing.

---

### Advisory base-versus-head runner: `Scripts/visual/snapshot_variation.py` (CLI, batch) (D-34)

**Analog:** itself (grow it) with `Scripts/visual/run-snapshot-local.sh`.

**Module shape to keep** (lines 1-60, 222-270): docstring documenting each subcommand (`pairs`, `compare`, `report`), `argparse` in `main(argv=None)`, `VariationError` carrying problem lines, `read_side`/`Side(NamedTuple)`, outcome classes `CLASSES`, `TEST = 'VisualSnapshotTests/VariationComparisonTests'`.

**Core pattern** (lines 18-24 of the docstring, code at `pairs` line 102): `pairs` writes keys whose digests differ as JSON Lines plus `unrecorded.json`; a key held by one side only, not listed as unrecorded, goes to `missing.json` and exits 1. D-34 changes this: one-sided keys become their own report class (added/removed scenarios) and must no longer exit 1.

```python
class Side(NamedTuple):
    pictures: dict      # {key: (digest, picture path)}
    unrecorded: dict    # {key: "status: reason"}
```

**Imports to drop:** `import snapshot_fetch`, `import snapshot_publish` (lines 52-53). D-30 deletes both scripts. `read_side` uses `snapshot_fetch.key_path` and the `fingerprints.json` branch (lines 75-100); keep only the local-run-directory branch and move `key_path` plus the `choose` logic that remains useful into this module or a small shared helper.

**Capture mechanics:** `run-snapshot-local.sh` shows the single-xcodebuild-at-a-time wait, simulator lookup by exact name, `-collect-test-diagnostics never`, the `--mode candidate` run, and `--out DIR`. D-34 needs it to run twice on two checkouts of base and head (use `git worktree`) on the same simulator, one warm-up capture discarded, head captured twice for the noise floor. Compare with `VariationComparisonTests` (existing; D-10 tolerance precision 0.9999 / perceptual 1; add no tolerance of its own, as the docstring requires).

**Retry:** reuse `Scripts/visual/snapshot_infra.py --status` (see ui-tests.yml excerpt above) only if the advisory runner keeps a retry. If it does, fix the `--attempt 4` defect noted in D-30; otherwise do not.

**Tests:** `Scripts/visual/test_snapshot_variation.py` lines 1-40 give the pattern: `unittest.TestCase` subclass with `tempfile.TemporaryDirectory` plus `addCleanup`, `sys.path.insert(0, ...)`, synthetic sets built from bytes and `hashlib.sha256` digests. The `make_set` helper writes `fingerprints.json`; rewrite it to write a local-run directory (`results.jsonl` `recorded` lines).

---

### New advisory workflow (dispatch only, D-34/D-36)

**Analog:** `.github/workflows/ui-tests.yml` (build then run with products artifact, `nick-fields/retry@v4` platform download, `Scripts/visual/hosted-simulator.sh create` with `regression-environment.json`, `actions/upload-artifact@v7`). Trigger only `workflow_dispatch` (plus an optional `push: branches: [ci/...]` branch like the existing workflows); no `pull_request`, no schedule. Summary via `$GITHUB_STEP_SUMMARY`, as in the Report step (lines 177-181).

Pinned Xcode env (lines 38-39): `DEVELOPER_DIR: /Applications/Xcode_27.1.app/Contents/Developer`; runner label `xcode-27`.

Note D-34: both sides share the run, so the environment pin of `regression-environment.json` is not needed across runs, but `hosted-simulator.sh` still reads it for device and runtime identifiers.

---

### `.github/workflows/snapshot-gate.yml` (modify per D-30)

Remove the `pull_request:` line (line 41 of the `on:` block), compare mode and its inputs (lines 42-60), the `triage`/`retry`/`triage2`/`retry2`/`triage3`/`retry3` chain (lines 340-500 region), the fetch of the baseline slice, and `aggregate`'s compare verdict. `.github/workflows/dependencies.yml` line 68 dispatches it with `-f mode=compare`; that step must go or be redirected. Decide in planning whether the file is deleted outright (the advisory run reuses its build and shard-less pieces only if they are copied into the new workflow first).

`actions-tool/tests/test_workflows.py` pins this file at lines 38-44 (`GATE_MENTIONS`), 825-893; drop only the assertions that name the gate, keep the deploy-workflow assertions that check no release depends on it.

---

### Hosted layout pins (D-31): `AppPackage/Tests/HostedViewTests/*.swift`

**Analog:** `FrontPageCellPageCountTests.swift` (largest), `ToastPlacementTests.swift` (smallest complete example).

**Imports** (sorted per `sorted_imports`; `@testable` ignored for ordering):
```swift
import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
@testable import HomeFeature
import Resources
import Sharing
import SwiftUI
import Testing
import UIKit
```

**Test shape** (FrontPageCellPageCountTests lines 14-30): doc comment stating the defect, the plan id and the owner decision; `@MainActor struct` with Swift Testing `@Test`, arguments passed as `static let all` of a `Sendable` struct, e.g.
```swift
struct TextEnvironment: Sendable {
    let sizeClass: UserInterfaceSizeClass
    let size: DynamicTypeSize
    static let all: [TextEnvironment] = [UserInterfaceSizeClass.regular, .compact].flatMap { sizeClass in
        DynamicTypeSize.allCases.map({ TextEnvironment(sizeClass: sizeClass, size: $0) })
    }
}
```
D-31/D-32: the locale list must come from the D-32 picks, not a hardcoded list. Mutable dependencies are isolated per test; never `.serialized` (lint rule `no_serialized_test`, severity error; `.swiftlint.yml` line 288).

**Hosting** (`HostedView.swift` lines 13-30):
```swift
try HostedView.withRoot(of: view, size: size) { root in ... }
let size = try HostedView.sceneSize()
```
A window comes only through `UIWindow(windowScene:)`; `UIWindow(frame:)` is banned (`no_sceneless_window`). Cost is about 1.1 s per case (19-31).

**Other lint rules that bite new Swift:** `force_try`/`force_unwrapping` are errors, `multiline_function_chains` is an error (every chained call on its own line once it breaks), line length 120, `.accessibility*` strings must come from the catalog, no `GeometryReader`, no `.minimumScaleFactor`, no `Binding(get:set:)`, labeled tuple elements, `swiftlint_disable_requires_reason`. Read `.swiftlint.yml` lines 150-400 before writing code. A new module needs its own `.swiftlint.yml` with `parent_config`.

---

### Catalog text-measurement test (D-32)

**No exact analog.** Partial analogs:
- Measuring text width at a style: the width helpers in `FrontPageCellPageCountTests.swift` (`Measures`: `pageWidths`, `languageWidth`, one-line widths) and `HeaderSectionDownloadLabelTests.swift`, `ArchiveFileSizeTests.swift` for per-locale label checks.
- Reading a catalog and its locales: `Scripts/visual/snapshot_precheck.py` (the only code that parses `.xcstrings`; it detects truncated and untranslated text) and `Scripts/visual/test_snapshot_precheck.py` for fixtures. Read its catalog loader before choosing between a Swift Testing test in a package test target (fast, no hosted view, so it does not belong in `HostedViewTests`; put it beside the module owning the catalog, `AppPackage/Sources/Resources`, tests under a new `AppPackage/Tests/ResourcesTests` or an existing target) and a Python script.
- Generated key symbols: `AppPackage/Sources/Resources/ResourceStringSymbols.swift` (shared keys with hand-written labels).

Catalog rules from AGENTS.md the new test must respect: `shouldTranslate: false` entries carry every locale; plural categories are coherent (en set equals de set; ja/ko/zh-Hans/zh-Hant `other` only).

The key-to-text-style mapping is open research (CONTEXT, deferred to planning); no existing code maps a key to a font.

---

### `Scripts/visual/snapshot_precheck.py` (D-37 acceptance pass)

**Analog:** itself. Keep as the machine-check step; the new work is a documented procedure plus a driver that captures every scenario in the new language at Large and AX5 on `run-snapshot-local.sh` or the advisory workflow, with no stored picture. Drop any `fingerprints.json` input there if present (it references `fingerprints.json`, per grep).

---

### Records (D-30, D-38, D-39, D-40)

No code analog. Edit in place:
- `.planning/phases/19-visual-regression-marketing-export/19-SECURITY.md` (the four accepted-deferred threats named in D-30),
- `.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-GATE.md` (assumes the gate) and Phase 20 CONTEXT "Depends on" and step (f) items 1 and 2 (D-39),
- `.planning/ROADMAP.md` success criteria 1 to 4 and `.planning/REQUIREMENTS.md` VIS-18-01, CAP-17-02, CAP-17-03 (D-38).

Follow how earlier amendment commits in `git log` marked superseded text ("*Superseded 2026-11-30 (D-29):*"): keep history, add a dated superseded note, do not delete. Repository deletion (D-40) is the last plan, needs the owner's confirmation at that time and uses the owner's own admin sign-in; no agent action.

## Shared Patterns

### Hosted simulator setup and infra-retry
**Source:** `Scripts/visual/hosted-simulator.sh`, `Scripts/visual/snapshot_infra.py` (SIGNATURES table, lines 36-52), `Scripts/visual/regression-environment.json`
**Apply to:** the nightly policy job and the advisory workflow. Keep all three (they are not gate-only).

### Python script tests are found by directory
**Source:** `.github/workflows/lint.yml` lines 27-37 (`find Scripts actions-tool -name 'test_*.py'`). Deleting a script means deleting its `test_*.py` in the same commit, or the Lint job fails; adding a test file is picked up with no list edit.

### Gate-mention guard
**Source:** `actions-tool/tests/test_workflows.py` lines 38-44. After deletion, grep once more for `snapshot-gate`, `require-snapshot-gate`, `fingerprints.json`, `snapshot_publish`, `snapshot_fetch`, `GateOff` across `.github`, `Scripts`, `actions-tool`, `AppPackage` (files still naming them as of this mapping: `Scripts/visual/snapshot_precheck.py`, `snapshot_variation.py`, `README.md`, `run-shard.sh`, `test_run_shard.py`, `.github/workflows/{lint,ui-tests,dependencies,deploy,deploy-beta}.yml`, `actions-tool/tests/test_workflows.py`). `GateOffTests` was not found by grep in Swift or Python sources; confirm by search at planning time as D-30 directs.

### Test isolation and parallelism
**Source:** AGENTS.md "Test parallelism"; `.swiftlint.yml` rule `no_serialized_test`. Inject mutable dependencies; never `.serialized`.

### Workflow conventions
**Source:** `ui-tests.yml`, `live-check.yml`: explicit `permissions`, `actions/checkout@v7`, `actions/upload-artifact@v7`, `nick-fields/retry@v4` for the iOS platform download, `runs-on: xcode-27`, job `timeout-minutes`, concurrency group, scheduled workflows run from the default branch only (a `ci/<name>` push branch exists to try a change).

## No Analog Found

| File | Role | Data Flow | Reason |
|---|---|---|---|
| string catalog check (every key filled per locale, format arguments; D-31) | test | transform | No existing catalog-completeness test; only `snapshot_precheck.py` reads `.xcstrings` |
| key-to-text-style map for D-32 | test | transform | No code maps a catalog key to the font its view uses |
| two-commit build (base worktree plus head) | script | batch | `run-snapshot-local.sh` handles one checkout; no existing multi-commit capture |
| repository deletion (D-40) | owner action | n/a | Manual, owner sign-in |

## Metadata

**Analog search scope:** `.github/workflows`, `Scripts/visual`, `Scripts/ui-tests`, `actions-tool` (and `tests`), `AppPackage/Tests/HostedViewTests`, `AppPackage/Tests/VisualSnapshotTests`, root `*.xctestplan`, `.swiftlint.yml`, `.planning/phases/19-*` and `20-*`
**Files scanned:** about 45 (several read in part)
**Pattern extraction date:** 2026-11-30
