---
phase: "19"
slug: visual-regression-marketing-export
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
open_total: 0
below_threshold_open: 0
accepted: 2
# accepted_deferred: none since 2026-12-02 (plan 19-46). T-19-25, T-19-26 and T-19-27 were accepted by the owner on
# the condition "closed before any baseline publication"; D-29 and D-30 (owner decision 2026-11-30) dropped the
# baseline and its publishing, so they are closed as not applicable: no baseline or picture was ever published.
accepted_deferred: 0
asvs_level: 1
block_on: high
created: "2026-11-11"
audited_head: a3c383daf
closed_at: "2026-11-11"
updated: "2026-12-08"
---

# Phase 19 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.
> Audited at `feature/gsd-phase-19` HEAD `a3c383daf`, including the review fixes `5f7f41648..a3c383daf` and `943e63971`.
> Config: `security_enforcement` true, ASVS level 1 (a mitigation counts when it is present in the cited file), block on high.
> Read-only audit: no code was changed. Local checks run: `Scripts/live-check` 27 tests OK, `Scripts/visual` 384 tests OK
> (includes `test_snapshot_gate.py`, `test_snapshot_fetch.py`, `test_run_shard.py`, `test_snapshot_aggregate.py`),
> grep of every workflow for `pull_request_target`, `secrets.`, and `${{ }}` inside `run:`. No xcodebuild, no hosted run.

**Verdict: SECURED, no accepted-deferred threats (amended 2026-12-02).** The audit of `a3c383daf` (2026-11-11) closed 37
of 40 threats and left three (T-19-25, T-19-26, T-19-27) accepted-deferred by the owner, carried with the deferred
19-12/19-13 screenshot publishing. D-29 and D-30 (owner decision 2026-11-30) dropped the stored-baseline gate and the
publishing, so those three are closed as not applicable (no baseline or picture was ever published), the seven threats
of the gate itself are retired with its deletion, and the 21 threats of plans 19-32 to 19-46 are registered (T-19-89
and T-19-90 follow with 19-47). Everything that runs on hosted runners and everything that handles tokens or secrets
stays closed. The 2026-12-02 amendment is not a new audit: it rests on the plans' evidence and the local phase gate
of 19-46 (`19-VALIDATION.md`), and the audited head below is still the 2026-11-11 one.

*Update (2026-11-22): T-19-24 closed with its evidence (owner decision): the publisher never pushes by itself and the
public snapshot repository was created after the owner's go-ahead with one README-only commit. UF-3 resolved: the proof
branch was deleted on 2026-11-12. The 19-13 pre-check (T-19-26's machine check and agent view) has run on the
candidate sets but its findings are not all decided, and no picture has been pushed.*

*Update (2026-12-02, plan 19-46): T-19-25, T-19-26 and T-19-27 closed as not applicable (D-29, owner decision
2026-11-30: no baseline or picture was published; the publishing scripts were deleted in `263ddeef9`). T-19-04,
T-19-17, T-19-19, T-19-20, T-19-21, T-19-22 and T-19-28 retired with the gate (D-30; `f90e0d136`, `263ddeef9`,
`4a06a4532`, `6b5a478e4`). T-19-23's evidence moved to the nightly. T-19-68 to T-19-88 registered; `accepted_deferred`
is 0. The older text below is kept as history.*

*Close-out (2026-11-11): the owner's acceptance was recorded and the frontmatter counts and sign-off were
updated. No code was changed and no check was re-run; the audit evidence above is the audit of `a3c383daf`.*

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| PR code → hosted runner (`snapshot-gate.yml`) | public PRs run untrusted code on `xcode-27` | no secrets; `contents: read` token only |
| deploy / deploy-beta → gate | release builds need a green `aggregate` | verdict (job result), release secrets stay in `Deploy` only |
| live site → public logs, artifacts, issues | page content must never reach the public repository | enums, HTTP status, fixed sentences (`results.json`) |
| issues token → run step | `issues: write` is used by the reporter only | `GH_TOKEN` (job token) |
| snapshot repository → verdict | fetched pictures must be the approved ones | pictures, SHA-256 fingerprints |
| fixtures → public baseline | every picture is published | synthetic pictures |
| test bundle → Release product | capture and snapshot code must not ship | binary, resources |
| results files → gate verdict | missing or malformed file must never read as a pass | `results.jsonl`, `shard.json` |
| proof commits → phase branch | fault switches and the token change must not land | commits |
| owner's sign-in → GitHub | pushes, repo creation, install | owner consent |

Since 2026-12-02 (D-30) the rows that name the gate, the snapshot repository and the shard results describe surfaces
that no longer exist; they are history.

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation / evidence | Status |
|-----------|----------|-----------|----------|-------------|-----------------------|--------|
| T-19-01 | Tampering | compare run overwriting references | high | mitigate | `HostedWindowCapture.swift:436` ("`reference` is never touched"); `HostedWindowCaptureTests.swift:148` `testComparePassLeavesTheReferenceDirectoryUnchanged` | closed |
| T-19-02 | Elevation of privilege | `VisualSnapshotSupport` / SnapshotTesting in Release | medium | mitigate | `AppPackage/Package.swift:1146-1151` (only dependency is SnapshotTesting); linked only by the `VisualSnapshotTests` target (`EhPanda.xcodeproj/project.pbxproj:152,265-266`); `Scripts/visual/verify-release.py` `FORBIDDEN_CONTENT`/`FORBIDDEN_LINKAGE`; 19-17-SUMMARY gate: Release build, PASS, 0 findings (recorded result, not re-run here) | closed |
| T-19-SC | Tampering | package installs | low | accept | no new dependency; `Package.swift:36` `swift-snapshot-testing` `exact: "1.19.6"` | closed (accepted, see log) |
| T-19-03 | Repudiation | not-applicable rules | medium | mitigate | `snapshot_matrix.py:106-107` rejects a rule without a reason; totals list them; README lists current totals | closed |
| T-19-04 | Tampering | shard plan drift | low | mitigate | (history, 2026-11-11) `snapshot-gate.yml:72-73` runs `snapshot_shards.py --check`; test run printed "is stale" path for the negative case | retired: the control and the surface were removed with the gate (D-30), `f90e0d136` (19-39, workflow) and `6b5a478e4` (19-41, `snapshot_shards.py`) |
| T-19-05 | Information disclosure | probe output and logs | high | mitigate | `runner-probe.yml:50-61` full log kept on the runner, only counts and `: error:` lines without URLs printed; `:69-76` uploads `probe.json` only (no `.xcresult`); `ProbeReportTests.swift:34` title-like body test; `PageObservation.swift:4-8` records status and `cf-mitigated` only | closed |
| T-19-06 | Elevation of privilege | network guard removed elsewhere | high | mitigate | `Scripts/live-check/test_network_guard.py` (both directions; 6 tests OK); `Package.swift:225-226` | closed |
| T-19-07 | Denial of service (site) | probe traffic | low | mitigate | `RunnerProbeTests.swift:21,23` two 5 s sleeps between three GETs; one run on a `ci/runner-probe` push | closed |
| T-19-08 | Repudiation | probe push without consent | medium | mitigate | 19-03-SUMMARY: owner decision authorised the push and deletion | closed |
| T-19-09 | Denial of service (cost) | billed runner | medium | mitigate | 19-04-SUMMARY R-1: `billable: {}` in every run, runner group GitHub Actions, label `xcode-27` | closed |
| T-19-10 | Repudiation | measure push without consent | medium | mitigate | 19-04-SUMMARY: owner decision | closed |
| T-19-11 | Information disclosure | real content in a picture (19-05) | high | mitigate | factories use `PublicVisualFixtures` / `FixtureArtwork` only (`Sources/VisualSnapshotSupport/PublicVisualFixtures.swift`, `Tests/VisualSnapshotTests/FixtureArtwork.swift`); `.invalid` and synthetic URLs in `ScenarioCatalog+*.swift`. The second layer (agent pre-check, 19-13) is tracked under T-19-26 | closed |
| T-19-12 | Tampering | capture-only app code | medium | mitigate | no `#if` capture branch or test-only launch key added to `AppPackage/Sources/*Feature` by this phase (diff of added lines checked; the existing `#if DEBUG` hits in `AppFeature/UITestSupport` pre-date it and are excluded from Release by `verify-release.py`) | closed |
| T-19-13 | Information disclosure | real content / search words in a picture (19-06) | high | mitigate | same synthetic-fixture control as T-19-11; second layer under T-19-26 | closed |
| T-19-14 | Information disclosure | member names, comment text (19-07) | high | mitigate | synthetic comment fixtures (`GalleryFixtures.swift`, `ScenarioCatalog+Gallery.swift`); second layer under T-19-26 | closed |
| T-19-15 | Tampering (site) | report sent from a scenario | medium | mitigate | `ScenarioCatalog+Gallery.swift:199` stubs `reportFormClient.send`; test targets link the network guard (`Package.swift:225`); no live URL | closed |
| T-19-16 | Information disclosure | account details in Account/Login pictures | high | mitigate | `SettingsFixtures.swift`, `ScenarioCatalog+Settings.swift`; UI test uses `fixture-member` / `fixture-session` values only (`EhPandaUITests/NativeVisualPolicyUITests.swift:331-332`); second layer under T-19-26 | closed |
| T-19-17 | Tampering | gate verdict | high | mitigate | (history, 2026-11-11) `snapshot_aggregate.py:108-112,152-155` missing shard or coordinate → `runner-lost` / `missing-result`; `:67-69` malformed line; `:133-137` duplicate; `snapshot-gate.yml:488-491,541-544` fail when checks/build failed, aggregate status empty or non-zero, or native policy not `success`; `test_snapshot_aggregate.py` | retired: the control and the surface were removed with the gate (D-30), `f90e0d136` (19-39, workflow) and `4a06a4532` (19-41, `snapshot_aggregate.py`) |
| T-19-18 | Information disclosure | report loading remote assets | low | mitigate | `test_snapshot_report.py:70-82` (no `src`/`href`/`https?://`); `snapshot_report.py` escapes every artifact-derived string (`html.escape`, lines 116-187) | closed |
| T-19-19 | Elevation of privilege | PR workflows | high | mitigate | (history, 2026-11-11) `snapshot-gate.yml:28` `pull_request`, no `pull_request_target` anywhere in `.github/workflows`; `:44` `permissions: {}` then `contents: read` per job; no `secrets.` in the gate; `deploy.yml:32-33` / `deploy-beta.yml:35-36` call it with `contents: read`, no `secrets: inherit`; `test_snapshot_gate.py:226` `test_every_job_has_minimal_explicit_permissions` | retired: the control and the surface were removed with the gate (D-30), `f90e0d136` (19-39); the only workflow left with a `pull_request` trigger is `release-notes.yml`, which reads release notes only (19-46 gate) |
| T-19-20 | Tampering | baseline swapped in the snapshot repository | high | mitigate | (history, 2026-11-11) `snapshot_fetch.py:107-118` pinned 40-char commit, count check; `:76-98` every file hashed, missing / extra / differing → `Mismatch`; `:66-73` HEAD must equal the pinned commit; `run-shard.sh:139-143` exit 3/4 → `baseline-mismatch`, never a pass; `test_snapshot_fetch.py` | retired: the control and the surface were removed with the gate (D-30), `263ddeef9` (19-40, `snapshot_fetch.py` and its test) |
| T-19-21 | Denial of service | gate holding all 5 macOS slots | medium | accept | (history, 2026-11-11) `Scripts/visual/README.md:107-112` records it (Pitfall 9); `snapshot-gate.yml:47-52` cancels superseded PR runs | retired: the control and the surface were removed with the gate (D-30), `f90e0d136` (19-39); no workflow holds the macOS slots for hours on a pull request any more |
| T-19-22 | Tampering | fault injection reaching main | medium | mitigate | (history, 2026-11-11) no commit on HEAD sets `EHPANDA_SNAPSHOT_FAULT` in `.github` (`git log -G` on HEAD empty; only on `ci/snapshot-gate`, commits `3140c6665`..`a100173b5`); the switch is env-only in `run-shard.sh:38-41,88` and no workflow sets it | retired: the control and the surface were removed with the gate (D-30), `263ddeef9` (19-40, `run-shard.sh`, where the switch was read) |
| T-19-23 | Tampering | simulator text size left at AX5 | low | mitigate | `ui-tests.yml:127` creates its simulators through `Scripts/visual/hosted-simulator.sh create`, and `:159-160` re-applies `hosted-simulator.sh settings` before a retry; `NativeVisualPolicyUITests.swift:44,77,209,235` `LiveTextSize.reset()` stays in the policy tests (the nightly, not the deleted gate, runs them; 19-35, 19-46) | closed (evidence moved to the nightly, 2026-12-02) |
| T-19-24 | Repudiation | public repository created without consent | high | mitigate | `Scripts/visual/snapshot_publish.py` never pushes by itself (`test_snapshot_publish.py:152-168`, 15 tests OK on 2026-11-22). `EhPanda-Team/ehpanda-snapshot` was created public after the owner's go-ahead, recorded in `19-12-CANDIDATE.md` (owner decision), by the owner's own account, with one signed README-only commit `14a6b03` (GitHub: verified, 1 commit, README equal to `Scripts/visual/snapshot-repo-README.md`). Closed 2026-11-22 (owner decision) | closed |
| T-19-25 | Information disclosure | personal data in the public repository | medium | n/a (was: mitigate, deferred) | (history, 2026-11-11) **Not implemented**: the snapshot repository README and the 19-13 pre-check before any push do not exist yet (19-12/19-13 deferred). Phase 19's own `Scripts/visual/README.md` and tests carry no name, home path or address (grep) | closed: not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9` (19-40) |
| T-19-26 | Information disclosure | real content in a public picture | high | n/a (was: mitigate, deferred) | (history, 2026-11-11) **Not implemented**: `test_snapshot_precheck.py`, the machine real-content check and the agent view of every picture (19-13 Task 1) are deferred (owner decision). Primary control (synthetic fixtures only) is verified under T-19-11/13/14/16 | closed: not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9` (19-40) |
| T-19-27 | Repudiation | inferred approval | high | n/a (was: mitigate, deferred) | (history, 2026-11-11) **Not implemented**: the 19-13 decision checkpoint recording the exact owner message has not run; no approval has been given or inferred, no `fingerprints.json` exists | closed: not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9` (19-40) |
| T-19-28 | Tampering | baseline altered after approval | high | mitigate | (history, 2026-11-11) control present and fail-closed: `snapshot_fetch.py` verifies every shard's slices against the pinned fingerprints; with no `fingerprints.json` every compare fails (`snapshot-gate.yml:98-102`, `run-shard.sh:142`). The file itself is committed at approval (19-13) | retired: the control and the surface were removed with the gate (D-30), `263ddeef9` (19-40, `snapshot_fetch.py`) and `f90e0d136` (19-39, workflow) |
| T-19-29 | Information disclosure | results and messages (live check) | high | mitigate | `DailyLiveCheckTests.swift:4-6,14` no page-derived assertion text; `LiveCheckResults.swift` enum-only schema (key set tested in `LiveCheckOfflineTests.swift:60-66`); `live-check.yml:48-55` uploads `results.json` only; `run-live-check.sh:143-144` keeps only the final `** TEST/BUILD ... **` line and deletes the log | closed |
| T-19-30 | Tampering (site) | state-changing request | high | mitigate | `PageObservation.swift:96-120` `GetOnlyURLProtocol` refuses non-GET; `LiveCheckOfflineTests.swift:119-125` asserts only `GET` and zero refusals; `test_request_allowlist.py` (Python reference, 5 tests OK) | closed |
| T-19-31 | Denial of service (site) | request volume | low | mitigate | `LiveCheckRunner.swift` 5 s `pause` between pages, one run a day (`live-check.yml:12` cron, `concurrency: live-check`); app's own retry policy (see IN-07 note below) | closed |
| T-19-32 | Information disclosure | issue text | high | mitigate | `report_issues.py:139-187` strict schema validation before any `gh` call (exact key sets, enums, size cap `:65`, duplicate keys, non-finite numbers); `:73-113` constant templates; `:181-186` values rebuilt from the vocabulary; `test_report_issues.py:217` content-like strings rejected before any gh call, with `fake-gh` | closed |
| T-19-33 | Spoofing | false "parser broken" during a block | medium | mitigate | `report_issues.py:258` only `classification == 'parser'` opens a parser issue; `:273-285` `unreachable` opens "cannot reach" only after `CANNOT_REACH_RUNS = 3`; `:176-177` an `unreachable` result cannot carry an expectation | closed |
| T-19-34 | Elevation of privilege | workflow token | low | mitigate | `live-check.yml:16-21` exactly `contents: read`, `issues: write`, `actions: read`; review fix `76b971cf8`: `:33` `persist-credentials: false`, `:46` `GH_TOKEN` only on the run step, `run-live-check.sh:134` `env -u GH_TOKEN -u GITHUB_TOKEN xcodebuild`, `:70-73` local mode unsets tokens | closed |
| T-19-35 | Information disclosure | first public log | high | mitigate | `19-16-DEPLOY.md:62-77` content check recorded, "log checked: no content"; owner decision | closed |
| T-19-36 | Repudiation | install without consent | medium | mitigate | `19-16-DEPLOY.md:11` owner decision; branch deleted `:88` | closed |
| T-19-37 | Elevation of privilege | SnapshotTesting / fixtures in Release | high | mitigate | `verify-release.py` (forbidden content, payload, linkage, probe launch environment); 19-17-SUMMARY gate: Release build + `verify-release.py` PASS, 0 findings. Recorded result; re-run before any release build | closed |
| T-19-38 | Tampering | regression commit landing | medium | mitigate | 19-17 Task 3 deferred, so no regression commit exists; none on HEAD. The `ci/snapshot-gate` proof branch is the only place with proof commits | closed |
| T-19-39 | Information disclosure | README with personal details | low | mitigate | grep of `Scripts/**`, `.github/**`, `AppPackage/Tests/{VisualSnapshotTests,LiveCheckTests}` for home paths, `/Users/<name>`, LAN addresses, tokens: no hit except a CI runner path inside a test fixture (`test_snapshot_infra.py:30`, not personal) | closed |
| T-19-68 | Tampering | `snapshot_results.recorded_lines` reading a malformed or hand-edited `results.jsonl` | low | mitigate | `Scripts/visual/snapshot_results.py:13` `ResultsError` names the file and the line (`test_snapshot_results.py:45`); `snapshot_variation.py:76` `VariationError` for a key recorded with two digests; no tool writes into the repository (19-32, `da8390298`) | closed |
| T-19-69 | Tampering | `check_catalogs.py` silenced by an exemption for a broken key | medium | mitigate | `Scripts/catalog/check_catalogs.py` has no exemption table (rule-level exemption from AGENTS.md only); `test_check_catalogs.py` runs the real repository and fails on any new violation; a root without a catalog exits 2 (`:162`); 19-33 (`467396beb`, `44d08052a`) | closed |
| T-19-70 | Tampering | catalog picks that change from run to run | medium | mitigate | `AppPackage/Tests/CatalogTextTests/CatalogTextTests.swift:186` `measuringTwiceGivesIdenticalHundredthPointValues`; picks in `AppPackage/Sources/CatalogTextSupport/CatalogTextPicks.swift` (0.01 pt rounding, shipped-order tie-break); 19-34 (`b809a61bd`) | closed |
| T-19-71 | Information disclosure | `CatalogTextSupport` linked into the Release app | medium | mitigate | `Scripts/visual/verify-release.py:63` names `CatalogTextSupport` in `FORBIDDEN_LINKAGE`; `test_release.py:165` fails a link map that lists it; linked only by `HostedViewTests` (`EhPanda.xcodeproj/project.pbxproj`); Release scan PASS, 0 findings (19-46 gate) | closed |
| T-19-72 | Repudiation | a policy test silently left out of the iPad leg | medium | mitigate | `Scripts/ui-tests` tests compare the class methods with the plan (22 tests OK); `ui-tests.yml:101` `report.py --expect UITests-iPad.xctestplan` fails the job on a selected test that did not run; 19-35 (`01640658e`); the 19-46 hosted run listed all 10 policy tests (8 passed, 2 failed, none missing) | closed |
| T-19-73 | Repudiation | records that promise a baseline or a gate after D-29 | low | mitigate | V-16 grep over `ROADMAP.md`, `REQUIREMENTS.md` and `20-CONTEXT.md` shows only dated history; 19-36 (`a0574c104`, `209fb5fbf`, `c06aa785a`); old text kept with dated notes; `20-11-GATE.md` banner updated by 19-46 | closed |
| T-19-74 | Information disclosure | `CatalogTextSupport` (reads repository paths by `#filePath`) shipped in Release | high | mitigate | linked only to `HostedViewTests`; `verify-release.py:63` and `test_release.py:165`; Release build and scan of the 19-46 gate: `PASS: 0 finding(s)`, the Release app alive under the probe, the Debug control ended; 19-37 (`305a5a763`) | closed |
| T-19-75 | Tampering | report HTML injection through a key or reason | low | mitigate | `Scripts/visual/snapshot_report.py:73` `html.escape` on every text; `test_snapshot_report.py:204` escapes `<`, `&` and quotes in a key; 19-38 (`126cd9f59`) | closed |
| T-19-76 | Information disclosure | report loading remote assets or pointing outside its directory | low | mitigate | `test_snapshot_report.py:184-187` no remote `src` or `href`, no `url(`; pictures copied under `img/` and referenced relatively; 19-38 (`126cd9f59`) | closed |
| T-19-77 | Denial of service | weekly dependency job dispatching a deleted workflow | low | mitigate | `dependencies.yml` has no dispatch step, deleted in the same commit as the workflow, `f90e0d136` (19-39); the V-1 search prints nothing | closed |
| T-19-78 | Elevation of privilege | `actions: write` left on the dependency job | medium | mitigate | `actions: write` and its comment removed from `dependencies.yml` in `f90e0d136` (19-39); `actions-tool/tests` (269 OK) keep new permissions and actions visible | closed |
| T-19-79 | Tampering | a kept tool depending on a deleted script | low | mitigate | search before each deletion (19-40 summary; `263ddeef9`, `6ade76045`); `Scripts/visual` 473 tests OK afterwards (19-46 gate) | closed |
| T-19-80 | Denial of service | Lint script tests broken by a dangling import | low | mitigate | deletion in import order (19-41: `4a06a4532`, `6b5a478e4`); all six script directories pass (19-46 gate); the hosted Lint run of 19-46 failed in `Scripts/visual` on the probe tests of 19-44, not on an import (see 19-VALIDATION.md) | closed |
| T-19-81 | Elevation of privilege | serial capture default kept or added on an approval that ended with the gate | high | mitigate | `19-CONTEXT.md` OQ-7 resolved (owner decision `serial`, 2026-11-30), committed alone in `9c14ca050` before the serialization of `a25eb8579`; `test_run_snapshot_local.py` asserts the placement of the approval above the line | closed |
| T-19-82 | Tampering | an advisory run writing into tracked files or the main checkout | medium | mitigate | `Scripts/visual/snapshot_advisory.py:28` `--out` must lie inside `.capture/` (tested in `test_snapshot_advisory.py`); trees are `git archive` exports; 19-43 (`b00c6d4b2`, `a28730aca`) | closed |
| T-19-83 | Information disclosure | advisory pictures uploaded or committed | low | mitigate | no upload or push step in `snapshot_advisory.py` or any workflow (V-1 search clean); `19-43-ADVISORY-RUN.md` links a local relative path; the pictures are synthetic fixtures | closed |
| T-19-84 | Repudiation | an agent recording the language decision as the owner's | medium | mitigate | `19-44-ACCEPTANCE-REHEARSAL.md:77` "Owner review" holds the owner's answer verbatim with its date; 19-44 (`4b4543d3a`) | closed |
| T-19-85 | Information disclosure | acceptance pictures kept or uploaded | low | mitigate | 19-44: the run directories were deleted after the decision and checked absent (`4b4543d3a`); no upload step; synthetic fixtures; the `real-content` check ran and flagged nothing | closed |
| T-19-86 | Repudiation | a UI change shipped without the advisory run D-36 requires | low | mitigate | `AGENTS.md:86` "Visual review of UI changes"; `Scripts/visual/README.md` "Advisory report" section; 19-45 (`4c6713043`); `19-VALIDATION.md` links `19-43-ADVISORY-RUN.md` | closed |
| T-19-87 | Elevation of privilege | a push to GitHub without the owner's go-ahead | high | mitigate | 19-46 Task 2 blocking checkpoint: the owner answered "Push and run it" (2026-12-02); one push of HEAD `eb4ad29f0` to `ci/ui-tests` and one deletion of that branch, nothing else pushed; `git ls-remote origin ci/ui-tests` prints nothing afterwards; local evidence first (`19-VALIDATION.md` gate results) | closed |
| T-19-88 | Repudiation | validation flags set true without proof | medium | mitigate | `19-VALIDATION.md` frontmatter: each flag set only by the check of 19-46 Task 3 over every map row and every Wave 0 box; the exception (Wave 0 measurements) is stated there and in the 19-46 summary | closed |

| T-19-89 | Repudiation | the repository deleted without the owner's confirmation at that time | high | mitigate | 19-47 Task 1 blocking checkpoint: the state was shown and the owner answered "Delete it" (2026-12-04); nothing was deleted before it; the owner deleted the repository with his own sign-in and reported it (2026-12-07); verbatim record in `19-47-DELETION.md` ("Confirmation", "Owner deletion") | closed |
| T-19-90 | Elevation of privilege | the session obtaining a `delete_repo` scope or deleting another folder | medium | mitigate | no agent ran `gh repo delete` or `gh auth refresh`; the session's token scopes stay `gist`, `read:org`, `repo`, `workflow`; the local checkout folder had already been removed outside this plan when it reached it, so the plan removed no folder, and the only other deletions were the two exact-UDID phase simulators; `19-47-DELETION.md` ("Result") | closed |

*Status: open, closed, retired (control and surface removed with the gate), closed: not applicable, accepted-deferred (none since 2026-12-02)*
*Counts (2026-12-07): 63 threats; closed 63; accepted-deferred 0; open 0. T-19-89 and T-19-90 are added by 19-47. Counts of 2026-12-02: 61 threats; closed 61; accepted-deferred 0; open 0. Of the original 40: 30 closed, 7 retired with the gate (T-19-04, T-19-17, T-19-19, T-19-20, T-19-21, T-19-22, T-19-28), 3 closed as not applicable (T-19-25, T-19-26, T-19-27). 21 new (T-19-68 to T-19-88). Counts of 2026-11-11: 40 threats, closed 37 (including 2 accepted), accepted-deferred 3; T-19-24 closed 2026-11-22.*

### Accepted-deferred threats

None since 2026-12-02. The three that were open on the condition "closed before any baseline publication" are closed as
not applicable: D-29 and D-30 (owner decision 2026-11-30) dropped the stored baseline and its publishing, no baseline or
picture was ever published, and the publishing scripts were deleted in `263ddeef9` (19-40).

| Threat | Severity | Closed as | Evidence |
|--------|----------|-----------|----------|
| T-19-26 | high | not applicable | no picture published; `snapshot_publish.py` deleted in `263ddeef9`; the local pre-check of 19-44 is for the acceptance pass of a new language, not for publishing |
| T-19-27 | high | not applicable | no approval to publish was asked, given or inferred; no `fingerprints.json` exists; the acceptance decision of 19-44 is recorded verbatim in `19-44-ACCEPTANCE-REHEARSAL.md` |
| T-19-25 | medium | not applicable | the snapshot repository README was deleted in `263ddeef9`; the repository itself is removed by 19-47 with the owner's confirmation |

---

## Unregistered Flags (attack surface with no threat in any plan; none blocking)

SUMMARY.md files carry no `## Threat Flags` section. These came from reading the workflows and scripts.

| Flag | Severity | File:line | Note and suggested mitigation |
|------|----------|-----------|-------------------------------|
| UF-1 | medium | `.github/workflows/dependencies.yml:6-10,16,19-26,36` | Phase 19 added `actions: write` next to `contents: write` and `pull-requests: write`. The job checks out with the default persisted credential, then runs `swift package update` and `xcodebuild -resolvePackageDependencies` (evaluates third-party package manifests) before `peter-evans/create-pull-request@v8` (tag-pinned). Add `persist-credentials: false` to the checkout (the action takes its own token input), scope the permissions to the job, and consider SHA-pinning the action **Resolved** (`c76033829`): the checkout sets `persist-credentials: false`; `create-pull-request` takes `token: ${{ github.token }}` explicitly and is pinned by full commit SHA (tag in a comment); permissions stay at workflow level. **Update 2026-12-02**: the dispatch step and `actions: write` were removed in `f90e0d136` (19-39); the persisted-credential note stands. |
| UF-2 | low | `.github/workflows/deploy.yml:37-50`, `deploy-beta.yml:40-49` | The `Deploy` jobs have no explicit `permissions`, so they take the repository default token scope; they need `contents: write`. State it (`permissions: contents: write`) so a permissive default cannot widen it. The gate jobs are explicit **Resolved** (`a1262992a`): both `Deploy` jobs declare `permissions: contents: write` (no step needs more). |
| UF-3 | low | `origin/ci/snapshot-gate` (head `a100173b5`) | The remote proof branch still exists (19-10-PROOF.md says deleted) and carries the fault-switch proof workflow. Gate has no secrets, so impact is a stray hosted run. Delete it once the deferred proof is done or abandoned **Resolved** (checked 2026-11-22): run 42951290351 completed on 2026-11-11 (`failure`), and the branch was deleted on 2026-11-12 (repository activity: `branch_deletion` of `refs/heads/ci/snapshot-gate`); `git ls-remote origin 'refs/heads/ci/*'` lists nothing. |
| UF-4 | low | `19-10-PROOF.md:317-318,345-346`; `Scripts/visual/run-library-validation.py:19` | Simulator device IDs (not hardware UDIDs) in tracked files; the second one pre-dates phase 19. Scrub if the repository is public **Resolved** (`9f5c892f3`): device IDs replaced by neutral labels in `19-10-PROOF.md`; `run-library-validation.py` left as it pre-dates phase 19. |
| UF-5 | low | `Scripts/visual/validate-preview.py:87-97` (review IN-08) | The preview validator accepts a response that omits `locale`/`variant`/`review`. A review aid only, never a gate; require the fields **Resolved** (`e184dd8c5`): a response without `locale`, `variant` or `review` is rejected; existing tests green. |
| UF-6 | low | `AppPackage/Tests/LiveCheckTests/LiveCheckRunner.swift:199-209` (review IN-07) | Up to four immediate retries per list page; the daily check should not burst on a blocked IP. Add a pause between attempts |
| UF-7 | info | `snapshot-gate.yml:66,121,183,265,…` | Checkouts keep the persisted read-only token while PR code runs; no secrets, `contents: read`, so impact is nil. `persist-credentials: false` would remove it **Resolved 2026-12-02**: `snapshot-gate.yml` was deleted in `f90e0d136` (19-39). |
| UF-8 | info | `snapshot-gate.yml:201,207,…` | `${{ matrix.shard.id }}` is interpolated into `run:`; values come from the committed `snapshot-shards.json` (a PR's own code runs anyway; no secrets). Pass via `env` if desired **Resolved 2026-12-02**: `snapshot-gate.yml` was deleted in `f90e0d136` (19-39). |
| UF-9 | info | `nick-fields/retry@v4`, `actions/*@v7`, `softprops/action-gh-release@v3` | Actions are tag-pinned, not SHA-pinned; Dependabot is configured (`.github/dependabot.yml`) |

Checked and clean: no `pull_request_target`; `secrets.` appear only in `deploy.yml` / `deploy-beta.yml` (TelemetryDeck,
release token, notification hooks) and never in the gate, live-check, probe or measure workflows; untrusted values
(`inputs.*`, PR title) reach shell only through `env:` (`snapshot-gate.yml:85-88`, `deploy.yml:146`,
`deploy-beta.yml:157-180`); artifacts are `results.json`, `probe.json`, shard results (JSON, synthetic pictures, runner
logs) and the native-policy diagnostics on failure, none holds a secret or personal data; the gate's candidate
pictures and logs are synthetic; deploy gating is `needs: snapshot-gate` with the default `success()` and a fixed
`mode: compare`.

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-19-01 | T-19-SC | No new dependency; SnapshotTesting stays at exact 1.19.6 (`Package.swift:36`) | plan 19-01 (planning decision; no owner decision recorded) | 2026-11-11 (audit) |
| AR-19-02 | T-19-21 | The gate may hold all 5 macOS slots for about 9 hours; documented in `Scripts/visual/README.md:107-112`; superseded PR runs are cancelled **Retired 2026-12-02**: the gate workflow was deleted in `f90e0d136` (19-39). | plan 19-10 (planning decision; no owner decision recorded) | 2026-11-11 (audit) |

### Accepted-deferred (none open since 2026-12-02)

| Risk ID | Threat Ref | Rationale and condition | Accepted By | Date |
|---------|------------|-------------------------|-------------|------|
| AR-19-03 | T-19-24 | Public repository creation needs the publisher script and the owner's go-ahead, both in deferred 19-12. Carried with the deferred 19-12/19-13 screenshot publishing; must be closed before any baseline publication (owner decision). Nothing can be published meanwhile. **Retired 2026-11-22**: T-19-24 closed with its evidence (owner decision) | owner | 2026-11-11 |
| AR-19-04 | T-19-25 | The snapshot repository README and the pre-check before any push do not exist yet. Same condition (owner decision) **Retired 2026-12-02**: closed as not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9`. | owner | 2026-11-11 |
| AR-19-05 | T-19-26 | The machine real-content check and the agent view of every picture are 19-13 Task 1. Same condition (owner decision). Primary control (synthetic fixtures only) is verified under T-19-11/13/14/16 **Retired 2026-12-02**: closed as not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9`. | owner | 2026-11-11 |
| AR-19-06 | T-19-27 | The decision checkpoint recording the owner's exact approval message is 19-13 Task 2. Same condition (owner decision). No approval has been given or inferred **Retired 2026-12-02**: closed as not applicable (D-29, owner decision 2026-11-30): no baseline or picture was published; the publishing scripts were deleted in `263ddeef9`. | owner | 2026-11-11 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-11 | 40 | 36 | 4 (3 blocking, 1 non-blocking) | gsd-security-auditor (claude-sonnet-5-5, high effort) |
| 2026-11-11 | 40 | 36 | 0 open; 4 accepted-deferred (owner decision); UF-3 open (low) | phase close-out records (gsd-executor): acceptance recorded, no re-audit |
| 2026-11-22 | 40 | 37 | 0 open; 3 accepted-deferred (T-19-25, T-19-26, T-19-27); UF-3 resolved | deferred-items pass: T-19-24 closed with its evidence (owner decision), UF-3 checked on GitHub; no re-audit |
| 2026-12-02 | 61 | 61 | 0 open; 0 accepted-deferred; 7 retired with the gate, 3 closed as not applicable | plan 19-46 Task 3 (executor): records amended from the plans' evidence and the local phase gate; no independent re-audit |
| 2026-12-07 | 63 | 63 | 0 open; 0 accepted-deferred | plan 19-47 Task 3 (executor): T-19-89 and T-19-90 registered and closed from `19-47-DELETION.md`; no independent re-audit |
| 2026-12-08 | 63 | 63 | 0 open; 0 accepted-deferred | secure-phase during the Phase 19 close (verify:post): ASVS 1, register written at plan time (47 of 50 plans carry a `<threat_model>`), 0 open, so the L1 short-circuit applies. 19-48, 19-49 and 19-50 carry no `<threat_model>` block and their SUMMARYs no Threat Flags, so nothing new is registered; no independent re-audit |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed (T-19-26 and T-19-27 are accepted-deferred by the owner, not closed)
- [x] `status: verified` set in frontmatter
- [x] T-19-24 closed (2026-11-22, owner decision)
- [x] Accepted-deferred threats T-19-25, T-19-26, T-19-27 closed as not applicable (2026-12-02, D-29 and D-30, owner decision 2026-11-30)
- [x] UF-3 closed: `origin/ci/snapshot-gate` deleted 2026-11-12, after run 42951290351 ended (checked 2026-11-22)

**Approval:** verified 2026-11-11 (threat register), with four threats accepted-deferred by the owner on the
condition above. Updated 2026-11-22: T-19-24 closed and UF-3 resolved; three threats stay accepted-deferred. Amended
2026-12-02 (plan 19-46): the three are closed as not applicable, seven gate threats retired, 21 threats registered.

## Security Audit 2026-12-08

| Metric | Count |
|---|---|
| Threats found | 63 |
| Closed | 63 |
| Open | 0 |
