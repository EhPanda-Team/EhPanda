---
status: testing
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
source: [20-VERIFICATION.md]
started: 2026-11-30T00:39:29Z
updated: 2026-11-30T06:27:26Z
---

## Current Test

number: 2
name: At the next release, watch the Deploy run's `AltStorePAL` job with `submit: true`
expected: |
  Every step green, the version is submitted for notarization, and the call record `asc-call-record-*` lists every App Store Connect call.
awaiting: next release

## Tests

### 1. Install EhPanda from the live PAL source in AltStore PAL on a real device and confirm AltStore accepts `appPermissions.entitlements: []`
expected: The install completes. The 3.0.0 (163) install the owner did succeeded with the two signed entitlements listed; the published source was then changed to `[]` (owner decision, 2026-11-21) and no install with `[]` is recorded (`20-08-SUBMISSION.md` Open; `20-08-SUMMARY.md`; `STATE.md`).
result: pass
reported: "1 pass." The owner installed from the live PAL source with `appPermissions.entitlements: []`; the install completed.

### 2. At the next release, watch the Deploy run's `AltStorePAL` job with `submit: true` (`marketplace-upload.yml`: wait for processing, create or reuse the Notarization version, fill What's New per localization, attach the build, submit)
expected: Every step green, the version is submitted for notarization, and the call record `asc-call-record-*` lists every App Store Connect call. A localization with no `ReleaseNotes/<version>.md` section stops the run before anything is submitted.
result: [pending]

### 3. Owner decision on the release tag move in `deploy.yml` (`git tag -f "$RELEASE_VERSION" HEAD` and a force push of that tag, step `Commit update AltStore.json and SideStore.json`, added in `61148435f`)
expected: The owner keeps it, changes it or removes it. `actions-tool/tests/test_workflows.py` records that the owner did not ask for this way of doing it and that whether it stays is an open owner discussion (2026-11-30).
result: issue
reported: "Is it necessary if I need to overwrite the tag to a new commit when the tag already exists?" After the answer (a beta of the same version shares the release's tag, so the release must move it), the owner chose: betas get their own tags.
severity: major

### 4. Owner amends or closes CAP-17-05 in `REQUIREMENTS.md`
expected: The requirement text (a designer agent, a validated local handoff) matches what was delivered (seven decorated iPhone screenshots by an outside designer the owner dispatched, published to `EhPanda-Team/ehpanda-assets`, no handoff validator).
result: pass
reported: "4 pass, Claude design finished the screenshots." CAP-17-05 is closed as delivered: the seven decorated iPhone screenshots were made by Claude Design and published to `EhPanda-Team/ehpanda-assets`; the requirement text is not reworded.

## Summary

total: 4
passed: 2
issues: 1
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
