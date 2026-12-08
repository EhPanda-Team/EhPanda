---
phase: "19"
slug: "visual-regression-marketing-export"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: validated
# 2026-12-08: validate-phase (State A) found no gap in the amended map; status set from draft to validated.
# 2026-12-02 (plan 19-46 Task 3): nyquist_compliant is true because every row of the amended Per-Task Verification Map
# names a V-row and an automated command; it does not say every row is green (V-11 is red, V-19 is held, 19-47 is
# done; V-1 was reopened by the develop merge and is clean again: see the note under the Per-Task Verification Map). wave_0_complete stays false: the last Wave 0 box (measurements) has no record.
# 2026-12-08: V-11 and V-19 are green on hosted runs (UI tests 47952060622, Live check 47805437764 and 47986033125);
# see "Hosted proof (2026-12-08)" under "Hosted stability". The 2026-12-02 note above is kept as history.
nyquist_compliant: true
wave_0_complete: false
created: "2026-11-07"
previously_validated: "2026-11-11"
amended: "2026-11-30"
---

# Phase 19 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Reconciled on 2026-11-30 with the
> amendment in `19-CONTEXT.md` (D-29 to D-41): the stored-baseline gate is dropped, so the rows below replace the
> gate's hosted compare run, controlled red-then-green regression and approved baseline. Source: `19-RESEARCH.md`
> "Validation Architecture" (regenerated 2026-11-30). The pre-amendment strategy and its 2026-11-11 results stay
> below under "History" for the executed plans 19-01 to 19-31; its gate rows no longer apply.

---

## Amended validation (2026-11-30)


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
| V-1 | D-30 | No file, import or doc line still needs the gate | repo grep + unit | `git grep -n -i -E 'fingerprints.json\|snapshot-gate\|require-snapshot-gate\|snapshot_publish\|snapshot_fetch\|ehpanda-snapshot' -- . ':!.planning' ':!.capture' \| grep -v 'v1-absence-guard'` prints nothing (a line that carries the `v1-absence-guard` marker asserts a name's absence in a test and is dropped, ruling 2026-12-01); then all five Python directories pass | grep under 1 s; Python about 4 min now, about 2 min after | F1 extraction commits |
| V-2 | D-30 | Release workflows stay gate-free; action pins hold | unit | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` | 45 s (293 tests now) | `test_workflows.py` edited, `GateOffTests` removed, allow-list test removed or re-homed |
| V-3 | D-30 (generic guards) | pinned Xcode on every macOS job; SDK declares used APIs; measuring mode never selected in CI | unit | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'` and `-s actions-tool/tests` | as above | the five tests re-homed (F1.4) |
| V-4 | D-31 | Every catalog key has six locales, `translated`, format-arg parity, plural coherence, non-translated copy rule, with no exception table (`point_value` fixed at its root; `contact.privacy_policy` meets the presence rule), 19-33 | unit | `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'` (fixture cases and one over the real catalogs) | under 2 s | `Scripts/catalog/check_catalogs.py` and its test (Wave 0) |
| V-5 | D-31 | Reducer and feature tests still pass | unit | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination 'platform=iOS Simulator,id=$PHONE'` | about 26 min test time `[CITED: 19-VALIDATION.md "FeatureTests ~26 min per device"]` | the new targets listed in `FeatureTests.xctestplan` |
| V-6 | D-31, D-32 | Hosted pins pass in the picked locales; none hard-codes six | hosted unit | `... -testPlan FeatureTests -only-testing:HostedViewTests` on `$PHONE` | the 144-case pin was 158 s before (`[CITED D-31]`); with 3 to 4 picked locales about a third | `CatalogTextSupport` linked into the `HostedViewTests` Xcode target |
| V-7 | D-32 | Catalog text check: manifest complete, every locale measurable, picks deterministic, `rtl` empty today, ranking Large equals AX5 | unit (Swift Testing) | `... -testPlan FeatureTests -only-testing:CatalogTextTests` | about 5 s (A1) plus build | `Sources/CatalogTextSupport`, `Tests/CatalogTextTests`, `.swiftlint.yml` for both, `Package.swift` target and test target, `FeatureTests.xctestplan` entry |
| V-8 | D-32 calibration | `UIFont.preferredFont(.body).lineHeight` equals the pinned `20.287109375` at Large on the pinned runtime; five keys agree with SwiftUI `Text` within 1 pt | unit | same as V-7 | within V-7 | Wave 0 spike |
| V-9 | D-33 | The policy class runs on both devices, every test accounted for | UI + unit | `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`; `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan UITests-iPad -destination 'platform=iOS Simulator,id=$PAD' -only-testing:EhPandaUITests/NativeVisualPolicyUITests -collect-test-diagnostics never` | 0.013 s; about 1,329 s on the iPad and 1,049 s on the iPhone `[CITED 19-27-VARIATION.md]` | the class in `UITests-iPad.xctestplan`; `$PAD` booted at Large (`xcrun simctl ui $PAD content_size large`) |
| V-10 | D-33 (workflow) | `ui-tests.yml` unchanged in shape: schedule, both legs, no parallel cap, one infra retry | unit | `python3 -m unittest actions-tool.tests.test_workflows` equivalent: `-s actions-tool/tests` | 45 s | none |
| V-11 | D-33 (proof) | The workflow starts and the iPad leg ends green from a branch | hosted | push to `ci/ui-tests` (owner go-ahead) then `gh run list --workflow ui-tests.yml` | about 1 to 2 h | owner's go-ahead; nightly itself begins only from `main` |
| V-12 | D-34 | Pairing, noise floor, one-sided keys, unrecorded keys, test-target warning, size ordering | unit | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_variation.py'` and `test_snapshot_report.py` | under 10 s | edited tools with fixtures (no simulator) |
| V-13 | D-34, D-35 | A real advisory run over one screen group: base 3 passes plus warm-up, report produced; controlled one-point change (`--shift <scenario>` on head) appears as exactly that scenario's keys | local integration | `Scripts/visual/snapshot_advisory.py --groups front-page --out DIR` then open `DIR/report/index.html` (the phase's run used `--groups settings-pages` (19-43, this phase's D-36 run)) | estimated 30 to 60 min for one group `[ASSUMED]`; full default slice 65 to 170 min `[ASSUMED, A6]` | OQ-7 answered; `run-snapshot-local.sh` options; builds of both trees; `$PHONE` and `$PAD` |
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
- [x] `Scripts/catalog/check_catalogs.py` and `test_check_catalogs.py` (V-4)
- [x] `AppPackage/Sources/CatalogTextSupport/` and `AppPackage/Tests/CatalogTextTests/` with `.swiftlint.yml`, `Package.swift` entries, the `FeatureTests.xctestplan` entry, the `HostedViewTests` product link (V-6 to V-8)
- [x] The extraction of `key_path`, `path_key`, `recorded_lines`, `unrecorded_lines`, the class scanner (V-1)
- [x] Re-homed generic tests (V-3)
- [x] `run-snapshot-local.sh --root --scenarios --themes --shift`, the Swift theme filter, and tests of the shell script's argument handling (`test_run_snapshot_local.py`) (V-12, V-13)
- [x] `snapshot_precheck.py --run`, flagged-only report (V-15)
- [ ] Measurements: the 144-case pin runtime, a local full-page seconds per picture, text-measurement calibration (V-6, V-8, A6)
  Open (checked 2026-12-02, plan 19-46): the text-measurement calibration is done (19-37 `5eb45e85b`, 30 cases within 1 pt), but no record holds the 144-case pin runtime or a full-page seconds per picture, so this box stays unchecked.

### Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | V-row | Automated Command | Status |
|---------|------|------|-------------|------------|-------|-------------------|--------|
| 19-32-01 | 32 | 23 | VIS-18-01, CAP-17-03 | T-19-68 | V-1, V-12 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_matrix.py'` and the V-1 search | green (`2ec197658`) |
| 19-32-02 | 32 | 23 | VIS-18-01, CAP-17-03 | T-19-68 | V-12 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_results.py'` and `test_snapshot_variation.py` | green (`da8390298`) |
| 19-32-03 | 32 | 23 | VIS-18-01, CAP-17-03 | T-19-68 | V-3, V-20 | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`; the class scanner and the pinned-SDK test greps; `python3 Scripts/visual/snapshot_matrix.py --totals` | green (`f90a8956b`) |
| 19-33-01 | 33 | 23 | VIS-18-01 | T-19-69 | V-4 | `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'` and `python3 Scripts/catalog/check_catalogs.py` | green (`572a91394`) |
| 19-33-02 | 33 | 23 | VIS-18-01 | T-19-69 | V-4 | the `point_value` check over the six locales, then the same catalog checks | green (`467396beb`, after `4ad1f5046`) |
| 19-33-03 | 33 | 23 | VIS-18-01 | T-19-69 | V-4 | `python3 -m unittest discover -s Scripts/catalog -p 'test_*.py'`; `check_catalogs.py` ends `0 problems in 24 catalogs, 1075 keys` | green (`44d08052a`) |
| 19-34-01 | 34 | 23 | VIS-18-01, CAP-17-02 | T-19-70, T-19-71 | V-7 | `xcodebuild test -testPlan FeatureTests -only-testing:CatalogTextTests` on `$PHONE` | green (`dee512182`) |
| 19-34-02 | 34 | 23 | VIS-18-01, CAP-17-02 | T-19-70, T-19-71 | V-7, V-8 | `xcodebuild test -testPlan FeatureTests -only-testing:CatalogTextTests` on `$PHONE` | green (`34ce58f61`) |
| 19-34-03 | 34 | 23 | VIS-18-01, CAP-17-02 | T-19-70, T-19-71 | V-7 | `xcodebuild test -testPlan FeatureTests -only-testing:CatalogTextTests` on `$PHONE`, picks export | green (`b809a61bd`) |
| 19-35-01 | 35 | 23 | VIS-18-01, CAP-17-06 | T-19-72 | V-9 | `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`; `xcodebuild test -testPlan UITests-iPad -only-testing:EhPandaUITests/NativeVisualPolicyUITests` on `$PAD` | green (`01640658e`; 10 of 10 on the iPad) |
| 19-35-02 | 35 | 23 | VIS-18-01, CAP-17-06 | T-19-72 | V-10 | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'`; comment-only diff of `ui-tests.yml` | green (`5bc8bb158`) |
| 19-36-01 | 36 | 23 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-73 | V-16 | V-16 grep over `ROADMAP.md`, then the phase block checks | green (`a0574c104`) |
| 19-36-02 | 36 | 23 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-73 | V-16 | V-16 grep over `REQUIREMENTS.md`, footer and amendment notes | green (`209fb5fbf`) |
| 19-36-03 | 36 | 23 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-73 | V-16 | V-16 `git grep` over the three records | green (`c06aa785a`) |
| 19-37-01 | 37 | 24 | VIS-18-01 | T-19-74 | V-6, V-23 | `python3 -m unittest discover -s Scripts/visual -p 'test_release.py'`; `xcodebuild test -testPlan FeatureTests -only-testing:HostedViewTests` on `$PHONE` | green (`305a5a763`) |
| 19-37-02 | 37 | 24 | VIS-18-01 | T-19-74 | V-6 | `xcodebuild test -testPlan FeatureTests -only-testing:HostedViewTests` on `$PHONE` | green (`071a9f8ab`) |
| 19-37-03 | 37 | 24 | VIS-18-01 | T-19-74 | V-8 | `xcodebuild test -testPlan FeatureTests` calibration cases on `$PHONE` | green (`5eb45e85b`) |
| 19-38-01 | 38 | 24 | CAP-17-02, CAP-17-03 | T-19-75, T-19-76 | V-12 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_variation.py'` and `test_snapshot_report.py` | green (`d0afcd7cb`) |
| 19-38-02 | 38 | 24 | CAP-17-02, CAP-17-03 | T-19-75, T-19-76 | V-12, V-14 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_variation.py'` | green (`a7cd15d2c`) |
| 19-38-03 | 38 | 24 | CAP-17-02, CAP-17-03 | T-19-75, T-19-76 | V-12 | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`; the V-1 search | green (`126cd9f59`) |
| 19-39-01 | 39 | 24 | VIS-18-01 | T-19-77, T-19-78 | V-1, V-2, V-3 | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'` and the Scripts/visual suite; the gate files are absent | green (`f90e0d136`) |
| 19-39-02 | 39 | 24 | VIS-18-01 | T-19-77, T-19-78 | V-2 | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'`; the V-1 search | green (`13671cca6`) |
| 19-40-01 | 40 | 25 | VIS-18-01, CAP-17-03 | T-19-79 | V-1 | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`; the deleted files are absent | green (`263ddeef9`) |
| 19-40-02 | 40 | 25 | VIS-18-01, CAP-17-03 | T-19-79 | V-1, V-2 | `python3 -m unittest discover -s actions-tool/tests -p 'test_*.py'`; the Scripts/visual suite | green (`6ade76045`) |
| 19-41-01 | 41 | 26 | VIS-18-01 | T-19-80 | V-1 | `python3 -m unittest discover -s Scripts/visual -p 'test_*.py'`; the deleted files are absent | green (`4a06a4532`) |
| 19-41-02 | 41 | 26 | VIS-18-01 | T-19-80 | V-1 | all six script directories; the deleted files are absent | green (`6b5a478e4`) |
| 19-42-01 | 42 | 27 | CAP-17-02, CAP-17-03 | T-19-81 | V-13 | `python3 -m unittest discover -s Scripts/visual -p 'test_run_snapshot_local.py'`; one scenario in one theme through `run-snapshot-local.sh` | green (`021e6ed29`) |
| 19-42-02 | 42 | 27 | CAP-17-02, CAP-17-03 | T-19-81 | V-13 | the `19-CONTEXT.md` grep for the resolved OQ-7 line | green (owner decision `serial`, `9c14ca050`) |
| 19-42-03 | 42 | 27 | CAP-17-02, CAP-17-03 | T-19-81 | V-13, V-1 | `python3 -m unittest discover -s Scripts/visual -p 'test_run_snapshot_local.py'` and the V-1 search | green (`a25eb8579`) |
| 19-43-01 | 43 | 28 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-82, T-19-83 | V-13 | `Scripts/visual/snapshot_advisory.py --scenarios settings-pages-about --base HEAD ...`; the report exists | green (`b00c6d4b2`) |
| 19-43-02 | 43 | 28 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-82, T-19-83 | V-13, V-14 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_advisory.py'` and the whole suite | green (`a28730aca`) |
| 19-43-03 | 43 | 28 | VIS-18-01, CAP-17-02, CAP-17-03 | T-19-82, T-19-83 | V-13 | `Scripts/visual/snapshot_advisory.py --groups settings-pages --shift settings-pages-about`; `advisory.json` keys checked | green (`656e4eb4b`) |
| 19-44-01 | 44 | 29 | CAP-17-02, CAP-17-03 | T-19-84, T-19-85 | V-15 | `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_precheck.py'` and `test_snapshot_report.py` | green (`e7c413d03`; probe fix `f88a5079d`) |
| 19-44-02 | 44 | 29 | CAP-17-02, CAP-17-03 | T-19-84, T-19-85 | V-15 | recorded lines per run directory, the report exists, the record's sections | green (`32f76c1cb`) |
| 19-44-03 | 44 | 29 | CAP-17-02, CAP-17-03 | T-19-84, T-19-85 | V-15 | the record's "Owner review" quotes the owner; the run directories are absent | green (`4b4543d3a`) |
| 19-45-01 | 45 | 30 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-86 | V-18 | `grep -c '^## Visual review of UI changes$' AGENTS.md`; `grep -n -i 'screen groups' Scripts/visual/README.md` | green (`4c6713043`) |
| 19-45-02 | 45 | 30 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-86 | V-1, V-18 | the extended V-1 search with the `v1-absence-guard` filter; README section checks | green (`254b323f7`) |
| 19-45-03 | 45 | 30 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-86 | V-18 | the README wrap count and the acceptance section checks | green (`d4ac1dd55`) |
| 19-46-01 | 46 | 31 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-87, T-19-88 | V-5 to V-9, V-19 to V-24 | the six script directories; `xcodebuild test` of `FeatureTests`, `UITests`, `UITests-iPad`; `lint_check.py`; Release build and `verify-release.py` | green except V-19, which is held (see the gate results); `503317129`. V-19 green since 2026-12-08, and the hosted Lint verdict the gate notes left open is green (see "Hosted proof (2026-12-08)") |
| 19-46-02 | 46 | 31 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-87, T-19-88 | V-11 | `gh run view <id> --json jobs` and `git ls-remote origin ci/ui-tests` | red twice: run 46686541388 (head `eb4ad29f0`, iPad leg 9 failed) and run 47319439408 (head `d17606b9f`, serial: iPad leg 18 passed and 1 failed, iPhone leg 2 failed under hosted load); V-11 stays open; `ci/ui-tests` still holds `d17606b9f` and is ready to delete. Closed on 2026-12-08 by UI tests run 47952060622 after 19-48 to 19-50 (see "Hosted proof (2026-12-08)") |
| 19-46-03 | 46 | 31 | VIS-18-01, CAP-17-02, CAP-17-03, CAP-17-06 | T-19-87, T-19-88 | V-16, D-30 | `grep` over `19-SECURITY.md`, `20-11-GATE.md` and this map | green (the Task 3 commit) |
| 19-47-01 | 47 | 32 | VIS-18-01 | T-19-89, T-19-90 | V-17 | `grep -c '^## Confirmation' 19-47-DELETION.md` | green (`453751ffe`) |
| 19-47-02 | 47 | 32 | VIS-18-01 | T-19-89, T-19-90 | V-17 | `gh api repos/EhPanda-Team/ehpanda-snapshot` returns 404 | green (`ab4bd2c61`; 404 on 2026-12-07) |
| 19-47-03 | 47 | 32 | VIS-18-01 | T-19-89, T-19-90 | V-17, V-1 | the 404 check; `19-SECURITY.md` rows T-19-89 and T-19-90; no phase simulator left | green (the Task 3 commit for the 404, the two threat rows and the simulators; `898c97943` for V-1, see the note below) |
| 19-48-01 | 48 | 33 | VIS-18-01 | T-19-87 | V-19 | `LiveCheckTests/LiveCheckOfflineTests` (`LiveCheck` plan) | green, 12 tests (`80748726e`) |
| 19-48-02 | 48 | 33 | VIS-18-01 | T-19-87 | V-19 | `python3 -m unittest discover -s Scripts/live-check -p 'test_*.py'` | green, 52 tests (`80748726e`) |
| 19-48-03 | 48 | 33 | VIS-18-01 | T-19-87 | V-19 | the next hosted run of Live check | green on 2026-12-08 (was **held**, needing a hosted run): Live check 47805437764 (dispatch, `develop` at `c77862bc2`, which carries 19-48) and 47986033125 (scheduled, `main`) succeeded; see "Hosted proof (2026-12-08)" |
| 19-49-01 | 49 | 33 | CAP-17-03 | T-19-88 | V-9, V-11 | `EhPandaUITests/DeepLinkSchemeUITests`, iPhone and iPad, services quieted | green, 8 of 8 on each (`b4337be47`) |
| 19-49-02 | 49 | 33 | CAP-17-03 | T-19-88 | V-9 | `HostedViewTests/DetailOverlayAccessibilityTests`, iPhone and iPad | green, 4 of 4 on each; red 3 of 4 with the loading overlay forced visible (`c8603df05`) |
| 19-50-01 | 50 | 34 | CAP-17-03 | T-19-88 | V-11 | `python3 -m unittest discover -s Scripts/ui-tests -p 'test_*.py'`; `python3 -m unittest actions-tool.tests.test_workflows` | green, 115 and 164 tests (`bfda98e8f`) |
| 19-50-02 | 50 | 34 | CAP-17-03 | T-19-88 | V-11 | the next hosted UI tests run from `ci/ui-tests` or by dispatch | green on 2026-12-08 (was **held**, needing a hosted run): UI tests 47952060622 (dispatch, `develop` at `237b57267`, which carries 19-49 and 19-50), all five jobs succeeded; see "Hosted proof (2026-12-08)" |

One row per task of 19-32 to 19-47 (44 tasks; the plan's own count of 46 is a miscount: 19-35, 19-39, 19-40 and 19-41
have two tasks each). The command is the one the plan names, shortened; status comes from the plan's summary.

Note (19-47 Task 3): the V-1 extended search, run again on 2026-12-07 at `0b9c964cb` (develop after the phase merge),
printed 7 lines, all in `actions-tool/tests/test_workflows.py` (lines 43, 46, 1921, 1922, 1937, 1944, 1945): comments
and absence assertions naming the removed gate files without the `v1-absence-guard` marker; none named
`ehpanda-snapshot`. They were not on the phase branch (19-45 and 19-46 recorded V-1 clean there, correctly): the merge
`4453f98ee` introduced them when it resolved that file's collision with develop's release-workflow tests. Fixed in
`898c97943`: the comment and docstring are reworded without the names and the four absence assertions carry the
marker; no assertion changed. V-1 prints nothing again and `actions-tool` runs 567 tests, OK.

### Hosted stability (19-48 to 19-50, D-42, D-43)

What is proven locally, and what only a hosted run can prove. Neither V-11 nor V-19 is claimed. (Written before the
hosted runs; both rows are green since 2026-12-08, see "Hosted proof (2026-12-08)" below.)

| What | Row | Local result | Only a hosted run proves |
|------|-----|--------------|--------------------------|
| The live check says why it did not finish: `results.json` after each page, one failure class from the result bundle | V-19 | 52 script tests (the failing paths run against an `xcodebuild` and an `xcrun` of the tests' own, with URL-like and title-like text planted everywhere); the offline test pins ten records; nothing planted reaches the output, the artifact folder or `gh` | that `xcresulttool` answers the classifier's two commands on the hosted image and that a hosted failure prints a class |
| `DeepLinkSchemeUITests` waits for Detail to finish loading as a stage | V-11 | red with the old body and green with the new one against a stub that answers the gallery page after 8 s (the hosted failure's message); the class passes 8 of 8 on the iPhone and on the iPad | that it passes under hosted load |
| The hidden loading and error views are not reachable by VoiceOver | V-9 | `DetailOverlayAccessibilityTests`, 4 of 4 on both devices; no app change | nothing |
| The iPhone leg in three shards, the busiest processes, the quieted simulator, the terminate latency, a lost simulator's logs | V-11 | the shard split (42 to 43 minutes of recorded test time each), report accounting per shard, the quiet script on both simulators (12.6% less CPU in the first five minutes), the latency parser on the recorded 47717628573 iPad log; 164 workflow tests | that the nightly's iPhone and iPad legs end green, that no simulator or runner is lost, and the step times |

The hosted run that proves them: UI tests (`ui-tests.yml`) on the branch that carries 19-50, started with `workflow_dispatch`
or a push to `ci/ui-tests` (a remote action, each needing approval first), then a second run on the next night; and Live
check (`live-check.yml`) dispatched on the same branch. A scheduled run uses the default branch's copy, so the nightly
begins to use these changes only after develop reaches `main`.

### Hosted proof (2026-12-08)

Read with `gh run view <id> --json jobs` on 2026-12-08. Times are the `Z` timestamps GitHub reports. `main` (`61312719e`)
does not yet carry 19-48 to 19-50, so the proof for the changed code comes from runs dispatched on `develop`.

| Run | Workflow, trigger | Ref and head | Jobs | Result | Row |
|-----|-------------------|--------------|------|--------|-----|
| 47952060622 | UI tests, `workflow_dispatch` | `develop` at `237b57267` (carries 19-48, 19-49, 19-50 and quick 261208-0bp) | `build` 00:15:31 to 00:33:00; `iphone 1 of 3` to 01:36:18; `iphone 2 of 3` to 01:40:08; `iphone 3 of 3` to 01:34:21; `ipad` to 01:39:55 | success, every job | V-11 green |
| 47805432311 | UI tests, `workflow_dispatch` | `develop` at `c77862bc2` (carries 19-48 to 19-50) | `build`, three iPhone shards and `ipad`, 2026-12-07 10:58 to 12:24 | success, every job | V-11, the first green run |
| 47820178555 | UI tests, `workflow_dispatch` | `develop` at `c77862bc2` | `build` and the three iPhone shards succeeded; `ipad` failed one test outside the lifecycle class, `ReadingOrientationUITests/testDisablingAutomationKeepsManualDirectionAfterRotation()` (a lost switch press in its setup) | failure, 2026-12-07 12:26 | kept as history; the cause is fixed at its root by quick 261208-0bp (`029652ffe`, a launch seed instead of the press), which 47952060622 carries |
| 47805437764 | Live check, `workflow_dispatch` | `develop` at `c77862bc2` (carries 19-48) | `LiveCheck` 10:58:46 to 11:17:54 on 2026-12-07 | success | V-19: the 19-48 script ran on the hosted image and confirmed every page recorded in order (`failure_class.py --complete`) |
| 47986033125 | Live check, `schedule` | `main` at `61312719e` (without 19-48) | `LiveCheck` 04:22:22 to 04:40:35 | success | V-19: the daily check on `main` is healthy |
| 47749053314 | Live check, `schedule` | `main` at `61312719e` (without 19-48) | `LiveCheck` failed: "no results were written (xcodebuild exit status 65)" on 2026-12-07 | failure | kept as history: the symptom 19-48 names, on the copy that lacks 19-48 |

Also read on 2026-12-08, for the hosted verdicts the 19-46 gate left open: Lint 47880147142 and Test 47880147334, both
`push` on `develop` at `237b57267`, succeeded. In the Lint run the step "Test the scripts" (every script directory,
`TallPictureProbeTests` included, after `57061a9e2`) and "Build every target and lint every module" both succeeded.

What these runs do not show: no hosted run of the 19-48 script has failed yet, so the failure-class path (the two
`xcresulttool` reads and the printed class) is proven by the 52 script tests only; and the scheduled nightly UI tests
run `main`'s copy (they failed on 2026-12-06 and 2026-12-07) until `develop` reaches `main`.

### Phase gate results (19-46 Task 1, local, one `xcodebuild` at a time)

Run on the local machine (Xcode 27.2, iOS 27.2) with the two phase simulators, one `xcodebuild` at a time, each after
a quiet host (no other `xcodebuild` for 2 minutes). Logs and result bundles are kept under
`.capture/agent-work/phase19-46` (ignored by git). The gate went red three times before it was green; every red run is
listed, and no failed test was rerun to get a pass except where a ruling allowed one clean rerun of the whole plan.

| Step | V-row | Result |
|------|-------|--------|
| Script tests: `Scripts/lint` 24, `Scripts/live-check` 27, `Scripts/ui-tests` 22, `Scripts/catalog` 43, `actions-tool/tests` 269, `Scripts/visual` 473 (472 before the scanner commit) | V-2 to V-4, V-12, V-14, V-15, V-19, V-22 | all six directories OK, 0 failures |
| V-1 extended search (`git grep` outside `.planning` and `.capture`, lines carrying `v1-absence-guard` dropped) | V-1 | prints nothing |
| Workflows with a `pull_request` trigger | prohibition | only `release-notes.yml` (reads release notes only) |
| FeatureTests `$PHONE`, run before the fixes | V-5 to V-8 | `** TEST SUCCEEDED **`; 2152 passed, 0 failed, 145 skipped, 9 expected failures, 2306 total |
| UITests `$PHONE`, first run | V-9 | `** TEST FAILED **`, exit 65; 127 passed, 3 failed, 21 skipped, 151 total. Failed: `AccessibilityAuditUITests.testQuickSearchSheetAudit()` and `testSearchRootAndQuickSearchRemainUsableAtAX5()` (stale `textViews` query, deterministic, deviation 1) and `ReportFormUITests.testTypingAndAnInvalidEmail()` (focus timeout at host load 100 to 460) |
| Diagnostic, not a gate step: `ReportFormUITests.testTypingAndAnInvalidEmail()` alone, `$PHONE` | | passed, 1 of 1, in under 2 minutes at a quiet host: a timing failure under load |
| UITests `$PHONE`, one clean rerun after the test fix (ruling) | V-9 | `** TEST SUCCEEDED **`; 130 passed, 0 failed, 21 skipped, 151 total, 0 Repetition nodes |
| UITests-iPad `$PAD` (Large), run 1 | V-9 | `** TEST SUCCEEDED **`; 19 passed, 0 failed, 0 skipped, 19 total, 0 Repetition nodes; the 10 `NativeVisualPolicyUITests` all passed |
| Lint (`lint_check.py`), first run | V-24 | exit 1, 20 findings (15 SwiftLint errors in `Scripts/visual/picture-probe.swift`, 5 compiler warnings), deviations 2 to 6 |
| Lint after the five fixes | V-24 | exit 0: 0 violations, 0 warnings in any target (all seven test plans built) |
| FeatureTests `$PHONE` after the fixes | V-5 | `** TEST SUCCEEDED **`; 2152 passed, 0 failed, 145 skipped, 9 expected failures, 2306 total (same counts) |
| `HostedViewTests/RowConfirmationAnchorTests` `$PAD` | row-delete anchoring | `** TEST SUCCEEDED **`; 2 passed, 0 failed |
| `AccessibilityAuditUITests` `$PHONE` | V-9 | `** TEST SUCCEEDED **`; 29 passed, 0 failed, 1 skipped, 30 total |
| UITests-iPad `$PAD`, run 2 (after the fixes, host load 820 to 860) | V-9 | `** TEST FAILED **`, exit 65; 18 passed, 1 failed, 0 skipped, 19 total. Failed: `LandscapePaneUITests.testWideSlideshowRevealsNeighborsAndPreservesSelectionAcrossRotation()`, a wait timeout in `centeredSlideshowCard` (85 s) that passed in run 1 and in the diagnostic |
| Diagnostic, not a gate step: that test alone, `$PAD`, load 12 | | passed, 1 of 1, in 103 s |
| UITests-iPad `$PAD`, run 3, the deciding run (quiet host, load 10) | V-9 | `** TEST SUCCEEDED **`; 19 passed, 0 failed, 0 skipped, 19 total, 0 Repetition nodes; the 10 `NativeVisualPolicyUITests` all passed |
| Release simulator build and Debug control build | V-23 | both `** BUILD SUCCEEDED **`; the Release build has 2 pre-existing warnings (note 5) |
| `verify-release.py`, first run | V-23 | FAIL, 3 findings: the inert shell's `prepareIfNeeded(cookieClient:)` name (19-30) was not in the allow-list (deviation 7) |
| `test_release.py` and `verify-release.py` after the scanner commit, same built app, no rebuild | V-23 | `test_release.py` 22 tests OK; scan `PASS: 0 finding(s)`: 0 findings, `UITestAutomation` recorded as `inert-shell`, the Release app stayed alive under the probe, the Debug control ended |
| Hosted proof of the nightly's iPad leg from `ci/ui-tests` (19-46 Task 2) | V-11 | **red, V-11 stays open.** The owner answered "Push and run it" (2026-12-02); one push of HEAD `eb4ad29f0`. Run 46686541388: `build` success, `ipad` failure (10 passed, 9 failed), `iphone` cancelled at 1h19m. The same push started `Test` (46686540699) and `Lint` (46686541697), both failed (note 6). The branch was deleted afterwards: `git ls-remote origin ci/ui-tests` prints nothing |
| Hosted proof, second run, from `ci/ui-tests` at `d17606b9f` (serial UI tests, quick tasks 261202-sr1 and 261204-qfp) | V-11 | **red, V-11 stays open.** UI tests run 47319439408 (2026-12-04): `build` success; `ipad` failure after 65 minutes, 18 passed and 1 failed (`NativeVisualPolicyUITests.testLiveTextSizeRouteReachesEverySize()`, 274 s, while the runner showed load 330 to 475 and SimRenderServer at 1.5 to 1.7 GB); `iphone` failure after 2.6 hours, 145 executed, 128 passed, 2 failed, 21 skipped (12 local-only, 9 owned by the `UITests-iPad` plan): `AccessibilityAuditUITests.testDateSeekSheetAudit()` "Test crashed with signal term" and `testLaboratorySettingAudit()` "Failed to terminate app.ehpanda". The runner's per-minute lines showed load 300 to 430, CPU idle 0%, memory free 34 to 53%, swap 0, SimRenderServer up to 1947M. Nine of the ten policy tests passed on the iPad leg, so the leg ran the policy tests but did not end green. The same day `Test` on `main` (47327495808) and on `develop` (47327637767) failed with "The hosted runner lost communication with the server" at 13:37Z and 13:45Z, logs ending mid-build, no test ran |
| The three failed hosted tests, each run once locally (2026-12-04, Xcode 27.2, iOS 27.2, `$PHONE` or `$PAD` at Large, one `xcodebuild` at a time, after the host was free of other builds) | V-9, V-11 | all three passed: `testDateSeekSheetAudit()` and `testLaboratorySettingAudit()` on `$PHONE` (`UITests`), 1 of 1 each, 110 s and 63 s; `testLiveTextSizeRouteReachesEverySize()` on `$PAD` (`UITests-iPad`), 1 of 1, 295 s. Bundles `.capture/agent-work/phase19-46/recheck-dateseek.xcresult`, `recheck-labsetting.xcresult`, `recheck-livetext-pad.xcresult`. Each passed on its first and only local run, so the hosted failures are not a local regression; they do not make V-11 green |
| Inventory, factories, compare mode, preview review (V-20 to V-22) | V-20 to V-22 | unchanged and re-verified: `ScenarioInventoryTests` and `HostedWindowCaptureTests` ran inside FeatureTests, `test_preview.py` inside the `Scripts/visual` run |
| Live check (V-19): `gh run list --workflow live-check.yml --limit 3` | V-19 | **held, not green**: the latest scheduled run on `main` (46576096907, 2026-12-01) failed in its test step ("no results were written"), the nine runs before it passed; logs are discarded by design; this branch touches neither the app nor the live-check tests; no workflow was dispatched; the next scheduled run decides. Green on 2026-12-08: runs 47805437764 and 47986033125, see "Hosted proof (2026-12-08)" |
| Advisory run (19-43), linked | V-13 | `19-43-ADVISORY-RUN.md`: `settings-pages` with a controlled one-point change; only the shifted scenario's keys differ |
| Acceptance rehearsal (19-44), linked | V-15 | `19-44-ACCEPTANCE-REHEARSAL.md`: Japanese at Large and AX5, iPhone and iPad, every scenario |

Notes:

1. Rule-1 deviations outside this plan's `files_modified`, each found by this gate (commits, in order): (1) `84506995b`,
   `AccessibilityAuditUITests` queried `app.textViews` for the Search Terms editor that 19-21 turned from a
   `TextEditor` into a vertical-axis `TextField`; it now queries a text field. (2) `3f3c0b24a`, `picture-probe.swift`
   lint errors from `f88a5079d` (a subscript-free `bands()` and a `Box` that encodes as the same four numbers; the old
   and new `bands()` agree on 8828 cases). (3) `580c85e55`, the deprecated labeled `scope(state:action:)` of the
   per-row delete dialogs of Quick Search and Folder Manager (19-24), now a writable key path to a `PresentationState`
   scoped with `scope(_:action:)`; the row anchoring is unchanged. (4) `fdd78a80b`, the same deprecation in
   `ToastPlacementTests` (19-22). (5) `9fe057573`, `UIWindowScene.coordinateSpace` replaced by
   `effectiveGeometry.coordinateSpace` in `HostedView` (19-22). (6) `f065ec30e`, `scrollViews(in:)` in
   `TextViewNeedTests` marked `@MainActor` (19-26). (7) `503317129`, the Release scanner's inert-shell allowance now
   names `prepareIfNeeded(cookieClient:)` (19-30) instead of the old no-argument member; the old name, `prepare(environment:)`
   and any other `UITestAutomation` member are still findings (new negative tests).
2. Context only: the last nightly `UI tests` run on `main` (46476562976, 2026-11-30) failed (`ipad` exit 65, `iphone`
   cancelled), and the hosted `Lint` workflow has been red on this branch since 2026-11-27 (for example run
   46324340588); the lint fixes above are what should turn it green.
3. No ruleset requires a status check (an owner setting, 19-RESEARCH.md F2.1); the gate on `main` stays until the next
   release merge carries its removal (open question 4); the nightly starts from `main` after that merge.
4. V-11 (the hosted proof of the nightly's iPad leg) is open: the iPad leg ran from the branch twice and failed both times
   (see the rows above and note 6; the second run failed one test of 19 under hosted load). It is not claimed; the owner's decision on what follows is recorded in the 19-46 summary.
   Closed on 2026-12-08: after 19-48 to 19-50, UI tests run 47952060622 ended green on every job (see "Hosted proof
   (2026-12-08)").
5. Follow-up, not fixed here: the Release build prints two `public import of 'Foundation' was not used in public
   declarations or inlinable code` warnings for `AppPackage/Sources/SearchFeature/RecentlyViewedFrameLog.swift:1`. The
   file is unchanged since 2026-11-12 and predates this phase; the lint gate (test builds) does not report it.

6. Diagnosis of the three hosted runs (read-only, `.capture/agent-work/phase19-46/ci/diagnosis.md`), none caused by the Task 1
   changes:
   - `UI tests` iPad, 9 failures: seven are the same tests, with the same UI-query and wait timeouts, that fail on
     `main`'s nightly of 2026-11-30 and on the 2026-11-16 run (`LandscapePaneUITests` x4, `ReadingOrientationUITests` x2,
     `ReportFormUITests` pad); the two policy tests that failed are `testReaderToolbarKeepsPriorityAtEveryWidth` ("did not
     present reading_view") and `testSettingMarksAndTitleSurviveSizesAndTurns` ("Failed to activate application, state
     Running Background"); 8 of the 10 policy tests passed. The iPhone leg ended "The operation was canceled" at 1h19m with no
     timeout reached, as on the 2026-11-30 nightly. Locally all 19 iPad tests passed three times on iOS 27.2.
   - `Test` (FeatureTests, hosted iPhone): the hang group (one hosted test on Clone 2 exceeds 600 s and the clone is killed
     with its other tests: `RowConfirmationAnchorTests` now, `ArchiveFileSizeTests`, `BrowsingStepTests` and
     `HeaderSectionActionSpacingTests` on earlier runs of this branch), `RevealStepTests` x3 (failed on 2026-11-28, passed on
     2026-11-29), and `NewDawnLayoutTests.theRewardLineEndsAboveTheBottomSafeArea` (no text element in the accessibility
     tree). `develop`'s `Test` is green only because it lacks the Phase 19 hosted suites.
   - `Lint`: three `TallPictureProbeTests` fail with `KeyError: 'lines'` because the probe's Vision request fails in the
     runner VM (tests added in 19-44, never run hosted before); that step failed before `lint_check.py` ran, so the hosted
     verdict on the lint fixes is unknown (locally 0 violations, 0 warnings).
   Open for the owner: whether the probe tests get a skip or assertion fix in this plan plus one more hosted push, and
   whether hosted stability becomes its own plan.

---

# History: validation before the 2026-11-30 amendment

> Per-phase validation contract for feedback sampling during execution. Source: 19-RESEARCH.md §11 "Validation
> Architecture". `nyquist_compliant` is set by plan 19-17 Task 5 once every automated row is green.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | XCTest (`VisualSnapshotTests` app-hosted, `LiveCheckTests`, `EhPandaUITests`), Swift Testing (FeatureTests), Python `unittest` (`Scripts/visual`, `Scripts/live-check`) |
| **Config file** | `AppPackage/Tests/SnapshotMatrix.xctestplan` (new, 19-01), `AppPackage/Tests/LiveCheck.xctestplan` (new, 19-03), `AppPackage/Tests/VisualTests.xctestplan`, `UITests.xctestplan`, `AppPackage/Tests/FeatureTests.xctestplan`, `.swiftlint.yml` |
| **Devices** | `EhPanda iPhone Air` (`$PHONE`) then `EhPanda iPad Pro 11-inch (M5)` (`$PAD`), resolved by name: `PHONE=$(xcrun simctl list devices \| grep "EhPanda iPhone Air (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)`; `PAD=$(xcrun simctl list devices \| grep "EhPanda iPad Pro 11-inch (M5) (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)` |
| **Quick run command** | `Scripts/visual/run-snapshot-local.sh --device phone --config en-large --classes <Classes> --mode compare --refs DIR --out DIR` (from 19-02); `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot*.py'`; `python3 -m unittest discover -s Scripts/live-check -p 'test_*.py'` |
| **Full suite command** | FeatureTests and UITests on `$PHONE` then `$PAD`; the hosted gate (20 shards, triage, retry, native-policy, aggregate) in compare mode; one live-check run; one `xcodebuild` at a time per host |
| **Lint** | `swiftlint lint --strict --no-cache --config .swiftlint.yml` → `Found 0 violations` |
| **Estimated runtime** | Python suites < 60 s; a group's snapshot classes in one configuration 2 to 6 min per device; FeatureTests ~26 min per device; the hosted gate about 2 to 3 h (19-04 measures) |

---

## Sampling Rate

- **After every task commit:** the touched Python tests, or the touched snapshot classes on `$PHONE` in `en-large`
  (candidate then compare), and strict lint of the touched paths.
- **After every plan:** the plan's classes on `$PHONE` and `$PAD`; for workflow plans, the workflow tests and
  actionlint.
- **Before `/gsd-verify-work`:** plan 19-17's gate: FeatureTests and UITests on both devices, 0 failures, 0
  Repetition nodes, lint 0, every Python suite, the Release scan; the hosted compare run green; the controlled
  regression red then green.
- **Max feedback latency:** 360 s for a local snapshot class run; 60 s for Python.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 19-01-01 | 01 | 1 | VIS-18-01, CAP-17-02 | T-19-01 | a compare run leaves the reference directory byte-identical | unit (app-hosted) | `-testPlan VisualTests -only-testing:VisualSnapshotTests/HostedWindowCaptureTests` | ✅ | ✅ green |
| 19-01-02 | 01 | 1 | VIS-18-01, CAP-17-01 | — | per-process language and size, in-process orientation and appearance, pins asserted | snapshot | tracer candidate + two compares, `-testPlan SnapshotMatrix -only-test-configuration en-large` | ✅ | ✅ green |
| 19-01-03 | 01 | 1 | VIS-18-01 | — | a 1-point shift is `changed`; clone counts measured | snapshot + record | `grep` of `19-01-MEASURE.md` rows | ✅ | ✅ green |
| 19-02-01 | 02 | 2 | VIS-18-01 | T-19-03 | every not-applicable rule has a reason | script | inventory assertion + `test_contracts.py` | ✅ | ✅ green |
| 19-02-02 | 02 | 2 | VIS-18-01 | T-19-04 | shard plan deterministic and balanced | unit | `test_snapshot_*.py`; `snapshot_shards.py --check` | ✅ | ✅ green |
| 19-02-03 | 02 | 2 | VIS-18-01 | — | no unknown factory ID | unit (app-hosted) | `-only-testing:VisualSnapshotTests/ScenarioInventoryTests` | ✅ | ✅ green |
| 19-03-01 | 03 | 2 | VIS-19-01 | T-19-05, T-19-06 | guard on every other target; inert without opt-in | unit | `test_network_guard.py`; LiveCheck plan without opt-in | ✅ | ✅ green |
| 19-03-02 | 03 | 2 | VIS-19-01 | T-19-05 | probe output has four fields only | live (local) | probe JSON assertion | ✅ | ✅ green |
| 19-03-03 | 03 | 2 | VIS-19-01 | T-19-08 | push only after the owner's go-ahead | checkpoint | `grep "Verdict:"` in `19-03-PROBE.md` | ✅ | ✅ green |
| 19-04-01 | 04 | 4 | VIS-18-01 | — | worker choice by the stated rule | unit | `test_snapshot_measure.py` | ✅ | ✅ green |
| 19-04-02 | 04 | 4 | VIS-18-01 | — | no `.xcresult` or reference upload | workflow | YAML assertion | ✅ | ✅ green |
| 19-04-03 | 04 | 4 | VIS-18-01 | T-19-09 | billing checked before more hosted runs | checkpoint | `source: measured`; `--check` | ✅ | ✅ green |
| 19-05-01..03 | 05 | 3 | VIS-18-01, CAP-17-01 | T-19-11 | synthetic content only; real views and reducers | snapshot | `run-snapshot-local.sh` both devices, two compares | ✅ | ✅ green |
| 19-06-01..03 | 06 | 3 | VIS-18-01, CAP-17-01 | T-19-13 | synthetic content only | snapshot | `run-snapshot-local.sh` both devices, two compares | ✅ | ✅ green |
| 19-07-01..03 | 07 | 3 | VIS-18-01, CAP-17-01 | T-19-14, T-19-15 | member IDs only; no Send dispatched | snapshot | `run-snapshot-local.sh` both devices, two compares | ✅ | ✅ green |
| 19-08-01..03 | 08 | 3 | VIS-18-01, CAP-17-01 | T-19-16 | no account details | snapshot | `run-snapshot-local.sh` both devices, two compares | ✅ | ✅ green |
| 19-09-01 | 09 | 3 | VIS-18-01 | T-19-17 | a missing result is never a pass; picture changes never retried | unit | `test_snapshot_aggregate.py` | ✅ | ✅ green |
| 19-09-02 | 09 | 3 | CAP-17-02 | T-19-18 | report loads nothing remote | unit | `test_snapshot_report.py` | ✅ | ✅ green |
| 19-10-01 | 10 | 5 | VIS-18-01 | — | every inventory ID has a factory | unit (app-hosted) | `ScenarioInventoryTests`; `--check` | ✅ (19-02) | ✅ green |
| 19-10-02 | 10 | 5 | VIS-18-01 | T-19-20 | altered, missing or extra baseline file fails | unit | `test_snapshot_fetch.py`; `bash -n run-shard.sh` | ✅ | ✅ green |
| 19-10-03 | 10 | 5 | VIS-18-01 | T-19-19 | fail-fast off, continue-on-error, minimal permissions | workflow | `test_snapshot_gate.py`; actionlint | ✅ | ✅ green |
| 19-10-04 | 10 | 5 | VIS-18-01 | T-19-22 | retries proven; fault commits never on the phase branch | checkpoint (hosted) | `19-10-PROOF.md` greps; `git log` grep | ❌ W0 | ⏸ deferred (owner decision) |
| 19-11-01..02 | 11 | 1 | CAP-17-06 | T-19-23 | text size reset after tests | UI | `-testPlan UITests -only-testing:EhPandaUITests/NativeVisualPolicyUITests` both devices | ✅ | ✅ green |
| 19-12-01 | 12 | 6 | CAP-17-03 | — | publisher never pushes by itself | unit | `test_snapshot_publish.py` | ❌ W0 | ⏸ deferred (owner decision) |
| 19-12-02..03 | 12 | 6 | VIS-18-01, CAP-17-03 | T-19-24 | candidate run and repository creation only after the owner's go-ahead | checkpoint | `19-12-CANDIDATE.md` greps; `gh api` visibility and commit count | ❌ W0 | ⏸ deferred (owner decision) |
| 19-13-01 | 13 | 7 | VIS-18-01 | T-19-26 | every picture pre-checked; every flag decided | unit + agent review | `test_snapshot_precheck.py`; verdict grep | ❌ W0 | ⏸ deferred (owner decision) |
| 19-13-02..03 | 13 | 7 | CAP-17-03 | T-19-27, T-19-28 | approval explicit; pushes after go-ahead; fingerprints pinned; hosted compare green | checkpoint | approval greps; fingerprints assertion; tag via `gh api` | ❌ W0 | ⏸ deferred (owner decision) |
| 19-13-04 | 13 | 7 | CAP-17-03 | — | manifest complete, tolerances as D-10 | script | manifest assertion | ❌ W0 | ⏸ deferred (owner decision) |
| 19-14-01..02 | 14 | 3 | VIS-19-01 | T-19-29, T-19-30 | GET only; enum-only results; block vs break told apart offline | unit | `test_*.py` in `Scripts/live-check`; `-only-testing:LiveCheckTests/LiveCheckOfflineTests` | ✅ | ✅ green |
| 19-14-03 | 14 | 3 | VIS-19-01 | T-19-29 | live results have four fields per page | live (local) | results JSON assertion | ✅ | ✅ green |
| 19-15-01 | 15 | 4 | VIS-19-01 | — | runner chosen by the owner after the probe | checkpoint | `Choice:` grep | ✅ | ✅ green |
| 19-15-02 | 15 | 4 | VIS-19-01 | T-19-32, T-19-33 | no input text reaches gh; unreachable never opens a parser issue | unit | `test_report_issues.py` | ✅ | ✅ green |
| 19-15-03..04 | 15 | 4 | VIS-19-01 | T-19-34 | minimal permissions; no `.xcresult`; placeholders only | script | `bash -n`, `plutil -lint`, YAML assertion; dry-run record | ✅ | ✅ green |
| 19-16-01..02 | 16 | 5 | VIS-19-01 | T-19-35, T-19-36 | first real log checked for content | checkpoint | `19-16-DEPLOY.md` greps | ✅ | ✅ green |
| 19-17-01..02 | 17 | 8 | VIS-18-01, CAP-17-06 | T-19-39 | README without personal details | script + unit | README greps; `test_preview.py` | ✅ | ✅ green (the real preview render stays open, see Manual-Only) |
| 19-17-03 | 17 | 8 | CAP-17-02 | T-19-38 | controlled regression red then green on the hosted gate | checkpoint (hosted) | `19-17-REGRESSION.md` greps | ❌ W0 | ⏸ deferred (owner decision) |
| 19-17-04 | 17 | 8 | VIS-18-01 | — | required-check choice is the owner's | checkpoint | `Required check:` grep | ✅ | ✅ green (answer below) |
| 19-17-05 | 17 | 8 | all | T-19-37 | Release build free of capture code, fixtures and SnapshotTesting | suite | FeatureTests and UITests both devices; lint; Python suites; `verify-release.py` | ✅ | ✅ green under the accepted rule (clean rerun; first-run flakes and iPad retries noted, owner decision; see Phase gate results) |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Phase gate results (19-17 Task 5, run on the local machine, one `xcodebuild` at a time)

| Step | Result |
|------|--------|
| FeatureTests `$PHONE` | `** TEST SUCCEEDED **`; 1838 passed, 0 failed, 140 skipped, 9 expected failures. 2 Repetition nodes, both passed (see note 1). |
| FeatureTests `$PAD` | `** TEST SUCCEEDED **`; same counts. 2 Repetition nodes, both passed (note 1). |
| UITests `$PHONE`, first run | `** TEST SUCCEEDED **`; 122 passed, 0 failed, 21 skipped. 2 Repetition nodes: `AccessibilityAuditUITests.testFiltersSheetAudit()` failed its first run ("The Front Page navigation title did not appear") and passed on retry 1 (note 2). |
| UITests `$PAD`, first run | `** TEST SUCCEEDED **`; 125 passed, 0 failed, 18 skipped. 2 Repetition nodes: `AccessibilityAuditUITests.testPadSettingAndDetailModalsAudit()` failed its first run ("Front Page did not render a gallery row") and passed on retry 1 (note 2). |
| UITests `$PHONE`, clean rerun (owner decision) | `** TEST SUCCEEDED **`; 122 passed, 0 failed, 21 skipped; **0 Repetition nodes**; 143 test cases. |
| UITests `$PAD`, rerun (owner decision) | `** TEST SUCCEEDED **`; 125 passed, 0 failed, 18 skipped; 143 test cases; **4 Repetition nodes** from two other tests, each failed run 1 and passed retry 1 (note 3). The two audit tests that failed in the first run passed their first run here. |
| Strict no-cache SwiftLint | `Found 0 violations, 0 serious in 862 files` (SwiftLint 0.65.1, the pinned plugin binary, all tracked `*.swift` files; the bare repository root also picks up untracked worktrees and package checkouts, which are not project files). |
| `Scripts/visual` Python suite | 384 tests, OK. `snapshot_shards.py --check`: current. `test_preview.py` is part of it. |
| `Scripts/live-check` Python suite | 27 tests, OK. |
| Release simulator build | `** BUILD SUCCEEDED **` (`$TMPDIR/ehp-1917/release/DerivedData`, built with `CLANG_COVERAGE_MAPPING=NO LD_GENERATE_MAP_FILE=YES`). |
| `verify-release.py` | exit 0, `PASS: 0 finding(s)` with the app, build log, both app and extension link maps, a launch probe on `$PHONE` and a Debug control build (`$TMPDIR/ehp-1917/release/scan/release-isolation.json`). |

Notes:

1. The two FeatureTests Repetition nodes are one parameterized test,
   `CommentFilterTests.aKanaTermMatchesInFullOrHalfWidthWithItsDakuten(text:)`, whose argument list holds two inputs
   that print the same (`"ゲゴ語"` precomposed and with combining marks). Both ran once and passed; the FeatureTests plan
   has no retry setting, so this is a display artefact of the result bundle, not a retry.
2. The two first-run UITests Repetition nodes were real retries of a flaky first run (`UITests.xctestplan` retries on
   failure, up to 3 runs). Both tests tap Home's "Show All" and wait for the Front Page. Root cause, from the
   evidence kept with the run: the tap was delivered but the app saw it at about 1/3 of the intended point. In an
   instrumented phone failure the app received one touch at window point (125, 131) while "Show All" is centred at
   (374.7, 395), a factor of 3, the phone's display scale; the app received no `sectionTapped` action and no push.
   The synthesized event recorded in the original gate failure was correct (374.67, 395, window 420 x 912), so the
   misplacement is below both the test and the app (simulator or XCTest touch injection). Home was fully loaded and
   settled at the time (hierarchy and screen recording), the launch automation never pops the pushed path, and the
   "Show All" frame was stable in all 30 sampled iterations. Frequency: 3 failures in about 30 early tries of the
   single test, 0 in about 310 later iterations (including 60 with a second simulator booting and shutting down) and
   0 in the clean phone rerun; the Mac was shared with other agents (load average 70 to 127). No app, test or plan
   change was made, no retry helper added, no assertion weakened.
3. The iPad rerun's four Repetition nodes are two other tests:
   - `GalleryCardUITests.testFrontPageGridKeepsRatings()` failed its first run ("Front Page layout never became
     hittable", 30 s wait). The failure screenshot shows Home still on screen with "Show All" visible, so it is the
     same dropped "Show All" tap as note 2.
   - `ShareSheetUITests.testShareSheetHandoffLandsOnDetail()` failed its first run ("The activity view did not expose
     the EhPanda extension", 431 s). Verdict: simulator and slowness, not the app. In the failing run Safari's link
     menu was open and the tap on "Share..." closed it, but no activity view, popover or sheet was presented at all
     (screen recording and the failure hierarchy), so the extension list was never shown. The extension is embedded
     (`PlugIns/ShareExtension.appex`) and its activation rule (`NSExtensionActivationSupportsWebURLWithMaxCount` = 1)
     is the one the passing retry uses: on the same simulator a few minutes later the "EhPanda" share cell appeared
     and the hand-off reached Detail, and `testDetailOverflowDisabledActionsAndSharePresentation` passed in the same
     session. The time went to Safari never reporting idle: each action waits the full 60 s quiescence timeout (five
     times in the failing run, three in the retry), the first run also had the link preview to hide, and the menu
     stayed open about four minutes before the "Share..." tap, then about 125 s of failure triage. No crash or
     extension fault was found. Safari remembers "Hide preview", which is why the retry skipped it.
4. Acceptance: the plan's bar is 0 failures and 0 Repetition nodes. Owner decision: record as environmental and gate
   on a clean rerun. Owner decision: accept, with the retries noted. The phone rerun is clean; the iPad rerun has
   0 failures and 4 Repetition nodes, noted here. Under that accepted rule the local rows are green and
   `nyquist_compliant` is true. The hosted rows below stay deferred.

Deferred rows (not green, not red): 19-10-04, 19-12-01..03, 19-13-01..04 and 19-17-03 need the hosted runner and its
pushes (owner decision). Row 19-17-04 is answered: Required check: not required (owner decision), for now.

---

## Wave 0 Requirements

- [x] Each plan writes the test files it names before the code they test (TDD tasks); no framework install is
  needed: XCTest, Swift Testing and Python `unittest` are already used. Holds for the 15 executed plans. The files
  marked ❌ W0 in the map (`test_snapshot_publish.py`, `test_snapshot_precheck.py`, the manifest assertion,
  `19-12-CANDIDATE.md`, `19-13-APPROVAL.md`, `19-17-REGRESSION.md`, the 19-10 Task 4 proof greps) belong to the
  deferred rows and are written with them (owner decision).
- [x] `Scripts/visual/run-snapshot-local.sh` (19-02) exists before the scenario plans 19-05 to 19-08 run.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Runner-IP answer on GitHub's hosted Mac | VIS-19-01 | needs a push, which needs the owner's go-ahead (OQ-6) | 19-03 Task 3 |
| Hosted cost, worker count and billing | VIS-18-01 | needs a push and reading the run's billing (R-1) | 19-04 Task 3 |
| Retries and error handling on GitHub | VIS-18-01 | needs pushes with fault commits on a `ci/` branch | 19-10 Task 4 |
| Agent visual pre-check of every picture | VIS-18-01 | visual judgement on contact sheets | 19-13 Task 1 |
| The owner's one approval | VIS-18-01, CAP-17-03 | owner judgement (D-17) | 19-13 Task 2 |
| Runner choice for the live check | VIS-19-01 | owner decision after the probe (OQ-3) | 19-15 Task 1 |
| Required status check on `main` | VIS-18-01 | repository setting only the owner changes | 19-17 Task 4. Required check: not required (owner decision), for now. The check runs on every PR but is not required to merge into `main`. |
| Controlled regression, red then green, on the hosted gate | CAP-17-02 | needs two pushes to a `ci/` branch and a green hosted gate | 19-17 Task 3. Deferred (owner decision). |
| Hosted runs of 19-10 Task 4, 19-12, 19-13 | VIS-18-01, CAP-17-03 | need the hosted runner and pushes | Deferred (owner decision); see STATE.md Deferred Items. |
| First scheduled live-check run from `main` (hosted) or the timer's first unattended day (Mac) | VIS-19-01 | schedules run only from the default branch, after merge | 19-16 "Pending after merge" |
| Scheduled workflows disabled after 60 days without repository activity | VIS-19-01 | GitHub behaviour over time | README note; re-enable if disabled |
| Previous-results path of the live check | VIS-19-01 | the first run found no earlier artifacts | 19-16 "Pending after merge": the second and third scheduled runs log `2 previous run(s) found` (or 1) with no rejected files |
| The `live-check` label and the first real issue | VIS-19-01 | no page broke on the first run, so neither exists yet | 19-16 "Pending after merge": the first scheduled run with a `parser` page; check the issue title and body against the fixed templates |
| Real preview render of `DownloadsView+Subviews.swift` | CAP-17-06 | needs a running Xcode with the preview tools, which this run did not open | 19-17 Task 2: render the first preview in two locales and validate it with `validate-preview.py` |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references (the executed rows; the seven deferred rows keep their ❌ W0 files, see Wave 0 Requirements)
- [x] No watch-mode flags
- [x] Feedback latency < 360 s (a phone class in `en-large` is 132 to 146 pictures at about 1.5 s each, 19-05 to 19-07; Python suites under 60 s)
- [x] `nyquist_compliant: true` set in frontmatter (set by 19-17 Task 5 under the accepted rules: owner decision for the UITests first-run flakes and iPad retries for the deferred hosted rows for the required check)

**Approval:** approved 2026-11-11 for the executed rows. Seven rows stay ⏸ deferred (19-10-04, 19-12-01..03, 19-13-01..04,
19-17-03) and are not counted as green; they are owed before release day or before any baseline publication (STATE.md
Deferred Items).

## Validation Audit 2026-11-11

| Metric | Count |
|---|---|
| Gaps found | 7 (the deferred hosted and owner-approval rows) |
| Resolved | 0 |
| Escalated | 0 (all seven recorded as deferred, owner decision) |

## Validation Audit 2026-12-08

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
