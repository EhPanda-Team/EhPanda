---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T13:52:05Z
depth: standard
iteration: 8
files_reviewed: 15
files_reviewed_list:
  - .github/workflows/deploy.yml
  - .github/workflows/marketplace-upload.yml
  - .github/workflows/publish-pal.yml
  - actions-tool/asc.py
  - actions-tool/pal_publish.py
  - actions-tool/release_notes.py
  - actions-tool/altstore-add-version.jq
  - actions-tool/tests/test_asc.py
  - actions-tool/tests/test_pal_publish.py
  - actions-tool/tests/test_release_notes.py
  - actions-tool/tests/test_workflows.py
  - actions-tool/tests/fixtures/adp-delta/manifest.json
  - AltStoreBeta.json
  - ReleaseNotes/README.md
  - EhPanda.xcodeproj/project.pbxproj
findings:
  critical: 0
  warning: 0
  info: 1
  total: 1
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 8)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 15
**Status:** issues_found

## Summary

Iteration 7 closed the review at `84205879c`. This iteration covers what changed after it, the fixes made during UAT
and the 3.1.0 release: `0b18a2d5a` (reuse an existing App Store Connect version), `f35d9b3f4` (Apple's associated
errors), `d0a58ed25` (a test), `210ee2204` (two Telegram posts), `64018e186` (notarization versions released after
approval), `ac7fdc444` (the `build` input), `ba81019db` (an update ADP's deltas), `d5d10df18` (the dry-run flag under
bash 3.2), the build bumps `97474366a` and `800bf432d`, and the release bot's `a22caa918`. The scope is
`git diff 84205879c..HEAD` over non-planning files. The only SUMMARY changed since iteration 7 is 20-15's; its other
key files (`deploy-beta.yml`, `release-tag.sh`, `test_release_tag.py`) have not changed since iteration 7 reviewed them.

The reviewer is the verifying agent itself, working inline. I changed no source file.

What I checked, and found correct:

- **`asc.py`.** `ALLOWED` gains one entry (18 in all), `PATCH /v1/appStoreVersions/{id}`, matched with `fullmatch` and
  the ID character class. `link_target` refuses a `links.next` URL on another scheme, host or port, or outside the
  API's base path, so the token never leaves the API host; the path it returns goes through the allow-list again in
  `request`, and `list_all` stops after 20 pages. `describe_error` shows only what Apple's answer holds.
  `reuse_version` refuses a version that is not editable before any write, sends one PATCH with only the attributes
  that differ (fixed values, so `repeatable=True` is sound), and refuses a version whose returned attributes still
  differ. `ensure_version` creates with `AFTER_APPROVAL`; a 409 reads the versions again and reuses what it finds; any
  other refusal is raised as it is.
- **`marketplace-upload.yml`.** `build` reaches the shell only through `env`. `Check the reuse request` requires
  `submit` and digits only, before the version is read and before any key is written. On a reuse run every step that
  builds, signs or uploads is skipped and every submission step still runs; `wait-build` looks the build up by version
  and number, so a number of another version cannot be submitted. Under `workflow_call` (the release path) `build` is
  not declared, so `inputs.build` is null, which GitHub's loose comparison treats as equal to `''`: the build path
  runs. No release has run through `workflow_call` since `ac7fdc444` (the 3.1.0 Deploy ran before it), so the next
  release is the first to exercise this. The middle teardown is skipped only when nothing was set up; the first and
  last teardowns stay `always()`.
- **`publish-pal.yml`.** `${dry_run[@]+"${dry_run[@]}"}` expands to nothing for an empty array under `set -u` in bash
  3.2; `test_workflows.py` runs the step under `/bin/bash` with `dry_run` on and off.
- **`pal_publish.py`.** The manifest's variants and deltas must be exactly the ADP's `.ipa` files, with no path listed
  twice. `size` comes from the first variant (no longer possibly a delta). Every staged file, deltas included, gets an
  `assetURLs` key and is downloaded again and hashed after the upload.
- **`release_notes.py` and `deploy.yml`.** Two Telegram posts, 繁體中文 then English, each checked against the limit
  on its own; under `set -euo pipefail` the second is not sent when the first fails (tested with a stub `curl`). A
  re-run of a failed `Announce` job posts again what was already posted. The step had that property before (Telegram,
  then Discord), and the job is a side channel, so it is not counted.
- **`AltStoreBeta.json`** (a release bot commit, unsigned by the owner's decision of 2026-12-04). The 3.1.0 (171) entry
  matches `deploy-beta.yml`: the notes file's English section as `localizedDescription`, all six languages in
  `localizedDescriptions`. Its `downloadURL` (`.../releases/download/3.1.0-beta.1/EhPanda-Beta.ipa`) now answers 404,
  because the verification beta release and its tag were deleted on the owner's request after UAT check 5; `main`'s
  copy lists 3.1.0 (169) with the same URL. That is a data state left by the deletion, not a code defect, and is not
  counted.
- **`project.pbxproj`, `ReleaseNotes/README.md`, `altstore-add-version.jq`, the delta fixture.** Build numbers 170 and
  171 only; wording that matches the two Telegram posts and the deltas; a synthetic update manifest.
- **Runs.** `actions-tool`: 510 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known
  and unrelated). `actionlint` on `deploy.yml`, `deploy-beta.yml`, `marketplace-upload.yml` and `publish-pal.yml`:
  clean. `shellcheck` on `release-tag.sh`: clean; on `marketplace-signing.sh`: SC2016 (info) at line 96 only, the
  intended literal match, unchanged.

## Info

### IN-01: `reuse_version` prints `None` for a listed version without an ID

**File:** `actions-tool/asc.py:723`
**Issue:** `version_id = item.get("id")` is used unchecked. For a listed version without an `id` (an answer of an
unexpected shape), `ensure-version` exits 0 and prints `None`. When that version also needs switching, it first sends
`PATCH /v1/appStoreVersions/None`, which the allow-list accepts (`None` matches `[A-Za-z0-9-]+`). Both confirmed by
calling `reuse_version` with a fake client. A refused PATCH stops the step with a message about the switch. Without a
switch, the workflow passes `None` on as `version_id`, and `Fill What's New` asks App Store Connect for the
localizations of version `None`. Either way the run stops before anything is attached or submitted, but with an error
that names the switch or version `None` instead of the cause. Before `0b18a2d5a` the code read
`item["id"]` and stopped there. `adp_id` refuses the same case by name (`asc.py:945-947`, "lists iOS version ...
without an ID", `test_adp_id_refuses_a_listed_version_without_an_id`).
**Fix:** In `reuse_version`, refuse an item whose `id` is not a non-empty string before any PATCH or print, with the
message `adp_id` uses, and add `ensure-version` tests for it (found by the filtered lookup, and found after a 409).

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
