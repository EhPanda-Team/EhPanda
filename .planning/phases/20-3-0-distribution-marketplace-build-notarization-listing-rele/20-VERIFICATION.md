---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
verified: 2026-12-08T20:17:12+08:00
verified_head: d29ccc437
tested_source: "3db67e285 (hosted Test run 48033268618); d29ccc437 changes planning documents only"
status: passed
score: 9/9 must-haves verified
behavior_unverified: 0
overrides_applied: 0
covered_files:
  - ".github/workflows/deploy-beta.yml"
  - ".github/workflows/deploy.yml"
  - ".github/workflows/marketplace-upload.yml"
  - ".github/workflows/publish-pal.yml"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-01-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-01-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-02-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-02-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-03-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-03-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-04-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-04-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-05-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-05-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-06-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-06-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-07-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-07-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-09-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-09-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-10-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-10-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-12-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-12-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-13-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-13-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-14-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-14-SUMMARY.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-15-PLAN.md"
  - ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-15-SUMMARY.md"
  - "AltStore.json"
  - "AltStoreBeta.json"
  - "AltStorePAL.json"
  - "App/Info.plist"
  - "App/PrivacyInfo.xcprivacy"
  - "AppPackage/Sources/AnalyticsClient/AnalyticsSignal+Level.swift"
  - "AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift"
  - "AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift"
  - "AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift"
  - "Config/Flavor.xcconfig"
  - "Config/Marketplace.xcconfig"
  - "SideStore.json"
  - "actions-tool/altstore-add-version.jq"
  - "actions-tool/altstore-pal.template.json"
  - "actions-tool/asc.py"
  - "actions-tool/check-build-number.sh"
  - "actions-tool/marketplace-signing.sh"
  - "actions-tool/pal_publish.py"
  - "actions-tool/release-tag.sh"
  - "actions-tool/release_notes.py"
  - "actions-tool/tests/test_asc.py"
  - "actions-tool/tests/test_pal_publish.py"
  - "actions-tool/tests/test_release_notes.py"
  - "actions-tool/tests/test_workflows.py"
covered_digest: "v4:sha256:10fc536919e9fc79a36686bc0511600e7670b9bfa2f355011399b35356cf2a02"
re_verification:
  previous_status: passed
  previous_score: 9/9
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 20: 3.0 Distribution (Marketplace Build, Notarization, Listing, Release Checks) Verification Report

**Phase Goal:** Make 3.0 distributable on the GitHub/AltStore Classic channel and on AltStore PAL: the marketplace build, the PAL source and listing, notarization on the release path, release workflow checks, device checks and the final Release scan.
**Verified:** 2026-12-08 (re-verification of the 2026-12-04 report)
**Status:** passed
**Re-verification:** Yes. The previous report passed 9/9. `verification.status` read it as stale because 8 covered files changed after it (develop `971ae7e0f` to `d29ccc437`). Every change was read:

| File | Change | Effect on the truths |
| --- | --- | --- |
| `deploy-beta.yml`, `deploy.yml`, `marketplace-upload.yml`, `publish-pal.yml` | `DEVELOPER_DIR` pinned to Xcode 27.2 (69ebb6daa, cda6954c3); the commented-out snapshot gate notes removed | none on tagging, build numbers, version history or the PAL publish |
| `AltStorePAL.json`, `actions-tool/altstore-pal.template.json` | listing description points to the rating error steps (76b1cb243) | none on the source's shape |
| `AccessibilityIdentifiers.swift` | `detailView` renamed `galleryView` (69fcc8600) | none |
| `actions-tool/tests/test_workflows.py` | new workflow checks (Phase 19 CI work) | more coverage |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence on the current tree |
| --- | --- | --- | --- |
| 1 | Marketplace flavor with its own bundle IDs and the same features; unsigned build and local signing unchanged | ✓ VERIFIED | `Config/Marketplace.xcconfig`, `Config/Flavor.xcconfig`, `App/Info.plist` unchanged since the previous report. |
| 2 | PAL source JSON exists; Classic `AltStore.json` stays | ✓ VERIFIED | Re-read live in this pass: `https://ehpanda.app/AltStorePAL.json` (served from `main`) equals `origin/main:AltStorePAL.json` (0ecaba1ba) byte for byte. `AltStore.json` present. |
| 3 | All-ages icon, approved store screenshots, privacy policy reachable, support URL, no "Apple-approved" wording | ✓ VERIFIED | Unchanged; the listing text change keeps the same links. |
| 4 | Support URL returns 200 | ✓ VERIFIED | `https://github.com/EhPanda-Team/EhPanda` returned 200 in this pass. |
| 5 | CI submits for notarization, waits for the ADP and publishes it | ✓ VERIFIED | `publish-pal.yml` and `marketplace-upload.yml` changed only in the Xcode pin; the 3.1.0 live run evidence stands. |
| 6 | Release workflows: build above 158, Classic history, real asset URL, no tag work outside D-27 | ✓ VERIFIED | Workflow logic unchanged; `actions-tool` unit tests run in this pass: 576 tests OK under Python 3.15.2. The hosted Lint run 48047815147 on `d29ccc437` succeeded. |
| 7 | iPad Gallery stall and background downloads checked on owner hardware | ✓ VERIFIED | Unchanged (`20-09-DEVICE.md`). |
| 8 | Analytics within ANALYTICS-01's rules; install signal carries the channel; Minimal sends nothing else | ✓ VERIFIED | `DistributionChannelTests`, `InstallSignalSenderTests`, `InstallSignalPathTests`, `AnalyticsLevelGateTests` passed in Test run 48033268618 (`3db67e285`, same code). Later quick tasks moved the Basic and Full install signal under the SDK's user (5f4fcb981); Minimal still sends only the hand-built signal. |
| 9 | Final Release build passes the Release isolation scan with 0 findings | ✓ VERIFIED (re-run at HEAD for the GitHub flavor) | This pass built Release for the simulator from `d29ccc437` (arm64 only) and ran `verify-release.py`: "PASS: 0 finding(s)" (19-UAT.md test 2). The marketplace flavor was not rebuilt; its configuration files are unchanged since `20-14-RELEASE-SCAN.md`. Accepted risk AR-01 (shipped 3.0.0 not scanned itself) stands. |

**Score:** 9/9 truths verified.

### Anti-Patterns Found

| File | Issue | Severity |
| --- | --- | --- |
| `actions-tool/tests/test_asc.py` | `CertificateFailureTests` (3 tests) fail under the Mac's system Python 3.9.6: its TLS stack reports a handshake failure instead of a certificate failure, so the client retries. They pass under Python 3.15.2 and in the hosted Lint run. | ℹ️ Info (local interpreter only) |

### Human Verification Required

None.

### Gaps Summary

No gaps.

---

_Verified: 2026-12-08_
_Verifier: gsd-verifier role, run inline by the orchestrator (no separate agent was dispatched)_
