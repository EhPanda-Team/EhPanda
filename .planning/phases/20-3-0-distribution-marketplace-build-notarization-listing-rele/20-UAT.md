---
status: complete
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
source: [20-VERIFICATION.md]
started: 2026-11-30T00:39:29Z
updated: 2026-12-04T13:13:35.526Z
---

## Current Test

[testing complete]

## Tests

### 1. Install EhPanda from the live PAL source in AltStore PAL on a real device and confirm AltStore accepts `appPermissions.entitlements: []`
expected: The install completes. The 3.0.0 (163) install the owner did succeeded with the two signed entitlements listed; the published source was then changed to `[]` (owner decision, 2026-11-21) and no install with `[]` is recorded (`20-08-SUBMISSION.md` Open; `20-08-SUMMARY.md`; `STATE.md`).
result: pass
reported: "1 pass." The owner installed from the live PAL source with `appPermissions.entitlements: []`; the install completed.

### 2. At the next release, watch the Deploy run's `AltStorePAL` job with `submit: true` (`marketplace-upload.yml`: wait for processing, create or reuse the Notarization version, fill What's New per localization, attach the build, submit)
expected: Every step green, the version is submitted for notarization, and the call record `asc-call-record-*` lists every App Store Connect call. A localization with no `ReleaseNotes/<version>.md` section stops the run before anything is submitted.
result: pass
reported: "Check 2: PAL submit, Pass." The 3.1.0 Deploy run's `AltStorePAL` job (run 46385995556) failed at `Submit for notarization`; after `64018e186` (release notarization versions after approval) and `ac7fdc444` (a `build` input that submits an uploaded build without rebuilding), the dispatch `submit=true build=170` (run 46419504698) passed every step: wait for the build, ensure the notarization version, fill What's New, attach the build, submit, and upload `asc-call-record-3.1.0-upload`. The owner counts the fixed path as proven. The missing-localization stop was not exercised.

### 3. Owner decision on the release tag move in `deploy.yml` (`git tag -f "$RELEASE_VERSION" HEAD` and a force push of that tag, step `Commit update AltStore.json and SideStore.json`, added in `61148435f`)
expected: The owner keeps it, changes it or removes it. `actions-tool/tests/test_workflows.py` records that the owner did not ask for this way of doing it and that whether it stays is an open owner discussion (2026-11-30).
result: pass
reported: "Is it necessary if I need to overwrite the tag to a new commit when the tag already exists?" After the answer (a beta of the same version shares the release's tag, so the release must move it), the owner chose: betas get their own tags. Fixed by 20-15; on review of the fix: "Check 3: beta tags fix, Pass."

### 4. Owner amends or closes CAP-17-05 in `REQUIREMENTS.md`
expected: The requirement text (a designer agent, a validated local handoff) matches what was delivered (seven decorated iPhone screenshots by an outside designer the owner dispatched, published to `EhPanda-Team/ehpanda-assets`, no handoff validator).
result: pass
reported: "4 pass, Claude design finished the screenshots." CAP-17-05 is closed as delivered: the seven decorated iPhone screenshots were made by Claude Design and published to `EhPanda-Team/ehpanda-assets`; the requirement text is not reworded.

### 5. At the next Deploy Beta run and the next Deploy run, watch the tag steps (`release-tag.sh`: `Choose the beta tag` and `Check the beta tag`; `Check the release tag` and `Check the release tag on the built commit`)
expected: The beta is released under `x.y.z-beta.<n>` and the release under `x.y.z`, each tag on the commit the run built (`github.sha`); no step moves a tag; the runner's `git ls-remote` over the checkout's credentials reads the tags as the offline tests assume. The 3.1.0 release finds `refs/tags/3.1.0` free.
result: pass
reported: The owner asked for a beta deploy of 3.1.0 to verify the beta half. Deploy Beta run 46425680891 (3.1.0 build 171) passed every step; `Choose the beta tag` chose `3.1.0-beta.1` and `Check the beta tag` passed, the release and `refs/tags/3.1.0-beta.1` were created on the built commit `800bf432d`, and `refs/tags/3.1.0` stayed on `74675e229`. At the owner's request the verification beta release and its tag were deleted afterwards.
note: Release half observed in the 3.1.0 Deploy run (46385995556): `Check the release tag` and `Check the release tag on the built commit` succeeded, and `refs/tags/3.1.0` points at the built commit `74675e229`. The beta half waits for the next Deploy Beta run (no beta has run since 20-15).

### 6. At the first Publish AltStore PAL dispatch with a version (after Apple accepts it), watch the `ProcessADP` job
expected: The job (environment `app-marketplace`, one OK) finds the iOS version, reads its ADP ID and has AltStore process it; a version Apple has not accepted yet stops there with "has not accepted version ... yet" and the `Publish` job never starts; the call record `asc-call-record-<version>-publish` lists the calls. App Store Connect's answer for a version with no ADP is undocumented (the code treats a 404 and `data: null` alike), so the first real answer settles it.
result: pass
reported: "Check 6: PAL publish step, Pass." For 3.1.0 (build 170), after Apple accepted it: dry run 47310832190 passed `ProcessADP` and stopped in `Publish` on the ADP's delta packages, fixed by PR 480 (the manifest check lists variants and deltas); the first real run 47324401640 stopped before any upload on an empty option list under the runner's bash 3.2, fixed by PR 481. Real run 47327534847 passed every step: `ProcessADP` found the iOS version, read its ADP ID and AltStore accepted it for processing; `Publish` uploaded the four device packages, the manifest and its signature to the 3.1.0 release and pushed `AltStorePAL.json` to main (`e8c08208a`); the live source lists 3.1.0 (170) above 3.0.0 and its download link works.
note: Not exercised: the stop for a version Apple has not accepted yet, and the answer for a version with no ADP (3.1.0 was already accepted); the offline tests cover the stop. The workflow's `Update AltStorePAL.json` commit is made by the bot and is unsigned, as `deploy.yml` and `deploy-beta.yml` source commits are.

## Summary

total: 6
passed: 5
issues: 0
pending: 1
skipped: 0
blocked: 0

## Gaps

- truth: "A release tag is created once, on the commit the release was built from, and is never moved or force-pushed"
  status: resolved
  reason: "User reported: Is it necessary if I need to overwrite the tag to a new commit when the tag already exists? Owner decision: betas get their own tags (for example 3.0.0-beta.1)."
  severity: major
  test: 3
  root_cause: "deploy-beta.yml tags a beta with the release version itself (tag_name: version), so the release's tag can already exist on the beta's commit; deploy.yml then moves it with git tag -f and a force push (step Commit update AltStore.json and SideStore.json, added in 61148435f)"
  artifacts:
    - path: ".github/workflows/deploy-beta.yml"
      issue: "beta release tag_name is the plain version"
    - path: ".github/workflows/deploy.yml"
      issue: "git tag -f and git push -f of the release tag"
    - path: "actions-tool/tests/test_workflows.py"
      issue: "asserts the tag move and records it as an open owner discussion"
  missing:
    - "Give each beta its own tag (version plus a beta suffix)"
    - "Tag the release once on the built commit; drop the tag move and the force push"
    - "Update the workflow tests and any reader of the beta tag (AltStoreBeta.json, release notes, announce posts)"
  debug_session: ""
  resolved_by: "20-15"
