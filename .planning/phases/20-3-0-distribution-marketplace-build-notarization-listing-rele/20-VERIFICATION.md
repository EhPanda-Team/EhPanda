---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
verified: 2026-11-30T00:00:00Z
status: human_needed
score: 9/9 must-haves verified
covered_files:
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
  - AltStore.json
  - AltStorePAL.json
  - App/Info.plist
  - App/PrivacyInfo.xcprivacy
  - AppPackage/Sources/AnalyticsClient/AnalyticsSignal+Level.swift
  - AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift
  - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
  - Config/Flavor.xcconfig
  - Config/Marketplace.xcconfig
  - SideStore.json
  - actions-tool/altstore-pal.template.json
  - actions-tool/asc.py
  - actions-tool/check-build-number.sh
  - actions-tool/pal_publish.py
covered_digest: "v4:sha256:9809f47d8eaba4d2e10fc4ee9bb69f64857efd450d8f2468eaadd13e86a62aaf"
behavior_unverified: 0
overrides_applied: 0
human_verification:
  - test: "Install EhPanda from the live PAL source in AltStore PAL on a real device and confirm AltStore accepts `appPermissions.entitlements: []`"
    expected: "The install completes. The 3.0.0 (163) install the owner did succeeded with the two signed entitlements listed; the published source was then changed to `[]` (owner decision, 2026-11-21) and no install with `[]` is recorded (`20-08-SUBMISSION.md` Open; `20-08-SUMMARY.md`; `STATE.md`)."
    why_human: "Needs AltStore PAL and an owner device; the live source `AltStorePAL.json` currently ships `[]`, so an untested value is what users receive."
  - test: "At the next release, watch the Deploy run's `AltStorePAL` job with `submit: true` (`marketplace-upload.yml`: wait for processing, create or reuse the Notarization version, fill What's New per localization, attach the build, submit)"
    expected: "Every step green, the version is submitted for notarization, and the call record `asc-call-record-*` lists every App Store Connect call. A localization with no `ReleaseNotes/<version>.md` section stops the run before anything is submitted."
    why_human: "Needs the live App Store Connect service and the `app-marketplace` approval. The only live CI run (45583656180, 3.1.0 (164)) uploaded with submit off. The submit path has been exercised only by the offline fake-server tests (`actions-tool/tests/test_asc.py`, 420 tests green). Owner decisions made this the next release (quick 261126-0b9)."
  - test: "Owner decision on the release tag move in `deploy.yml` (`git tag -f \"$RELEASE_VERSION\" HEAD` and a force push of that tag, step `Commit update AltStore.json and SideStore.json`, added in `61148435f`)"
    expected: "The owner keeps it, changes it or removes it. `actions-tool/tests/test_workflows.py` already records that the owner did not ask for this way of doing it and that whether it stays is an open owner discussion (2026-11-30)."
    why_human: "It sits against D-03 (\"Tagging is not your business\": no plan creates, removes or renames a tag; Success Criterion 6). It is outside every plan, held by a test that names the exact two commands, and not a goal failure. Only the owner can settle it."
  - test: "Owner amends or closes CAP-17-05 in `REQUIREMENTS.md`"
    expected: "The requirement text (a designer agent, a validated local handoff) matches what was delivered (seven decorated iPhone screenshots by an outside designer the owner dispatched, published to `EhPanda-Team/ehpanda-assets`, no handoff validator)."
    why_human: "`20-10-SUMMARY.md` says CAP-17-05 is \"not met as written\" and that the owner or product lead must amend or close it. No amendment is recorded in `REQUIREMENTS.md`."
---

# Phase 20: 3.0 Distribution (Marketplace Build, Notarization, Listing, Release Checks) Verification Report

**Phase Goal:** Make 3.0 distributable on the GitHub/AltStore Classic channel and on AltStore PAL: the marketplace build (same features as the GitHub IPA), the PAL source and listing with store screenshots decorated by the designer, the notarization pipeline through the collaborator's App Store Connect account, the website dependencies (privacy policy and PAL source URL; the support URL is the GitHub repository page), the fixed release mechanics and the two real-device checks. The last plan revises analytics for every 3.0 change, including the install source; the closing gate repeats the Release isolation scan on that final build. Tag creation and release order are not planned (owner decision).
**Verified:** 2026-11-30 at develop HEAD `da09e8406` (clean tree, 7 commits ahead of `origin/develop`)
**Status:** human_needed
**Re-verification:** No, initial verification

The goal is achieved: no must-have failed and no gap needs a closure plan. The status is `human_needed` because four items need the owner or a live service (above). I judged the goal as amended by the recorded owner decisions and reopened none of them.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A marketplace flavor has its own bundle ID for the app and the share extension and the same features as the GitHub IPA; the unsigned build and private local signing are unchanged | VERIFIED | `Config/Marketplace.xcconfig` sets `BUNDLE_ID_SUFFIX = .store`, its own URL scheme and `EHPANDA_DISTRIBUTION_CHANNEL = altstorePAL`. `EhPanda.xcodeproj/project.pbxproj` builds both bundle IDs as `app.ehpanda$(BUNDLE_ID_SUFFIX)` and `...$(BUNDLE_ID_SUFFIX).ShareExtension`. `Config/Signing.xcconfig` leaves the suffix empty and `Config/LocalSigning.xcconfig` keeps `.personal`. No `altstorePAL` branch exists in `AppPackage/Sources` outside the enum, so no feature is hidden. `App/Info.plist` declares `MKSellsDigitalGoods` false and reads the stamp from `$(EHPANDA_DISTRIBUTION_CHANNEL)` (`source` by default). The Release scan built both flavors. |
| 2 | A PAL source JSON exists (`marketplaceID`, `nsfw: true`, ADP download URLs, version history); Classic `AltStore.json` stays | VERIFIED | `AltStorePAL.json` on develop equals `main` and the live `https://ehpanda.app/AltStorePAL.json` byte for byte. It has `nsfw: true`, `marketplaceID` 6832942312, bundle `app.ehpanda.store`, 3.0.0 (163), `assetURLs` for manifest, signature and two variants (the manifest URL returned 200). The history filter is `actions-tool/altstore-add-version.jq`, held by the golden tests. `AltStore.json` lists 61 versions (newest 3.0.0 (163)), keeps the Classic bundle ID and `marketplaceID` null. |
| 3 | The listing has an all-ages icon and owner-approved decorated, non-adult store screenshots; the privacy policy is reachable in the app and on the listing, with a support URL; no "Apple-approved" wording | VERIFIED | The icon is kept by D-22. Seven 1260 x 2736 screenshots, `app-marketplace/iphone/01-home.png` to `07-more.png`, are in the PAL, Classic, SideStore and beta sources; icon and screenshot URLs return 200. The privacy pages `en` and `zh-Hant` return 200 live (all six checked 2026-11-25, `20-07-WEBSITE.md`); the app links them from `GeneralSettingView.swift` through `contact.privacy_policy`. The support URL `https://github.com/EhPanda-Team/EhPanda` returns 200. App Privacy answers published 2026-11-29 match `App/PrivacyInfo.xcprivacy` row for row (`20-06-ACCOUNT.md`). `test_no_apple_approved.py` passes. Apple accepted 3.0.0 (163) for notarization (`20-08-SUBMISSION.md`). |
| 4 | The support URL is the GitHub repository page and returns 200 | VERIFIED | Re-checked live: 200. |
| 5 | A CI job submits for notarization, waits for the ADP and publishes it to the PAL source (as amended: DIST-18-03 closed on the first CI upload, D-21 no longer asked; submit on the release path from 2026-11-26) | VERIFIED (live submit path pending, see human item 2) | `.github/workflows/marketplace-upload.yml` runs in the protected `app-marketplace` environment: signing, archive, verify, export, signing teardown, upload, then (with `submit`) wait, ensure the Notarization version, fill What's New, attach, submit, call record, key removal. `deploy.yml` job `AltStorePAL` calls it with `submit: true`. `publish-pal.yml` takes the ADP ID. The 20-08 record shows the real ADP, four release assets re-downloaded with matching SHA-256, a `--dry-run` publish rebuilding `main`'s source byte for byte, an owner install of 3.0.0 (163), and CI upload run 45583656180. `asc.py` and `pal_publish.py` tests pass. |
| 6 | Release workflows give a build above 158, keep the Classic version history with non-explicit screenshots, and point the AltStore download URL at the release's actual asset; no plan creates, removes or renames a tag or sets release order | VERIFIED (one workflow-level tag operation, see Warnings) | `actions-tool/check-build-number.sh` runs in `deploy.yml` against the sources fetched from `main`. The shipped build is 163. The `AltStore.json` 3.0.0 `downloadURL` is the release asset `EhPanda-AltStore.ipa`; it returns 200 and its SHA-256 equals the listed `sha256` (e6087642...). `SideStore.json` lists its own asset. The `deploy.yml` URLs come from the release's own asset list (`browser_download_url`, checked with `curl -sSfIL`). |
| 7 | iPad Gallery Detail stall checked on a Release build and continued background downloads on an iPhone, on owner hardware | VERIFIED | `20-09-DEVICE.md`: ten cold launches of a Release 3.0.0 (159) build on the owner's iPad, no stall (slowest 5.88 s); the SC2 background-download procedure on the owner's iPhone, three sessions, as designed. The run found G-20-09-1 (a stopped whole-gallery repair read as complete) and fixed it test first (`ba23bb5c4`, `6d209450e`, then K0-a and B1), re-checked on the device. Limit: one iPad size in portrait only; the owner connected the devices and the agent drove them, by recorded owner consent. |
| 8 | Analytics record every 3.0 flow under the consent levels within ANALYTICS-01's rules: the install signal carries the distribution channel at every level, Minimal sends nothing else, nothing is sent before a level is chosen | VERIFIED | `AnalyticsClient.swift` `apply` returns on a nil level (nothing before a choice) and calls `installSignal.ensureSent()` for every chosen level. `InstallSignalSender.swift` sends one `App.installed` with a one-key payload `App.distributionChannel`. `AnalyticsSignal+Level.swift` has an exhaustive switch with no catch-all: the seven new 3.0 signals are `.basic`, reading and download activity `.full`, and `isSent(at:)` is false for a nil level. `DistributionChannel.swift` maps any stamp not on the closed list to `source`. The vocabulary was signed off in `20-12-VOCABULARY.md`; `AnalyticsClientTests` ran green in the gate. |
| 9 | The final 3.0 Release build, including the analytics revision, passes the Release isolation scan with 0 findings | VERIFIED (shipped 3.0.0 not scanned itself: accepted risk AR-01) | Scan of `develop` (commit `456abb64a` plus the one-file fix, committed as `b0ec7a0f2`): both flavors `passed: true`, 0 findings (re-read from `.capture/release-20-develop/{default,marketplace}/scan/release-isolation.json`). The first run found `capture_diagnostics` in Release (3 findings per flavor, added after 3.0.0), which `b0ec7a0f2` fixed with `#if DEBUG`. Between that commit and HEAD only planning files and one Python test changed. 20-14's own scan (`3c844a2bd`) was also 0 findings. |

**Score:** 9/9 truths verified, 0 behavior-unverified. The two live-service items are listed as human verification rather than as failed truths.

### Decisions honored

Checked against the recorded owner decisions, with no contradiction except the one tag item.

- **D-03 (no tags)**: `test_workflows.py` allows exactly one tag operation, the force move in `deploy.yml`. See Warnings.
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
| `actions-tool/pal_publish.py`, `.github/workflows/publish-pal.yml` | publish side | VERIFIED | Dry run reproduces the real source. |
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
| actions-tool suite | `cd actions-tool && python3 -m unittest discover -s tests -q` | 420 tests OK | PASS |
| Visual scripts suite | `python3 -m unittest discover -s Scripts/visual -q` | 467 tests OK | PASS |
| Workflows lint | `actionlint` on `deploy.yml`, `deploy-beta.yml`, `marketplace-upload.yml`, `publish-pal.yml` | no output, exit 0 | PASS |
| Privacy manifest | `plutil -lint App/PrivacyInfo.xcprivacy` | OK | PASS |
| Live URLs | `curl -sSIL` on privacy en and zh-Hant, PAL source, repository page, Classic IPA, PAL manifest, screenshot, icon | all 200 | PASS |
| Classic IPA integrity | SHA-256 of the live `EhPanda-AltStore.ipa` against `AltStore.json` | equal | PASS |
| Release scan results | re-read both `release-isolation.json` | `passed: true`, 0 findings | PASS |
| Xcode build, FeatureTests, SwiftLint | not run (per instruction); the orchestrator's evidence is 3833 cases, 0 failed, and 0 lint violations | relied on | SKIP |

No probe scripts (`probe-*.sh`) are declared for this phase.

### Requirements Coverage

Every ID in the phase's PLAN frontmatter appears in `REQUIREMENTS.md`, and every ID in the phase's requirement list is claimed by at least one plan. No orphaned requirement.

| Requirement | Source plans | Status | Evidence |
|-------------|--------------|--------|----------|
| DIST-18-01 (flavor part) | 20-01, 20-14 | SATISFIED | Truth 1 and 9. |
| REL-18-01 | 20-02, 20-11, 20-14 | SATISFIED (tag note) | Truth 6; the "final build passes the Release scan" clause is truth 9. |
| DIST-18-02 | 20-03, 20-05, 20-06, 20-07, 20-10 | SATISFIED | Truths 2 and 3. The owner's PAL copy approval was replaced by "Classic copy kept" (owner decision, D-25 dropped). |
| DIST-18-03 | 20-04, 20-05, 20-06, 20-08 | SATISFIED as amended | Truth 5; already marked Complete. |
| UGC-18-01 | 20-07 | SATISFIED | Already Complete; the Phase 20 contact link was dropped by owner decision and the support URL returns 200. |
| MKT-18-01 | 20-10 | SATISFIED as amended | Seven owner-approved decorated screenshots on all four sources. The App Store Connect upload and any iPad set are not recorded (20-08, accepted); Apple accepted the build. |
| CAP-17-05 | 20-10 | NEEDS OWNER (human item 4) | Delivered in substance by an outside designer; the text's "designer agent" and "validated local handoff" were never done. |
| DEV-18-01 | 20-09 | SATISFIED | Truth 7. |
| ANALYTICS-02 | 20-12, 20-13, 20-14 | SATISFIED | Truth 8. |

**Bookkeeping, not a gap:** the traceability table in `REQUIREMENTS.md` still shows Pending (and unchecked boxes) for DIST-18-01, DIST-18-02, MKT-18-01, REL-18-01, DEV-18-01, ANALYTICS-02 and CAP-17-05. These should be updated at phase close. I changed no planning file other than this report.

### Anti-Patterns Found

| File | Pattern | Severity | Impact |
|------|---------|----------|--------|
| Phase 20 files (workflows, `actions-tool`, config, analytics, `AccessibilityIdentifiers.swift`) | `TBD`, `FIXME`, `XXX` debt markers | none found | I did not run a full-file scan of every changed file. I read the key files and relied on the 6-iteration code review (clean), the security audit (`threats_open: 0`) and strict lint. |
| `.github/workflows/deploy.yml` | `git tag -f` and forced tag push | WARNING (owner decision) | See human item 3. |
| `20-14-RELEASE-SCAN.md` | The first table says the marketplace app identity was `app.ehpanda.marketplace`; the flavor suffix has been `.store` since 2026-11-13, and the correction note covers only the default flavor | INFO | A record inconsistency; the re-scan table is right. No code impact. |

### Other observations

- `develop` is 7 commits ahead of `origin/develop` (unpushed, pushes need the owner's go-ahead).
- AR-01 (the shipped 3.0.0 was not scanned itself) and AR-02 (the snapshot gate is off for releases) are accepted risks recorded in `20-SECURITY.md`; they are owner decisions and not reopened.
- Real-device checks ran on 3.0.0 (159), not the shipped 163. The code since then changed the download paths only through the recorded G-20-09-1 fixes, which the device re-checked.

### Human Verification Required

1. **Install with `entitlements: []` from the live PAL source.** Test: add the source in AltStore PAL and install. Expected: installs. Why human: needs the AltStore PAL service and an owner device; no install with `[]` is recorded.
2. **First release-path submit.** Test: at the next release, watch `AltStorePAL` with `submit: true`. Expected: all steps green and a submitted notarization version with a full call record. Why human: live App Store Connect and the `app-marketplace` approval; only offline tests cover it.
3. **Tag move in `deploy.yml`.** Test: owner keeps, changes or removes it. Why human: it sits against D-03 and the test file calls it an open owner discussion.
4. **CAP-17-05 text.** Test: owner amends or closes it. Why human: only the owner can change the requirement.

### Gaps Summary

No gaps. Every success criterion has code, live or recorded evidence, and every recorded owner decision is reflected in the repository. The remaining items need the owner or a live Apple service, so the status is `human_needed`.

---

_Verified: 2026-11-30_
_Verifier: Claude (gsd-verifier)_
