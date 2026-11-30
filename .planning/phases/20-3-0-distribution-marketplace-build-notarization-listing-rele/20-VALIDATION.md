---
phase: "20"
slug: "3-0-distribution-marketplace-build-notarization-listing-rele"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: validated
nyquist_compliant: true
wave_0_complete: true
validated: "2026-11-30"
created: "2026-11-09"
---

# Phase 20 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: 20-RESEARCH.md "Validation
> Architecture". `nyquist_compliant` is set by plan 20-14 Task 2 once every automated row is green.
>
> Waves amended 2026-11-09 (CONTEXT D-23, product lead decision answering OQ-G): 20-07, 20-09 and 20-12 start in
> wave 1, so the phase runs in 8 waves; 20-08 is wave 5, 20-10 and 20-11 wave 6, 20-13 wave 7, 20-14 wave 8.
>
> Waves amended again 2026-11-09 (CONTEXT D-26, owner decision): the PAL submission comes after the Classic release,
> so 20-08 moves last (wave 8, after 20-10, 20-11 and 20-14). 20-10 and 20-11 are now wave 5, 20-13 wave 6 and
> 20-14 wave 7.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Python `unittest` (`actions-tool/tests`, `Scripts/visual`), Swift Testing (FeatureTests), `plutil -lint`, `actionlint` (`~/.local/bin/actionlint`), YAML through `ruby -ryaml -rjson` |
| **Config file** | `AppPackage/Tests/FeatureTests.xctestplan`, `.swiftlint.yml` |
| **Devices** | `EhPanda iPhone Air` (`$PHONE`) then `EhPanda iPad Pro 11-inch (M5)` (`$PAD`), resolved by name: `PHONE=$(xcrun simctl list devices \| grep "EhPanda iPhone Air (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)`; `PAD=$(xcrun simctl list devices \| grep "EhPanda iPad Pro 11-inch (M5) (" \| grep -Eo '[0-9A-F-]{36}' \| head -1)` |
| **Quick run command** | `cd actions-tool && python3 -m unittest discover -s tests -q` |
| **Full suite command** | actions-tool tests; touched `Scripts/visual` tests; FeatureTests on `$PHONE` then `$PAD`; `swiftlint lint --strict --no-cache --config .swiftlint.yml`; `actionlint .github/workflows/*.yml`; the Release isolation scan for both flavors (20-14) |
| **Lint** | SwiftLint strict → `Found 0 violations`; actionlint → no output |
| **Estimated runtime** | actions-tool < 10 s; one FeatureTests target 2 to 6 min; full FeatureTests ~26 min per device; each Release scan ~15 min |

---

## Sampling Rate

- **After every task commit:** the touched Python tests, or the touched Swift test target on `$PHONE`, and strict lint
  of the touched paths; actionlint for any workflow edit.
- **After every plan:** all actions-tool tests; for Swift plans, the plan's targets on `$PHONE` and `$PAD`.
- **Before `/gsd-verify-work`:** 20-14's gate.
- **Max feedback latency:** 10 s for actions-tool; 360 s for one Swift target.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 20-01-01 | 01 | 1 | DIST-18-01 | T-20-03 | each flavor's plist identity and stamp; unsigned stamping unchanged | build + plist | two unsigned archives, `plutil -extract`, `package-channel.sh` | ❌ W0 | ✅ green |
| 20-01-02 | 01 | 1 | DIST-18-01 | T-20-01 | marketplace scheme accepted, unknown rejected | unit | `-only-testing:AppToolsTests` | ✅ | ✅ green |
| 20-01-03 | 01 | 1 | DIST-18-01 | T-20-02 | manifest declares every required-reason use found | unit + build | `plutil -lint`; `test_privacy_manifest.py`; bundle membership | ❌ W0 | ✅ green |
| 20-02-01 | 02 | 1 | REL-18-01 | T-20-04, T-20-06 | build-number check before tests; URLs and history steps kept; no tag operations | workflow | `test_workflows.py`; actionlint | ❌ W0 | ✅ green |
| 20-02-02 | 02 | 1 | REL-18-01 | T-20-04 | build above every published build | script | `check-build-number.sh` against `FETCH_HEAD` sources | ✅ | ✅ green |
| 20-02-03 | 02 | 1 | REL-18-01 | T-20-05 | repository only after the owner's OK | checkpoint | `curl` of seven URLs; owner msg in record | — | ✅ green |
| 20-03-01 | 03 | 2 | DIST-18-02 | T-20-07, T-20-09 | PAL entry shape; Classic/SideStore/beta byte-identical | unit (golden) | `test_altstore_add_version.py` | ✅ | ✅ green |
| 20-03-02 | 03 | 2 | DIST-18-02 | T-20-08 | template + PAL checks; never zero versions | unit | `test_source_templates.py`; `jq -e` on template | ✅ | ✅ green |
| 20-04-01 | 04 | 3 | DIST-18-03 | T-20-10, T-20-11 | JWT valid; sequence; endpoint allow-list; no secret in logs | unit (fake server) | `test_asc.py` | ❌ W0 | ✅ green |
| 20-04-02 | 04 | 3 | DIST-18-03 | T-20-12 | per-target profiles without automatic signing | build settings | `marketplace-signing.sh xcconfig-only` + `-showBuildSettings` | ❌ W0 | ✅ green |
| 20-04-03 | 04 | 3 | DIST-18-03 | T-20-13 | dispatch-only, protected environment, ordered steps | workflow | `test_workflows.py`; actionlint | ❌ W0 | ✅ green |
| 20-05-01 | 05 | 4 | DIST-18-03, DIST-18-02 | T-20-14, T-20-15, T-20-16 | ADP bytes unchanged; release must exist; retry on push | unit (fakes) | `test_pal_publish.py` | ❌ W0 | ✅ green |
| 20-05-02 | 05 | 4 | DIST-18-03 | — | publish job separate; dry run by default | workflow | `test_workflows.py`; actionlint | ❌ W0 | ✅ green |
| 20-06-01 | 06 | 4 | DIST-18-03 | T-20-17, T-20-19 | records created by the collaborator; bundle IDs confirmed | checkpoint | `grep` of `20-06-ACCOUNT.md` | — | ✅ green |
| 20-06-02 | 06 | 4 | DIST-18-03, DIST-18-02 | T-20-17 | agreements, marketplace, privacy answers, `developerName` | checkpoint | `grep` per item; actions-tool tests | — | ✅ green |
| 20-06-03 | 06 | 4 | DIST-18-03 | T-20-18 | protected environment; secret names only | checkpoint | `gh api` environment and secret names | — | ✅ green |
| 20-07-01 | 07 | 1 | DIST-18-02 | T-20-21 | no "Apple-approved" wording | unit | `test_no_apple_approved.py` | ❌ W0 | ✅ green |
| 20-07-02 | 07 | 1 | UGC-18-01, DIST-18-02 | T-20-20 | four website URLs live | checkpoint | `grep` of `20-07-WEBSITE.md` status lines | — | ✅ green |
| 20-08-01 | 08 | 8 | DIST-18-03 | T-20-23 | OQ-A, OQ-B as D-26 settles them | checkpoint (decision) | — | — | ✅ green |
| 20-08-02 | 08 | 8 | DIST-18-03 | — | 20-10's set recorded (OQ-A: A1, D-26) | script | `sips` sizes; decision line | — | ✅ green |
| 20-08-03 | 08 | 8 | DIST-18-03 | T-20-22 | owner OK per dispatch; D-21 answered; verdict | checkpoint | `grep` of `20-08-SUBMISSION.md` (D-21 no longer asked, owner decision 2026-11-25) | — | ✅ green |
| 20-08-04 | 08 | 8 | DIST-18-03 | T-20-24 | dry-run publish; real ADP layout | checkpoint | `grep`; actions-tool tests | — | ✅ green |
| 20-09-01 | 09 | 1 | DEV-18-01 | T-20-26 | ten Release cold launches on iPad | checkpoint (device) | `grep` launch rows | — | ✅ green |
| 20-09-02 | 09 | 1 | DEV-18-01 | T-20-25 | SC2 procedure on iPhone | checkpoint (device) | `grep` outcome lines | — | ✅ green |
| 20-10-01 | 10 | 5 | MKT-18-01 | — | owner's screens, decoration, wording | checkpoint (decision) | — | — | ✅ green |
| 20-10-02 | 10 | 5 | MKT-18-01, CAP-17-05 | T-20-27 | store renders tied to approved references; delivery check | unit + render | `test_store_screenshots.py`; `store_screenshots.py check` | ❌ W0 | ➖ superseded |
| 20-10-03 | 10 | 5 | MKT-18-01, DIST-18-02 | T-20-28 | approved, pushed, listed, uploaded | checkpoint | `curl` URLs; actions-tool tests with assets | — | ➖ superseded |
| 20-11-01 | 11 | 5 | REL-18-01 | — | OQ-F decided | checkpoint (decision) | — | — | ✅ green |
| 20-11-02 | 11 | 5 | REL-18-01 | T-20-29, T-20-30 | release requires the gate's `success` on its commit (superseded: gate off for 3.0, owner decision; `test_workflows.py` asserts it is off) | unit (fake gh) + workflow | `test_require_snapshot_gate.py`; `test_workflows.py`; actionlint | ❌ W0 | ➖ superseded |
| 20-11-03 | 11 | 5 | REL-18-01 | — | live read of real verdicts | script | `grep` results | — | ⏸ deferred (owner decision) |
| 20-12-01 | 12 | 1 | ANALYTICS-02 | T-20-31 | rules check per proposed signal; no code | document | `grep` flows; no AppPackage diff | — | ✅ green |
| 20-12-02 | 12 | 1 | ANALYTICS-02 | T-20-31 | sign-off before code | checkpoint (decision) | — | — | ✅ green |
| 20-13-01 | 13 | 6 | ANALYTICS-02 | T-20-32, T-20-33 | type-closed, level-gated, no content | unit | `-only-testing:AnalyticsClientTests` | ✅ | ✅ green |
| 20-13-02 | 13 | 6 | ANALYTICS-02 | T-20-33 | sent from approved actions only | unit (TestStore) | AppFeatureTests, SettingFeatureTests, DetailFeatureTests | ✅ | ✅ green |
| 20-13-03 | 13 | 6 | ANALYTICS-02 | — | README in six languages; full suite | script + suite | `18-copy-check.py --readmes`; FeatureTests both devices | ✅ | ✅ green |
| 20-14-01 | 14 | 7 | DIST-18-01 | T-20-34 | 0 findings, both flavors | scan | `verify-release.py` → `release-isolation.json` | ✅ | ✅ green |
| 20-14-02 | 14 | 7 | all | — | phase gate | suite | Full suite command | ✅ | ✅ green |
| 20-15-01 | 15 | 1 | REL-18-01 | T-20-36, T-20-37 | beta tag per commit; release tag refused on another commit; read-only lookups (D-27) | unit (fake git) | `test_release_tag.py`; shellcheck | ✅ | ✅ green |
| 20-15-02 | 15 | 1 | REL-18-01 | T-20-37 | each beta under `x.y.z-beta.<n>` on `github.sha`, checked after the release (D-27) | workflow | `test_workflows.py`; actionlint | ✅ | ✅ green |
| 20-15-03 | 15 | 1 | REL-18-01 | T-20-35, T-20-36 | release tag once on `github.sha`; no tag move; no exception in the tag tests (D-27) | workflow | `test_workflows.py`, `test_release_tag.py`; actionlint; full actions-tool suite once | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky · ➖ superseded · ⏸ deferred*

Evidence at the 20-14 gate (see `20-14-RELEASE-SCAN.md`): `actions-tool` 201 tests, `Scripts/visual` 384 tests, FeatureTests
on `$PHONE` and `$PAD` 2034 tests each with 0 failed, strict lint 0 violations on 867 tracked Swift files, actionlint clean
on 10 workflows, and `verify-release.py` 0 findings for the default and the marketplace flavor. Rows of 20-01 to 20-05,
20-09, 20-11 (Tasks 1 and 2), 20-12 and 20-13 are green from their own summaries and that gate.

Rows closed after the gate (validate-phase, 2026-11-30):

- **20-06-01 to 20-06-03** are green from `20-06-ACCOUNT.md`: the account records (Helm reads, 2026-11-25), the App
  Privacy answers matching the manifest (owner's screenshot, 2026-11-29) and the `app-marketplace` environment with its
  required reviewer and seven secret names (`gh api`, 2026-11-28).
- **20-07-02** is green from `20-07-WEBSITE.md`: every URL checked live on 2026-11-25, all pass.
- **20-08-01 to 20-08-04** are green from `20-08-SUBMISSION.md`: OQ-A and OQ-B settled by D-26, Apple's acceptance of
  3.0.0 (163), the real ADP layout with the `--dry-run` publish rebuilding `main`'s `AltStorePAL.json` byte for byte,
  and the first CI upload (run 45583656180). D-21 is no longer asked (owner decision, 2026-11-25).
- **20-10-03** is superseded: the upload and the PAL copy approval moved to 20-08, and D-25 was dropped (owner
  decision, 2026-11-25: the PAL listing keeps the Classic copy and screenshots).

Accepted as not green by owner decision: **20-10-02** (superseded; `store_screenshots.py` was never written) and
**20-11-03** (deferred; the release workflows do not read the gate for 3.0).

Evidence after the code review fixes (2026-11-30): `actions-tool` 420 tests OK; FeatureTests 3834 passed, 0 failed, on
`EhPanda iPhone Air (gate)`; build with 0 warnings; actionlint clean on `deploy.yml`, `marketplace-upload.yml` and
`publish-pal.yml` (the three info notes it prints for `snapshot-gate.yml` and `snapshot-measure.yml` are in Phase 19
files that Phase 20 does not touch).

---

## Wave 0 Requirements

- [x] `actions-tool/tests/test_privacy_manifest.py` (20-01)
- [x] `actions-tool/tests/test_workflows.py` (20-02; extended by 20-04, 20-05, 20-11)
- [x] `actions-tool/tests/test_asc.py` (20-04)
- [x] `actions-tool/tests/test_pal_publish.py` and `fixtures/adp/` (20-05)
- [x] `actions-tool/tests/test_no_apple_approved.py` (20-07)
- [x] `Scripts/visual/test_store_screenshots.py` (20-10): superseded, never written (20-10 deviation 1)
- [x] `actions-tool/tests/test_require_snapshot_gate.py` (20-11)

Each is written first in its own task (TDD), so no separate Wave 0 plan is needed.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Apple-account records, agreements, marketplace, secrets | DIST-18-03 | collaborator's account; D-07 | 20-06 checkpoints |
| First notarization submission and verdict; D-21 key test | DIST-18-03 | live Apple review | 20-08 Task 3 |
| AltStore processing and the real ADP layout | DIST-18-03 | live AltStore service | 20-08 Task 4 |
| Website URLs | UGC-18-01 | Webmaster's website | 20-07 Task 2 |
| iPad stall, iPhone background downloads | DEV-18-01 | owner hardware; system UI | 20-09 |
| Store screenshot approval | MKT-18-01, CAP-17-05 | owner's judgement | 20-10 Task 3 |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or a checkpoint record check
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 360 s
- [x] `nyquist_compliant: true` set in frontmatter (2026-11-30)

**Approval:** validated 2026-11-30. Every row is green, or superseded or deferred by owner decision (20-10-02, 20-10-03, 20-11-03).

## Validation Audit 2026-11-29

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 9 |
| Escalated | 0 |

Evidence at verification (2026-11-30, `develop` `de96f4e4a`): `actions-tool` 475 tests OK, `Scripts/visual` OK, `actionlint` clean on the four release and publish workflows, `shellcheck` clean on `release-tag.sh`, strict lint 0 violations on 1009 tracked Swift files. This closes the 20-15 rows.
