---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
verified: 2026-11-30T00:00:00Z
status: human_needed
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
  - actions-tool/altstore-pal.template.json
  - actions-tool/asc.py
  - actions-tool/check-build-number.sh
  - actions-tool/marketplace-signing.sh
  - actions-tool/pal_publish.py
  - actions-tool/release-tag.sh
covered_digest: "v4:sha256:979738692e79781135bcbad885ed1018e3eaee62cee3d9708742b39a09df8a54"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 9/9
  gaps_closed: []
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "At the next release, watch the Deploy run's `AltStorePAL` job with `submit: true` (`marketplace-upload.yml`: wait for processing, create or reuse the Notarization version, fill What's New per localization, attach the build, submit)"
    expected: "Every step green, the version is submitted for notarization, and the call record `asc-call-record-*` lists every App Store Connect call. A localization with no `ReleaseNotes/<version>.md` section stops the run before anything is submitted."
    why_human: "Needs the live App Store Connect service and the `app-marketplace` approval. The only live CI run (45583656180, 3.1.0 (164)) uploaded with submit off. The submit path has been exercised only by the offline fake-server tests (`actions-tool/tests/test_asc.py`). It cannot be done before the next real release's Deploy run. Recorded in `20-UAT.md` test 2 as pending."
  - test: "At the next Deploy Beta run and the next Deploy run, watch the tag steps (`release-tag.sh`: `Choose the beta tag` and `Check the beta tag`; `Check the release tag` and `Check the release tag on the built commit`)"
    expected: "The beta is released under `x.y.z-beta.<n>` and the release under `x.y.z`, each tag on the commit the run built (`github.sha`); no step moves a tag; the runner's `git ls-remote` over the checkout's credentials reads the tags as the offline tests assume. The 3.1.0 release finds `refs/tags/3.1.0` free."
    why_human: "Plan 20-15 (D-27) ran only against a fake `git` and, read-only, against the real remote from this Mac. Nothing was dispatched, so no runner has used the new steps. Recorded in `20-UAT.md` test 5."
  - test: "At the first Publish AltStore PAL dispatch with a version (after Apple accepts it), watch the `ProcessADP` job"
    expected: "The job (environment `app-marketplace`, one OK) finds the iOS version, reads its ADP ID and has AltStore process it; a version Apple has not accepted yet stops there and `Publish` never starts; the call record `asc-call-record-<version>-publish` lists the calls."
    why_human: "Quick 261130-epk was tested only against a fake App Store Connect and a fake AltStore. App Store Connect's answer for a version with no ADP is undocumented, so the first real answer settles whether a 404 and `data: null` are the only shapes. Recorded in `20-UAT.md` test 6."
---

# Phase 20: 3.0 Distribution (Marketplace Build, Notarization, Listing, Release Checks) Verification Report

**Phase Goal:** Make 3.0 distributable on the GitHub/AltStore Classic channel and on AltStore PAL: the marketplace build (same features as the GitHub IPA), the PAL source and listing with store screenshots decorated by the designer, the notarization pipeline through the collaborator's App Store Connect account, the website dependencies (privacy policy and PAL source URL; the support URL is the GitHub repository page), the fixed release mechanics and the two real-device checks. The last plan revises analytics for every 3.0 change, including the install source; the closing gate repeats the Release isolation scan on that final build. Tag creation and release order are not planned (owner decision).
**Verified:** 2026-11-30 at develop HEAD `de96f4e4a` (clean tree apart from the ignored `.claude/`; origin's `develop` has since gained 7 commits, a dependency update and a merge of `main`, which touch `Package.resolved` only)
**Status:** human_needed
**Re-verification:** Yes, after plan 20-15 (betas get their own tags, D-27), quick 261130-epk (ADP lookup from the version), the consent crash-report sentence and the `Reducer` rename. The earlier report (9/9, `human_needed`) was stale for five covered files.

The goal is achieved: no must-have failed and no gap needs a closure plan. The status is `human_needed` because three items need a live service or a real release run (below); none can be done before the next release. UAT checks 1 and 4 passed and check 3's issue was closed by plan 20-15 (all in `20-UAT.md`).

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A marketplace flavor has its own bundle ID for the app and the share extension and the same features as the GitHub IPA; the unsigned build and private local signing are unchanged | VERIFIED | `Config/Marketplace.xcconfig` sets `BUNDLE_ID_SUFFIX = .store`, its own URL scheme and `EHPANDA_DISTRIBUTION_CHANNEL = altstorePAL`. `EhPanda.xcodeproj/project.pbxproj` builds both bundle IDs as `app.ehpanda$(BUNDLE_ID_SUFFIX)` and `...$(BUNDLE_ID_SUFFIX).ShareExtension`. `Config/Signing.xcconfig` leaves the suffix empty and `Config/LocalSigning.xcconfig` keeps `.personal`. No `altstorePAL` branch exists in `AppPackage/Sources` outside the enum, so no feature is hidden. `App/Info.plist` declares `MKSellsDigitalGoods` false and reads the stamp from `$(EHPANDA_DISTRIBUTION_CHANNEL)` (`source` by default). The Release scan built both flavors. |
| 2 | A PAL source JSON exists (`marketplaceID`, `nsfw: true`, ADP download URLs, version history); Classic `AltStore.json` stays | VERIFIED | `AltStorePAL.json` on develop equals `main` and the live `https://ehpanda.app/AltStorePAL.json` byte for byte. It has `nsfw: true`, `marketplaceID` 6832942312, bundle `app.ehpanda.store`, 3.0.0 (163), `assetURLs` for manifest, signature and two variants (the manifest URL returned 200). The history filter is `actions-tool/altstore-add-version.jq`, held by the golden tests. `AltStore.json` lists 61 versions (newest 3.0.0 (163)), keeps the Classic bundle ID and `marketplaceID` null. |
| 3 | The listing has an all-ages icon and owner-approved decorated, non-adult store screenshots; the privacy policy is reachable in the app and on the listing, with a support URL; no "Apple-approved" wording | VERIFIED | The icon is kept by D-22. Seven 1260 x 2736 screenshots, `app-marketplace/iphone/01-home.png` to `07-more.png`, are in the PAL, Classic, SideStore and beta sources; icon and screenshot URLs return 200. The privacy pages `en` and `zh-Hant` return 200 live (all six checked 2026-11-25, `20-07-WEBSITE.md`); the app links them from `GeneralSettingView.swift` through `contact.privacy_policy`. The support URL `https://github.com/EhPanda-Team/EhPanda` returns 200. App Privacy answers published 2026-11-29 match `App/PrivacyInfo.xcprivacy` row for row (`20-06-ACCOUNT.md`). `test_no_apple_approved.py` passes. Apple accepted 3.0.0 (163) for notarization (`20-08-SUBMISSION.md`). |
| 4 | The support URL is the GitHub repository page and returns 200 | VERIFIED | Re-checked live: 200. |
| 5 | A CI job submits for notarization, waits for the ADP and publishes it to the PAL source (as amended: DIST-18-03 closed on the first CI upload, D-21 no longer asked; submit on the release path from 2026-11-26; `publish-pal.yml` takes the version since 2026-11-30) | VERIFIED (live submit and ADP-read paths pending, see human items 1 and 3) | `.github/workflows/marketplace-upload.yml` runs in the protected `app-marketplace` environment: signing, archive, verify, export, signing teardown, upload, then (with `submit`) wait, ensure the Notarization version, fill What's New, attach, submit, call record, key removal. `deploy.yml` job `AltStorePAL` calls it with `submit: true` on the built commit. `publish-pal.yml` is dispatched with the version on `main` only: `ProcessADP` (the only job in `app-marketplace`) writes the key, reads the version's ADP ID with `asc.py adp-id` (bare UUID only; a 404 or `data: null` stops as not accepted), removes the key under `if: always()`, uploads the call record, checks the UUID again and has AltStore process the ADP; the keyless `Publish` job fetches and publishes it. The 20-08 record shows the real ADP, four release assets re-downloaded with matching SHA-256, a `--dry-run` publish rebuilding `main`'s source byte for byte, an owner install of 3.0.0 (163), and CI upload run 45583656180. `actions-tool` 475 tests OK. |
| 6 | Release workflows give a build above 158, keep the Classic version history with non-explicit screenshots, and point the AltStore download URL at the release's actual asset; no plan creates, removes or renames a tag or sets release order (as amended by D-27: the workflows tag each beta `x.y.z-beta.<n>` and each release `x.y.z` once, on the built commit, and never move a tag) | VERIFIED (live runner use pending, see human item 2) | `actions-tool/check-build-number.sh` runs in `deploy.yml` against the sources fetched from `main`. The shipped build is 163. The `AltStore.json` 3.0.0 `downloadURL` is the release asset `EhPanda-AltStore.ipa`; it returned 200 and its SHA-256 equalled the listed `sha256` (checked in the earlier run; `AltStore.json` has not changed). `SideStore.json` lists its own asset. The `deploy.yml` URLs come from the release's own asset list. Tags: `deploy.yml` has no tag command (`FORBIDDEN` in `test_workflows.py` has no exception; `git grep` finds no `git tag` or tag push outside tests); `release-tag.sh release` stops the run before the archive when the tag is on another commit, and `verify` checks the tag before the sources are written. Run read-only against the real remote: `refs/tags/3.1.0` is free, `refs/tags/3.1.0-beta.1` is on the beta's commit `823bed3cc`, `beta 3.1.0` prints `3.1.0-beta.1` for that commit and `3.1.0-beta.2` for another, `release 3.0.0` on another commit fails. The `AltStoreBeta.json` 3.1.0 entry names `.../3.1.0-beta.1/EhPanda-Beta.ipa`: it answers 200, 21024154 bytes, SHA-256 equal to the listed `1e30aca8...`. The ROADMAP wording of this criterion still says no plan creates a tag; D-27 amends it for the workflows (see Other observations). |
| 7 | iPad Gallery Detail stall checked on a Release build and continued background downloads on an iPhone, on owner hardware | VERIFIED | `20-09-DEVICE.md`: ten cold launches of a Release 3.0.0 (159) build on the owner's iPad, no stall (slowest 5.88 s); the SC2 background-download procedure on the owner's iPhone, three sessions, as designed. The run found G-20-09-1 (a stopped whole-gallery repair read as complete) and fixed it test first (`7ab3e6eab`, `0ef108a0d`, then K0-a and B1), re-checked on the device. Limit: one iPad size in portrait only; the owner connected the devices and the agent drove them, by recorded owner consent. |
| 8 | Analytics record every 3.0 flow under the consent levels within ANALYTICS-01's rules: the install signal carries the distribution channel at every level, Minimal sends nothing else, nothing is sent before a level is chosen | VERIFIED | `AnalyticsClient.swift` `apply` returns on a nil level (nothing before a choice) and calls `installSignal.ensureSent()` for every chosen level. `InstallSignalSender.swift` sends one `App.installed` with a one-key payload `App.distributionChannel`. `AnalyticsSignal+Level.swift` has an exhaustive switch with no catch-all: the seven new 3.0 signals are `.basic`, reading and download activity `.full`, and `isSent(at:)` is false for a nil level. `DistributionChannel.swift` maps any stamp not on the closed list to `source`. The vocabulary was signed off in `20-12-VOCABULARY.md`; `AnalyticsClientTests` ran green in the gate. |
| 9 | The final 3.0 Release build, including the analytics revision, passes the Release isolation scan with 0 findings | VERIFIED (shipped 3.0.0 not scanned itself: accepted risk AR-01; not re-run at HEAD) | Scan of `develop` (commit `136148110` plus the one-file fix, committed as `6182ed247`): both flavors `passed: true`, 0 findings (`20-14-RELEASE-SCAN.md`). Since that commit the app changed by the `Reducer` rename and the consent sentence. I did not rebuild and re-scan Release for it; instead `git diff 6182ed247..HEAD` over `AppPackage`, `App`, `Config`, `ShareExtension` and the project file adds no line naming capture, automation, launch arguments or `ProcessInfo`, and no project, config or plist file changed. 20-14's own scan (`482eedde4`) was also 0 findings. |

**Score:** 9/9 truths verified, 0 behavior-unverified. The two live-service items are listed as human verification rather than as failed truths.

### Decisions honored

Checked against the recorded owner decisions, with no contradiction.

- **D-03 (no tags), as amended by D-27**: `test_workflows.py` allows no tag operation at all; the only tags are the ones `softprops/action-gh-release` creates from `tag_name` on `github.sha`. The force move is gone.
- **D-27 (own tag per beta, release tag once)**: honored by `release-tag.sh`, `deploy.yml` and `deploy-beta.yml` (truth 6).
- **D-18 (privacy manifest, every build)**: `App/PrivacyInfo.xcprivacy` declares UserDefaults (CA92.1), file timestamp (C617.1), four collected types, tracking false. It is valid (`plutil -lint` OK).
- **D-22 (icon kept)**, **D-26 (Classic first)**, and the recorded decisions that the snapshot gate stays off (20-11-GATE.md; `deploy.yml` carries only the "gate off" comments, `test_workflows.py` asserts it), D-25 dropped and D-21 no longer asked (20-08-SUBMISSION.md), 20-10-02 superseded and 20-11-03 deferred (20-VALIDATION.md): all consistent with the code.
- **Privacy**: no absolute home path, secret value or person's name was found in the phase records I read. Only secret names and key IDs appear.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `Config/Marketplace.xcconfig` | flavor identity and stamp | VERIFIED | Wired through `marketplace-upload.yml` and the Release scan. |
| `App/PrivacyInfo.xcprivacy` | manifest | VERIFIED | Lint OK; in the app target. |
| `actions-tool/check-build-number.sh` | build above published | VERIFIED | Called by `deploy.yml` and `marketplace-upload.yml`. |
| `actions-tool/altstore-pal.template.json` and `AltStorePAL.json` | PAL template and published source | VERIFIED | Published source equals template apart from `marketplaceID`, `appPermissions`, `versions` (tested). |
| `actions-tool/asc.py`, `marketplace-signing.sh`, `ExportOptions-marketplace.plist` | submit side | VERIFIED | Offline tests only for the submit calls. |
| `actions-tool/pal_publish.py`, `.github/workflows/publish-pal.yml` | publish side | VERIFIED | Dry run reproduces the real source (20-08); the ADP read and `process` are offline-tested only. |
| `actions-tool/release-tag.sh`, `.github/workflows/deploy.yml`, `deploy-beta.yml` | tag handling (D-27) | VERIFIED | Run read-only against the real remote; 28 script tests and the workflow tests. |
| `AppPackage/Sources/AnalyticsClient/*` | signals | VERIFIED | Wired from reducers; tests green. |
| Records `20-02-RECORD`, `20-06-ACCOUNT`, `20-07-WEBSITE`, `20-08-SUBMISSION`, `20-09-DEVICE`, `20-11-GATE`, `20-12-VOCABULARY`, `20-14-RELEASE-SCAN` | evidence | PRESENT | External-account facts (Apple, collaborator) are taken from the records; I could not check them independently. |

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| `deploy.yml` job `AltStorePAL` | `marketplace-upload.yml` | `uses:` with `submit: true`, `secrets: inherit` | WIRED |
| `marketplace-upload.yml` | `app-marketplace` environment | `environment:` on the job | WIRED |
| `Marketplace.xcconfig` | `App/Info.plist` stamp | `EHPANDA_DISTRIBUTION_CHANNEL` | WIRED |
| `DistributionChannel.current` | `App.distributionChannel` install payload and Basic default parameter | `InstallSignalSender`, `AnalyticsDefaultParameters` | WIRED |
| `AltStore.json` `downloadURL` | release asset | release asset list at deploy time | WIRED (live 200, hash match) |
| `AltStorePAL.json` | `https://ehpanda.app/AltStorePAL.json` | redirect to `main` | WIRED (live bytes equal) |
| Settings privacy row | `ehpanda.app/<language>/privacy/` | `contact.privacy_policy` | WIRED |

### Behavioral Spot-Checks and Probes

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| actions-tool suite | `cd actions-tool && python3 -m unittest discover -s tests -q` | 475 tests OK | PASS |
| Visual scripts suite | `python3 -m unittest discover -s Scripts/visual -q` | OK, exit 0 | PASS |
| FeatureTests (the project's `workflow.test_command`, on a new iPhone Air simulator with iOS 27.2) | `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests` | `** TEST SUCCEEDED **`: 2649 tests, 2499 passed, 141 skipped by the plan, 9 expected failures, 0 failed. One simulator only; the configured simulator no longer exists, and `develop` was 7 dependency-update commits behind origin at the time | PASS |
| Strict lint | SwiftLint 0.65.1 (the plugin's binary) `lint --strict --no-cache` over the 1009 tracked Swift files | 0 violations | PASS |
| Workflows lint | `actionlint` on `deploy.yml`, `deploy-beta.yml`, `marketplace-upload.yml`, `publish-pal.yml`; `shellcheck actions-tool/release-tag.sh` | no output | PASS |
| Tag lookups against the real remote | `release-tag.sh beta 3.1.0 <commit>`, `release 3.1.0 HEAD`, `release 3.0.0 HEAD`, `verify 3.1.0-beta.1 <commit>`, `verify 3.1.0 HEAD` | `3.1.0-beta.1`, `3.1.0-beta.2`, free, refused, ok, refused (3.1.0 not on origin) | PASS |
| Privacy manifest | `plutil -lint App/PrivacyInfo.xcprivacy` | OK | PASS |
| Live URLs | `curl -sSIL` on the repository page, the privacy pages en and zh-Hant, `AltStorePAL.json`, the 3.1.0 beta IPA | all 200; live `AltStorePAL.json` equals `origin/main` and the local file byte for byte | PASS |
| Beta IPA integrity | SHA-256 and size of `3.1.0-beta.1/EhPanda-Beta.ipa` against `AltStoreBeta.json` | equal | PASS |
| Release scan results | not re-run at HEAD (see truth 9) | | SKIP |

No probe scripts (`probe-*.sh`) are declared for this phase.

### Requirements Coverage

Every ID in the phase's PLAN frontmatter appears in `REQUIREMENTS.md`, and every ID in the phase's requirement list is claimed by at least one plan. No orphaned requirement.

| Requirement | Source plans | Status | Evidence |
|-------------|--------------|--------|----------|
| DIST-18-01 (flavor part) | 20-01, 20-14 | SATISFIED | Truth 1 and 9. |
| REL-18-01 | 20-02, 20-11, 20-14, 20-15 | SATISFIED | Truth 6; the "final build passes the Release scan" clause is truth 9. |
| DIST-18-02 | 20-03, 20-05, 20-06, 20-07, 20-10 | SATISFIED | Truths 2 and 3. The owner's PAL copy approval was replaced by "Classic copy kept" (owner decision, D-25 dropped). |
| DIST-18-03 | 20-04, 20-05, 20-06, 20-08 | SATISFIED as amended | Truth 5; already marked Complete. |
| UGC-18-01 | 20-07 | SATISFIED | Already Complete; the Phase 20 contact link was dropped by owner decision and the support URL returns 200. |
| MKT-18-01 | 20-10 | SATISFIED as amended | Seven owner-approved decorated screenshots on all four sources. The App Store Connect upload and any iPad set are not recorded (20-08, accepted); Apple accepted the build. |
| CAP-17-05 | 20-10 | SATISFIED as delivered | Closed by the owner (UAT check 4, pass): seven decorated screenshots by Claude Design, published to `EhPanda-Team/ehpanda-assets`; the text is not reworded. |
| DEV-18-01 | 20-09 | SATISFIED | Truth 7. |
| ANALYTICS-02 | 20-12, 20-13, 20-14 | SATISFIED | Truth 8. |

**Bookkeeping, not a gap:** the traceability table in `REQUIREMENTS.md` still shows Pending (and unchecked boxes) for DIST-18-01, DIST-18-02, MKT-18-01, REL-18-01, DEV-18-01, ANALYTICS-02 and CAP-17-05. These should be updated at phase close. I changed no planning file other than this report.

### Anti-Patterns Found

| File | Pattern | Severity | Impact |
|------|---------|----------|--------|
| Phase 20 files (workflows, `actions-tool`, config, analytics) | `TBD`, `FIXME`, `XXX` debt markers | none found | I read the files changed since iteration 6 in full and relied on the 7-iteration code review (iteration 7 clean, `20-REVIEW.md`), the security audit (`threats_open: 0`) and strict lint for the rest. |
| `.github/workflows/deploy.yml` | `git tag -f` and forced tag push | resolved | Removed by plan 20-15; no tag command remains in any workflow. |
| `20-14-RELEASE-SCAN.md` | The first table says the marketplace app identity was `app.ehpanda.marketplace` | INFO | Corrected in the record (2026-11-30); no code impact. |

### Other observations

- **Code review.** Iteration 7 reviewed the changes after iteration 6 and found nothing (`20-REVIEW.md`, `20-REVIEW-DISPOSITION.md`).
- **Security.** `20-SECURITY.md` gained the threats of plan 20-15 (T-20-35 to T-20-38) and quick 261130-epk (T-261130-epk-01 to -09), each checked against the code; `threats_open` stays 0.
- **ROADMAP wording.** Success criterion 6 still reads "no plan creates, removes or renames a tag". D-27 (owner decision) amends it for the workflows' tags. The criterion text is the owner's to amend; I did not edit the ROADMAP outside `gsd-tools`.
- **UAT check 3** still reads `result: issue` in `20-UAT.md` with its gap `resolved` by 20-15. I kept the recorded result as written; only the owner can mark it passed.
- **The 3.1.0 tag** is free: the owner renamed the beta's tag to `3.1.0-beta.1` and `AltStoreBeta.json` follows (`de96f4e4a`).
- **Consent screen.** The crash-report sentence resolves the UI review's W-1 (`80eac0204`); `FirstLaunchGateTests` covers it. I did not re-run the UI review.
- AR-01 (the shipped 3.0.0 was not scanned itself) and AR-02 (the snapshot gate is off for releases) are accepted risks in `20-SECURITY.md`, not reopened.
- Real-device checks ran on 3.0.0 (159), not the shipped 163; the code since then changed the download paths only through the recorded G-20-09-1 fixes, which the device re-checked.

### Human Verification Required

1. **First release-path submit** (`20-UAT.md` test 2, pending). At the next release, watch `AltStorePAL` with `submit: true`. Expected: all steps green and a submitted notarization version with a full call record. Why human: live App Store Connect and the `app-marketplace` approval; it cannot be done now.
2. **First runs of the tag steps** (`20-UAT.md` test 5, new). At the next Deploy Beta and Deploy runs, watch `release-tag.sh`'s steps. Expected: `x.y.z-beta.<n>` and `x.y.z` each on the built commit, nothing moved, `git ls-remote` works on the runner. Why human: no runner has run them.
3. **First `ProcessADP` run** (`20-UAT.md` test 6, new). After Apple accepts a version, dispatch Publish AltStore PAL with it and watch `ProcessADP`. Expected: ADP ID found and processed; an unaccepted version stops before `Publish`. Why human: live App Store Connect and AltStore; the answer for a version with no ADP is undocumented.

Resolved since the earlier report, with the owner's recorded results in `20-UAT.md`: the install with `entitlements: []` (test 1, pass), the release tag move (test 3, closed by plan 20-15, `resolved_by: 20-15`) and CAP-17-05 (test 4, pass, closed as delivered).

### Gaps Summary

No gaps. Every success criterion has code, live or recorded evidence, and every recorded owner decision is reflected in the repository. The remaining items need a live service or a real release run, so the status is `human_needed`.

---

_Verified: 2026-11-30_
_Verifier: Claude (gsd-verifier, run inline)_
