---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
plan: "15"
subsystem: release-workflows
tags: [release, tags, deploy, deploy-beta, github-actions, gap-closure]

requires:
  - phase: 20
    provides: "D-27 (betas get their own tags) and UAT check 3 (a release tag is created once and never moved)"
provides:
  - "actions-tool/release-tag.sh: read-only tag lookups on origin (`beta`, `release`, `verify`)"
  - "Deploy Beta releases each beta under x.y.z-beta.<n>; Deploy releases x.y.z once on github.sha"
  - "test_workflows.py without the tag-move exception"
affects: [20-08, verify-work]

actuals:
  tokens: n/a
  tasks: 3
  commits: 3

tech-stack:
  added: []
  patterns: ["a fake `git` on PATH for script tests, as the snapshot-gate tests use a fake `gh`"]

key-files:
  created:
    - actions-tool/release-tag.sh
    - actions-tool/tests/test_release_tag.py
  modified:
    - .github/workflows/deploy-beta.yml
    - .github/workflows/deploy.yml
    - actions-tool/tests/test_workflows.py

key-decisions:
  - "Errors of release-tag.sh go to stderr, not stdout: the beta step captures stdout as the tag, and a diagnostic there would be swallowed or taken for a tag. The runner reads workflow commands from both streams."
  - "The beta tag lookup uses `[.]` instead of an escaped dot in its bash regex, so it behaves the same under bash 3.2 and 5."
  - "The `release` subcommand prints one status line on success; only `beta` prints a tag on stdout."

requirements-completed: [REL-18-01]

coverage:
  - id: D1
    description: "A beta is released under its own tag x.y.z-beta.<n>, one above the highest on the remote, reused for the same commit, never the plain x.y.z (D-27)"
    requirement: REL-18-01
    verification:
      - kind: test
        ref: "actions-tool/tests/test_release_tag.py (28 tests, bash 3.2) and test_workflows.py BetaWorkflowTests"
        status: pass
    human_judgment: false
  - id: D2
    description: "Deploy stops before the archive when the release tag is on another commit, tags github.sha once through the release step, and verifies the tag before the sources are written; no step moves a tag (D-27, D-03)"
    requirement: REL-18-01
    verification:
      - kind: test
        ref: "test_workflows.py DeployWorkflowTests.test_the_release_is_tagged_once_on_the_built_commit, TagOperationTests (no exception)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The workflows behave as written on a real runner against the real remote"
    requirement: REL-18-01
    verification: []
    human_judgment: true
    rationale: "Nothing was pushed or dispatched while executing; the next Deploy Beta and Deploy runs are the first real use. UAT check 3 is re-checked by verify-work."

duration: 14 min
completed: 2026-11-30
status: complete
---

# Phase 20 Plan 15: Betas get their own tags Summary

**Each beta is released under `x.y.z-beta.<n>` and each release under `x.y.z` on the commit it was built from, both
checked against the remote before the sources are written; no workflow moves a tag, and the tests allow no exception.**

## Accomplishments

- **`release-tag.sh` (Task 1).** Three read-only subcommands over `git ls-remote --tags origin`: `beta` (next number,
  numeric order, reuse for the same commit), `release` (refuses a tag on another commit, naming both and "never moved")
  and `verify`. Annotated tags count by their peeled commit. 28 tests against a fake `git`, run with the system bash 3.2.
- **Deploy Beta (Task 2).** `Choose the beta tag` before the archive; `Validate data` requires the project's version to
  equal the built one; `Release to GitHub` uses the beta tag with `target_commitish: ${{ github.sha }}`; `Check the beta
  tag` runs before AltStoreBeta.json is written. The AltStore entry still carries the plain version and the asset URL.
- **Deploy (Task 3).** `Check the release tag` before the archive, the same equality check, `target_commitish` on the
  release, `Check the release tag on the built commit` before the sources, and the commit step cut to add, commit and
  push. `TAG_MOVE` and the two tag-move tests are gone.

## Task Commits

All are signed (`%G?` = G, both dates +08:00).

1. **Task 1 (release-tag.sh and tests):** `9948f9e62`.
2. **Task 2 (beta tags):** `e475add61`.
3. **Task 3 (release tag once):** `bce90dcb6`.
4. **Docs:** the commit that adds this summary and updates STATE and ROADMAP.

## Verification

- `actions-tool` all tests: 475 OK (about 100 s). `Scripts/visual` `test_snapshot_gate.py`: 47 OK.
- `shellcheck actions-tool/release-tag.sh`: clean. `actionlint` on `deploy.yml` and `deploy-beta.yml`: clean.
- Mutation checks, each made a test fail and was restored: beta count in text order (`beta.9`/`beta.10` test);
  `tag_name` of the beta back to the plain version (`test_a_beta_is_released_under_its_own_tag_on_the_built_commit`);
  `git tag -f "$RELEASE_VERSION" HEAD` back in the commit step (`test_the_release_is_tagged_once_on_the_built_commit` and
  `TagOperationTests`).
- Acceptance greps: `tag_name: ${{ steps.beta-tag.outputs.tag }}` 1, the old beta `tag_name` 0, `ls-remote` in
  deploy-beta.yml 0, `target_commitish` in deploy.yml 1, `git tag`/`git push -f` in deploy.yml 0, `TAG_MOVE` and
  "open owner discussion" in test_workflows.py 0.
- No push, dispatch, tag or release was made; `git diff --name-only` of the plan range on AltStore.json, SideStore.json,
  AltStoreBeta.json and AltStorePAL.json prints nothing.

## Deviations from Plan

1. **`actionlint .github/workflows/*.yml` is not clean.** Three info-level shellcheck notes (SC2012, SC2016) in
   `snapshot-gate.yml` and `snapshot-measure.yml`, which this plan does not touch; the same three print on the tree
   before the plan's edits. The two workflows the plan changes are clean.
2. **Errors go to stderr** in `release-tag.sh` (see key decisions); the plan's tests only require `::error::`.
3. **Extra test coverage beyond the plan's lines:** the beta tag version equals the built version in both
   workflows' `Validate data`, and the AltStore step builds no `-beta.` string.

## Requirements

REL-18-01 is passed to the requirements step as declared by this plan.

## Open items for the owner

- **The 3.1.0 tag (not decided here, no tag touched).** `refs/tags/3.1.0` is the 3.1.0 beta pre-release's tag, on
  `14ea87af0`. Under D-27 Deploy for 3.1.0 stops at `Check the release tag`, because that tag is on another commit and a
  release tag is never moved. Options: A. leave the pre-release and tag as they are and release the next regular version
  (for example 3.1.1) under a new number; B. rename the pre-release's tag once by hand to `3.1.0-beta.1` before the
  release (touches one published tag, and AltStoreBeta.json's download URL for it changes with a commit); C. let Deploy
  reuse the `3.1.0` tag for this one version (breaks the rule; not recommended). The plan's code is the same either way.
- **Resolved after this plan (2026-11-30, owner):** option B. The owner renamed the 3.1.0 beta's tag to `3.1.0-beta.1` by hand on GitHub and `AltStoreBeta.json` names it (`434b4f617`); `refs/tags/3.1.0` is free, so Deploy for 3.1.0 passes `Check the release tag`.
- **UAT check 3** is re-checked by the verify-work run after this plan; the first real Deploy Beta run will also show
  whether the runner's `git ls-remote` over the deploy key reads tags as the tests assume.
