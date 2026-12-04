---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
verified: 2026-12-04T16:10:14Z
status: passed
score: 9/9 must-haves verified
covered_files:
  - .github/workflows/deploy-beta.yml
  - .github/workflows/deploy.yml
  - .github/workflows/marketplace-upload.yml
  - .github/workflows/publish-pal.yml
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-01-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-01-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-02-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-02-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-03-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-03-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-04-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-04-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-05-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-05-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-06-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-06-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-07-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-07-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-09-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-09-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-10-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-10-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-11-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-12-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-12-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-13-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-13-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-14-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-14-SUMMARY.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-15-PLAN.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-15-SUMMARY.md
  - AltStore.json
  - AltStoreBeta.json
  - AltStorePAL.json
  - App/Info.plist
  - App/PrivacyInfo.xcprivacy
  - AppPackage/Sources/AnalyticsClient/AnalyticsSignal+Level.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift
  - AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift
  - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
  - Config/Flavor.xcconfig
  - Config/Marketplace.xcconfig
  - SideStore.json
  - actions-tool/altstore-add-version.jq
  - actions-tool/altstore-pal.template.json
  - actions-tool/asc.py
  - actions-tool/check-build-number.sh
  - actions-tool/marketplace-signing.sh
  - actions-tool/pal_publish.py
  - actions-tool/release-tag.sh
  - actions-tool/release_notes.py
  - actions-tool/tests/test_asc.py
  - actions-tool/tests/test_pal_publish.py
  - actions-tool/tests/test_release_notes.py
  - actions-tool/tests/test_workflows.py
covered_digest: "v4:sha256:955e724860985ece02efbb114f72efe45f4b79df8cf35961b81cf20d88015d93"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 9/9
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 20: 3.0 Distribution (Marketplace Build, Notarization, Listing, Release Checks) Verification Report

**Phase Goal:** Make 3.0 distributable on the GitHub/AltStore Classic channel and on AltStore PAL: the marketplace build (same features as the GitHub IPA), the PAL source and listing with store screenshots decorated by the designer, the notarization pipeline through the collaborator's App Store Connect account, the website dependencies (privacy policy and PAL source URL; the support URL is the GitHub repository page), the fixed release mechanics and the two real-device checks. The last plan revises analytics for every 3.0 change, including the install source; the closing gate repeats the Release isolation scan on that final build. Tag creation and release order are not planned (owner decision).
**Verified:** 2026-12-04T16:10:14Z at develop HEAD `37a865cb6` (clean tree apart from the untracked `.claude/`; origin's `main` is still at `e8c08208a`, the PAL publish of 3.1.0, read with `git ls-remote`)
**Status:** passed
**Re-verification:** Yes, a second one. The previous report (`passed`, 9/9, 2026-12-04T14:06:16Z, at `31917b686`) predates 27 commits: review iterations 10 to 17, their fixes in `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` (`18315af66`, `04ae3a294`, `9e0dd988b`, `eeda9524a`, `bb3fbcf2b`, `8a9eafd38`, `f58d3958e`, `13a0c8d37`), and the security re-audit `37a865cb6`. See "Re-verification after `31917b686`" below. The sections above that one keep the earlier report's evidence where nothing they rest on changed.

The goal is achieved. No must-have failed and no gap needs a closure plan. The earlier report's three human items (the release-path submit, the first runs of the tag steps, the first `ProcessADP` run) were done on the live services during the 3.1.0 release, and the owner recorded each as passed in `20-UAT.md` (tests 2, 5 and 6). With tests 1, 3 and 4, all six UAT checks pass, so no human item is left and the status is `passed`.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A marketplace flavor has its own bundle ID for the app and the share extension and the same features as the GitHub IPA; the unsigned build and private local signing are unchanged | VERIFIED | Unchanged since the earlier report: `Config/Marketplace.xcconfig` (`BUNDLE_ID_SUFFIX = .store`, its own URL scheme, `EHPANDA_DISTRIBUTION_CHANNEL = altstorePAL`); `project.pbxproj` builds `app.ehpanda$(BUNDLE_ID_SUFFIX)` and its share extension; `Config/Signing.xcconfig` and `Config/LocalSigning.xcconfig` unchanged; no `altstorePAL` branch in `AppPackage/Sources` outside the enum. Since `434b4f617` the app changed only in `Package.resolved` and the build number (170, 171). Apple accepted the marketplace builds 3.0.0 (163) and 3.1.0 (170) for notarization (UAT 2 and 6). |
| 2 | A PAL source JSON exists (`marketplaceID`, `nsfw: true`, ADP download URLs, version history); Classic `AltStore.json` stays | VERIFIED | `AltStorePAL.json` on `main` (`e8c08208a`, the 3.1.0 publish) equals the live `https://ehpanda.app/AltStorePAL.json` byte for byte. The source has `nsfw: true`; the app has `marketplaceID` 6832942312, bundle `app.ehpanda.store`, `appPermissions.entitlements: []`, and the history 3.1.0 (170) above 3.0.0 (163), each with `manifest`, `signature` and its device packages in `assetURLs`; the 3.1.0 manifest URL (the `downloadURL`) answers 200. `AltStore.json` on `main` lists 62 versions, newest 3.1.0 (170), with the Classic bundle ID and no `marketplaceID`. `develop`'s copies are behind `main` until `main` is merged back. |
| 3 | The listing has an all-ages icon and owner-approved decorated, non-adult store screenshots; the privacy policy is reachable in the app and on the listing, with a support URL; no "Apple-approved" wording | VERIFIED | Unchanged since the earlier report (icon kept by D-22, seven decorated screenshots in all four sources, privacy pages live, App Privacy answers matching `App/PrivacyInfo.xcprivacy`, `test_no_apple_approved.py` in the passing suite). Re-checked live: the privacy pages `en` and `zh-Hant` answer 200; `plutil -lint App/PrivacyInfo.xcprivacy` OK. CAP-17-05 closed as delivered (UAT 4). |
| 4 | The support URL is the GitHub repository page and returns 200 | VERIFIED | Re-checked live: 200. |
| 5 | A CI job submits for notarization, waits for the ADP and publishes it to the PAL source (as amended: DIST-18-03 closed on the first CI upload, D-21 no longer asked; submit on the release path from 2026-11-26; `publish-pal.yml` takes the version since 2026-11-30) | VERIFIED | Live, for 3.1.0 (UAT 2, pass): after `64018e186` and `ac7fdc444`, dispatch `submit=true build=170` (run 46419504698) passed wait, ensure the notarization version, What's New, attach, submit and the call record. Live (UAT 6, pass): Publish AltStore PAL run 47327534847 passed `ProcessADP` (found the iOS version, read its ADP ID, AltStore accepted it) and `Publish` (uploaded the four device packages, the manifest and its signature to the 3.1.0 release and pushed `AltStorePAL.json` to `main`, `e8c08208a`), after the fixes `ba81019db` (deltas) and `d5d10df18` (bash 3.2). Offline: `actions-tool` 552 tests, 0 failures at HEAD (see the re-verification section); the tests cover the paths the live runs did not take (a localization with no notes section, a version Apple has not accepted, a version without an ADP). Code review iteration 9 clean. |
| 6 | Release workflows give a build above 158, keep the Classic version history with non-explicit screenshots, and point the AltStore download URL at the release's actual asset; no plan creates, removes or renames a tag or sets release order (as amended by D-27: the workflows tag each beta `x.y.z-beta.<n>` and each release `x.y.z` once, on the built commit, and never move a tag) | VERIFIED | Live (UAT 5, pass): the 3.1.0 Deploy run (46385995556) passed `Check the release tag` and `Check the release tag on the built commit`, and `refs/tags/3.1.0` names the built commit `74675e229`; Deploy Beta run 46425680891 (3.1.0 (171)) chose and checked `3.1.0-beta.1` on its built commit and left `refs/tags/3.1.0` where it was. Re-checked now, read-only against the remote: the only 3.x tags are `3.0.0` and `3.1.0`; `release-tag.sh release 3.1.0 <74675e229>` and `verify 3.1.0 <74675e229>` pass, `release 3.1.0 <HEAD>` refuses ("never moved"). The 3.1.0 `AltStore.json` entry on `main` names the release asset `3.1.0/EhPanda-AltStore.ipa`; downloaded now: 21045449 bytes, SHA-256 equal to the listed `5fac78fc...`. The build check (`check-build-number.sh`) is unchanged. |
| 7 | iPad Gallery Detail stall checked on a Release build and continued background downloads on an iPhone, on owner hardware | VERIFIED | Unchanged: `20-09-DEVICE.md` (ten cold launches on the owner's iPad, no stall; the background-download procedure on the owner's iPhone; G-20-09-1 fixed and re-checked). |
| 8 | Analytics record every 3.0 flow under the consent levels within ANALYTICS-01's rules: the install signal carries the distribution channel at every level, Minimal sends nothing else, nothing is sent before a level is chosen | VERIFIED | Unchanged code since the earlier report (no Swift change since `434b4f617`). `AnalyticsClientTests` are in the FeatureTests run below, which passed. |
| 9 | The final 3.0 Release build, including the analytics revision, passes the Release isolation scan with 0 findings | VERIFIED (shipped 3.0.0 not scanned itself: accepted risk AR-01; not re-run at HEAD) | `20-14-RELEASE-SCAN.md`: both flavors 0 findings at `b0ec7a0f2`. Since the earlier report's check of `b0ec7a0f2..434b4f617`, the app changed only in `Package.resolved` and the build number; no source, project setting, config or plist that the scan reads changed. |

**Score:** 9/9 truths verified, 0 behavior-unverified.

### Decisions honored

Checked against the recorded owner decisions, with no contradiction.

- **D-27 (own tag per beta, release tag once)** and **D-03 as amended**: honored live (truth 6); `test_workflows.py` allows no tag operation.
- **Notarization version settings** (2026-11-30): versions are created and switched to review type NOTARIZATION, released after approval (`64018e186`); the reuse input submits an uploaded build without a new build number (`ac7fdc444`).
- **Telegram** (owner decision): two posts, 繁體中文 first, then English (`210ee2204`; `ReleaseNotes/README.md` matches).
- **Unsigned release bot commits** (owner decision, 2026-12-04, accepted): the commits that the release workflows push through the deploy key are unsigned: `a22caa918` (`AltStoreBeta.json`), `3b2ab8422` (`AltStore.json`, `SideStore.json`), `e8c08208a` (`AltStorePAL.json`). This is the accepted state, not a gap.
- **IN-01 of review iteration 8** (owner decision, 2026-12-04: fix it): fixed in `346d7e199`; iteration 9 clean.
- The snapshot gate stays off for releases (AR-02), D-22, D-26, D-25 dropped, D-21 no longer asked: unchanged and consistent.
- **Privacy**: no absolute home path, secret value or person's name in the records written for this verification.

### Re-verification after `31917b686`

Scope: everything on `develop` after the previous report. Outside `.planning/`, exactly two files changed: `actions-tool/asc.py` (328 lines touched) and `actions-tool/tests/test_asc.py` (558 added). No workflow, config, plist, Swift file, source JSON, `pal_publish.py`, `release_notes.py` or shell script changed, so truths 1 to 4 and 6 to 9 rest on the same bytes as before. Truth 5 (the submit side) is the one the changes touch, so it was re-checked in full against the code. I did not trust the review or fix records for it.

**What the new `asc.py` commits do, read in the diff (`git diff 31917b686..HEAD -- actions-tool/asc.py`):**

| Commit | Change | Checked |
|--------|--------|---------|
| `18315af66`, `04ae3a294`, `9e0dd988b` | An ID taken from an App Store Connect answer must have its form, and a listed resource is read defensively (`resource_id`, `created_resource`, `entries_of`) | Present; every former `["data"]["id"]` and `item["attributes"]` access in `ensure-version`, `whats_new`, `submit`, `adp_id` goes through them. |
| `eeda9524a`, `bb3fbcf2b`, `8a9eafd38` | An upload poll, a submit re-read and every answer are read through `object_of`, `list_of`, `attributes_of`, `data_of`, `link_next`; a state of another type and a string that is not a URL are refused | Present (`item_version_id`, `foreign_items`, `send_submission`, `submit`). |
| `f58d3958e` | An upload URL or header that cannot be encoded is refused before any part is sent | Present. |
| `13a0c8d37` | A bad operator input ends with a message: `--timeout` and `--interval` take `seconds` (finite, 0 to 604800), an invalid `ASC_BASE_URL`, an unwritable `ASC_CALL_RECORD`, a missing `openssl`, an unreadable notes file, and a last-resort `OSError`/`UnicodeError` handler that names the kind of failure and the system's reason, never a path | Run: `--timeout nan` gives `argument --timeout: 'nan' is not between 0 and 604800 seconds`; with no environment it gives `::error::Missing environment: ...`, no traceback. |

**Invariants that must not have moved:**

- The allow-list `ALLOWED` (D-07) is untouched: no added or removed line in the diff touches it, and the only `/v1/...` paths in the diff are the same calls re-expressed through the new helpers. Nothing new is reachable.
- The message paths do not print a key path, a base URL value or a record path: the new errors name the variable (`ASC_BASE_URL`, `ASC_CALL_RECORD`), not its value.
- `publish-pal.yml` and `marketplace-upload.yml` call `asc.py` with unchanged arguments (`git diff` is empty for both after `31917b686`), and the workflows never pass `--timeout` or `--interval` outside the range the new parser accepts.
- `adp-id` still prints nothing but a bare UUID (`ADP_ID_PATTERN.fullmatch`), which is the live-proven path of UAT 6.

**Automated checks run at HEAD `37a865cb6`:**

| Check | Command | Result |
|-------|---------|--------|
| actions-tool suite | `cd actions-tool && python3 -m unittest discover -s tests -q` | 552 tests, `OK`, 0 failures. Run on Python 3.9.6 (about 169 s) and on 3.15.2 (about 190 s). |
| The three known `CertificateFailureTests` | `python3 -m unittest -v tests.test_asc.CertificateFailureTests` on 3.9.6, and on 3.10.22 | 6 of 6 pass on both. |
| Visual scripts suite | `python3 -m unittest discover -s Scripts/visual -q` | 467 tests, `OK`. |
| Workflow lint | `actionlint` on the four workflows; `shellcheck actions-tool/release-tag.sh` | no output, exit 0 |
| Privacy manifest | `plutil -lint App/PrivacyInfo.xcprivacy` | OK |
| Remote and live state, read only | `git ls-remote` (tags and `main`); `curl` on the repository page, the privacy pages `en` and `zh-Hant` and `AltStorePAL.json` | tags `3.0.0` and `3.1.0` (`74675e229`) unchanged; `main` still `e8c08208a`; all 200; live `AltStorePAL.json` SHA-256 equals `git show origin/main:AltStorePAL.json` (`9ff631a4...`); that file has `nsfw: true`, bundle `app.ehpanda.store`, `marketplaceID` 6832942312, `entitlements: []`, versions 3.1.0 (170) and 3.0.0 (163); `AltStore.json` on `main` has 62 versions, newest 3.1.0 (170), no `marketplaceID`. |

No Xcode build or UI suite was run. No Swift file changed after `434b4f617` and the code after `31917b686` is Python only, so the FeatureTests result of the earlier report still stands for the app.

**The three known test failures.** The earlier reports and the review iterations 8 to 16 record 3 failures, all in `CertificateFailureTests`, blamed on the local SSL environment (on Python 3.10, a hand-built `ssl.SSLCertVerificationError` has no `reason` or `verify_message`; see review iteration 4). They did not reproduce in this run: the whole suite is 552 of 552 on 3.9.6 and 3.15.2, and the six `CertificateFailureTests` pass on 3.9.6 and 3.10.22. I cannot name which three failed in the earlier runs, because this run did not fail, and I do not claim that they were fixed: the earlier records say the cause lay in the environment, and this environment did not show it. They are tests of the certificate message and the no-retry rule, they touch no check the phase goal rests on, and no run of this verification failed any test.

**Review and security state.** `20-REVIEW.md` is iteration 17: 0 critical, 0 warning, 0 info, over `asc.py` and `test_asc.py`. `20-SECURITY.md`: status `verified`, `threats_open: 0`, 61 threats, 3 accepted risks (AR-01, AR-02, and AR-03, which closes T-261130-epk-09 on the owner's acceptance of 2026-12-04, removing the open low item that the earlier report named). The 2026-12-05 audit row registers T-261204-11 to -14 for the `asc.py` changes above.

**Result:** 9 of 9 truths hold at HEAD. No regression, no gap, no human item. Truth 9's scan was not re-run (unchanged reasoning: AR-01, and no scanned input changed since `434b4f617`).

**Bookkeeping, not gaps (for the owner's phase close):** `REQUIREMENTS.md` still shows Pending for CAP-17-05, REL-18-01, DIST-18-01, MKT-18-01, DIST-18-02, DEV-18-01 and ANALYTICS-02; the `20-UAT.md` summary block still reads `passed: 5, pending: 1` while all six tests read `result: pass`; the beta download link and the ROADMAP wording noted below are unchanged. I changed no planning file other than this report.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `Config/Marketplace.xcconfig` | flavor identity and stamp | VERIFIED | Built and accepted by Apple for 3.0.0 and 3.1.0. |
| `App/PrivacyInfo.xcprivacy` | manifest | VERIFIED | Lint OK. |
| `actions-tool/check-build-number.sh` | build above published | VERIFIED | Called by `deploy.yml` and `marketplace-upload.yml`; skipped only on a reuse run, which builds nothing. |
| `actions-tool/altstore-pal.template.json`, `AltStorePAL.json` | PAL template and published source | VERIFIED | Live source equals `main`, two versions. |
| `actions-tool/asc.py`, `marketplace-signing.sh`, `.github/workflows/marketplace-upload.yml` | submit side | VERIFIED | Live submit of 3.1.0 (170); offline tests; review iteration 9 clean. |
| `actions-tool/pal_publish.py`, `.github/workflows/publish-pal.yml` | publish side | VERIFIED | Live publish of 3.1.0 with deltas handled. |
| `actions-tool/release-tag.sh`, `.github/workflows/deploy.yml`, `deploy-beta.yml` | tag handling (D-27) | VERIFIED | Live runs (UAT 5) and read-only lookups now. |
| `actions-tool/release_notes.py`, `altstore-add-version.jq` | notes and source entries | VERIFIED | Telegram posts per language; tests pass. |
| `AppPackage/Sources/AnalyticsClient/*` | signals | VERIFIED | FeatureTests pass. |
| Records `20-02-RECORD`, `20-06-ACCOUNT`, `20-07-WEBSITE`, `20-08-SUBMISSION`, `20-09-DEVICE`, `20-11-GATE`, `20-12-VOCABULARY`, `20-14-RELEASE-SCAN`, `20-UAT` | evidence | PRESENT | Run IDs and external-account facts are taken from the records; I did not open the GitHub runs myself. |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| `deploy.yml` job `AltStorePAL` | `marketplace-upload.yml` | `uses:` with `submit: true`, `secrets: inherit` | WIRED |
| `marketplace-upload.yml` | `app-marketplace` environment | `environment:` on the job | WIRED |
| `publish-pal.yml` `ProcessADP` | `asc.py adp-id`, AltStore processing | key written, read once, removed | WIRED (live run 47327534847) |
| `Marketplace.xcconfig` | `App/Info.plist` stamp | `EHPANDA_DISTRIBUTION_CHANNEL` | WIRED |
| `DistributionChannel.current` | install payload and Basic default parameter | `InstallSignalSender`, `AnalyticsDefaultParameters` | WIRED |
| `AltStore.json` `downloadURL` | release asset | release asset list at deploy time | WIRED (live 200, hash match) |
| `AltStorePAL.json` | `https://ehpanda.app/AltStorePAL.json` | redirect to `main` | WIRED (live bytes equal) |
| Settings privacy row | `ehpanda.app/<language>/privacy/` | `contact.privacy_policy` | WIRED |

### Behavioral Spot-Checks and Probes

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| actions-tool suite | `cd actions-tool && python3 -m unittest discover -s tests -q` | At HEAD `37a865cb6`: 552 tests, `OK`, 0 failures (Python 3.9.6 and 3.15.2; see the re-verification section for the three `CertificateFailureTests` of earlier runs) | PASS |
| Visual scripts suite | `python3 -m unittest discover -s Scripts/visual -q` | 467 tests OK (re-run at HEAD `37a865cb6`) | PASS |
| FeatureTests (regression gate, the project's `workflow.test_command` on a new iPhone Air simulator with iOS 27.2, since the configured simulator no longer exists) | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests` | `** TEST SUCCEEDED **`: 2649 tests, 2499 passed, 141 skipped by the plan, 9 expected failures, 0 failed | PASS |
| Strict lint | not re-run: no Swift file changed since `434b4f617`, where it found 0 violations | | SKIP |
| Workflows lint | `actionlint` on `deploy.yml`, `deploy-beta.yml`, `marketplace-upload.yml`, `publish-pal.yml`; `shellcheck actions-tool/release-tag.sh` | no output | PASS |
| Tag lookups against the real remote | `release-tag.sh release 3.1.0 <74675e229>`, `verify 3.1.0 <74675e229>`, `release 3.1.0 <HEAD>`, `beta 3.1.1 <HEAD>` | free or on it, ok, refused, `3.1.1-beta.1` | PASS |
| Live URLs | `curl` on the repository page, the privacy pages `en` and `zh-Hant`, `AltStorePAL.json`, the 3.1.0 PAL manifest | all 200; live `AltStorePAL.json` equals `origin/main` | PASS |
| 3.1.0 Classic IPA | size and SHA-256 of `3.1.0/EhPanda-AltStore.ipa` against `AltStore.json` on `main` | equal | PASS |
| UAT | `gsd-tools phase uat-passed 20` checks | 6 of 6 tests `pass` | PASS |

No probe scripts (`probe-*.sh`) are declared for this phase.

### Requirements Coverage

Every ID in the phase's PLAN frontmatter appears in `REQUIREMENTS.md`, and every ID in the phase's requirement list is claimed by at least one plan. No orphaned requirement.

| Requirement | Source plans | Status | Evidence |
|-------------|--------------|--------|----------|
| DIST-18-01 (flavor part) | 20-01, 20-14 | SATISFIED | Truths 1 and 9. |
| REL-18-01 | 20-02, 20-11, 20-14, 20-15 | SATISFIED | Truth 6, exercised live by the 3.1.0 release and beta. |
| DIST-18-02 | 20-03, 20-05, 20-06, 20-07, 20-10 | SATISFIED | Truths 2 and 3. |
| DIST-18-03 | 20-04, 20-05, 20-06, 20-08 | SATISFIED as amended | Truth 5, exercised live for 3.1.0. |
| UGC-18-01 | 20-07 | SATISFIED | Already Complete; the support URL answers 200. |
| MKT-18-01 | 20-10 | SATISFIED as amended | Seven owner-approved decorated screenshots on all four sources. |
| CAP-17-05 | 20-10 | SATISFIED as delivered | Closed by the owner (UAT 4). |
| DEV-18-01 | 20-09 | SATISFIED | Truth 7. |
| ANALYTICS-02 | 20-12, 20-13, 20-14 | SATISFIED | Truth 8. |

**Bookkeeping, not a gap:** the traceability table in `REQUIREMENTS.md` still shows Pending for CAP-17-05, REL-18-01, DIST-18-01, MKT-18-01, DIST-18-02, DEV-18-01 and ANALYTICS-02. They should be updated at phase close. I changed no planning file other than this report.

### Anti-Patterns Found

| File | Pattern | Severity | Impact |
|------|---------|----------|--------|
| Lines added to `.github` and `actions-tool` since `434b4f617` | `TODO`, `FIXME`, `XXX`, `TBD`, `HACK` | none found | Code review iterations 8 (one Info finding, fixed) and 9 (clean) read these changes in full. |

### Other observations

- **Dead beta download link (note, not a gap).** `AltStoreBeta.json` lists 3.1.0 (171) on `develop` and 3.1.0 (169) on `main`, both with `downloadURL` `.../releases/download/3.1.0-beta.1/EhPanda-Beta.ipa`, which now answers 404. The verification beta release and its tag were deleted at the owner's request after UAT check 5. Beta users of `main`'s source see a dead link until the next beta or a cleanup. Since the tag is gone, `release-tag.sh beta 3.1.0` would choose `3.1.0-beta.1` again.
- **The reuse input on the release path.** `marketplace-upload.yml` declares `build` for `workflow_dispatch` only. When `deploy.yml` calls it, `inputs.build` is null, which GitHub's documented loose comparison treats as equal to `''`, so every build step runs. No release has gone through the called path since `ac7fdc444`; the next release is the first to run it. The dispatched path is the one UAT 2 proved.
- **Security register.** The 2026-12-04 re-audit (`20-SECURITY.md`) registers T-261204-01 to -10 for the code changed after `434b4f617`: the 18-entry allow-list with `PATCH /v1/appStoreVersions/{id}`, the `build` input, the `links.next` handling, the ID check from IN-01, the deltas, the dry-run flag, the error details, the release after approval and the two Telegram posts. All of them are closed, and `threats_open` is 0. T-261130-epk-09 (low, accepted at plan time with no Accepted Risks Log entry) stays open below the threshold until the owner records it.
- **20-UAT.md summary block.** It still reads `passed: 5, pending: 1`, while all six tests read `result: pass`. The UAT gate reads the tests; I left the file as written.
- **Code review.** Iteration 8 found IN-01 (`reuse_version` printed `None` for a listed version without an ID); fixed in `346d7e199` and iteration 9 is clean (`20-REVIEW.md`, `20-REVIEW-DISPOSITION.md`, `20-REVIEW-FIX.md`).
- **ROADMAP wording.** Success criterion 6 still reads "no plan creates, removes or renames a tag"; D-27 amends it for the workflows' tags. I did not edit the ROADMAP.
- AR-01 and AR-02 remain accepted risks in `20-SECURITY.md`.

### Human Verification Required

None open. The three items of the earlier report were done on the live services and recorded as passed by the owner in `20-UAT.md`:

1. **Release-path submit** (UAT 2, pass): run 46419504698 submitted 3.1.0 (170) for notarization after the fixes; the missing-localization stop was not exercised live and is covered by the offline tests.
2. **First runs of the tag steps** (UAT 5, pass): Deploy run 46385995556 and Deploy Beta run 46425680891.
3. **First `ProcessADP` run** (UAT 6, pass): run 47327534847; the stop for a version Apple has not accepted yet was not exercised live and is covered by the offline tests.

Together with UAT 1 (install with `entitlements: []`), 3 (the tag move, closed by 20-15) and 4 (CAP-17-05), all six UAT checks pass.

### Gaps Summary

No gaps. Every success criterion has code, live or recorded evidence; the human checks are done; the regression gate (the actions-tool suite, 552 of 552, and the visual scripts suite, 467 of 467) passes at HEAD `37a865cb6`.

---

_Verified: 2026-12-04T16:10:14Z_
_Verifier: Claude (gsd-verifier)_
