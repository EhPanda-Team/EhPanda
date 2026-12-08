---
gsd_state_version: "1.0"
milestone: v3.0.0
current_phase: 05
current_phase_name: Adaptive Layout & Universal Orientation
status: completed
stopped_at: Phase 05 verification passed (05-UAT.md 13/13); all phases complete, next /gsd-complete-milestone v3.0.0
last_updated: "2026-12-08T17:37:14.000Z"
last_activity: 2026-12-09
last_activity_desc: Phase 05 verification passed (05-UAT.md tests 12 and 13, truths 9 and 10); all phases complete
state_head: d767b3c7808a0892fa3439e626adddb0d5444f66
progress:
  total_phases: 21
  completed_phases: 21
  total_plans: 365
  completed_plans: 365
  percent: 100
milestone_name: Dependency Reduction & Modernization
source_head: a9b6e1185
---

# Project State

**Phase 20 planned** (2026-11-09) on `feature/gsd-phase-20`, in parallel with Phase 19 (owner decision; product lead decision): `20-CONTEXT.md`, `20-RESEARCH.md`, 14 plans following the fixed order (D-14), and `20-VALIDATION.md`; OQ-1 resolved by D-22 (product lead decision: the current icon is kept). Product lead decision answered OQ-G, OQ-C and OQ-D (D-23 to D-25): 20-07, 20-09 and 20-12 start in wave 1, so the phase runs in 8 waves; the PAL `developerName` is "EhPanda Team"; the copywriter writes a PAL-specific subtitle and description, approved by the owner at the listing step with the first screenshot's caption. Owner decision (D-26): 3.0 ships on GitHub and AltStore Classic first, with ehpanda.app going live at that release, and the AltStore PAL submission follows. So 20-08 moves to wave 8 after 20-14, OQ-A is answered (20-10's set) and OQ-B is moot. Open before or during execution: OQ-E and OQ-F (20-RESEARCH.md). OQ-E answered at 20-12 (product lead decision; owner decision).

## Phase 20 executing — 2026-11-09

- **20-01 complete** (`2cc95d36d`, `6d1002b59`, `348cc042f`, `f21e83cd5`, `f2e6295d3`, `42304dd42`;
  `20-01-SUMMARY.md`, `45349e362`): `Config/Marketplace.xcconfig` (`.marketplace`, name EhPanda, scheme `ehpanda-marketplace`,
  stamp `altstorePAL`); `App/Info.plist` reads the stamp from `EHPANDA_DISTRIBUTION_CHANNEL` (`source` in
  `Flavor.xcconfig`), so unsigned builds and `package-channel.sh` are unchanged; `GalleryURLParser` takes the new
  scheme; `App/PrivacyInfo.xcprivacy` (UserDefaults CA92.1, FileTimestamp C617.1, three unlinked analytics data
  types) ships in the app of every build, the extension has none. Both unsigned archives checked. DIST-18-01 stays
  Pending (20-14 shares it). Next: 20-02.
- **20-02 complete** (`8b4e96a07`, `8134b3e98`, `289895d1d`, `bc637e04b`, `6eecb71a3`; `20-02-SUMMARY.md`,
  `1e690a533`): `deploy.yml` checks the build number before the tests, against main's AltStore.json, SideStore.json
  and altstore-beta.json (not the PAL source); `test_workflows.py` guards that step, the asset URLs, the
  history-keeping filter call and the notes checks, and forbids tag commands. The build is 3.0.0 (159), one above
  main's 158; `bump-version.sh` now leaves the UI and snapshot test targets at 1. `EhPanda-Team/ehpanda-assets` is
  public at `d69b30a` (owner decision; created by the orchestrator) and the seven screenshot URLs return 200.
  REL-18-01 stays Pending. `ReleaseNotes/3.0.0.md` (owner content) is still needed before the release PR.
- **20-03 complete** (`231ec93b9`, `033d82142`, `d686d4230`, `4e6048918`; `20-03-SUMMARY.md`):
  `actions-tool/altstore-pal.template.json` (source `app.ehpanda.altstorepal`, app `app.ehpanda.marketplace`,
  AltStore.json's metadata, `nsfw: true`, empty `marketplaceID`, no screenshots, no versions).
  `altstore-add-version.jq` takes optional `assetURLs` (manifest = `downloadURL`, no `sha256`), `entitlements`
  (replace, without the two identity keys) and `marketplaceID` (set once, then must match). Golden files prove the
  Classic, SideStore and beta output byte-identical. `check_source(pal=True)` checks the PAL source.
  `AltStorePAL.json` is not created. The public address will be https://ehpanda.app/AltStorePAL.json (owner
 decision). Open items: the template still has the Classic copy, which 20-10 replaces with the PAL copy (D-25); 20-10's
  `pal/` screenshot paths are stale (`app-marketplace/`). DIST-18-02 stays Pending.
  **Identifier changed (owner decision, 2026-11-13):** the marketplace flavor's bundle ID is now `app.ehpanda.store` (`BUNDLE_ID_SUFFIX = .store`) and its extension `app.ehpanda.store.ShareExtension`; the flavor's names, scheme `ehpanda-marketplace` and `MARKETPLACE_*` variables are unchanged. The `.marketplace` / `app.ehpanda.marketplace` mentions in the 20-01 and 20-03 records above are history.
- **20-04 complete** (`4254e2e98`, `218e15d09`, `b359d1eff`, `3c8d95db4`, `2e06cff00`; `20-04-SUMMARY.md`):
  `actions-tool/asc.py` (stdlib + openssl ES256; `check-build`, `wait-build`, `ensure-version` with
  NOTARIZATION/MANUAL, `attach-build`, `submit`, `adp-id`; method-scoped allow-list with no record-making path;
  call record with key ID and role only), `actions-tool/marketplace-signing.sh` (temporary keychain, profiles,
  generated xcconfig selecting `$(EHPANDA_PROFILE_$(TARGET_NAME))`, always-safe teardown),
  `ExportOptions-marketplace.plist`, and `.github/workflows/deploy-pal.yml`: `workflow_dispatch` only, `submit` job in
  environment `pal-notarization` (D-26: first live run is 20-08). Secret and variable names fixed in the workflow
  header for 20-06. Nothing contacted Apple; the workflow was not dispatched. Open items: upload without
  `-allowProvisioningUpdates` and manual release before AltStore can fetch the ADP are first seen at 20-08; the PAL
  template still has the Classic copy, which 20-10 replaces and updates its test (D-25). DIST-18-03 stays Pending.
  **Renamed after 20-04 (owner decision: secrets and variables use full names, never abbreviations):**
  secrets `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_PRIVATE_KEY`,
  `DISTRIBUTION_CERTIFICATE`, `DISTRIBUTION_CERTIFICATE_PASSWORD`, `PROVISIONING_PROFILE_APP`,
  `PROVISIONING_PROFILE_SHARE_EXTENSION`, `APPLE_TEAM_ID`; variables `ALTSTORE_PAL_MARKETPLACE_ID`,
  `APP_STORE_CONNECT_KEY_ROLE`. The 20-04 names in this entry and its SUMMARY are the old ones; 20-06 uses the new.
- **20-05 complete** (`05e4c3fdf`, `675e517e8`, `cc940b667`, `42560fc22`, `ad2b55424`; `20-05-SUMMARY.md`):
  `.github/actionlint.yaml` declares the `xcode-27` label (actionlint clean on every workflow).
  `actions-tool/pal_publish.py`: `process` (AltStore `POST /adps`), `fetch` (polls `GET /adps/<id>` for
  `downloadURL`, or `--from` a zip or folder; byte copies with SHA-256 per file), `publish` (release by the version's
  tag only, never created; `EhPanda-AltStorePAL-*` assets, re-downloaded and hash-compared; `assetURLs`,
  entitlements and privacy from the signed variant; `AltStorePAL.json` on main with five push attempts;
  `--dry-run`). `deploy-pal.yml` gains the `publish` job and the `dry_run` input (default true). Research: Apple
  generates the ADP on acceptance when the app is already on a marketplace (no POST; the POST stays refused, D-07),
  and in Pending Developer Release, so MANUAL does not block the package; whether AltStore PAL distributes a
  version still pending release is undocumented, an open item for the owner at 20-08 (no release call was added).
  Nothing contacted AltStore, Apple or GitHub. DIST-18-02 and DIST-18-03 stay Pending.
- **20-12 complete** (`c29454b7d` proposal; sign-off in the 20-12 docs commit; `20-12-SUMMARY.md`):
  `20-12-VOCABULARY.md` is signed off (OQ-E). Product lead decision approves the §2 signals (seven, all Basic).
  Owner decision drops `Moderation.reportReason` (3-i): the report signal carries the outcome only and the README
  line loses "with its reason". Owner decision puts `App.distributionChannel` on every signal at Basic and Full (§3
  option 1), with one README Basic line. OI-4 answer A and the SC8 wording are developer calls; ROADMAP SC8 now
  reads "nothing is sent before a level is chosen". No level description changes; no code changed. 20-13
  implements it.
- **20-10 closed (2026-11-10)** (`b9a4e95a4` RED, `aee178608` GREEN; `20-10-SUMMARY.md`): by product lead
  decision, after an owner decision ("Screenshots for PAL? Approved."), with the owner's seven decorated iPhone
  screenshots (owner decision; pushed, assets `41f9a13`). The PAL template lists them exactly as the
  other sources do; the source-template tests hold it to that. No Phase 19 renders; 20-10 no longer depends on
  Phase 19 (20-11 still does). Moved to 20-08: the collaborator's App Store Connect upload, the PAL copy
  (copywriter) and its owner approval, and the iPad 13-inch question (no iPad set exists). MKT-18-01,
  DIST-18-02 and CAP-17-05 stay Pending.
- **20-11 complete (2026-11-11)** (merge `5246b41e9`; RED `b44ed449b`, `a39c7ebe1`, `72922aeb9`; GREEN `7de1d2cc6`,
  `f4a049f57`; `20-11-GATE.md`, `20-11-SUMMARY.md`): OQ-F answered by an owner decision (main-first); this branch merged
  `main` (Phase 19 closed with deferred items; conflicts in `deploy.yml`, `actionlint.yaml`, ROADMAP and STATE
  resolved, both phases' work kept). `actions-tool/require-snapshot-gate.sh <sha> aggregate [--merged-pr]
  [--compare-only]` passes only for a GitHub Actions run of that name that is `success`; `deploy.yml` (PR head,
  `--compare-only`) and `deploy-pal.yml` (`--merged-pr --compare-only`) require it right after Checkout. The check name
  `aggregate` is now read from the real `snapshot-gate.yml`. Two gaps found and fixed in `actions-tool`: a dispatch on
  a squash or rebase commit on `main` has no check run (main is linear; the gate does not run on pushes to main), and a
  candidate-mode run is also an `aggregate` check run (a spoof); `snapshot-gate.yml` is unchanged. Live reads against
  EhPanda-Team/EhPanda are all exit 1 (PR 469's head: `aggregate` failure; the candidate branch head and a commit with
  no run: no check run): honest, since the gate pass is deferred and no baseline is approved. `main`'s `deploy.yml`
  also calls the gate itself in compare mode (`snapshot-gate / aggregate`); both are kept. REL-18-01 stays Pending.
- **20-13 complete (2026-11-11)** (RED `226e127ac`, `525ddd9c2`; GREEN `a877432b5`, `d55690547`; README and COVERAGE
  `bd28673d8`; `20-13-SUMMARY.md`): the seven signals of 20-12 (all Basic, closed values) are implemented and sent
  from the first-launch (`AppReducer`, after the apply, on either order of the choice and the deferred launch),
  Settings, Report form, comment moderation and Blocked Users flows; `App.distributionChannel` is the one default
  parameter at Basic and rides with the five settings at Full. No level description changed. OI-4 answer A: no code,
  COVERAGE.md names `App.installed` as the install count. README Analytics section updated in six languages
  (`18-copy-check.py --readmes` passes). Full FeatureTests: iPad 0 failed; iPhone 5 failed, all in
  `VisualSnapshotTests` (no scene in the full run; they pass alone), none touched by this plan. ANALYTICS-02 stays
  Pending (20-14 shares it). Next: 20-14 when 20-09's open items allow.
- **20-14 complete (2026-11-11)** (`1724e11c3`; `20-14-SUMMARY.md`, `20-14-RELEASE-SCAN.md`): `verify-release.py` on the
  branch build, default and `-xcconfig Config/Marketplace.xcconfig`: 0 findings each (379 payload files, 150 graph
  targets, 4 link maps, one accepted inert shell; the Release probe launch survives, the Debug control ends). Gate:
  `actions-tool` 201, `Scripts/visual` 384, FeatureTests iPhone and iPad 2034 tests each with 0 failed, strict lint
  0 violations (867 files), actionlint clean (10 workflows). The TCA refactors changed no Comments, Detail or Settings
  snapshot (before/after local runs: iPhone 248, iPad portrait 126, identical; iPad landscape cannot run locally; no
  recorded references exist, none re-recorded). `20-VALIDATION.md` rows updated, `nyquist_compliant` stays false
  (20-10-02 superseded, 20-11-03 live read exits 1, 20-08-02 not yet run). 20-09 ticked in the roadmap (`6aac35375`).
  Left: 20-06, 20-07, 20-08 and the release order (Classic release, then the PAL submission, D-26).
- **Decision (2026-11-11, owner decision; product lead decision):** the website gets no GitHub Issues link. The
  published contact link is out of the 3.0 plan (ROADMAP Phase 20 item 4 and SC4, D-05, 20-07, 20-08 amended), and
  UGC-18-01 is marked complete. The App Store Connect Support URL is the GitHub repository page,
  https://github.com/EhPanda-Team/EhPanda (guideline 1.5 is a Notarization guideline; 1.2 is not).
- **20-06 status (2026-11-25):** `20-06-ACCOUNT.md` is written from verified facts (the app record, the environment's eight secrets and reviewer rule, the age rating). Amended (owner decision, `3b6b8f403`): the profile names, the key's ID, type and role, and who did each step and when are not required; the first CI upload proves the profiles and key. Open: the App Privacy answers must match the manifest's four types, Crash Data included (to be checked in App Store Connect; the public API does not serve them). No SUMMARY yet.
- **20-08 amended (2026-11-25, owner decisions):** D-25 is dropped, so the PAL listing keeps the Classic copy and screenshots. DIST-18-03 closes on the first Deploy run whose `AltStorePAL` job uploads a marketplace build with the `app-marketplace` secrets; D-21 is no longer asked.
- **20-08 complete (2026-11-25):** the AltStore PAL upload, now `marketplace-upload.yml` (called by Deploy and run on each push to `develop`, owner decisions), uploaded 3.1.0 (164) in run 45583656180 after the owner's approval; every step green, no release or source change. DIST-18-03 Complete. Build 164 is used, so the 3.1.0 release needs 165 or later. Seen: the export's "Upload Symbols Failed" warning for `Sentry.framework` (no SDK dSYM in the archive). Left in Phase 20: 20-06 (App Privacy check).
- **First live run of the release path (2026-11-29, run 46245014319, hand dispatch on `develop` with submit on, 3.1.0 (169)):** the upload through the Build Upload API, the wait for processing, `ensure-version` (created version 3.1.0 for notarization, `3f9de282-3cec-4c2d-be9d-9bd84b3f562e`; the owner confirmed in App Store Connect on 2026-11-29 that this step worked), What's New (en-US) and attaching the build all succeeded, so the first two 261126-dkv open risks are answered for this build. `submit` failed: `POST /v1/reviewSubmissions` made a new review submission (201), then `POST /v1/reviewSubmissionItems` returned 409 `STATE_ERROR.ENTITY_STATE_INVALID` (the version is not in a valid state to be reviewed). The run log does not give Apple's associated errors; App Store Connect's version page lists what is missing. One candidate is the App Privacy answers, still not entered (20-06, owner decision, 2026-11-28). The empty review submission stays open, and the next `submit` reuses it. Build 169 is used.
- **20-06 Task 3 history (2026-11-22, owner decisions; the live check below superseded its missing-secret list):** the GitHub environment is named `app-marketplace`
  (was `pal-notarization`; `deploy.yml`, `marketplace-signing.sh` and the workflow tests renamed), created on
  EhPanda-Team/EhPanda with the owner (chihchy) as required reviewer and no branch policy.
  `ALTSTORE_PAL_MARKETPLACE_ID` = 6832942312 is a repository variable, not an environment one, because
  `publish-pal.yml` runs in no environment and reads it too. On the owner's instruction the agent set
  `DISTRIBUTION_CERTIFICATE` (Apple Distribution: JYITECH CO.,LTD, expires 2027-11-10),
  `PROVISIONING_PROFILE_SHARE_EXTENSION` (App Store profile "EhPanda Shared Extension") and `APPLE_TEAM_ID`
  from the owner's files. `PROVISIONING_PROFILE_APP` is held: the supplied `app.ehpanda.store` profile
  ("EhPanda") is Ad Hoc (provisioned devices, no `beta-reports-active`) and cannot sign an App Store Connect
  upload; an App Store profile is needed. Still missing: `PROVISIONING_PROFILE_APP`,
  `DISTRIBUTION_CERTIFICATE_PASSWORD`, the three `APP_STORE_CONNECT_*` secrets and the
  `APP_STORE_CONNECT_KEY_ROLE` environment variable.
  **Live check (2026-11-25, as chihchy, owner's OK):** the record above was wrong in two places.
  `PROVISIONING_PROFILE_SHARE_EXTENSION` is not in `app-marketplace`, and `DISTRIBUTION_CERTIFICATE_PASSWORD` is
  (set 2026-11-22). The environment holds `APPLE_TEAM_ID`, `DISTRIBUTION_CERTIFICATE` and
  `DISTRIBUTION_CERTIFICATE_PASSWORD`, and no variables. The repository holds the secrets `DEPLOY_KEY`,
  `DISCORD_WEBHOOK`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHANNEL_ID`, `TELEMETRYDECK_APP_ID`, `TELEMETRYDECK_SALT`,
  `SENTRY_DSN` and `SENTRY_AUTH_TOKEN`, and the variables `ALTSTORE_PAL_MARKETPLACE_ID`, `SENTRY_ORGANIZATION`,
  `SENTRY_PROJECT` and `SENTRY_URL` (crash reporting's setup is complete). Still missing, all from the collaborator:
  `PROVISIONING_PROFILE_APP` and `PROVISIONING_PROFILE_SHARE_EXTENSION` (App Store profiles) and the three
  `APP_STORE_CONNECT_*` secrets.
  **`APP_STORE_CONNECT_KEY_ROLE` removed (2026-11-25, owner decision):** it only copied the key's role into the
  call record for D-21's App Manager key test, which no longer runs since the job only uploads (2026-11-21). The
  variable, its `deploy.yml` header line and the record's `keyRole` field are gone; the record keeps the key ID.
- **20-07 complete (2026-11-25)** (`d20f6bfc7` wording guard, `3b152ad8e` draft, `bcc964ce4` live check;
  `20-07-SUMMARY.md`, `20-07-WEBSITE.md`): live check at 2026-11-25T08:34Z, after the site went live with 3.0 (D-26):
  the six `https://ehpanda.app/<language>/privacy/` pages and the support URL
  https://github.com/EhPanda-Team/EhPanda return 200; `https://ehpanda.app/AltStorePAL.json` answers 302 to
  `https://github.com/EhPanda-Team/EhPanda/raw/main/AltStorePAL.json`; no Apple-approval wording on the six pages
  (and none in tracked files outside `.planning/`, guarded by `test_no_apple_approved.py`). DIST-18-02 stays Pending
  (20-08 shares it); the privacy page rewrite for the three analytics levels stays with the 3.0 release (D-10). Next:
  20-06 Task 3 and 20-08.
- **20-08: first PAL source by hand (2026-11-21, owner decision).** Apple accepted 3.0.0 (163) for Notarization,
  submitted outside `deploy-pal.yml` (no run yet); the App Store Connect key is not available yet, so the first
  `AltStorePAL.json` was made by hand. ADP `453ead28-2d2b-49d1-a398-5a06ca29186b`, fetched with
  `pal_publish.py fetch`: `manifest.json` (`appleItemId` 6832942312, the `marketplaceID`), `signature` and
  `variant/<uuid>.ipa` for iPad and iPhone. **The variants are encrypted**, so `pal_publish.py publish` cannot read
  entitlements or privacy from them; the entitlements (`beta-reports-active`, `get-task-allow`) come from the
  signed build-163 archive (app and ShareExtension), the privacy key from `App/Info.plist`. The source was built
  with the publish filter and passes `check_source(pal=True)`. Owner decision: the source identifier is
  `app.ehpanda.altstore.pal`. The four ADP files are `EhPanda-AltStorePAL-*` assets of the 3.0.0 release
  (re-downloaded, hashes equal), and the owner's install on iPhone worked. On `main` through #476 (merge
  `aa9d0fc41`, owner bypass of the code-owner review; #475 withdrawn), so https://ehpanda.app/AltStorePAL.json is
  live. Record: `20-08-SUBMISSION.md`. **Entitlements rule (owner decision, 2026-11-21):** the source lists only
  the project's entitlements files and leaves out what Apple's signing adds, so 3.0.0 lists `[]` on `develop` and
  `main`; no install with `[]` tried yet. `pal_publish.py publish` follows the rule (2026-11-21): facts from
  `manifest.json`, permissions from the files `deploy-pal.yml` passes (held to `project.pbxproj`), the variants
  never read; its dry run on the real ADP rebuilds `main`'s source byte for byte. Open: the D-21 answer (no
  `deploy-pal.yml` run yet), so DIST-18-03 stays Pending.
- **`develop` re-signed (2026-11-21, owner decision).** `main` requires verified signatures, and two `develop`
  commits were unsigned: the dependency update and the gsd-core docs commit. Those two, and every commit after the
  first of them (22 in all), were signed again with their trees, authors, messages and dates kept. The dependency
  update's committer is now the owner. The 261117-tyj records point at the new hashes. Branches built on the old
  commits (`fix/snapshot-scenarios`, `update-dependencies`) need rebasing onto the new `develop`.

## Phase 19 complete, with deferred items — 2026-11-11

Phase 19 (Visual Regression & Daily Live-Parsing Check) is complete at 15/17 plans executed. It is closed the way
Phase 17 was: the executed work is verified and the rest is recorded as deferred, never as satisfied.

- **Executed:** 19-01 to 19-11 and 19-14 to 19-17. 19-10 and 19-17 closed without their hosted parts.
- **Not executed:** 19-12 and 19-13 (owner decision). Their checkboxes stay unchecked in ROADMAP.md.
- **Verification:** `19-VERIFICATION.md` is `human_needed`, 5/8 truths verified. Success criteria 2, 3 and 4 are not
  proven until the deferred hosted runs and the owner's approval happen.
- **Security:** `19-SECURITY.md` is `verified`, `threats_open: 0`: 36 of 40 threats closed, and T-19-24, T-19-25,
  T-19-26 and T-19-27 are accepted-deferred by the owner. Condition: carried with the deferred
  19-12/19-13 screenshot publishing; must be closed before any baseline publication. UF-3 stays open (low): delete
  `origin/ci/snapshot-gate` after run 42951290351 ends.
- **Validation:** `19-VALIDATION.md` is `validated`, `nyquist_compliant: true` under the accepted rules (owner
 decisions for the UITests first-run flakes and iPad retries, the deferred hosted rows and the
  required check). Seven rows stay deferred.
- **Requirements:** VIS-18-01, VIS-19-01, CAP-17-02 and CAP-17-03 stay Pending in REQUIREMENTS.md: the hosted gate
  proof, the baseline and the post-merge live-check runs are still owed.
- **Deferred Items** (below): the green gate run (before release day), 19-12, 19-13, 19-17's hosted regression, and the
  four accepted-deferred threats. The release workflows no longer require a green `aggregate` check: the gate is off
  for 3.0 (owner decision) and stays deferred work.
- **Gate on one simulator per shard, 2026-11-15** (the owner's decision; `fix/snapshot-precheck`; 19-CONTEXT D-15,
  amended): each shard captures on its one prepared simulator, without parallel-testing clones. Ten shards on two
  clones (run 43670819839) had two cancelled jobs and three tests cut at their time allowance; the same ten on one
  simulator each passed at the first attempt in 216 runner minutes instead of 379 (run 43681082788).
  `snapshot-cost.json` and `snapshot-shards.json` are re-measured for one simulator: 72 shards of one process, about
  24 estimated minutes on iPhone and 26 on iPad; the iPad shard IDs swapped halves. The green gate run and the
  baseline stay deferred.
- **Front Page search in two positions, 2026-11-15** (found and fixed on `fix/snapshot-precheck`, with the owner's
  go-ahead for each): `front-page-search` was captured with its one result 35 points higher in 16 of 162 hosted
  pictures, on one simulator as on two. `GalleryList` kept its error view on the page at opacity 0. That view is a
  `ContentUnavailableView`, which becomes a scroll view when it gets less height than it needs, so wherever the
  keyboard left that little room (iPhone landscape, the largest text sizes) a second, invisible scroll view lay
  over the list, and a list whose search field became active while it was there missed the 35 points of top spacing
  the system gives it. The keyboard and the search bar race, so the result varied from launch to launch; the
  earlier settle-first step (`baced3543`) was not the cure. The error view is now on the page only while the list
  has failed, with the same fade (`GalleryListErrorViewTests`). Checked locally on iOS 27.0: the forced
  keyboard-first order gives the usual position, and 288 pictures of the seven gallery-list classes are the same
  before and after. Not yet shown on the hosted gate. The same opacity-hidden `ErrorView` is still in
  `EhSettingView`, `HomeNavigationView`, `DetailView`, `TorrentsView` and `ArchivesView`; none has a search field
  over a list, and they were not changed.
- **Warnings and the lint gate, 2026-11-15** (on `fix/snapshot-precheck`, at the owner's word): a clean build of
  every target and a direct SwiftLint run found 36 findings, none an error: 28 from the compiler and 8 lint
  violations, 31 of them already on `develop`. All are fixed: a clean build of every plan and SwiftLint over every
  module now report nothing. In the UI tests the set-up overrides no longer write main-actor state (XCTest
  declares them outside the main actor), and the slider preview's watcher is a main-actor task in place of a
  second thread: XCTest turns the main run loop during a hold, and the thumb's case fails if it stops doing so.
  `DeepLinkSchemeUITests` turns the device at the start of each case. An asynchronous set-up would take the
  class's isolation, but with it overridden a failing case ends the runner process and its retries never run
  (the same two cases, four iterations each: eight ran under the synchronous set-up, three under the other).
  Three of the warnings were the `UIWindow(frame:)` deprecation. A package test target runs without the app, so
  it has no window scene to give `UIWindow(windowScene:)`. The nine tests that lay a view out in a window moved
  to `HostedViewTests`, an app-hosted target in the `FeatureTests` plan, and the `no_sceneless_window` lint rule
  bans the two scene-less initializers. `GalleryListErrorViewTests` moved with them and was proved again there:
  on the old overlay it fails for the idle and the loading list, on the fix it passes.
  `lint.yml` runs whenever `test.yml` does and fails on a compiler warning or error and on a SwiftLint violation
  of any severity, in any target (`Scripts/lint/lint_check.py`). A warning located inside a third-party package
  is listed and allowed (owner, 2026-11-15); one that this repository's code triggers fails, whichever library
  defined it, and so does one that names no file. It runs SwiftLint itself as well as building,
  because `xcodebuild` sometimes stops recording the plug-in's output early and a warning is lost from the log (a
  clean build here lost one of the eight). It starts the build without the SDK variables `xcrun` adds for the
  system's `python3`, which otherwise cost every test product of the package a linker warning. Run here as the
  workflow runs it, and on a hosted runner: its first run (43710298132) passed in 13 minutes. The `Test` run of
  the same push (43710298062) failed on one case, `RevealStepTests.testTheStepFailsWithoutADialog`, the timing
  case that already failed there; the hosted window tests passed. Two of that run's bundles, `AppFeatureTests`
  and `AppToolsTests`, never launched on the runner, so 211 tests did not run in it; the log's list of failing
  tests does not show that, the result bundle does. The next run (43723509533) ran every bundle: 1963 passed,
  the same case failed.
- **UI tests that failed on a fresh simulator, 2026-11-15** (on `fix/snapshot-precheck`, at the owner's word): six
  cases failed on a fresh iOS 27.0 iPhone Air simulator, with the test code as it was before that day's changes
  too. The UI tests are in no hosted workflow, so nothing had reported them. Three behaviour changes of
  2026-11-12 had left their tests behind; none is a defect in the app. Fixed in `fe4d47922`, `efa47e76d` and
  `185143630`.
  Three cases of `ReportFormUITests` ("Details never became hittable"): since `f5a959a22` a picked reason no
  longer opens the keyboard, and the helper typed the email first and then tapped Details, which lies under the
  email's keyboard on a phone. The helper now picks the reason, fills in Details and types the email last.
  `CommentModerationUITests.testTheUsersOwnCommentOffersNoModeration`: since `efff923fe` every comment's menu
  leads with the two votes, so the user's own comment has its `…` button. The case now opens the menu and checks
  that it offers neither Report nor Block.
  The two page-link cases of `DeepLinkSchemeUITests`, and with them every case that reads the page through
  `ReaderPageProbe`: the probe reads the number of a page's failure placeholder, and since `4517168a7` the stub
  served the reader's pages, so a page loaded and showed no placeholder. A first launch could still pass, when it
  read before the image arrived. The stub now answers the multi-page viewer only in a launch that sets
  `EHPANDA_UITEST_READER_PAGES=1`, which no test sets today; the numbered page image is still always served, for
  the detail previews. This changes a default the owner's commit set, on an agent's judgment: it restores what
  eight test classes are written against and keeps the capability behind the key.
  Run on that simulator: the three classes, 25 passed on the first attempt and the one iPad-only case skipped;
  the page-link cases 8 of 8 iterations in one runner (1 of 8 before); `ReaderPageSyncUITests`,
  `ReaderRebuildUITests`, `ReadingOrientationUITests`, `LibraryPresentationUITests` and
  `ReaderSliderPreviewUITests` 20 passed. The iPad and Duo cases that read the probe were not run.
  Open: `DeepLinkSchemeUITests.testMalformedLinkColdLaunchShowsErrorToast` failed once in 32 runs ("The
  malformed-link toast was not tappable"). The recording of that run shows the toast at rest on screen from
  three seconds before the read until after it, and a probe that sampled the same read found it true in all 27
  further iterations of the case (alone, with every core busy, and beside the three classes that ran with it),
  943 reads. So one read was wrong and the toast was not; why is not known, and the case is unchanged.
  `ReaderRebuildUITests.testChangingDirectionDuringAutoPlayKeepsTheIndicatorOnThePageShown` needed its second
  attempt once: with five clones running, its wait read the pager in the middle of a turn. Not looked into.
  Run on 2026-11-16 on a temporary iOS 27.0 iPad Pro 11-inch simulator: the iPad cases of
  `ReadingOrientationUITests` and `LandscapePaneUITests`, 6 passed on the first attempt (the Duo-only and the
  phone-only case skipped). The Duo classes are still not run.
- **Timing cases that failed on hosted runners, 2026-11-16** (on `fix/snapshot-precheck`, at the owner's word):
  three cases of the snapshot support's own tests failed in hosted `Test` runs and passed here. Fixed in
  `8810a5e5e`, `e052da703` and `3e65ebc15`.
  `RevealStepTests.testTheStepFailsWithoutADialog` (runs 43689174320, 43710298062 and 43723509533:
  `waited=9.8s turned=10.1s`, `waited=9.8s turned=10.0s`, `waited=9.2s turned=10.1s` behind a 5.2 s stop) showed
  a defect in the support. `StepBudget` counts a step's allowance in time the main run loop turned, and the watch
  adds a stretch to its count when the stretch ends, so the stretch under way when a step began was counted
  against the step: up to one second of its allowance was spent before it started. The budget now takes the part
  of that stretch before the step off again, and the run loop never turns for longer than the step has waited.
  `testAStopBeforeAStepBeganIsNotCounted` stops the main thread before a step: on the old count it fails 3 of 3
  (0.90 s turned in 0.30 s). The dialog step's case asks for the whole allowance of turning and a wall clock not
  behind it; its old pattern had upper bounds that a stop exceeds by design.
  `StepBudgetTests.testAStretchWithoutATurnCountsForOneSecond` (run 43681051816: 2.37 s counted where the case
  allowed 1.8 s) compared the count with a fixed span that gave two 200 ms sleeps 0.8 s between them. It now
  compares what the run loop turned with the wall clock of the same step, which holds on a host of any speed.
  `BrowsingStepTests.testAStoppedCaretReadsTheSameOverTwoBlinks` (runs 43681051816 and 43689174320, and once
  here) did not fail on the caret. The reads in each failure message, decoded, differ in 303 pixels at the
  search field's clear button and nowhere else: the first read lacks the button, a later one has it. Each failing
  run took 95 s or more where the case takes 4 to 20. The fixture's field has no clear button now, and a failed
  read names the region that differs in place of printing both pictures.
  Run here on a temporary iOS 27.0 iPhone Air simulator: the three classes five times, 90 of 90; the whole
  `VisualSnapshotTests` target, 126 passed and 141 skipped; the lint gate over every target, nothing found.
  Pushed on 2026-11-16 at the owner's word. Hosted `Test` 43788465772 passed: 2115 tests in every bundle, 1965
  passed, none failed, 141 skipped, 9 expected failures. Hosted `Lint` 43788465791 passed. The caret case took
  16 s in that run, so the long stop behind its earlier failures did not occur there.
  Open: why a long stop makes the clear button late is not known. Sixteen to twenty busy loops did not reproduce
  it, nor did pausing the simulator's render server or its keyboard process for 30 s. The matrix's capture reads
  a window until two reads agree over 500 ms, so a button drawn later would fail the comparison with the
  reference, not pass unseen; whether a matrix result has failed that way was not looked for.
  `StepBudgetTests.testTheDialogStepLooksForItsWholeAllowanceAfterTheMainThreadStops` still asks for a stall of
  11 or 12 s and more than 50 looks; it has not failed on a hosted runner and is unchanged.
- **Tests that ran in no workflow, 2026-11-16** (on `fix/snapshot-precheck`, at the owner's word): the tests no
  workflow ran were sorted by what a run of them needs, and those a hosted runner can run were given one. No test
  moved between targets. Commits `85798e6e4`, `9cd22779e`, `9e424c2e9`, `f2a25f0a6` and `d8d523ebe`, local.
  `Lint` runs the tests of every directory under `Scripts` and `actions-tool` that holds a `test_*.py`, found and
  not listed, then the cookie-logging audit after the audit's own fixtures. Before, 250 tests of `Scripts/visual`
  and the 27 of `Scripts/live-check` ran in no workflow, the release tooling's ran on pull requests to `main`
  only, and the audit ran nowhere. Here: 776 tests in 198 s with the system's Python (`Scripts/lint` 24,
  `Scripts/live-check` 27, `Scripts/ui-tests` 20, `Scripts/visual` 435, `actions-tool/tests` 270), and again
  with no git identity configured.
  `FeatureTests` holds the `LiveCheckTests` target and skips its three classes that wait for the live-check
  opt-in: `DailyLiveCheckTests` and `RunnerProbeTests` read the site, and the four tests of `ProbeReportTests` are
  held to the opt-in on purpose and stay with the probe. Here: 11 passed, none skipped.
  `UITests-iPad.xctestplan` selects the nine cases only an iPad runs and sets `EHPANDA_IPAD_UI_TESTS` itself.
  `ui-tests.yml` runs `UITests` on the iPhone and `UITests-iPad` on the iPad every night, by hand and on a push to
  `ci/ui-tests`. It blocks nothing. `Scripts/ui-tests/report.py` writes each job's summary: what failed, what
  passed only on a retry, and every skip. A skip must be accounted for by name, by the iPad plan or by
  `Scripts/ui-tests/local-only.json` (the Duo's cases, with reasons), and a name that matches no test fails the
  job, so a test cannot stop running by a gate or a rename unnoticed. Parallel testing stays as the plans set it:
  a serial run needs the owner's approval, and none was asked for.
  Run here with the workflow's own steps, on the screenshot check's pinned devices made by its helper (iOS 27.0),
  built with this Mac's Xcode. The iPad lane twice: 9 passed, none skipped. The iPhone lane three times, 151
  tests each, 21 skipped and every skip accounted for (12 local only, 9 by the iPad plan):
  run 1, 129 passed and 1 failed, 2 passed only on a retry; run 2, 129 passed and 1 failed, 1 passed only on a
  retry; run 3, 130 passed, no retry. Each took 28 to 37 minutes on five clones. The lint gate over every
  target, the new plan among them: nothing found.
  Run 1's failure was an order dependence, fixed in `f2a25f0a6`:
  `ReaderSliderPreviewUITests.testHoldingTheThumbShowsThePreview` failed three attempts of three on the clone
  where a `ReadingOrientationUITests` case had ended right to left. The direction persists between launches, and
  on a mirrored slider XCTest's adjustment leaves the thumb where it is. A probe that left the reader right to
  left read the thumb at 0.006 before and after the adjustment and saw no preview; with the direction stated
  first, 0.55 and the preview. The cases now state their direction and assert that the thumb reached the middle.
  Run 2's failure is the toast case recorded above (one failure in 32 runs then), not fixed:
  `DeepLinkSchemeUITests.testMalformedLinkColdLaunchShowsErrorToast` failed three attempts of three ("The
  malformed-link toast was not tappable"), and the warm case once before it passed. Four failed reads in a row
  on one clone inside 80 s, each taking 0.9 to 2.1 s where the passing read took 0.26 s; the recordings show the
  toast at rest and on top in all four. So it is not one wrong read in 32 as counted before: on some clone and
  for a while every read fails. What sets that off is not known, and the case is unchanged. Runs 1 and 3 passed
  it at once.
  Passed only on a retry in run 1 and not looked into:
  `DetailNavigationTitleUITests.testTitleFollowsHeaderVisibilityAtAX3` ("The header actions are still visible.")
  and `GalleryCardUITests.testFrontPageGridKeepsRatings` (hittability of Show All could not be determined).
  Not verified: no hosted run of `ui-tests.yml`, nor of `Lint` and `Test` with these changes. A schedule and a
  dispatch read the default branch's copy of a workflow, so the nightly starts once this is merged there; a push
  to `ci/ui-tests` runs it before that. How long the iPhone's job takes on a hosted runner is not known, nor
  whether its clones overload the runner the way two overloaded the screenshot check's.
  Left as they were: the Duo classes have no plan (a posed simulator and a serial run); `VisualSnapshotTests` is
  still one target for the matrix, the support's own tests and the probes; the capture tooling's and the other
  local-only suites stay local.
- **The dependency update's pull request body, 2026-11-16** (on `fix/snapshot-precheck`, at the owner's word,
  after the body another project of the owner's writes): the weekly update opened its pull request with the
  action's default body (#474), so what it updates had to be read from the lockfile's diff.
  `actions-tool/dependency_changes.py` writes the body from the base branch's `Package.resolved` and the one just
  resolved: the Xcode that resolved it, the pins that changed, the packages added and removed, and each changed
  package's releases page with the version to read on from. `dependencies.yml` writes it outside the checkout,
  since the action commits every file it finds there, and hands it over by path (`79c0ddb68`). The action
  rewrites an open pull request's body on every run, so the body describes the whole change from `develop`.
  Here: the tool's 16 tests and the workflow's 4 (which fail on the old workflow), the whole of
  `actions-tool/tests` (290) with no git identity, the screenshot check's workflow tests, the workflow linter,
  and the new step's own lines replayed on #474's two lockfiles: four pins changed, nothing written into the
  checkout.
  Not verified: no hosted run. A schedule runs the default branch's copy of the workflow on `develop`'s tree, so
  the body appears once the workflow is on `main` and the tool on `develop`. Until then #474 keeps its body
  unless it is written there by hand.
  `e701562ff` replaces a line of `ui-tests.yml` that the workflow linter warned about (SC2140) with a lookup
  that says when the plan's test run file is missing. The hosted trial of the pushed copy was under way then.
- **No test relies on a retry, 2026-11-16 to 17** (on `fix/snapshot-precheck`, at the owner's word "no tests
  should rely on retries, remove the retry and make them stable"): the UI test plans ran a failing test up to
  three times and the screenshot check's policy job twice. Every retry is gone and each test that needed one was
  fixed at its cause, with no longer timeout, skipped case or looser comparison. Commits `8f3be3e0f`, `06fe12287`,
  `f252b0350`, `e48f4c85f`, `fdcffd7ef`, `44bacb210` and `62532dcb5`, local.
  The causes. Auto-play (`ReaderRebuildUITests`, `ReaderPageSyncUITests`): at a one-second interval a reading
  under load met the pager mid-turn, so the cases now wait on the indicator while auto-play runs and compare it
  with the screen once the reader rests. The waits for a control (`waitUntilHittable`): `isHittable` on an element
  that is still moving can end a test ("Failed to determine hittability") instead of answering false, so it is
  asked only of an element whose frame held still for 0.2 s. Detail's title at AX3: the title appears once the
  header has left the scroll view's bounds, while the header's last row is still drawn under the status bar, so
  the case compares frames with the bounds. The Show All tap on Home and the toast: the app's own fade.
  The app's fade. While a UI test drove the app, a SwiftUI view that holds a UIKit view (a `ScrollView`, a
  `List`) and fades in through its opacity under an animation kept the UIKit `alpha` at 0 until the animation
  ended, while it already looked opaque, and UIKit's hit test passed over it. On Home the galleries took no touch
  for 1.1 to 2.2 s after they looked opaque; a probe lost 7 of 8 first taps. `revealed(_:)` (AppComponents)
  keeps such content opaque and fades a cover in the background style off it, at Home, Detail, App Activity
  Logs and the Archives sheet: none of 8 taps lost, and in light and dark the cover is the colour each screen
  stands on, a sheet's raised background included. `HostedViewTests/RevealedContentTouchTests` checks that
  revealed content is hit at once; its host updates the alpha frame by frame, so it cannot show the value held
  at 0.
  `Scripts/ui-tests/report.py` now counts a test that failed in any run as failed, and a repository test fails
  if a plan repeats a test; `NoTestRetryTests` does the same for every workflow and script.
  Here, without retries: the whole UITests plan three times, 130 passed and none failed each time with every
  one of 21 skips accounted for (once with a touch detector built in, which found no touch over an untouchable
  view; twice on the clean tree); UITests-iPad once, 9 passed; the hosted view tests five times; the script tests
  (799) and the lint of every touched module.
  Pushed at the owner's word (`9b577873e..e556be325`). Hosted on `e556be325`: `Lint` 43939934522 and `Test`
  43939934306 passed; `Test` ran 2128 tests in 25 bundles with none lost, the two hosted view tests above among
  them, 2 more than its run before.
  Not verified: no hosted run of the UI plans or of the policy job without retries. The policy job (`62532dcb5`)
  has run nowhere without its retry, which three of its four passing hosted jobs had needed; the wait for a
  resting control covers one of those failures, and the job can fail until a hosted run shows the others hold.
  The nightly's hosted trial (run 43829748359) did not finish as designed: the iPad job took 64 minutes with
  failures on two clones, and the iPhone job was cut after 77 minutes.
  The same fade in floating views, 2026-11-17: under the UI test runner the toast was untouchable for 0.1 to
  0.7 s after it showed and the reader's control panel for 0.7 to 1.0 s. Launched without a runner and tapped
  by coordinate, the panel had no untouchable time and took its Close 0.12 s after it showed; the toast had
  about 0.1 s in three of four showings and took a tap 0.12 s after its link. That is too short for a user to
  meet, so the app keeps its motion (owner, 2026-11-17); the toast's case waits until the toast takes touches.
  Open, for the owner: 74 direct `isHittable` reads in 18 UI test files, the Duo's among them; the screenshot
  check's in-test recapture (`HostedWindowCapture`), which is a retry of its own kind.
- **Candidate pre-check, workflow stability fixes, and open B/C items, 2026-11-18** (on `fix/snapshot-scenarios`):
  `19-12-CANDIDATE.md` and `19-13-PRECHECK.md` record the hosted candidate runs (`44025665174` on `94e0c820c` and
  `44137794244` on `ce3732a89`, 19,512 pictures / 4.94 GB across 12 slices under 0.58 GB each), the public
  `EhPanda-Team/ehpanda-snapshot` repository (`14a6b03`), the scenario fixes `A1–A9` and `A12` (`8493cf859..8f2c96fe3`),
  the run-to-run capture stability and native policy fixes (`d24ea6438..84c9c00bd`), and the in-flight candidate run
  `44279625701` on `84c9c00bd` (dispatched with owner go-ahead).
  **Blocking before closing 19-12 / 19-13:** `A11`, `B1–B2` (capture-policy choices), and `C1–C16` (app UI/layout
  findings) in `19-13-PRECHECK.md` remain `owner to decide` and must be resolved — fixed and re-recorded, or
  explicitly accepted by the owner — before baseline approval and publication (19-CONTEXT D-17).

- **Pre-check decided and full-page capture approved, 2026-11-22** (owner decisions in this session; work moved from
  `fix/snapshot-scenarios` onto `claude/phase19-deferred-0c4fb6`, its 16 commits re-applied on the re-signed
  `develop`): every former `owner to decide` item has a verdict in `19-13-PRECHECK.md`. Accepted: A11, B1, B2, C8,
  C10, C12, C13, C14. To fix and re-record: C1, C2, C3 (the toast keeps clear of a tab bar only where there is one),
  C5 (no cut reward line; no rays in light or dark), C6, C7, C9, C11, C15, C16. C4 became a capture rule for every
  page: each picture is taken at a fixed, committed height that covers the whole page, one value per device ×
  orientation × text size (the tallest of the six languages), declared per view in a `*ViewSnapshot.swift` file
  through a test-only `SnapshotProvider` protocol (proven with swift-snapshot-testing 1.19.6 first). Design:
  `19-FULL-PAGE-CAPTURE-DESIGN.md` (approved). T-19-24 closed and UF-3 resolved (`19-SECURITY.md`). Planned the same
  day: 19-18 to 19-29 (one sequential chain, waves 9 to 20; plan check passed, its warnings applied): harness
  (19-18 to 19-20), app fixes (19-21 to 19-25), heights (19-26), run-to-run variation on hosted runs (19-27 to 19-29).
  Every push and hosted run in them is an owner checkpoint. After 19-29, 19-12 Task 2 (a new candidate run; every
  picture changes) and 19-13 run again; their frontmatter is unchanged. 19-18 done the same day (`29cf759e4`..`71813aec6`):
  every state is in a per-view provider at `.screen`; the move changes no picture; a fresh iPad simulator's first capture
  shows the selected Library sidebar row in the accent colour, later captures in grey (first input for 19-27). 19-19
  done (`61a14e3f0`..`2f0e6d964`): the tall window and its `page-height` check; tracer heights on `settings-root`;
  slicing proven on synthetic pages only (a real-page proof is owed by 19-20 or 19-26); the local iPad turn now runs
  on the capturing device, `-parallel-testing-enabled NO` for that one UI test only (owner approval, 2026-11-22);
  iPad form sheets do not grow with the window and `reader-vertical` needs 9265 pt on the iPad (both for 19-26).
  19-20 done 2026-11-23 (`5f1340b2f`..`e06c4591e`): the measuring mode and `snapshot_heights.py`. Its probes found
  that pages made still only by their user step time out, because 19-19 runs that step after growth; owner decision
  2026-11-23: 「把步驟拆成兩種」 (stillness steps run at screen size before growth, steps that operate the page after
  it), implemented by 19-30 (planned and checked 2026-11-23; 19-21 now depends on it, waves of 19-21 to 19-29 shifted by
  one). Keyboard states cannot be covered (the keyboard inset grows with the
  window); whether they keep the screen height is the owner's decision in 19-26. 19-30 done 2026-11-24
  (`13ba45d26`..`fc65c488f`): every state runs its stillness steps (`still:`) at screen size before the window grows
  and its operating steps (`interact:`) after it; seven dialog states now open their dialog by that step (owner decision
  2026-11-23, 「改成拉高後由步驟點開」); a popover whose source falls outside the scene is classified
  `cannot-cover:popover`, never adjusted (「標出來，19-26 逐頁決定」). Two harness defects found and fixed in their own
  commits: pages rebuilt after a step drew signed out (`bdcc87e8c`, cookie client forwarded to the scenario), and the
  reveal step scrolled the page behind a sheet (`faa8a5a66`, it now searches the front-most presentation only). Open
  for later plans: the app alert keyboard layout and the reader settle instability before 19-26, the iPad Quick Search
  delete popover with C7 in 19-24, the general form of the dependency-scope defect in 19-27.
  2026-11-24: the main checkout's `.capture`, the phase simulators, the iOS 27.0 simulator runtime and DerivedData were
  removed outside any session; the inputs later plans need were re-downloaded into this worktree's own gitignored
  `.capture` (owner decision 「下載後續要用的」; rebuilt baseline2 matches all 210 hashes in 19-18's move proof), and the
  phase simulators were recreated on iOS 27.2 (owner decision 「改用 iOS 27.2」; the hosted gate stays pinned to 27.0,
  19-26 stops before measuring until the gap is settled). 19-21 done 2026-11-24 (`05fc288a5`..`c536a5279`): C1 the
  Search Terms field grows with its text (Return still inserts a line break), C2 the empty Activity Logs page keeps its
  title (the cover now follows loading; the title stays hidden while a run loads with no logs), C11 the Report form's
  centred states take the visible height as a floor, so the Sent message scrolls at AX5 landscape. Deviations decided
  by the orchestrator: one retry of the iPad turn after a first-boot accessibility error, the plan's floor formula
  corrected (scroll geometry's container size already excludes the insets), and a differential centring check (the
  Sent block's accessibility frame is 6 pt short of its layout box). For 19-26: the word editor still does not converge
  (1328/1093 pt), so the Search Terms field was not its cause; the iPhone delete confirmation is now
  `cannot-cover:popover`, the iPad one still does not converge (1626 pt). 19-22 done 2026-11-24
  (`d19c958a5`..`772a3aea7`): C3 a toast keeps the standard spacing above the bottom safe area and only the app root
  adds the measured tab bar height (0 under the iPad's top tab bar), C5 New Dawn draws only the sun or moon body and
  its reward line clears the bottom safe area, C16 torrent, archive and gallery sizes go through one `SiteFileSize`
  in the reader's number format and speak their unit alike (the spoken form added on orchestrator review). The
  login-error toast's one-line subtitle truncation stays as designed (owner decision 2026-11-24, 「維持一行」); for
  19-13, the greeting sits 17 pt higher at the default size. 19-23 done 2026-11-24 (`ef5839a9c`..`45e5c5f26`, record
  `19-23-INVESTIGATION.md`): C6 is Apple's stock menu `Picker` row under-reporting a value that wraps to two lines
  (iPhone portrait `ko` accessibility5 only, rows 1 and 5; `de` is not cut); owner decision 「保留系統 Picker」, a known
  limitation, no app change. C9: the one-column Front Page comes from the scenario's 2 galleries; owner decisions
  「8 部，4 欄（建議）」, 「移到封面下、一項一行（建議）」 and, for the iPad's `HomeSlideshowInformation`, which breaks
  words too, 「跟 iPhone 同樣的備援排法」. 19-24 amended to match (C6 task removed, iPad view added). 19-24 done 2026-11-25
  (`117de3089`..`c51e83231`): C9 the Front Page scenario shows the 8 public fixtures in 4 columns, and a card-level
  `HomeCompactSlideshowLayout` moves the iPhone stats below the cover, one per line, when the two-column grid does
  not fit the text column (orchestrator-approved deviation: a stat view cannot place itself below its sibling
  cover, so the record's "last option of the `ViewThatFits`" became a card layout); the iPad's
  `HomeSlideshowInformation` takes the same fallback. A stat whose "label value" does not fit one line puts its
  value under its label (`de` Kategorie/Doujinshi at accessibility5). C7 the Folder Manager and Quick Search delete
  confirmations hang on their own rows through a `deleteConfirmationFor:` key path, and the iPad popovers point
  at the row. For 19-26 (27.2 values): the folder confirmation measures 912/656 (iPhone) and 1210 (iPad); Quick
  Search still does not converge (1328/1093, iPad 1626) and is no longer `cannot-cover:popover`. Exposed by the
  8-gallery fixture: on the iPad at `de` accessibility5 the Front Page cell's "26 Seiten" wraps after the number.
  Owner decisions 2026-11-25: the value under its label stays on the iPad too, inside the 360 pt cap
  (「維持換行，與 iPhone 一致（建議）」); the page count break is investigated and fixed before 19-25
  (「先查原因再修（建議）」), planned as 19-31 (19-25 now depends on it). 19-31 done 2026-11-25
  (`ae7222813`..`17de8dd6f`, record `19-31-INVESTIGATION.md`): the cover's scale stops at 1.25x from AX1 while the
  text keeps growing, so page counts and languages outgrew the cover-wide cell (iPhone AX4/AX5 in en, de, ja, ko;
  iPad AX5 in de, ja by 0.5 to 2 pt), and the `Button` centred their wrapped lines. Owner decision
  「欄寬隨文字加寬（建議）」: a rich Front Page cell is as wide as the widest of its cover and its fields' one-line
  widths (`HomeFrontPageCellLayout`), the cover keeps its size, and the fields align leading; unchanged up to AX3.
  `FrontPageCellPageCountTests` covers 6 locales x 2 size classes x 12 sizes. 19-25 done 2026-11-25
  (`627e98220`..`3a1663e1f`, record `19-25-C15-PROPOSAL.md`), no source change: the site writes the H@H price
  "1343 GP" and pays a GP shortfall from Credits at the GP Exchange's 24-hour "High" rate, which the app does not
  know, so a GP-only gate would block downloads the site fulfils. Owner decision 「不停用，C15 改為接受」: C15 is
  accepted, Task 3 not run. 19-26 done 2026-11-28 (`dfeaa147e`..`3a39d3673`, records `19-26-HEIGHTS.md` and
  `19-26-SUMMARY.md`): every state carries its committed heights (98 measured, 7 `.screen`) or the owner's screen
  height with the owner's words (29 `.viewport(reason:)`: the reader, alerts and dialogs, menus); the four keyboard
  states left the matrix (134 states, 18,936 pictures); iPad sheets fit their content; the `page-height` check runs
  in candidate mode only; text views set no page need. The 930-coordinate candidate sample records every one.
  For 19-27: timing ratio iPhone 2.89, iPad 1.13 (medians, against 19-18's after-sample taken again); storage
  7.897 GB projected, over 19-12's 5 GB line (owner's choice owed), every slice under 1.8 GB. 19-27 done
  2026-11-29 (`11ee0eb61`..`70336717f`, records `19-27-VARIATION.md` and `19-27-SUMMARY.md`): the run-to-run
  comparison (`snapshot_variation.py`, `VariationComparisonTests`); the shard target 40 minutes on the full-height
  cost model (owner: 「目標改成 40 分鐘（建議）」); `b71acbd93` pushed as a fast-forward and run A, hosted run
  46152492425, assembled as 18,881 pictures and 55 unrecorded coordinates (reader bar settle-timeouts, tall iPad
  grid reads), listed by `assemble --unrecorded` (owner: 「把沒錄到的列成一類（建議）」). Native policy failed on
  iPhone `testColdEntryAtAX1` (crash) and iPad `testColdEntryAtAX3` (UI query timeout). Shards ran a median 40.2
  and 42.3 minutes against 35.6 and 34.1 planned; 15 used their re-run pass. `origin` holds the branch at
  `b71acbd93`; later commits stay local until run B has started. Run B was recorded in `19-27-VARIATION.md`
  (`81dcfb0b7`; cancelled, the gate's `--attempt 4` defect, 22 coordinates with no result; work paused by the owner).
  **Amended 2026-11-30 (owner decision):** the stored-baseline gate is dropped for deterministic PR checks, nightly
  native policy tests on both devices, an advisory base-versus-head report and a one-off acceptance pass per new
  language (`19-CONTEXT.md` D-29 to D-41, written without a discussion at the owner's instruction, three choices
  `[auto]`; `19-DISCUSSION-LOG.md`). 19-12, 19-13, the rest of 19-28 and 19-29 are superseded; OQ-7 (serial capture
  for the new runs) is open. Next: `/gsd-plan-phase 19` to replan.

Phase 20 merged this state from `main` on 2026-11-11 (OQ-F, owner decision) and carries on below.

## Phase 19 executing — 2026-11-07

- **19-01 complete** (`9ef8c8cc4`, `4d8c0e5ea`, `190dc0fab`; `19-01-SUMMARY.md`, `19-01-MEASURE.md`): hosted-window
  capture with settle and one retry, `SnapshotMatrix.xctestplan` (18 configurations), tracer green twice on both
  devices, the 1-point shift caught. iPad captures one orientation per process (iPadOS refuses in-process
  rotation), so 19-02 has 54 shard units.
- **19-11 complete** (`701bcc01c`, `600e1351d`; `19-11-SUMMARY.md`): `NativeVisualPolicyUITests` 9/9 with 0
  Repetition nodes on both devices (cold entry at four sizes, live size through the Settings app, turns, reader
  toolbar priority, dialog and menu anchors). On iPad the floating tab bar stands for the title. The class takes
  13 to 15 minutes per device, which 19-10's `native-policy` job must budget for. CAP-17-06 stays Pending (19-17
  shares it).
- **19-02 complete** (`217a25913`, `76e8ec13d`, `8b4ea726d`, `06f284d43`; `19-02-SUMMARY.md`): schema-2
  `scenarios.json` with 137 scenarios, 19,440 expected coordinates and 288 not applicable under four by-design
  rules; D-05 surfaces under `notCaptured`. `snapshot-shards.json` has 20 shards over 54 per-process units (iPad
  split by orientation), largest 1.16 x the mean on the model cost table, with a `runs` list that 19-10's
  `run-shard.sh` should loop over. Group catalog files for 19-05 to 19-08, `ScenarioInventoryTests` (134 IDs without
  a factory yet), `run-snapshot-local.sh`. `VisualMatrixTests.testSelectedCoordinate` needs
  `EHPANDA_VISUAL_COORDINATE` (fails at the base too). VIS-18-01 and CAP-17-01 stay Pending (later plans share them).
- **19-03 complete** (`0ff380922`, `61e4fd692`, `8dbf5d0c2`; `19-03-SUMMARY.md`, `19-03-PROBE.md`): the guard-free
  `LiveCheckTests` target (skips unless `EHPANDA_LIVE_CHECK=1`; `test_network_guard.py` checks both directions),
  `runner-probe.yml` and the probe. Owner decision allowed the push; hosted run 42433098473 on `xcode-27-arm64`
  `20261104.0337.1`: front page, Popular and one gallery 200, no `cf-mitigated`, parsed. Verdict: reachable, so OQ-3
  is not needed and 19-15 can choose the hosted runner. `ci/runner-probe` deleted. The list pages use the app's URL
  builders and parser over a plain GET (their request types POST the gdata title query). VIS-19-01 stays Pending.
- **19-05 complete** (`0dbeb4099`, `996430b2e`; `19-05-SUMMARY.md`): all 34 browsing scenarios on real views and
  reducers, eight matrix classes. Two compares green on both devices in en-large (phone 132, iPad portrait 66) and
  one each in ja-accessibility5 and de-xSmall on the phone; 0 changed, timeout, error or flaky. About 1.5 s per
  picture on the phone and 1.7 s on the iPad. Toolbar menus open through the bar button's primary action. No
  proposed not-applicable rules. VIS-18-01 and CAP-17-01 stay Pending.
- **19-06 complete** (`97967f85b`, `6602f79a5`, `34dc087a5`, `614667a7e`, `44ba5eaa2`; `19-06-SUMMARY.md`): all 36
  search, Quick Search, Filters, Date Seek, Favorites, Downloads and gallery scenarios on real views and reducers, five
  matrix classes. Two compares green on both devices in en-large (phone 140, iPad portrait 72) and one each in
  ja-accessibility5 and de-xSmall on the phone; 0 changed, timeout or error, 1 flaky (`search-root-empty` landscape
  light, an early settle; risk noted for 19-12). Lists rest at their top before capture; bar menus open through the
  trailing-most bar control. Deviation: the settle now compares reads in the comparison's 8-bit form
  (`HostedWindowCapture`, a 19-01 file). Proposed for 19-10: `favorites-category-menu` not applicable on iPad.
  VIS-18-01 and CAP-17-01 stay Pending.
- **19-07 complete** (`eda416fde`, `5c8417e7f`, `dac4956af`; `19-07-SUMMARY.md`): all 37 Comments, Report form,
  detail page and reader scenarios on real views and reducers, five matrix classes. Two compares green on both devices
  in en-large (phone 146, iPad portrait 72) and one each in ja-accessibility5 and de-xSmall on the phone; 0 changed,
  timeout or error, 2 flaky (`report-form-unavailable` ja landscape light, `reader-slider-scrub` de portrait light).
  Deviation: `SnapshotMatrix.xctestplan` (a 19-01 file) sets SWIFT_DETERMINISTIC_HASHING=1, because Gallery Info's
  Torrent URL query order followed the per-process hash seed. App follow-up: build that query in a fixed order. No
  proposed not-applicable rules. VIS-18-01 and CAP-17-01 stay Pending.
- **19-09 complete** (`0fe8d3c62`, `58c9c092b`; `19-09-SUMMARY.md`): `snapshot_aggregate.py` merges shard results with
  retries, requires one line per expected coordinate (`missing-result` otherwise), fails on any of four classes
  (picture changes, infrastructure errors, drift, baseline mismatches) counted first in fixed order, and `--triage`
  lists only infrastructure failures and missing artifacts, never a retry again; flake log with seconds and attempts.
  `snapshot_report.py` writes the offline report (grouped by screen, five filters, failure triplets, n/a reasons,
  flake log) and `--packet`. 11 + 6 Python tests. VIS-18-01 and CAP-17-02 stay Pending.
- **19-08 complete** (`64236ec3d`, `ac587480f`, `12f3fbd46`; `19-08-SUMMARY.md`): factories for all 30 Settings,
  Settings page and app-wide scenarios on SettingView, SettingReducer and the pages' reducers; 27 captured in four
  classes. Two compares green on both devices in en-large (phone 108, iPad portrait 54) and one each in
  ja-accessibility5 and de-xSmall on the phone; 0 changed, timeout or error, 1 flaky (`app-wide-app-alert` ja
  portrait light). Fixes: Laboratory waits for its glass shadow; the Runs menu holds every list's indicator hidden.
  Proposed for 19-10: the three Login scenarios not applicable (wall-clock wave backdrop) or an app Reduce Motion
  change. Issues for 19-12/19-13: the site-settings error page is blank (ErrorView over an empty ZStack, likely an
  app bug); Account signed in shows the preview cookies marked invalid. VIS-18-01 and CAP-17-01 stay Pending.
- **19-14 complete** (`45895af41`, `3173a236f`, `74bc93dc2`; `19-14-SUMMARY.md`): the daily live check reads front
  page, search, Popular, Toplists, a gallery, its reader page and first image, tag suggestions and the Report form
  page as a guest, GET only, 5 s apart; Watched, Favorites and ExHentai are skipped. Pure classification (`ok`,
  `unreachable` for a block, `parser` with a fixed expectation ID for a break); `results.json` schema 1 with enum-only
  page fields. 11 offline tests on saved pages and 11 Python tests (allowlist, no POST). One local run: nine pages
  200 ok. Deviations: the list pages use the app's list URLs and parser over a plain GET (their request types also
  POST); 19-03's `PageObservation` now reads each task's final response. VIS-19-01 stays Pending.
- **19-15 complete** (`b9b1c0e23`, `77ca0277c`, `355bc5932`, `0e7dc627e`; `19-15-SUMMARY.md`): runner GitHub's
  hosted runner (owner decision; probe reachable). `report_issues.py` opens one `Live check: <Page> parser` issue
  per broken page, comments while it stays broken, closes it on the next `ok`; a block never opens one, and three
  unreachable runs in a row open `Live check: cannot reach the site`, closed on the next fully reached run. Strict
  validation before any `gh` call; text only from module templates; 16 Python tests against the recording
  `fake-gh/gh`. `run-live-check.sh --mode hosted|local`, `live-check.yml` (daily 04:17 UTC, dispatch, push to
  `ci/live-check`; contents read, issues write, actions read), the `launchd` template (not installed). Local dry
  run: nine guest pages ok, the fake `gh` got only `issue list`. Nothing pushed; `ci/live-check` is 19-16's, with
  the owner's go-ahead. VIS-19-01 stays Pending.
- **19-16 complete** (`894f31c55`, `af8d4a124`; `19-16-SUMMARY.md`, `19-16-DEPLOY.md`): owner decision allowed one
  push of `ci/live-check` (empty signed `[skip test]` commit `3d58637e6` built in a worktree; `test.yml` skipped).
  Hosted run 42443815779 (`xcode-27-arm64` `20261104.0337.1`, 12 min 34 s) succeeded: nine guest pages 200 `ok`,
  Watched, Favorites and ExHentai `skipped`. The reporter found no previous run and took no action, so no issue or
  label was created. The log and `results.json` hold no URL, title, gallery ID, header or body ("log checked: no
  content"); billable minutes `{}` (public repository). The remote branch, the worktree and the local branch are
  removed. Pending after merge (for 19-17's validation): the first scheduled run from `main`, the previous-results
  path, the 60-day inactivity rule, and the first label and issue. VIS-19-01 stays Pending.
- **19-04 complete, on the interim count** (`5108e3860` to `3ca34f2be`, closing docs; `19-04-SUMMARY.md`,
  `19-04-MEASURE.md`): no hosted run chose a worker count under D-15's rule, so the gate stays at **2 workers on the
  model** (`snapshot-cost.json` `source: model`, `invocationMinutes: 8.5`; shard plan current).
  - **Final run 42533872440** (owner decision, 2 h 40 min, billable `{}`, standard `xcode-27` runner):
    - 7 of 8 jobs failed "Create the pinned simulator" in both attempts: settings writes over 60 s, `bootstatus`
      over 300 s, "device is not booted".
    - `iphone en-xSmall` measured 2.06 s per picture at 2 workers and 2.19 s at 3, then hit its 140-minute step
      limit at 4.
    - `agewall-unticked` was changed twice: a candidate glass button that settled early, by at most 1/255.
    - `front-page-search`'s 15 s focus deadline ran out in 3 of 5 compare attempts.
    - `home-loading` was identical, so the indicator freeze holds on the hosted runner.
    - About 68 minutes went to three step faults: `clear-clones` with no device set, a startup watchdog keyed to
      the log, and a recovered `server died` counted as infra.
  - `ci/snapshot-measure` deleted.
  - **Owner decision open:** fix these and measure once more, or accept 2 workers on the model.
  - **Closed 2026-11-15:** neither. After the ten-shard proof (run 43681082788) the owner chose one simulator per
    shard (19-CONTEXT D-15, amended; "Phase 19 complete" above).
  - VIS-18-01 stays Pending.
- **19-10 closed; its green hosted run is deferred** (owner decision, product lead decision; `19-10-SUMMARY.md`,
  `19-10-PROOF.md`):
  - Tasks 1 to 3 done (`7897426a9` to `55a08ed33`; the Login gap closed by `2b45c6626`, `48751d22d`): the closed
    inventory, `run-shard.sh`, `snapshot_fetch.py`, `hosted-simulator.sh`, `snapshot-gate.yml` (27 shards, triage,
    retry, native policy, aggregate) wired into `deploy.yml`, `deploy-beta.yml` and `dependencies.yml`.
  - Task 4: hosted runs 1 (42562780142), 2 (42577585956) and 3 (42727781967) failed; each cause was fixed. Run 3's
    fixes: `6f9a69d0f` (runtime wait), `55229ae00` (fixture covers never expire), `0098ecc06` (rotation wait in
    reads), `4e06defac` (iPad native policy). Run 4 (42951290351, `a100173b5` on `ci/snapshot-gate`) was still
    running at handoff; its result is unread and it was not cancelled.
  - **Deferred** (Deferred Items below): the green gate run, owed before release day, and the hosted runs of
    19-12, 19-13 and 19-17 (owner decision).
  - VIS-18-01 stays Pending.
- **19-17 done, with deferred parts** (`8416dd796`, `ac5a56d1c`, `40749fcc9`, closing docs; `19-17-SUMMARY.md`,
  `19-VALIDATION.md`):
  - README rewritten; preview review procedure and validator (8 tests) done; the real preview render is open (needs a
    running Xcode with the preview tools).
  - Controlled regression (Task 3) deferred (owner decision). Required check: not required (owner decision), for now.
  - Local gate: FeatureTests and UITests passed on both devices (0 failures); lint 0; Python suites 384 and 27 OK;
    Release build and `verify-release.py` PASS. UITests had 2 Repetition nodes per device (flaky first runs of two
    accessibility audits, passed on retry), accepted with the retries noted (owner decision), so `nyquist_compliant` is true.
  - Phase 19 was closed afterwards with deferred items (section above).

## Phase 19 planned: Visual Regression & Daily Live-Parsing Check — 2026-11-07

`/gsd-plan-phase 19`: research (`19-RESEARCH.md`), 17 plans in 8 waves and the validation strategy
(`19-VALIDATION.md`). Plan-check passed: plan structure valid for all 17, failure directions ok, all 28 CONTEXT
decisions covered, no duplicate threat IDs, every requirement (VIS-18-01, VIS-19-01, CAP-17-01/02/03/06) mapped.

- **Waves:** 1: 19-01, 19-11 · 2: 19-02, 19-03 · 3: 19-05 to 19-09, 19-14 · 4: 19-04, 19-15 · 5: 19-10, 19-16 ·
  6: 19-12 · 7: 19-13 · 8: 19-17.
- **Owner checkpoints:** 19-03 (hosted probe push), 19-04 (hosted measurement, billing), 19-10 (hosted proof on a
  `ci/` branch), 19-12 (candidate run; creating the public snapshot repository), 19-13 (the one approval; the push),
  19-15 (live-check runner), 19-16 (first real run), 19-17 (hosted controlled regression; required check on `main`).
- **Open risks:** E-Hentai may refuse GitHub runner IPs (19-03 decides); hosted cost and the 5-job concurrency limit
  (19-04); candidate artifacts expire after 7 days, so approval must follow 19-12 within that window; storage above
  5 GB returns options to the owner before the repository is created.

Next: `/gsd-execute-phase 19` (wave 1). Phase 18 closing checks (UI review, UAT) remain open.

## Phase 18.1 complete: Native report form — 2026-11-07

`/gsd-verify-work 18.1`, agent-run (owner rule): verification passed 6/6 (`18.1-VERIFICATION.md`) and UAT
10/10, all auto-covered and rerun on both simulators (`18.1-UAT.md`).

- **Rerun:** FeatureTests phone 1806 (1796 passed, 10 expected failures, 0 failed), pad 1806 (1797 passed, 9
  expected failures, 0 failed), 0 Repetition nodes. Every 18.1 UI suite passed on both devices; copy checks and the
  cookie-logging audit pass.
- **Fixed:** `GalleryCardUITests` tapped the Settings tab by a glyph identifier the tab bar no longer lists; it now
  taps the tab by its label (`05b171de0`, test only).
- **Gaps outside 18.1 (for the lead):** the pad's `DeepLinkSchemeUITests` page-link cases fail in the full plan after
  a landscape test on the same clone (pass alone 8/8); the pad FeatureTests run held live TCP 443 connections to
  e-hentai.org from four test bundles. Unverified: OQ-2 (signed-in email prefill), OQ-1 (the site's reply).

Next: Phase 18 closing checks (UI review, UAT). Phase 19 is not started.

## Phase 18.1 inserted and planned: Native report form — 2026-11-06

The owner chose EhPanda's own report form over the site's page as the first route (owner decision,
"Our own form"). Phase 18.1 was inserted after Phase 18 and planned; Phase 18 stays complete (verified 10/10) and its
plans are unchanged. Only its UI-SPEC (the designer's final spec, with C-13 and C-1 "No bar background") and its
mockups (01–04, 16–18 and 20 re-rendered; 25–31, 33 and 34 added; 32 withdrawn) were refreshed.

- **Decisions:** comment reasons are child and other illegal content only (owner decision); the pinned bar has no
  background (owner decision); the copywriter's copy is approved (owner decision) and its six
  gallery-only strings do not ship; there are no gallery reports, now or later, unless distribution is blocked
  without them (owner decision); the live test runs on the real site with Proxyman blocking the report (owner
 decision), run by an agent (owner decision).
- **Plans:** Wave 1: 18.1-01 (parser, report URL, requests), 18.1-02 (23 strings, copy check). Wave 2: 18.1-03
  (reducer, routing). Wave 3: 18.1-04 (view, stubs, a UI test per C-13 state). Wave 4: 18.1-05 (gate, then the
  agent-run live check, the phase's only checkpoint).
- **Done (2026-11-07):** all five plans. 18.1-05's gate is green on both devices and in Release, and its live check
  passed: under an owner decision and the tool change (mitmproxy, the developer's technical call), one tap on Send made
  exactly one POST to gallery 4308676's `?report=other` URL, built as the site's form and answered locally; nothing was
  forwarded and no report was filed. OQ-2 (signed-in email prefill) is unverified.
- **Open, non-blocking:** what the site returns after a real report (Research OQ-1, default DD-03); frame 26 showed a
  leftover "Spam:" in Details (resolved: the refreshed frames, committed with 18.1-04, use the illegal-content
  wording); `report.reason.choose` is approved but unused by C-13 (for the lead).

Next: `/gsd-verify-work 18.1`.

## Phase 18 split into three phases; Phase 18 context gathered — 2026-11-05

The owner split the original Phase 18 into three phases. Nothing was dropped; the split
map is at the end of the ROADMAP Phase 18 section, and REQUIREMENTS.md traceability names each requirement's phase.

- **Phase 18: In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework.** AGE-18-01,
  CONSENT-18-01, UGC-18-01 (report, posting warning, blocking), DIST-18-01 (`MKSellsDigitalGoods`), the reader
  page-tracking rework with the G1/G2 UI tests, and IN-02/IN-03. The directory was renamed to
  `phases/18-in-app-3-0-readiness-age-wall-analytics-choice-comment-moder/`.
- **Phase 19: Visual Regression & Marketing Export.** VIS-18-01, MKT-18-01 (384 export, final selection,
  regeneration), CAP-17-02, CAP-17-03, the moved parts of CAP-17-01/04/06, the six-per-period Toplists fixtures and
  the `Scripts/visual/README.md` rewrite. It covers the Phase 18 screens.
- **Phase 20: 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks.** DIST-18-01 (flavor),
  DIST-18-02, DIST-18-03, DEV-18-01, REL-18-01, MKT-18-01 (store screenshots and promotional images, CAP-17-05),
  UGC-18-01 (published contact link), the repeated Release isolation scan and, as the last plan, ANALYTICS-02. The
  install source needs the marketplace build, so the analytics revision sits there.

Owner decisions of 2026-11-05:

- **First launch:** two screens, everyone once (age wall, then the analytics choice), with None / Basic / Full and
  none pre-selected. The age-wall sentence is the approved website sentence with no examples.
- **Comments:** reporting goes to E-Hentai only, with no in-app contact option now. The posting filter
  warns and allows posting anyway. Blocked comments collapse, and a Blocked Users list goes in Settings.
- **Marketplace build:** same features, PAL only.
- **Tagging:** "Tagging is not your business"; tag and release-order decisions are dropped.
- **Copy:** the approved six-language copy is committed in the Phase 18 directory as `18-COPY-FIRST-LAUNCH.md` and
  `18-COPY-COMMENTS.md`.
- **Design:** the designer owns the layout spec, so Phase 18 UI execution waits for a UI-SPEC
  (`/gsd-ui-phase 18` or his spec).

Phase 18's discuss step is done: `18-CONTEXT.md` and `18-DISCUSSION-LOG.md`, with the prep kept as
`18-DISCUSSION-PREP.md` (L10 updated). `19-CONTEXT.md` and `20-CONTEXT.md` hold the owner decisions for
those phases; their discussions have not run yet. Planning documents only; no app code.

Next: `/gsd-plan-phase 18`. UI tasks depend on the UI-SPEC.

## Phase 17 complete — 2026-11-05

Phase 17 (Screenshot Automation, Visual Regression & OS 27 Modernization) is complete at its reduced
scope (owner decision): 13/13 in-scope plans have summaries; the 11 moved plans keep `status: superseded`.
The GSD close steps are done:

- **Verification:** 17-VERIFICATION.md `passed`, 8/8 truths (round 5, `a1972d82a`; tested source `a9b6e1185`).
- **UAT:** 17-UAT.md complete, 31/31 passed, 0 issues (`b6a9c6723`).
- **Security:** 17-SECURITY.md `verified`, 39/39 threats closed, `threats_open: 0` (F-17-FX-01 accepted, owner decision).
- **Validation:** 17-VALIDATION.md `validated`, `nyquist_compliant: false`: gaps G1 and G2 are open on purpose
  (the WR-01 and RTL runtime checks used throwaway harnesses).

Requirements: CAP-17-04 (amended) and CAP-17-07 (amended) are complete, as are the Phase 17 parts of CAP-17-01
and CAP-17-06. CAP-17-02, CAP-17-03, CAP-17-05 and the moved parts of CAP-17-01/04/06 are in Phase 18. They
were moved, not satisfied.

**Moved to Phase 18** (ROADMAP Phase 18; 17-VERIFICATION.md `deferred`):

- **Step 4b:** the reader page-tracking rework (owner decision, product lead decision), plus committed reader UI
  tests for G1/G2: the WR-01 rebuild paths (Reload All Images, then a page turn; a reading-direction change during
  Auto-Play) and RTL page sync.
- **Steps 2 and 3:** the first-launch age wall (AGE-18-01) and analytics consent (CONSENT-18-01). Both are
  standards for every build (Deferred Items below).
- **Steps 5 to 9:** visual regression (VIS-18-01) and the marketing/AltStore work (MKT-18-01, DIST-18-02).
- **Step 7:** review items IN-02 and IN-03.
- **Context item 8:** the `Scripts/visual/README.md` rewrite.

Carried risk: the fixture repository's current layout (`8ee4fc2`, `f71d108`) is not pushed (R4-3). Pushing is
the owner's decision.

Next: Phase 18 has no CONTEXT.md and no plans. The workflow routes to `/gsd-discuss-phase 18`, which has not
been started.

## Live Text fixtures retained; fixture repository holds only the current set — 2026-11-05

Re-verification human item 3 is decided. The owner kept the six Live Text fixture versions behind the
current website set and their translation records. Then the owner asked that the fixture
repository keep only the latest copies. Fixture repository commit `8ee4fc2`:

- **Added.** The six Live Text versions, with their translation records.
- **New index.** `website-capture-20261104.json` names the fixture behind each of the 118 approved
  files. It is built from the website provenance record at `d4393bd`.
- **Removed.** The 11 versions the current set does not use, and `website-capture-20261102.json`.
  The `data/` archive stays.
- **Carried to Phase 18.** `Scripts/visual/README.md` ("Approved website fixtures", 2026-11-02) still
  describes `website-capture-20261102.json` and `readerByLocale`. No code reads them (checked: no reference in
  Scripts, AppPackage or UITests). Rewrite that section with the Phase 18 capture work; it is left as is so
  the Phase 17 source stays the tested `a9b6e1185` tree.

17-FINAL-VALIDATION.md section 3 names the versions. ROADMAP Phase 17 criterion 2 now also cites the
2026-11-04 approval. The reader root-cause analysis is committed as 17-READER-ROOT-CAUSE.md;
Phase 18 Step 4b points to it.

## Phase 17 records corrected per owner decisions — 2026-11-05

The verifier's 17-VERIFICATION.md (`3ade7ed8b`) is `human_needed`. The owner decided five of its human
items (2, 3, 4, 6 and 7) on 2026-11-05; the records now say so (docs only).

- **Page-sync stress.** ×5 on both phone and iPad at `a9b6e1185` (40/40 each) is accepted as a known
  limit. The ×20 phone run is at `d9e1cbee5`, before the WR-01/IN-01 fixes.
- **Stale `requirements-completed`.** 17-01, 17-02 and 17-24 no longer claim CAP-17-02, CAP-17-03 or
  CAP-17-06; each summary has a correction note.
- **CAP-17-04** means the current website image set: the 2026-11-04 recapture (118 files serving the
  192 coordinates, owner decision; website repository `d4393bd`). See 17-FINAL-VALIDATION.md section 3.
- **Accepted:** the CAP-17-07 unclassified-edge classification and the synthetic-comment exception
  (comment 9000000001 by CedarComet91 on gallery 2758456, and the edited image B).

Also corrected: the 17-VALIDATION.md banner now names `a9b6e1185`. 17-FINAL-VALIDATION.md section 9
says that no Debug negative-control scan ran at `a9b6e1185`; the last one ran at `3325b3fb7`. 17-23's
note on 17-VERIFICATION.md is corrected, and the 17-LAYOUT-AUDIT.md ReadingView line numbers are dated
to `8e1be0afe`. The Phase 18 roadmap now carries the reader rework, IN-02 and IN-03.

Next: the verifier updates 17-VERIFICATION.md, then UAT, secure-phase and validate-phase.

## Phase 17 code review fixed; gate repeated at `a9b6e1185` — 2026-11-04

The phase code review found 0 critical, 2 warnings, 3 info. WR-01 (the reader's page-turn gate
survived a pager rebuild) and IN-01 are fixed (`a8e9e9c3d`, `fa1b986c9`); WR-02 is not a gap (owner); IN-02 and IN-03 are deferred to Phase 18. Every 17-23 check except the Debug negative-control
scan passed again at `a9b6e1185`, with ReaderPageSyncUITests ×5 on phone (40 of 40 passed, 0 retries)
and iPad (40 of 40 passed, 0 retries). Known limit: both devices ran ×5 at `a9b6e1185`, not just the
iPad (owner-accepted).

**Carried to Phase 18 (owner decision, product lead decision).** Rework how the reader tracks its
current page: one source of truth for the page shown and the number displayed, as one task, not more
patches.

Next: the verifier's 17-VERIFICATION.md, then UAT, secure-phase and validate-phase.

## 17-23 reduced-scope gate passes — 2026-11-04

At `3325b3fb7` every 17-23 check passes, and Phase 17 has executed 13 of 13 plans. The GSD close steps
are next.

- **FeatureTests.** iPhone Air 1526 passed, iPad 1525 passed, 0 failed, 0 Repetition (9 and 10 expected failures; the iPad's extra one is the known SettingReducerTests timing issue).
- **UITests.** iPhone Air 68 passed, 20 skipped; iPad 71 passed, 17 skipped; 0 failed, 0 Repetition.
- **Lint.** Strict lint finds 0 violations in 759 files.
- **Release scan.** Repeated at `3325b3fb7`, because the reader fixes changed the built source: exit 0, 0 findings; the launched probe can't activate capture.
  The Debug control finds 991. The scanner tests give 19 OK.
- **Reader page-sync stress.** ReaderPageSyncUITests ×20 on the iPhone Air at `d9e1cbee5`: 160 of 160 passed, 0 retries.
  ×5 on the iPad at `3325b3fb7`: 40 of 40 passed, 0 retries.

**What it took.** Reader fixes found by the gate: `a2f0719f8`, `c2c58b026`, `c7eec9bd6` (indicator
and screen agree after a slider drag), `626029da7` (cold opening on the resume page), `20d7c508b`
(landscape after the soft bottom edge). The reader also gained a soft bottom edge (`aec04d29a`) and
hides the home indicator with its controls (`d9e1cbee5`).

**Known limits.**

- The iPad page-sync stress ran 5 iterations, not 20 (owner's choice, 2026-11-04). At the closing source
  `a9b6e1185` both devices ran ×5 (owner-accepted; see the 2026-11-05 entry).
- Page-sync tests don't cover right-to-left reading or an iPad landscape spread.
- The slider still seeks live during a drag; the indicator stays correct.

[Evidence](phases/17-localized-screenshot-capture-harness/17-FINAL-VALIDATION.md),
[summary](phases/17-localized-screenshot-capture-harness/17-23-SUMMARY.md).
Next: the Phase 17 close steps (code review, regression gate, verification, UAT, secure, validate).

## 17-14 T2 Release isolation gate passes — 2026-11-03

At `d14cb0f8a` every T2 check passes.

- **Release scan.** The Release build has 0 findings, and the launched probe can't activate capture.
  The Debug control finds 991. The scanner tests give 19 OK.
  - The builds come from a worktree at `5e8fb3120`, which has the same app and extension source.
  - The worktree was removed after the evidence was recorded.
- **Lint.** Strict lint finds 0 violations in 756 files.
- **FeatureTests.** 1522 cases on iPhone Air and on iPad Pro 11-inch (M5). 0 failed, 10 expected
  failures, 0 Repetition.
- **UITests.** 88 cases, 0 failed and 0 Repetition: 68 passed on the iPhone, 71 on the iPad.

**What it took.**

- Two app bugs were fixed:
  - `24e762de5`: a Library or gallery list returns the row a person saw to the top after a layout
    switch.
  - `5e8fb3120`: the open Auto-Play menu is no longer rebuilt on page turns.
- Test fixes:
  - quick task `261103-test-plan-repairs`;
  - `6ff000074`, `3f26ea4a0` and `2ce7fe04f`;
  - `d14cb0f8a`. The two landscape Library tap tests left the iPad in landscape, so DeepLinkScheme's
    page-link tests opened a two-page spread. `d14cb0f8a` restores portrait. It was not an app
    regression.

**Known risks** (none failed the final gate):

- `ReaderPageProbe` can't read an iPad landscape spread.
- One diagnostic iPad run saw two failures that did not recur:
  - the long-press "Inspect downloaded pages" in `testDownloadManagementInBothLayouts`;
  - the Front Page title in `testFrontPageAudit` (Show All).

[Evidence](phases/17-localized-screenshot-capture-harness/17-RELEASE-ISOLATION.md),
[summary](phases/17-localized-screenshot-capture-harness/17-14-SUMMARY.md).
Next: 17-23, then the Phase 17 close steps.

## 17-19 Settings, Detail routing and idiom census complete — 2026-11-03

`TabBarSettingPresentationTests` passes on iPhone Air and on iPad Pro 11-inch (8 cases each, no Repetition).
A second simulator pass at HEAD's source recorded what the first pass couldn't, because the stub
then had no `api.php` route. Detail is a 580×660 pt sheet at iPad full width. It pushes, with Back
and the tab bar, in a 375 pt iPad window and in iPhone landscape. Settings is a sheet only at full
width. All of this matches D02. Every hit of the idiom grep has a census row. On 2026-11-03 the
owner chose to keep all five places: the reader lower Close, the
Library sidebar, the Home title, the device name in error details and the Duo/iPad capability. No
change plan follows, and no app source changed.
[Audit](phases/17-localized-screenshot-capture-harness/17-LAYOUT-AUDIT.md),
[summary](phases/17-localized-screenshot-capture-harness/17-19-SUMMARY.md).
Next: the 17-14 T2 behavior gate, then 17-23.

## 17-14 T2 Release isolation run, behavior gate open — 2026-11-03

The Release simulator build of `2c7d70bc3` ships and activates no capture facility.
`Scripts/visual/verify-release.py` passes it with 0 findings and finds 991 on the Debug build. Its 19
tests pass, including a seeded bad payload (RED `5f824b6e2`, GREEN `98c5511a2`, evidence
`205156dac`). Strict no-cache lint is clean. **T2 acceptance is not met:** FeatureTests fail 2 cases
on the phone and 7 on the tablet; UITests fail 23 on the phone and 26 on the tablet, with Repetition
nodes. Most UITests failures come from `96ab2a966`: its new `POST /api.php` list metadata request
has no route in `UITestStubURLProtocol`, so Home and Favorites show "Couldn't Read Page". Fixing it
is app/test code, outside this plan, and needs orchestrator direction. 17-14 is not marked complete.
Quick task 261103-test-plan-repairs has since repaired these failures in tests and test support, without changing the
app. T2 still needs a fresh run.
[Evidence](phases/17-localized-screenshot-capture-harness/17-RELEASE-ISOLATION.md),
[summary](phases/17-localized-screenshot-capture-harness/17-14-SUMMARY.md).
Next: the owner's 17-19 keep/change answers and orchestrator direction on the 17-14 behavior gate.

## 17-18 landed Search and Downloads routing verified — 2026-11-03

Search and Downloads taps send `openGalleryDetail` to the app root, which applies the same
both-regular rule (Downloads' modal is seeded from the download); `routeGalleryDetail` has no
reference left and GalleryNavigation keeps `presentationEffect`, `nextScreen` and
`appendGuardingDuplicate`. The migration's Downloads diff is routing-only, so the manifest, deletion
and dialog-anchor rules are untouched. AppDownloadDetailRoutingTests, DownloadAutomationTests and
GalleryNavigationTests pass on iPhone Air then iPad Pro 11-inch (11 cases each, no Repetition). No
app source change. The census items 17-16 to 17-18 hand to 17-19: Home's Duo split-layout read
(`HomeReducer.usesSplitLayout`). [Summary](phases/17-localized-screenshot-capture-harness/17-18-SUMMARY.md).
Next: 17-19 (owner keep/change checkpoint).

## 17-17 landed Home and Library routing verified — 2026-11-03

Home and Library (Favorites) gallery taps reach `AppReducer.openGalleryDetail`, which presents a
sheet only when `WindowSizeClasses.presentsModally` (both classes regular) and pushes otherwise;
`36c38fdea5` is an ancestor. GalleryDetailRoutingTests and CaptureRouteTests pass on iPhone Air then
iPad Pro 11-inch (15 cases each, no Repetition). Home's `.compactHeight` entry has no test of its own
(shared helper covered by the other hosts); Home's Duo split-layout read goes to the 17-19 census.
No app source change. [Summary](phases/17-localized-screenshot-capture-harness/17-17-SUMMARY.md).
Next: 17-18.

## 17-16 landed view layouts verified — 2026-11-03

Home Toplists, Search keywords, TagSuggestion, GalleryCardCell and NewDawn read size classes, the
system's suggestion placement or container fitting at HEAD; `2be928b784` and `bff5b0d8ca` are
ancestors and an idiom grep over the five files finds nothing for the 17-19 census. HomeFeatureTests
and SearchFeatureTests pass on iPhone Air then iPad Pro 11-inch (90 each, no Repetition). No app
source change. [Audit](phases/17-localized-screenshot-capture-harness/17-LAYOUT-AUDIT.md),
[summary](phases/17-localized-screenshot-capture-harness/17-16-SUMMARY.md). Next: 17-17.

## Phase 17 reduced, Phase 18 added — 2026-11-03

Owner decision closes Phase 17 small. CAP-17-04 is amended to the 192 owner-approved website images
of 2026-11-02 and CAP-17-07 to the size-class migration that already landed through quick task
`261015-duo-session-record`, before snapshot coverage existed. Plans 17-07 to 17-13, 17-15 and
17-20 to 17-22 carry `status: superseded` with a pointer to Phase 18; 17-14 keeps only its T2
Release isolation check, 17-16 to 17-18 become short verifications of the landed layout, 17-19
becomes the census of the remaining idiom reads with an owner keep/change checkpoint, and 17-23 is
rewritten as the reduced-scope report. CAP-17-02, CAP-17-03, CAP-17-05 and the moved parts of
CAP-17-01 and CAP-17-06 map to Phase 18; they are moved, not satisfied.

Phase 18, "3.0 Release Readiness: Age Wall, Consent, Marketplace Distribution & Visual
Regression", is the remaining 3.0 phase (owner decision). New requirements:
REL-18-01, DIST-18-01, AGE-18-01, CONSENT-18-01, UGC-18-01, VIS-18-01, MKT-18-01, DIST-18-02,
DIST-18-03, DEV-18-01, ANALYTICS-02 (44/44 mapped). The ROADMAP holds a twelve-step outline with its
owner checkpoints; PLAN files come from `/gsd-plan-phase 18`.

Per owner decision, Phase 17 is not marked complete and no VERIFICATION.md is written here. Next:
execute the remaining Phase 17 plans in order (17-16, 17-17, 17-18, 17-19 with its owner
checkpoint, 17-14 T2, 17-23), then the GSD close steps: the `/gsd-execute-phase 17` phase gates
(code review via `/gsd-code-review`, regression gate, and the `gsd-verifier` agent writing
`17-VERIFICATION.md`), `/gsd-verify-work 17`, `/gsd-secure-phase 17` and `/gsd-validate-phase 17`.
Planning documents only; no app code, build or simulator run.

## History compaction — 2026-11-03

The owner requested fewer commits. The 106 unpushed commits on this branch become 72, rewritten
in place with SHA references repaired in each historical snapshot; the existing final documentation
commit carries this record and no commit is appended. Planning-only commits moved forward to join
their record, and every commit keeps the non-planning tree of its last original commit, so earlier
build and test evidence keeps its stated scope and no new build or simulator run is claimed. The
base commit is unchanged. No remote push.

## Approved Comments screenshot matrix — 2026-11-02

Owner approved the complete 192-image screenshot set after the 14-comment composite on gallery
2758456 was applied. All 24 Comments coordinates now show the initial position with CedarComet91's edited
B image fully visible in the third row. Comment text and author names contain no Chinese; interface
and date labels follow the selected locale. The other 168 images are retained. All 192 artifacts
and browser routes passed checks; the full local review is `/comments-20261102/`. Synthetic
insertion and image-edit provenance are preserved in the private fixture repository, with the
approved routing in `website-capture-20261102.json`. See the [approval record](quick/261101-website-review/APPROVAL-20261102.md).
Both task simulators were removed. No publication.
[Plan and verification](quick/261101-website-review/PLAN.md).

## Comment parser — 2026-11-02

Comments no longer show `&gt;` or literal tags such as `<strong>`, and they now render the author's bold, italic,
underline and strikethrough. The parser took its text from serialized HTML, so it now walks the DOM (`f985d3bbc`) and
keeps the styles in an `AttributedString`, which native `Text` draws together with its links (`cc71bcb1e`). Chinese and
Japanese italics stay upright, and editing a comment drops its styles. Underline and strikethrough were not seen in the
running app. The final 24 website Comments captures use the updated parser and styles. [Quick task](quick/261102-comment-parser/SUMMARY.md).

## Website reading-language refresh — 2026-11-02

Reading and Live Text now share the requested source-language book per screenshot locale; real Apple
translations target that locale in both groups. Comments uses gallery 3845660's image-bearing first
comment at the initial position. Recaptured 72 coordinates; the complete 192-image local review
passed artifact and browser checks. Existing literal `<strong>` comment markup is annotated for
owner review. No publication or visual approval is implied.
[Record](quick/261101-website-review/LANGUAGES-20261102.md).

## README cleanup and copy audit — 2026-11-02

Screenshots is gone from all six READMEs and System Requirements is now a small note under Installation. The audit's 96
copy edits are applied, two sections are now Disclaimer and Community, and Community sits under Installation. No native
speaker reviewed German, Japanese or Korean. [Quick task](quick/261102-readme-copy-audit/SUMMARY.md).

## Search range indicator setting — 2026-11-02

The E-Hentai settings section now mirrors the site: its question as the header, and a picker with Normal and Disabled
in place of a toggle, in all six languages. The section was rendered but not seen inside the running app, because that
page needs a login. A side-by-side pass then corrected the page's zh-Hant and zh-Hans strings whose meaning differed,
leaving differences of wording and regional vocabulary. [Quick task](quick/261102-search-range-setting/SUMMARY.md).

## Gallery rating display — 2026-11-02

Gallery Info now shows the average to two decimals and the user's rating to one, instead of truncating them. The parser
takes the site's average rather than the half-star image, which also corrects the Detail page, and a half-star rating
reopens correctly in the rating control. The File Size row keeps its decimals and shares a format with the Detail page.
The live site was not checked.
[Quick task](quick/261102-rating-display/SUMMARY.md).

## Home test repairs — 2026-11-02

The Home tests that failed regardless of other work now pass. Three were stale, along with a fourth stale test that is
skipped by default. One exposed a real bug: the first portrait-to-landscape rotation on iPhone left the previous
gallery in the carousel's center, now fixed. VoiceOver now walks all six carousel cards both ways (`477fadc6a`); its
rotation offset remains open. The Duo suites passed in an owner-approved serial run before that fix, after three more
stale tests were repaired; none of them checks the carousel's selection across rotation. `DuoHomeUITests` and
`DuoToolbarUITests` passed again on the fix in a second approved run.
[Quick task](quick/261102-home-test-repairs/SUMMARY.md).

## App-wide copywriting audit — 2026-11-02

The audit is applied in all six locales, with changed English terms renamed through keys, files and types while stored
and wire names stay. After the owner found languages drifting apart, every key was compared side by side, so copy now
matches across languages in concept and scope. Six locales were checked on iPhone Air screens at the default text size;
the E-Hentai settings page contents, iPad and larger text sizes were not rendered, and no human native speaker has
reviewed the result. Marketing and website screenshots are stale. [Quick task](quick/261101-copy-audit/SUMMARY.md).

## Consolidated tag database — 2026-11-02

All five tag datasets now come from one repository, `EhPanda-Team/ehpanda-tag-database`, whose pipeline runs the OpenCC
conversion. The app compares its own language's asset digest and no longer depends on OpenCC. The repository is public,
and a live simulator download passed for all five languages on 2026-11-02.
[Quick task](quick/261102-tag-database-consolidation/SUMMARY.md).

## Legacy search toggles removed — 2026-11-01

Live comparisons on E-Hentai and ExHentai showed the six Filters toggles no longer affect results
(`f_sdt2` by indirect evidence only), so the owner chose to remove them, along with `f_sr` and `f_sp`. No
schema change is needed. 24 Filters website screenshots are affected and not yet recaptured.
[Quick task](quick/261101-remove-legacy-search-toggles/SUMMARY.md).

## Toplists spacing review — 2026-11-01

Stars now match the pages caption style; category/pages/rating use fixed 4-point gaps.
Build and lint pass, and the native iPad screenshot is ready for owner review. Uncommitted
continuation recorded in the adaptive Home summary.

## Cover-tinted light-mode slideshow card — 2026-11-01

The focused light-mode Home card now shows its cover gradient through `CardGradientTint`, which
keeps each palette hue at OKLCH chroma ≤ 0.035 (owner's option 2a, chosen in the simulator over the
paler 2f) and pays for chroma with lightness, so every color carries the gray fallback's weight and
the card's text keeps its contrast (within 0.2%); hues past the sRGB gamut keep the most chroma that
fits. Unselected cards keep the gray fallback. Light-mode Home baselines change; not promoted.
[Quick task](quick/261101-slideshow-light-tint/SUMMARY.md).

## Readable dark-mode slideshow gradient — 2026-11-01

Owner chose the per-color design: `CardGradientCeiling` dims each cover-palette color above a knee
in linear light (hue kept) so the focused dark-mode card's white and secondary text stay readable.
Ceilings hold for every sRGB hue, because ColorfulX's Lab blends take hues the palette lacks:
L* 32.2 standard, 27.1 with Increase Contrast (the approved mockup's gray-derived 41.1 failed
saturated colors). Light-mode tinting followed as its own task (above).
[Quick task](quick/261101-slideshow-dark-ceiling/SUMMARY.md).

## iPad slideshow title alignment — 2026-11-01

Owner-requested regular slideshow titles now fill available height with top-leading alignment,
matching the compact title policy. The two-line reservation is removed; metadata retains its
intrinsic height. Toplists stars now use footnote while rating digits retain subheadline. The owner requested
committing both changes and their records after build and lint validation; see the
[adaptive Home summary](quick/261101-home-adaptive-tags-covers/SUMMARY.md).

## Reviewed Home and translation work committed — 2026-11-01

Owner requested committing the outstanding changes: Home tags/proportions/covers `d631b903b`;
Live Text translation replay `11c9f10e8`. Signatures verified. The 52 Python fixture tests pass.
Fresh Duo/iPad Home captures are complete: 14 configurations, 111 native PNGs, two verified ZIPs.
The merged iPad refresh row is visible in the expanded layouts.
[Recapture evidence](quick/261101-home-poses-review/SUMMARY.md#refresh-fix-recapture-r2--2026-11-01).
Owner visual review remains pending.


## iPad top-bar Reload fixed — 2026-11-01

UIKit merges a tab's navigation bar into the iPad top tab bar only while the NavigationStack is the
tab's sole child controller. `HomePaneSheet`, a `UIViewControllerRepresentable` beside Home's stack
since `ba8b6a106`, broke that and dropped Reload to y=100. The owner chose moving it into the stack's
root content (`8209f063a`): Reload shares the tab row (y=36), pushed Home pages merge Back and their
items too, and iPhone and Duo frames are unchanged. A UI assertion guards the row.
[Quick task](quick/261101-ipad-reload-row/SUMMARY.md). A pure SwiftUI probe on 27.2 matches the
half-open Duo sheets, including nested ones. Fully open sheets cross the fold unless sized with the
system's outer margin, which the SDK does not expose, and placement does not update on presented
sheets. The owner keeps `HomePaneSheet`; revisit only when the SDK closes both gaps.
[Probe results](quick/261101-ipad-reload-row/SWIFTUI-SHEET-SPIKE.md).

## Native iPad refresh placement experiment — 2026-11-01

Owner-requested same-row experiment did not succeed with semantic placement, a direct single-column
navigation container, or the browser toolbar role. All experiment source edits restored. No refresh
UX change retained; prior accepted work preserved. Evidence and details are in the adaptive Home summary.

## Home slideshow aspect ratio — 2026-11-01

Owner-selected maximum width/height ratio is approximately 2.74:1 (751/274). Height-derived width
ceilings replace the previous wide-landscape threshold. Native compact window: 562 × 205; regular
landscape: 751 × 274. Both builds, strict lint and 39 focused cases pass. Standard iPhone review app
updated and left running; changes remain uncommitted. See the adaptive Home summary below.

## Adaptive Home tags and covers — 2026-11-01

Owner-directed follow-up implements fitting-only compact slideshow tags and caps oversized
Frontpage covers to their slideshow counterparts. Build, strict lint and 27 focused layout cases pass.
[Implementation and native evidence](quick/261101-home-adaptive-tags-covers/SUMMARY.md). Changes remain uncommitted.

## Home pose screenshot review — 2026-11-01

The owner requested whole-Home screenshots for Duo and iPad Pro, expanded to Stage Manager,
Split View and portrait/landscape windows. [Capture matrix and evidence](quick/261101-home-poses-review/SUMMARY.md).
This review does not change Home source, final generation authorization or the rendering pin.

## Translated Live Text screenshots approved — 2026-11-01

The owner rejected recognition-only highlights and requested original lettering replaced by translation.
Debug replay now binds recorded Apple Translation responses to recognized groups, uses the normal
layout/renderer and waits for completion. Both page-12 captures (Japanese → English and English →
Japanese) pass and were approved by the owner. 20 focused Swift tests, 52 fixture tests and strict lint pass. Heading OCR/translation
quality and the large fallback plate remain visible review findings. See
[review evidence](quick/261101-live-text-review/SUMMARY.md). Changes remain uncommitted.
Final generation/locale selection and rendering-pin decisions are pending; Phase 17 gates remain unchanged.

## Home screenshot review accepted — 2026-11-01

The owner accepts the final iPhone Home review and requests committing the work. Compact slideshow
metadata, typography and matching Frontpage covers are implemented; gallery 3600779 is the selected
center in fixture `marketing-a6157bfafd6db913` (local fixture commit `83f9adb`). The final native light
screenshot has no Dynamic Island capsule or charging indicator. Build/lint and the native capture
pass; the cover-layout suite passed at its recorded source boundary. See
[review record](quick/261101-phone-slideshow-review/SUMMARY.md) for evidence and limitations.

**Next: Live Text screenshot review.** The current fixture contains book 4217037; the owner's second
selected book is 4223235 and its review composition remains to be decided. Final screenshot generation,
rendering-pin changes and website publication remain outside this acceptance. Phase 17 gates are unchanged.


> **Image evidence availability:** Image files were removed from this repository history at the owner's request. Screenshot descriptions, filenames and earlier visual checks below are historical records, not currently available image evidence. Written findings, measurements and source artifacts remain; visual review requires fresh captures.

## History cleanup - D145, 2026-10-27

The owner requested removal of a local simulator-tool name throughout tracked project content
and removal of image files from planning history. The 126 commits in the selected range are
rewritten in place, with SHA references repaired in each historical snapshot. Two fixed-clock
commit dates are reconstructed on October 24; see the [cleanup record](quick/261015-duo-session-record/SUMMARY.md#history-cleanup-and-test-clock-correction--d145).

## Duo session record — 2026-10-15

The complete Duo/landscape session decisions, superseded choices, implementation ledger, retained verification and historical wide-screen proposals are in [261015-duo-session-record/CONTEXT.md](quick/261015-duo-session-record/CONTEXT.md). This retrospective record does not complete Phase 17. Branch migration is tracked separately there.

The follow-up [Library design](quick/261015-duo-session-record/LIBRARY-DIRECTION.md) is implemented by quick task [261015-tx1](quick/261015-tx1-implement-library-with-shared-favorites-/261015-tx1-SUMMARY.md): shared category navigation with separate Favorites/Downloads groups, independently remembered row/grid choices and a regular grid replacing waterfall. Current validation records 959 FeatureTests identities, 6/6 UI tests on each of iPhone/iPad/Duo, native resize/fold checks and bounded accessibility evidence. D120 keeps the current Search design and closes the earlier A/B selection. D121 reorders its sections and keeps empty placeholders visible; D122 reserves minimum height for empty content and D123 top-aligns its text. D124–D126 add section spacing, equal keyword-row heights and native Remove All actions; see [the follow-up](quick/261022-search-section-placeholders/SEARCH-ACTIONS.md). D127 removes nested whitespace to make the section gaps consistent; D128 increases their shared value to 32 points; D129 doubles it to the current 64 points ([measurements](quick/261022-search-section-placeholders/EQUAL-SECTION-SPACING.md)). Phase 17 status is unchanged.

D130–D132 extend Home section information to iPhone and introduce the native glass Library source
picker. Duo uses the phone layout in portrait at every posture, plus closed landscape; only
partially/fully open landscape keeps the sidebar. iPad retains its sidebar. See
[implementation, screenshot and verification boundaries](quick/261015-duo-session-record/PHONE-HOME-LIBRARY.md).
The three review apps are running; owner visual acceptance remains pending. D133 now shows only
the source-picker symbols while retaining localized Labels. D134/D135 request a title menu and
a long-press tab sheet. The owner requested a closed-title screenshot and authorized custom-bar
research; [findings and screenshot](quick/261015-duo-session-record/CUSTOM-TAB-BAR-FEASIBILITY.md)
are recorded. D136 rejects custom-bar implementation and retains the system tab bar. D137 clarifies
that Library and the source-menu subtitle must occupy one navigation-title region, superseding the
earlier separate-position alternatives. A native `.largeSubtitle` Menu with `.inlineLarge` renders
that composition; the system reduces the title font size to fit the subtitle.
[Native screenshot and verification limits](quick/261015-duo-session-record/LIBRARY-SUBTITLE-MENU.md).
D138 asks to retain the original system circular arrow. D139 accepts it beside Library and requests
the complete composition with `.inlineLarge`. Native title-menu probes on 27.0 and 27.1 render no
arrow in that mode, including explicit indicator visibility; the `.inline` controls show it.
D140 now explicitly authorizes an app-drawn circular arrow. A native `.largeTitle` Menu prototype
combines it with the Library title, source subtitle and `.inlineLarge`; actual light/dark captures
are recorded in the same report. Production integration remains pending; no different title mode
or custom tab bar is approved.
See [the tested native prototype and screenshot](quick/261015-duo-session-record/LIBRARY-TITLE-MENU.md).
D141 adds [20 multi-device initial/scroll screenshots](quick/261015-duo-session-record/LIBRARY-TITLE-MATRIX.md).
The custom title Menu disappears after scrolling in every captured case; this is an unresolved
prototype behavior, not owner acceptance. D133 remains the approved implementation.
D142 verifies a [persistent native inline alternative](quick/261015-duo-session-record/LIBRARY-TITLE-PERSISTENCE.md)
across the same 10 configurations. Its title mode and iPad vertical placement differ from D141;
acceptance and production integration remain pending.

On 2026-10-28 the owner requests the final persistent title design with the custom system-style
arrow. [Quick task 261028-hi0](quick/261028-hi0-adopt-native-bottom-bars-enforce-paralle/UI-IMPLEMENTATION.md)
restores it on compact Library roots. After briefly requesting both controls, the owner explicitly
chooses to remove the bottom-right switch and keep only the title menu. This final decision
supersedes the pending-integration status above; the expanded sidebar retains its existing titles.

D143 integrates all 107 commits from `agent/app-design` into `feature/gsd-phase-17` by fast-forward,
preserving original commit IDs and GSD references. The consolidated target is `feature/gsd-phase-17`;
the `agent/app-design` worktree and branch remain available. This integration does not approve or
implement the pending D142 title alternative and does not complete Phase 17.
See [integration verification](quick/261015-duo-session-record/SUMMARY.md#phase-17-integration--d143)
and the earlier [workspace rebuild](quick/261015-duo-session-record/WORKSPACE-REBUILD.md).
D144 subsequently rewrites the commits while preserving their Unix
timestamps. SHA references are repaired within each rewritten commit; the range remains 108
commits. See the [rewrite record](quick/261015-duo-session-record/SUMMARY.md#utc8-history-rewrite--d144).

Library follow-up: D75 keeps the native sidebar and records the unresolved header displacement;
D76 restores the working hide/show toggle, initially expanded. See
[header investigation and reproduction](quick/261015-tx1-implement-library-with-shared-favorites-/HEADER-STABILITY.md).
This supersedes D69's fixed-open policy and does not claim a header fix or change the Phase 17 gate.

D77 removes the generic Downloads sidebar link; actual folders and native section actions remain.
`648563202e` passes the focused compact navigation regression, clean build/lint and iPad folder entry.
See [folder-only entry evidence](quick/261015-tx1-implement-library-with-shared-favorites-/SIDEBAR-ACTIONS.md#folder-only-navigation-follow-up--d77).

D79–D80 originally delivered transparent aligned cards and default-on simplified titles for every row/grid list.
D119 retires simplification throughout lists and Home; see [the current removal record](quick/261015-tx1-implement-library-with-shared-favorites-/REMOVE-SIMPLIFIED-TITLES.md).
D81 (`bad1056cc3`) corrects all four cover corners to rounded, uses the reference's 2117:3000 ratio and
limits grid titles to two lines. Two focused final UI tests pass across iPad/iPhone standard and
AX1/AX3/AX5; builds/lint clean. The earlier 97 model and four UI tests remain tied to `0af2a765be`.
See [grid and title evidence](quick/261015-tx1-implement-library-with-shared-favorites-/GRID-TITLES.md).
The updated iPad remains open with its original data and the proposal preview remains available.

D82–D84 (`856843f9d2`) remove horizontal grid metadata padding, hide Library grid ratings only, and
move Downloads actions into the native card context menu. Five focused iPad/iPhone UI tests pass;
builds/lint are clean. D85's floating-inspector question is investigated, with no presentation
replacement selected. See [current grid refinements](quick/261015-tx1-implement-library-with-shared-favorites-/GRID-LIBRARY-REFINEMENT.md).

D86 (`951752a8bd`) and D87 (`fcda919607`) are historical, rejected presentation trials. Their original
functional results and screenshots remain in the [sheet report](quick/261015-tx1-implement-library-with-shared-favorites-/FLOATING-PANEL-PROTOTYPE.md)
and [inspector report](quick/261015-tx1-implement-library-with-shared-favorites-/NATIVE-INSPECTOR-PROTOTYPE.md).

D88 (`0d99d18d67da0b6e776ea119f54c5b231403dc0a`) reverts all non-documentation changes since D86, restoring the pre-trial
source tree at `f9561cd25e`. The owner rejects the sheet effect, inspector transparency and recurrence
of the top-background continuity issue. D82–D84 remain active. See
[rollback scope and verification](quick/261015-tx1-implement-library-with-shared-favorites-/PRESENTATION-TRIAL-ROLLBACK.md).

D89 (`04a7962fea4059a46e171156f4cfacf7c59b807e`) implements Library single-tap Detail and double-tap reading for Favorites
and Downloads, row and grid. Fifty feature tests and five final iPad/iPhone UI tests pass with clean
builds/lint; the original review iPad is updated. See [tap behavior and evidence boundaries](quick/261015-tx1-implement-library-with-shared-favorites-/LIBRARY-TAP-ACTIONS.md).

D90 (`d53e50552c76e5bb1b5b1330e615e1344bfbe70f`) aligns row titles, adds Detail/Previews thumbnail backgrounds, and makes
grid menus management-only with an opaque card-preview container. iPad verification passes;
iPhone landscape first-item menu activation remains unresolved and has an independent native
reproducer. See [results and limits](quick/261015-tx1-implement-library-with-shared-favorites-/LIBRARY-VISUAL-POLISH.md).

D91 (`14a9c83433a48b97e48cb130b0486c2763ae5681`) restores iPad Home to one pane, ordinary section navigation and regular rankings;
Duo Home and independent reader controls remain active. Verification includes 44 passing feature
tests, the four-size iPad layout case and the final Home carousel/audit check, with exact source
boundaries and intermediate failures preserved. See [rollback record](quick/261015-duo-session-record/IPAD-HOME-ROLLBACK.md).

D92–D94 explore richer Home section information for iPad and future macOS at larger widths.
[Sketch 001](sketches/001-large-home-information/README.md) provides three alternatives and
screenshots. D98 selects C slideshow with B elsewhere; D99 subsequently authorizes implementation.
The owner fixes the framework and makes the original brief the reference, with no further Mac
App Store inspection. The original comparisons remain historical.

D99–D100 (`fe5340975bc14a39e157b9c4ee00d7b45c21815e`) originally delivered the selected B+C Home and shared simplified titles; D119 retires title simplification.
Fifty feature/model tests and native iPad UI checks pass within their recorded source boundaries.
Four-size iPad/iPhone captures, initial title blank frames and LLVM tooling diagnostics are retained.
The review iPad has the final app; Phase 17 remains unchanged. See
[quick implementation and verification](quick/261017-pjj-implement-b-home-sections-with-selected-/261017-pjj-SUMMARY.md).

## Project Reference

See: .planning/PROJECT.md (updated 2026-11-05)

**Core value:** The load-bearing paths — fetch, parse, read, download galleries — keep working; every task is a foundation change held to behavior/appearance parity.
**Current focus:** v3.0.0 milestone close (every phase complete and verified)

## Current Position

Phase: 05 (Adaptive Layout & Universal Orientation), verification passed 2026-12-09 (05-UAT.md tests 12 and 13 passed truths 9 and 10 on an iPadOS 27.2 simulator; not covered: iPhone spacing and Increase Contrast)
Plan: All phases complete (21 of 21); Phase 19 closed 2026-12-08 (19-UAT.md: 1 passed, 3 follow-ups deferred by the owner)
Status: Milestone complete, ready for /gsd-complete-milestone v3.0.0
Last activity: 2026-12-09 - Phase 05 verification passed; all phases complete

Phase 17 closed with 13/13 in-scope plans, verification passed 8/8, UAT 31/31, security verified and validation
validated. Phase 18 closed with 12/12 plans and verification passed 10/10 (`18-VERIFICATION.md`); Phase 18.1 closed
5/5. Phase 19 closed 15/17 with deferred items (`19-VERIFICATION.md` `human_needed`, `19-SECURITY.md` `verified` with
four threats accepted-deferred, `19-VALIDATION.md` `validated`); it was reopened on 2026-11-30 for the amendment
(19-32 to 19-47) and closed again on 2026-12-08 (46/46, verification passed, `19-UAT.md` 1 passed and 3 follow-ups
deferred by the owner). Phase 20 closed 15/15 on 2026-12-05. Phase 05's 2026-12-08 re-verification (truths 9 and 10
human_needed) passed on 2026-12-09 through 05-UAT.md tests 12 and 13.

**2026-11-03 scope reduction (historical):** see the section "Phase 17 reduced, Phase 18 added" above. The 17-06 owner review is superseded by the owner's 2026-11-02 approval of the complete 192-image website set. The older Phase 17 gate notes below are historical; their "6/24" counts and "next" pointers are superseded.

**Previous activity (2026-10-28, historical):** Quick task 261028-hi0 restores Release `-O` after the owner requests dropping the size-optimization commit. Preview cleanup remains; the earlier 12.35% saving describes the withdrawn experiment, and current size is unmeasured. Approved bottom edges and Archives safeAreaBar are implemented, with the final persistent Library title menu and custom circular arrow. The implemented gallery contains 18 comparison pairs and 18 additional captures. Serialization lint policy, normal parallel test plans and fixture repairs are verified; the owner deferred the device-bound runner exception discussion. Quick task incomplete; Phase 17 unchanged.

**2026-10-29 local review delivery:** The owner-requested gallery proposal now fills all 31 Home slots, and 32 fresh English/Large/portrait screenshots cover eight screens on iPhone/iPad in light/dark. The local review preserves the earlier batch and notes. [Capture evidence and website-owner handoff](phases/17-localized-screenshot-capture-harness/17-06-REVIEW-20261029.md) record the exact scope and remaining pin/preflight limits. Owner visual acceptance remains pending; Phase 17 stays 6/24, with no baseline promotion or 17-07 execution.

**2026-10-29 cover-ratio follow-up:** The owner's exact 0.707:1 cover proportion now replaces the former fixed/grid ratios without changing heights or reader/page previews. Sixteen galleries exceeding 10% crop loss were replaced; all 32 active covers pass the exact-rational audit (maximum 9.2212%). The updated fixture and 32 native screenshots pass independent data/frame checks. [Implementation, evidence and limits](quick/261029-cover-ratio/SUMMARY.md) record passing focused tests, both additional iPad UI tests, and the Duo download-launch UI failure reproduced on unchanged source. The updated main app builds and launches successfully. The local website owner has the new batch; earlier screenshots/notes and partial-archive labels remain preserved. This does not change the Phase 17 gate.

**Phase 17 current gate:** 6/24 plans complete. 17-01 passed 32/32 capture coordinates and 66/66 tests; verified public v2 fixtures are in `.capture/regression`. 17-24 measures all four real device/orientation combinations and validates the immutable tracked rendering pin. Both final measure and validate commands pass four geometry tests plus six rotation/restore tests, with 28 Python contract tests and zero compiler/lint diagnostics or runtime warnings. Pin SHA-256: `ffd7689fcaf9a312202fdfbf9787f0198711fd477d1e72a2a013851df85a394a`; evidence is `.capture/environment-measurement/` and `.capture/environment-pin-check/`. Implementation ends at c2a06d9f8f; summary/review committed in d7d14f390c. Four reserved staged entries remain unchanged. Devices restore portrait/original Large and their original boot states. Continue inline with 17-06; shared CAP-17-01/02/03/04/06 remain incomplete until all declaring plans finish. No baseline promotion.

**17-02 complete:** The final complete tracer `.capture/tracer-matrix-10/` captures all 576 coordinates on pin `5c507a4c…725c` (592 native invocations, all passing); its independent audit finds no problem: 2,088 reads with every owned-row digest matched, no settle pass changing a read, 3,456 artwork images exact, 576 distinct images, unchanged references and reserved entries, restored devices. The final-source gate `.capture/owned-row-gate-04/` passes 32/32 with 63/60 native tests. Owner approvals during Task 2: owned-row verification and full-content settle, Reduce Motion in the pin, Vision boxes kept to their analyzed windows (17-02-PLAN.md). Task 2 source: `50cdc17d5c`, `962892acf5`, `4cc164c147`, `4be2f15198`, `1b6268d0bb`, `fb65cdf170`, each verified in a temporary tree of exactly its contents (`.capture/commit-trees-03/`). Summary: 17-02-SUMMARY.md; review: 17-02-REVIEW.md, no open finding. No baseline promoted; candidate output stays under `.capture/`. Four reserved staged entries are preserved. Next: 17-03.

**17-03 complete:** The agent assists with provisional gallery selection, review and fixture acquisition for both nonexplicit and explicit content sets; the owner confirms the final selection at Phase 17 closure. `acquire-fixtures.py` acquires an owner-declared selection anonymously into a scrubbed, checksummed, content-addressed version under the ignored `.capture/marketing/`, publishing atomically through one locked writer; `fixtures.validate_fixtures` repeats the derivation over stored files and `fixtures.resolve_fixtures` gives readers one version; `selection-review.py` writes a self-ignoring ledger and contact sheet and approves nothing. Source: `4a587a6881`, `7f371db493` and review fixes `a4a9b60a15`, `d280d7081d`, `8bd77357d1`; 126 Python tests pass (`.capture/17-03-isolation-green-01/`), mutants killed 22/22, 18/18 and 5/5. Summary: 17-03-SUMMARY.md; review: 17-03-REVIEW.md, no open finding. Later the owner asked for random IDs (nonexplicit limited to Non-H): the agent sampled 60 Non-H galleries (seed 4767476936933364992), excluded 1 by tag and rejected 13 in visual review, and acquired the provisional nonexplicit set as `marketing-fdcb0fc6d3c54a29` (42 assets, valid review, `.capture/marketing-selection-01/`, `.capture/marketing-review-01/`). The agent assists with provisional gallery selection, review and fixture acquisition for both nonexplicit and explicit content sets; the owner confirms the final selection at Phase 17 closure. The pinned iPhone was found Booted by another process (a `sim-use` daemon, 2026-10-06T17:25Z); it was left as found and must return to Shutdown before the next simulator gate. Four reserved staged entries are preserved. Next: 17-04, which can use the nonexplicit fixture now; the agent prepares the remaining explicit fixture.

**17-04 complete:** A Debug-only capture launch takes exactly `EHPANDA_CAPTURE_CONFIGURATION` and `EHPANDA_CAPTURE_FIXTURES`, validates one fixture version completely (exact file set, lengths, SHA-256, canonical paths, links, media types, selection identity, aggregate digest) and installs an isolated offline scene before the first store: in-memory settings, inert cookie, download, analytics and logging clients, fixed clock and IDs, capture-owned reader, Kingfisher and SDWebImage caches emptied at every launch, and an exact-URL `GET` replay that refuses and records every other request. The `home` scene shows the selection through the owner-approved injected `HomeClient`; UI tests read `CaptureDiagnostics` from the invisible `capture_diagnostics` element. `CaptureIsolationUITests` shows exactly the 17 selected galleries offline, ready with no pending image or refused request, across a reset relaunch on both pinned devices; Release builds contain no capture code. Owner decisions (17-04-PLAN.md): initial nonexplicit fixture, agent-assisted selection for both sets, injected Home client, carousel arrangement in the live client, no cover on the Toplists skeleton. Source: `67824291fc`, `85cee7ecb5`, `f65474d5e2`, `8cc22ea5ee`, review fix `637cc6696d`. Summary: 17-04-SUMMARY.md; review: 17-04-REVIEW.md, no open finding. Carried to 17-05: the dark Home card gradient differs between launches (likely `ImageColors` tie order; a fix needs an owner decision before 17-05's cold-rerun gate) and readiness must cover the dark card's color analysis. The iPhone was found at AX5 and restored to Large; owner states hold. Four reserved staged entries are preserved. Next: 17-05.

**17-05 complete:** Marketing drives the actual app to all eight capture screens through its own navigation (`AppLaunchAutomation.CaptureRoute`), verifies each screen and every image through per-screen `CaptureDiagnostics`, and `MarketingCaptureUITests/testCaptureCoordinate` checks one JSON coordinate (T1: 12 coordinates on both devices, `.capture/17-05-t1-ui-04/`; Live Text and Downloads wait for 17-06). T2's `Scripts/visual/capture-native.py` validates the tracked pin before any launch, sets the status bar (9:41, Wi-Fi 3, cellular 4, charged 100), opens and quits Settings once, and runs two single-pass cold launches; each test settles the system screenshot (`XCUIScreen`, two identical renders a second apart) and attaches it, and the runner takes it from the launch's result bundle as the frame. Final gate on `6b34ad9552`: Home iPad light and iPhone dark each record byte-identical frames (`.capture/17-05-t2-native-09/`, `-10/`), 9:41, no capsule. The gate on `1b385d11cb` had failed on iPad: simctl's framebuffer keeps Liquid Glass as last composed, and one of 17 cold launches recorded a glass rim one level off while every system screenshot matched (`.capture/17-05-t2-glass-probe-01/`). Owner decisions (17-05-PLAN.md): card color determinism, Large iPhone, detail-continued routes, the reader's full request set, the paging reader, the reader cache in `isCached`, the iPad date 2026-01-01 9:41 ("Sat Jan 1"), dedicated "EhPanda Visual" simulators resolved by name (the former pinned pair is unused), a Settings launch before captures (the first app after a boot shifts iPad's Wi-Fi glyph half a point), and system screenshots as frames (2026-10-09). Source through `6b34ad9552`, each commit verified in a temporary tree (`.capture/commit-trees-05/` to `-08/`); summary 17-05-SUMMARY.md; review 17-05-REVIEW.md (R-1 to R-8 fixed), no open finding. Open: explicit-set preparation (agent-assisted), whether the status bar should follow each coordinate's locale (17-07, owner). Four reserved staged entries are preserved; both visual simulators are Shutdown. Next: 17-06.

**17-06 implemented, owner review pending:** The reading-live-text and downloads screens show real state. Live Text is recognized once by the app's own recognizer on the pinned iPhone (`Scripts/visual/record-live-text.py`, `MarketingCaptureUITests/testRecordLiveText`, out through the diagnostics), saved as a fixture record (groups, lines, corners, IDs, page SHA-256, recognition languages, recording simulator) and replayed in every capture through the Debug-only `LiveTextCapture` seam and the reader's real overlay with Vision off. Acquisition saves the download galleries' page files; a downloads scene seeds capture-owned folders through the app's `DownloadStore` with those files and their SHA-256 manifests, and the app's own scan reads them back, completeness from the manifest alone. Owner decisions (17-06-PLAN.md, 2026-10-09): Live Text from a recording saved in the fixture, download page files, files beyond the plan's list. Fixture `marketing-4f2a1ba8efe6f7cb` (8 groups, 35 lines, `en-US`). All 16 coordinates (eight screens, English light, both visual simulators) captured with byte-identical cold reruns (`.capture/17-06-g-native-*/`); plan commands pass on both devices, every FeatureTests target except the bare VisualSnapshotTests passes, the isolation UI test passes on both visual simulators, and Release holds no capture string. Source `8b54dda373` to `ede1ec24ac`, each commit verified in a temporary tree (`.capture/commit-trees-09/` to `-14/`); summary 17-06-SUMMARY.md, review with no finding. Open: the owner's visual review of the 16 frames (sent 2026-10-09), explicit-set preparation (agent-assisted), the status bar locale question (17-07). Four reserved staged entries are preserved; both visual simulators are Shutdown.

**Reader fixes between 17-06 and its review (2026-10-10 to 10-12):** owner-requested work on the vertical reader, outside the 24 plans: `2e5ceae09e` (vertical resume at the top), `ebcd49a680` (pages as one VoiceOver element), `ac70ff4e45` (status bar scroll to top), `d7536b8484` (unloaded strip pages sized by width), `5e92945e31` (the list's own positioned page), `faa3f204cb` (UI tests restore orientation in teardown blocks), `648993f60d` (Auto-Play menu bound to its state), `47d07e92ba` (lint catches `.init(get:)` closure bindings), `6af61d8bd5` (positioned page kept on resize), `90f9abbf56` (list frames read in content space), `e298b95b3f` (strip width from the offer), `3dcb5995e4` (pages sized from known sizes), `561e022ee4` (resumed page kept through turns), `9253aff76a` (MPV original sizes), `f80c19fb76` (live-resize drift recorded as a known limitation). Owner decisions: no persistence of seen sizes; MPV sizes adopted; SwiftUI cycling diagnostics during resizes accepted; a slow Stage Manager drag through several widths can leave the positioned page one or two pages off (pre-existing, also before the realign), recorded as a known limitation. Of the owner's budget of ten self-chosen reader changes, five are used (six if the owner-adopted MPV change counts). Evidence: `.capture/known-sizes/`, `.capture/reader-size-change/`, `.capture/strip-width-source/`, `.capture/stage-manager-probe/`, `.capture/autoplay-menu/`.

**17-06 owner review (2026-10-13), changes requested:** the owner reviewed the 16 English light frames and decided: iPad stays in the matrix; the reading screen uses the vertical reader with its control panel shown (replacing the 17-05 paging-reader decision); the Live Text screen hides the panel and uses its own gallery, an English-original Non-H gallery that also exists in other languages (non-English locales translate the English page; the English locale uses another language version translated into English); Home Frontpage holds 10 galleries and Downloads 6, so Home needs 25 distinct galleries (Downloads may reuse them); the status bar shows 9:41, full signal and battery 100% not charging. The 17-06 frames show English light only; locales and dark mode are 17-07's 384 outputs. Revision order (owner go-ahead 2026-10-13): this record, the visual simulators' health, the capture changes as separate commits, the nonexplicit reselection, then a re-capture of the 16 coordinates for review; the Live Text frame keeps today's highlight until the translation overlay exists. Split off as separate owner-run sessions: a Live Text translation overlay (independent feature outside the reader budget; private APIs allowed) and a reusable screenshot CLI for other apps. The agent prepares the explicit set at the new counts alongside the nonexplicit set.

**`.capture` pruned (2026-10-13, owner-approved):** 31 GB to 4.1 GB. Removed: DerivedData build products inside run folders; `tracer-matrix-02` to `-09` (superseded; `tracer-matrix-10` kept); every `.xcresult` bundle dated before 2026-10-13 outside the fixture and environment folders (extracted frames, JSON and logs kept); `reader-drift-*` experiments; superseded unreferenced attempts (`17-05-t1-ui-01` to `-03`, `17-04-t2-gate-01`, `17-04-capture-tests-02`, `17-05-t1-unit-01`, `17-04-home-client-01`, `17-05-t1-experiment-01`). References to those paths in historical sections and phase documents now point at removed evidence.

**17-06 revision progress (2026-10-13):** capture changes, each verified in a temporary tree of exactly its files (`.capture/commit-trees-50/` onward): `9352e1e03e` (battery not charging), `a9228fb899` (the reader's page indicator stays in narrow windows: iOS 27 drops a `.title` toolbar item that does not fit), `c1f09cb90e` (vertical reader with its panel), `242f014c80` (Live Text on its own gallery, without the panel), `436457ef76` and `9d91bd8d21` (Frontpage 10, Downloads 6). After the first re-shoot the owner asked that the iPad lists fill too: `95ff6f45ac` (Frontpage 16 in eight pairs, Downloads 7; Home shows 31 distinct galleries) and `b4ae27db30` (download covers preloaded into the capture's Kingfisher cache at install, so a row below the screen no longer blocks readiness; the owner chose this over a recording cache subclass). Both visual simulators were erased in place with the owner's go-ahead and set up again. Nonexplicit selection `provisional-random-nonh-3` (`.capture/marketing-selection-03/`) keeps the hero, Toplists, the flow on `1979820` and Live Text on page 10 of `3615767` (the owner kept the page), and adds six Frontpage galleries and one download from the same seeded Non-H sample; fixture `marketing-ecd98e7a1571af1f`. Cold-launch flips: the Detail rating's empty star differed by one level between some cold launches on both devices. The cause is the stats strip's per-item `.drawingGroup()`, an iOS 15-era addition: 2 of 12 baseline launches differed, while 24 of 24 without it were byte-identical, and the visible change is sub-pixel antialiasing only (`.capture/agent-work/star-probe/`). It was removed in `a6c0bc8111` (owner decision, replacing the earlier "known phenomenon" choice, which rested on a hypothesis the evidence refuted). Laboratory on iPad once differed on nine Liquid Glass rim pixels of Home's "Other" cards behind the sheet. The owner decided that every sheet screen (Filters, and Detail, Comments and Laboratory on iPad) is compared across cold launches only within the sheet, while the published frame stays whole: `14725743d9`. The app reports the top sheet's screenshot pixels from UIKit, the UI test requires a sheet exactly on sheet coordinates, and `capture-native.py` decodes the PNG to compare the sheet's pixels (AppFeatureTests 111/111, Python 185). Third re-shoot `.capture/17-06-t-native-*`: 16/16 captured, every pair of cold launches byte-identical, and sheets reported exactly on the five sheet coordinates. Review sheets: `.capture/17-06-t-review-sheets/`. Open: the owner's visual review of these frames; the explicit set (the agent prepares provisional IDs for both content sets; validate them with `acquire-fixtures.py` and `selection-review.py`); the iPad Toplists gap between Yesterday and Past Month (pre-existing layout); the status bar locale question (17-07). Four reserved staged entries are preserved; both visual simulators are Shutdown.

## Historical round-2 status snapshots

The following snapshots preserve earlier decisions and provenance. Their pending, open, current-position and implementation wording is historical: the current position above and the latest sweep owner sign-off supersede it. In particular, `6c3dff853f` removed the contrast helper, `ColorContrastTests` and added visible glyphs; no reverted implementation is credited as current.

Phase: 16 (dynamic-type-accessibility) — EXECUTING
Plan: 26 of 26 — Plan 16-25 walkthrough closure is closed with carried items; 16-26 D-25 measurement/documentation is complete, current-runtime closing gates passed, Task 3 owner sign-off remains; plans 16-01 through 16-25 complete — 25/26 plans complete
Status: Round 2 executing — current closure and carry-forward status are recorded above. Historical colour, audit, and candidate context follows: round-2 colour decisions recorded 2026-09-11 in `16-CONTRAST-AUDIT.md § Decisions`: `STARS=B CATEGORYCELL=A HC=A D28=ok CONTEXTMENU=not-exposed` (CONTEXTMENU is a simulator accessibility-tree read via agent-device, not a device rotor pass). D-26 contrast foundation landed (plan 16-14): `Color+Contrast.swift` in `AppTools` and the 84-variant colorset invariant with the standard-44 pin `f940492a…5363` (never changes) and the HC-40 pin, re-pinned by 16-15 under HC=A from `e81b0604…0937` to `84accf72…9407` after the 19 `lower` Increase Contrast entries were rewritten (0/40 HC variants below standard). Plan 16-15 also made both badge sites adaptive (`CategoryLabel`, `CategoryCell` as a `Button` + `.isSelected`; CATEGORYCELL=A, no visible cue). Historical D-25 candidates included `#32 Activity Logs` and `#36 Laboratory`, but the 2026-09-17 superseding ruling below limits current rendered scope to Search root, Favorites and Watched; Gallery Detail remains withdrawn. 16-23 closed every `D28=ok` id and `STARS=B` (RatingStar and CommentLink module colorsets, the `Color.mix` idiom, the Read glyph via the 16-14 helper; `log-glyph-error` fixed at the use site; the comment-link underline built at all three link-run sites; 16-22's deferred entry closed) with after-measurements in `16-CONTRAST-AUDIT.md § 16-23 result (contrast)` — no residual, no screen added to D-25. Of the two items 16-16 handed to the orchestrator, the tag-cell `.contextMenu` was routed to 16-19 and is now mirrored (`accessibilityActions` from the menu builder in `DetailView+Subviews.swift`); Torrents / Archive counters announced as bare numbers (the glyph was the unit) remain open for the owner. 16-19 established that SwiftUI exposes `.swipeActions` as custom actions and does not de-duplicate named mirrors — later plans mirror only context-menu-only items. Round 1 signed off (owner `approved` 2026-09-11T08:35Z, `16-SWEEP.md § Owner sign-off`). 16-24 closed the automated audit gate (D-31): stable audit types only, two allow-list entries, green on iPhone 17 iOS 26.5 and iPad (A16) iPadOS 26.5; the seven login-gated surfaces go to 16-25 and the D-25 re-sweep; iPadOS 27 beta Gallery Detail stall deferred.
Last activity: 2026-10-17 — D89 implements Library single-tap Detail and double-tap reading; 50 feature and 5 native UI tests pass; builds/lint clean; review iPad updated; Phase 17 unchanged.

**Current owner dispositions:** W-8 and W-35 were approved on 2026-09-22; VO-3/W-13 Comments retain their Apple-bug disposition. W-38 was approved on 2026-09-23 after the longer screen recording and is now closed. Its earlier additive-repair request and request for a current reproduction are superseded; no reader source patch is pending. The exact approval is in `16-SWEEP.md § Owner W-38 approval`. This is not whole-phase approval.

**W-38 evidence boundary:** The approved 1-to-41 recording uses native VoiceOver Scroll Down commands via Quick Nav, followed by a VoiceOver double-tap to show the controls. It is not a 40-page Next Item walk, a physical-device check or proof of an OS-upgrade cause. The earlier read-only debugger trace confirmed the existing idle callback calls `PageModel.update` during native VoiceOver movement on iOS 27. No observer, restored global synchronization or source/test change was introduced.

The following carry-forward paragraph records the historical 2026-09-21 status; the focus and W-38 approvals above supersede its open-item wording.

**Phase 16 carry-forward:** W-38 remains open and unfixed. Its 2026-09-19 position-synchronization fix was withdrawn by the owner on 2026-09-21 for last-page jitter and is retained only under `withdrawn/w38-fix-20260921`. Injected-clock autoplay and the tests comparing the visible page with its indicator remain. The formerly red iOS 27 Settings import test now passes with controlled asynchronous test input; the complete FeatureTests plan is green on both iOS 27 device classes. VO-3 and W-13 Comments retain the owner's Apple-bug disposition with no Image-label workaround adopted. W-35 still awaits the recorded owner choice; W-8 remains the deferred SpringBoard Screen Changed issue with no app-side lever identified. This quick task does not approve Phase 16 or A11Y-02.

**2026-09-17 D-25 scope correction.** The prior Activity Logs/Laboratory candidate description is historical. After
`6c3dff853f` reverted `f6c1cc59`'s rendered glyph/HStack changes, the effective current D-25 rendered scope is exactly
three W-22 screens: Search root, Favorites and Watched, using nine planned iPhone-portrait XXL / AX3 / AX5 cells.
Gallery Detail remains withdrawn; Activity Logs retains only an accessibility combine modifier and Laboratory has no
post-revert diff. Historical status at that correction was Task 7 in progress across 24/26 completed plans; current status is
documented above. The 45 → 65 Settings tap and long-press
owner ruling is unchanged.

## Historical P-VO1 handoff (superseded by 5a0f2b1568 / 709dfb1b86 and the recorded traversal amendment)

The following handoff is retained as historical evidence. Its `unverified` and `No commits` wording describes the state at that earlier handoff.

P-VO1 handoff: patch applied to `AppPackage/Sources/HomeFeature/HomeView+Sections.swift`, unverified. Strict no-cache SwiftLint found 0 violations and exited 0; isolated Xcode 26.6 before/after builds passed. The first full FeatureTests run was accidentally broader than the approved only-testing scope and failed at `DownloadContinuedSessionHeartbeatTests.heartbeatIsIdleWithoutPendingWork()` with exit 65 after a simulator diagnostics timeout; no retry. Its verified target counts were AppToolsTests 13 passed and HomeFeatureTests 24 passed, with Repetition nodes 0; the later scoped heartbeat fix run completed 489 tests / 84 suites with 8 known issues and Repetition 0. Escalated WALK preflight and install-over succeeded; the original 40-step VoiceOver walk reached Frontpage at step 8 and Toplists at step 34 but not the tab bar by step 40, so that criterion remains unmet. A diagnostic walk reached the tab bar at steps 54–58 and stopped at step 86 after an explicit-next repeat of Setting/Tab/5-of-5; no unsolicited focus reset occurred. Exact Frontpage-heading previous reached the last hero card. After relaunching the app into the foreground, six ordinary coordinate swipes each advanced one hero and the sixth returned to the starting hero; screenshots are retained under `$HOME/Library/Caches/ehpanda-phase16/round2/walkthrough/vo1/`. An initial cold-launch before/after pair mismatched because the reducer shuffled the six-card fixture. Under the authorized measurement-only deterministic variant (temporary removal of `shuffle()`), before and after used the same reducer ordering and settings on `GATE_IPHONE`; before hash `464842639170f44a3a266ef1d38a8ab4f659c581622cb3f6bc98267230064491`, after hash `295eabb300431141d63518f397ca9d3718ae6286fe9a5d543936cc05d61542a0`, and the visual difference was limited to asynchronous image rendering (`changed_fraction=0.07217472`, mean channel difference `0.21640442`). The reducer was restored to exact hash `5b4eb50046160ee3b4a1f4ae27fd6a4a00ec2d7535ec93ba9ba1a0107fb87f78`; no variant was committed. No commits. Initial lint reported 0 violations but exited 1 because of cache plist permission; the subsequent `--strict --no-cache` run succeeded with exit 0. In 16-25, Tasks 1–5 and Task 6 steps 1–2 completed, including VO-2 regression evidence and the `visible(_:)` hidden-content fix (`6c03bea6a3`, `faa0ce4733`, `a8d582a9a7`, `07203e460a`).

Round-1 state: closed and signed. 38 findings — 32 `re-verified`, 6 `accepted` (#4, #7, #31 on 2026-09-08; #23, #35 on 2026-09-09; #37 system defect), 0 `open`. D-13 5/5 dispositioned (1–3 fixed 2026-09-09, 4 fixed 2026-09-11, 5 accepted 2026-09-09). The 504-cell matrix (397 pass / 95 historical finding references / 12 n/a) is stored historical results; `16-TARGETED-RECHECK.md` and `16-LOGIN-COVER-RECHECK.md` are sampled evidence, not a matrix replacement. Do not re-ask any recorded disposition. The sweep simulators recorded in `16-SWEEP.md § Infrastructure` no longer exist in the simulator inventory; round 2 must re-derive UDIDs.

D-01 amendment 2 authorizes agent-written fixes; the original owner-only implementation restriction is superseded. All five Dynamic Type lint rules (`no_dynamic_type_size_modifier`, `no_geometry_reader`, `no_fixed_system_font_size`, `accessibility_hardcoded_string`, `no_minimum_scale_factor`) are live at error severity with the tree at 0 for each. A11Y-01 is complete; A11Y-02 (round 2) is open; the phase is not complete. Do not push without the owner.

Progress: [███████████████████░] 332/336 plans ([██████████] 100%), excluding the 11 superseded Phase 17 plans. GSD
counts 21 of 21 phases complete: Phase 6 is recorded as "Delivered (rescoped)"; Phase 19 closed again on 2026-12-08
after its 2026-11-30 amendment (UAT 1 passed, 3 follow-ups deferred by the owner) and Phase 20 is complete (2026-12-05).
Phase 17 has 13/13 in-scope plans complete. Phase 18 has 12 of 12 plans complete (18-01 to 18-12). Phase 18.1 has
5 of 5 plans complete. Phase 19 has 27 of 31 plans executed (19-12 and 19-13 are deferred, owner decision; 19-18 to 19-29 planned 2026-11-22, 19-30 on 2026-11-23 and 19-31 on 2026-11-25; 19-18 to 19-27, 19-30 and 19-31 done; 2026-11-30: 19-12, 19-13, the rest of 19-28 and 19-29 superseded by the context amendment, replanning next; the amendment's plans 19-32 to 19-47 followed, 19-46 summarized with open items and 19-47 to do); Phase 20
has 15 of 15 plans complete. Phase 05's re-verification (2026-12-08, truths 9 and 10 human_needed) passed on 2026-12-09
(05-UAT.md tests 12 and 13), so nothing keeps the milestone open.
18-12's gate passed on `c46b381f0`, and its Task 3 live
report-page check passed on 2026-11-05 17:51Z, verified by an agent per owner rule (`18-12-SUMMARY.md`).
Phase 18 verification passed 10/10 on 2026-11-05 at `00a9e2c27` (tested source `c46b381f0`; `18-VERIFICATION.md`).

## Performance Metrics

**Velocity:**

- Total plans completed: 330
- Average duration: — min
- Total execution time: 0.0 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 01 | 9 | - | - |
| 02 | 4 | - | - |
| 03 | 5 | - | - |
| 04 | 14 | - | - |
| 07 | 12 | - | - |
| 08 | 18 | - | - |
| 09 | 13 | - | - |
| 11 | 32 | - | - |
| 12 | 6 | - | - |
| 13 | 10 | - | - |
| 14 | 18 | - | - |
| 15 | 77 | - | - |
| 16 | 26 | - | - |
| 17 | 13 | - | - |
| 18 | 12 | - | - |
| 20 | 15 | - | - |
| 19 | 46 | - | - |

**Recent Trend:**

- Last 5 plans: —
- Trend: —

*Updated after each plan completion*
| Phase 01 P01 | 8min | 2 tasks | 8 files |
| Phase 01 P02 | 8min | 2 tasks | 8 files |
| Phase 01 P03 | 14min | 3 tasks | 150 files |
| Phase 01 P04 | 5min | 3 tasks | 7 files |
| Phase 01 P05 | 7min | 3 tasks | 10 files |
| Phase 01 P06 | 12min | 3 tasks | 2 files |
| Phase 01 P07 | 20min | 3 tasks | 5 files |
| Phase 02 P01 | 8 | 2 tasks | 5 files |
| Phase 02 P02 | iterative | spike + auto-load | 3 files |
| Phase 02 P03 | 6min | 2 tasks | 2 files |
| Phase 02 P04 | 12min | 2 tasks | 4 files |
| Phase 03 P01 | 13min | 2 tasks | 4 files |
| Phase 03 P02 | 12min | 2 tasks | 1 files |
| Phase 03 P03 | 14min | 2 tasks | 4 files |
| Phase 03 P04 | 10min | 2 tasks | 2 files |
| Phase 04 P01 | 11min | 2 tasks | 29 files |
| Phase 04 P02 | 9min | 2 tasks | 3 files |
| Phase 04 P03 | 25min | 2 tasks | 2 files |
| Phase 04 P04 | 18min | 2 tasks | 2 files |
| Phase 04 P05 | 22min | 2 tasks | 2 files |
| Phase 04 P06 | 7min | 2 tasks | 2 files |
| Phase 04 P07 | 8min | 2 tasks | 2 files |
| Phase 04 P08 | 10min | 2 tasks | 5 files |
| Phase 04 P09 | 9min | 2 tasks | 4 files |
| Phase 04 P10 | 7min | 2 tasks | 9 files |
| Phase 04 P11 | 7min | 2 tasks | 8 files |
| Phase 04 P12 | 7min | 2 tasks | 6 files |
| Phase 04 P13 | 8min | 2 tasks | 12 files |
| Phase 04 P14 | 20min | 3 tasks | 30 files |
| Phase 05 P01 | 6min | 2 tasks | 9 files |
| Phase 05 P02 | 9min | 2 tasks | 18 files |
| Phase 05 P03 | 4min | 2 tasks | 5 files |
| Phase 05 P04 | 4min | 2 tasks | 4 files |
| Phase 05 P05 | 7min | 3 tasks | 7 files |
| Phase 05 P06 | 12min | 2 tasks | 2 files |
| Phase 05 P07 | 6min | 2 tasks | 3 files |
| Phase 05 P08 | 15min | 3 tasks | 6 files |
| Phase 05 P09 | 10min | 3 tasks | 7 files |
| Phase 05 P10 | 7min | 3 tasks | 3 files |
| Phase 05 P11 | 3min | 1 tasks | 1 files |
| Phase 05 P12 | 2min | 1 tasks | 1 files |
| Phase 05 P13 | 2min | 1 tasks | 1 files |
| Phase 05 P14 | 4min | 2 tasks | 4 files |
| Phase 05 P15 | 2min | 1 tasks | 1 files |
| Phase 05 P16 | 8min | 1 tasks | 1 files |
| Phase 05 P17 | 3min | 2 tasks | 2 files |
| Phase 05 P18 | 9 min | 1 tasks | 0 files |
| Phase 07 P01 | 8min | 3 tasks | 3 files |
| Phase 07 P02 | 13min | 3 tasks | 7 files |
| Phase 07 P03 | 8min | 3 tasks | 11 files |
| Phase 07 P04 | 8min | 2 tasks | 9 files |
| Phase 07 P05 | 5min | 2 tasks | 5 files |
| Phase 07 P06 | 5min | 2 tasks | 7 files |
| Phase 07 P07 | 6min | 3 tasks | 11 files |
| Phase 07 P08 | 4h30m | 3 tasks | 6 files |
| Phase 07 P09 | 7min | 2 tasks | 2 files |
| Phase 07 P12 | 3min | 2 tasks | 2 files |
| Phase 07 P10 | 11min | 2 tasks | 2 files |
| Phase 08 P01 | 4min | 2 tasks | 3 files |
| Phase 08 P02 | 5min | 2 tasks | 3 files |
| Phase 08 P03 | 6 min | 2 tasks | 11 files |
| Phase 08 P04 | 6 min | 2 tasks | 7 files |
| Phase 08 P05 | 7min | 2 tasks | 5 files |
| Phase 08 P06 | 9min | 2 tasks | 18 files |
| Phase 08 P07 | 6min | 2 tasks | 10 files |
| Phase 08 P08 | 7min | 2 tasks | 14 files |
| Phase 08 P09 | 12 min | 2 tasks | 7 files |
| Phase 08 P10 | 7 min | 2 tasks | 5 files |
| Phase 08 P11 | 8 min | 2 tasks | 3 files |
| Phase 08 P12 | 7 min | 2 tasks | 10 files |
| Phase 08 P13 | 6 min | 2 tasks | 10 files |
| Phase 08 P14 | 4 min | 2 tasks | 4 files |
| Phase 08 P15 | 11 min | 2 tasks | 4 files |
| Phase 08 P18 | 4 min | 2 tasks | 5 files |
| Phase 08 P16 | 6 min | 2 tasks | 4 files |
| Phase 08 P17 | 20min | 2 tasks | 2 files |
| Phase 09 P01 | 19min | 3 tasks | 9 files |
| Phase 09 P02 | 6min | 2 tasks | 2 files |
| Phase 09 P03 | 7min | 3 tasks | 5 files |
| Phase 09 P04 | 8min | 3 tasks | 5 files |
| Phase 09 P05 | 75 | 2 tasks | 11 files |
| Phase 09 P06 | 8min | 2 tasks | 2 files |
| Phase 09 P07 | 6min | 2 tasks | 10 files |
| Phase 09 P08 | 5min | 2 tasks | 3 files |
| Phase 09 P09 | 10min | 2 tasks | 6 files |
| Phase 09 P10 | 4min | 2 tasks | 5 files |
| Phase 09 P11 | 8min | 2 tasks | 6 files |
| Phase 09 P12 | 6min | 2 tasks | 5 files |
| Phase 09 P13 | 17min | 2 tasks | 6 files |
| Phase 10 P01 | 17min | 2 tasks | 16 files |
| Phase 10 P02 | 9min | 3 tasks | 42 files |
| Phase 10 P03 | 15min | 3 tasks | 21 files |
| Phase 10 P04 | 20min | 2 tasks | 8 files |
| Phase 10 P05 | 16min | 2 tasks | 3 files |
| Phase 10 P06 | 20min | 3 tasks | 2 files |
| Phase 10 P07 | 12min | 2 tasks | 6 files |
| Phase 10 P08 | 20min | 2 tasks | 8 files |
| Phase 10 P09 | 12min | 3 tasks | 34 files |
| Phase 10 P10 | 22min | 2 tasks | 5 files |
| Phase 10 P11 | 18min | 2 tasks | 9 files |
| Phase 10 P12 | 12min | 3 tasks | 0 files |
| Phase 11 P1 | 25m | 2 tasks | 4 files |
| Phase 11 P2 | ~20m | 2 tasks | 4 files |
| Phase 11 P3 | ~30m | 2 tasks | 6 files |
| Phase 11 P4 | ~25m | 2 tasks | 7 files |
| Phase 11 P5 | ~20m | 2 tasks | 4 files |
| Phase 11 P6 | ~25m | 2 tasks | 13 files |
| Phase 11 P7 | 55m | 2 tasks | 24 files |
| Phase 11 P8 | ~95 min | 2 tasks | 24 files |
| Phase 11 P9 | ~40 min | 2 tasks | 17 files |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 11 P10 | ~70 min | 2 tasks | 28 files |
| Phase 11 P11 | ~35 min | 2 tasks | 9 files |
| Phase 11 P12 | ~25 min | 2 tasks | 8 files |
| Phase 11 P14 | ~35 min | 2 tasks | 7 files |
| Phase 11 P15 | ~40 min | 2 tasks | 13 files |
| Phase 11 P16 | ~20 min | 2 tasks | 1 files |
| Phase 11 P17 | ~60 min | 3 tasks | 18 files |
| Phase 11 P18 | ~50 min | 2 tasks | 36 files |
| Phase 11 P19 | ~20 min | 2 tasks | 2 files |
| Phase 11 P20 | ~35 min | 2 tasks | 6 files |
| Phase 11 P21 | ~50 min | 2 tasks | 41 files |
| Phase 11 P22 | ~35 min | 1 tasks | 26 files |
| Phase 11 P22.1 | 50 | 2 tasks | 24 files |
| Phase 11 P23 | ~20 min | 2 tasks | 32 files |
| Phase 11 P24 | ~15 min | 2 tasks | 5 files |
| Phase 11 P25 | 12 min | 2 tasks | 326 files |
| Phase 11 P26 | ~25 min | 2 tasks | 76 files |
| Phase 11 P27 | ~20 min | 2 tasks | 27 files |
| Phase 11 P28 | ~25 min | 2 tasks | 20 files |
| Phase 11 P29 | ~50m | 2 tasks | 3 files |
| Phase 11 P31 | ~50 min | 2 tasks | 3 files |
| Phase 12 P01 | 25min | 2 tasks | 6 files |
| Phase 12 P02 | 13 min | 2 tasks | 3 files |
| Phase 12 P03 | 13min | 2 tasks | 2 files |
| Phase 12 P04 | 11min | 2 tasks | 2 files |
| Phase 12 P05 | 14min | 2 tasks | 1 files |
| Phase 12 P06 | ~2 days (Task 1 ~35min + owner UAT) | 2 tasks | 18 files |
| Phase 13 P01 | 12 min | 2 tasks | 5 files |
| Phase 13 P02 | 11 min | 2 tasks | 6 files |
| Phase 13 P03 | 19 min | 2 tasks | 16 files |
| Phase 13 P04 | 12 min | 2 tasks | 3 files |
| Phase 13 P05 | 18 min | 2 tasks | 3 files |
| Phase 13 P06 | 7 min | 2 tasks | 5 files |
| Phase 13 P07 | 16 min | 3 tasks | 11 files |
| Phase 13 P08 | 23 min | 2 tasks | 11 files |
| Phase 13 P09 | 36 min | 2 tasks | 5 files |
| Phase 14 P02 | ~6 min | 1 tasks | 1 files |
| Phase 14 P03 | 17min | 3 tasks | 9 files |
| Phase 14 P04 | 7min | 3 tasks | 7 files |
| Phase 14 P05 | ~11min | 3 tasks | 3 files |
| Phase 14 P06 | ~17min | 3 tasks | 5 files |
| Phase 14 P07 | 40min | 2 tasks | 23 files |
| Phase 14 P08 | 18min | 2 tasks | 11 files |
| Phase 14 P09 | ~12min | 3 tasks | 9 files |
| Phase 14 P10 | 14min | 3 tasks | 4 files |
| Phase 14 P11 | 18min | 3 tasks | 5 files |
| Phase 14 P12 | 14min | 3 tasks | 9 files |
| Phase 15 P01 | 7min | 2 tasks | 5 files |
| Phase 15 P02 | 14min | 3 tasks | 16 files |
| Phase 15 P03 | 6min | 2 tasks | 2 files |
| Phase 15 P04 | 13min | 3 tasks | 7 files |
| Phase 15 P05 | 15min | 2 tasks | 6 files |
| Phase 15 P06 | 22min | 3 tasks | 5 files |
| Phase 15 P07 | 16min | 3 tasks | 2 files |
| Phase 15 P08 | 32min | 3 tasks | 3 files |
| Phase 15 P09 | 47min | 2 tasks | 4 files |
| Phase 15 P10 | 25min | 2 tasks | 10 files |
| Phase 15 P11 | 10min | 2 tasks | 2 files |
| Phase 15 P12 | 12min | 2 tasks | 7 files |
| Phase 15 P13 | 21min | 2 tasks | 5 files |
| Phase 15 P14 | 11min | 2 tasks | 7 files |
| Phase 15 P15 | 12min | 2 tasks | 2 files |
| Phase 15 P16 | 8min | 2 tasks | 1 files |
| Phase 15 P17 | 21min | 3 tasks | 6 files |
| Phase 15 P18 | 16min | 2 tasks | 10 files |
| Phase 15 P19 | 28min | 3 tasks | 18 files |
| Phase 15 P20 | 25 | 2 tasks | 4 files |
| Phase 15 P21 | 35 | 2 tasks | 1 files |
| Phase 15 P22 | 35 | 2 tasks | 4 files |
| Phase 15 P23 | 22min | 2 tasks | 3 files |
| Phase 15 P24 | 35min | 2 tasks | 4 files |
| Phase 15 P25 | 45min | 2 tasks | 6 files |
| Phase 15 P26 | 45min | 2 tasks | 9 files |
| Phase 15 P27 | 26min | 1 tasks | 2 files |
| Phase 15 P28 | 9min | 2 tasks | 13 files |
| Phase 15 P29 | 70min | 2 tasks | 6 files |
| Phase 15 P30 | 55min | 1 tasks | 3 files |
| Phase 15 P31 | 50min | 1 tasks | 9 files |
| Phase 15 P32 | 50min | 2 tasks | 24 files |
| Phase 15 P33 | 50min | 1 tasks | 4 files |
| Phase 15 P34 | 12min | 2 tasks | 5 files |
| Phase 15 P35 | 22min | 1 tasks | 2 files |
| Phase 15 P36 | 37min | 2 tasks | 4 files |
| Phase 15 P37 | 90min | 2 tasks | 9 files |
| Phase 15 P38 | 105min | 2 tasks | 4 files |
| Phase 15 P39 | 25min | 2 tasks | 5 files |
| Phase 15 P40 | 22min | 2 tasks | 5 files |
| Phase 15 P41 | 41min | 2 tasks | 8 files |
| Phase 15 P42 | 35min | 2 tasks | 3 files |
| Phase 15 P43 | 35m | 2 tasks | 5 files |
| Phase 15 P44 | 29min | 2 tasks | 4 files |
| Phase 15 P45 | 6min | 2 tasks | 6 files |
| Phase 15 P46 | 26min | 2 tasks | 3 files |
| Phase 15 P47 | 27min | 2 tasks | 12 files |
| Phase 15 P48 | 33min | 3 tasks | 9 files |
| Phase 15 P49 | 14min | 2 tasks | 5 files |
| Phase 15 P50 | 41min | 3 tasks | 9 files |
| Phase 15 P51 | 32min | 2 tasks | 3 files |
| Phase 15 P52 | 38min | 2 tasks | 3 files |
| Phase 15 P53 | 45min | 2 tasks | 3 files |
| Phase 15 P54 | ~5h | 5 tasks | 14 files |
| Phase 15 P55 | 95 min | 2 tasks | 8 files |
| Phase 15 P56 | 135min | 2 tasks | 6 files |
| Phase 15 P57 | 30min | 2 tasks | 7 files |
| Phase 15 P58 | 68min | 2 tasks | 6 files |
| Phase 15 P59 | 66min | 2 tasks | 4 files |
| Phase 15 P60 | 32 | 2 tasks | 2 files |
| Phase 15 P61 | 55min | 2 tasks | 5 files |
| Phase 15 P62 | 35min | 2 tasks | 7 files |
| Phase 15 P63 | 30min | 2 tasks | 3 files |
| Phase 15 P64 | 30 min | 2 tasks | 8 files |
| Phase 15 P65 | 40min | 2 tasks | 5 files |
| Phase 15 P66 | 45min | 2 tasks | 14 files |
| Phase 15 P67 | 25min | 2 tasks | 7 files |
| Phase 15 P68 | 40min | 2 tasks | 7 files |
| Phase 15 P69 | 35min | 2 tasks | 13 files |
| Phase 15 P70 | 30min | 2 tasks | 5 files |
| Phase 15 P71 | 22min | 2 tasks | 4 files |
| Phase 15 P72 | 76min | 2 tasks | 4 files |
| Phase 15 P73 | 22 min | 2 tasks | 4 files |
| Phase 15 P74 | 40min | 2 tasks | 10 files |
| Phase 15 P75 | 25 min | 1 tasks | 9 files |
| Phase 15 P76 | 45min | 2 tasks | 4 files |
| Phase 16 P01 | 18min | 2 tasks | 1 files |
| Phase 16 P02 | 14min | 2 tasks | 1 files |
| Phase 16 P03 | 16min | 2 tasks | 1 files |
| Phase 16 P04 | 2h 45m | 2 tasks | 1 files |
| Phase 16 P05 | 3h 5m | 2 tasks | 1 files |
| Phase 16 P06 | 2h 20m | 2 tasks | 1 files |
| Phase 16 P07 | 1h 21m | 2 tasks | 2 files |
| Phase 16 P08 | 6min | 2 tasks | 2 files |
| Phase 16 P09 | 1h 2m | 2 tasks | 2 files |
| Phase 16 P10 | 6min (closure) | 2 tasks | 1 files |
| Phase 16 P11 | 6min (closure) | 3 tasks | 2 files |
| Phase 16 P12 | 21min | 3 tasks | 2 files |
| Phase 16 P14 | 43min | 2 tasks | 3 files |
| Phase 16 P13 | two sessions | 3 tasks | 1 files |
| Phase 16 P15 | 35min | 3 tasks | 16 files |
| Phase 16 P16 | 30min | 2 tasks | 7 files |
| Phase 16 P17 | 12min | 2 tasks | 8 files |
| Phase 16 P18 | 13min | 2 tasks | 4 files |
| Phase 16 P19 | 26 min | 3 tasks | 6 files |
| Phase 16 P20 | 31min | 2 tasks | 5 files |
| Phase 16 P21 | 1h 38m | 3 tasks | 11 files |
| Phase 16 P22 | 16 min | 2 tasks | 4 files |
| Phase 16 P23 | 36min | 3 tasks | 20 files |
| Phase 16 P24 | 2d 16h | 4 tasks | 18 files |
| Phase 17 P01 | multi-session | 2 tasks | 27 files |
| Phase 17 P24 | 16min | 2 tasks | 5 files |
| Phase 18 P07 | about 2h | 2 tasks | 25 files |
| Phase 18 P01 | 4 min | 2 tasks | 4 files |
| Phase 18 P02 | about 30 min | 3 tasks | 20 files |
| Phase 18 P04 | 14 min | 2 tasks | 14 files |
| Phase 18 P06 | 3 min | 2 tasks | 5 files |
| Phase 18 P03 | about 30 min | 4 tasks | 19 files |
| Phase 18 P05 | 28 min | 2 tasks | 7 files |
| Phase 18 P08 | about 1h | 2 tasks | 8 files |
| Phase 18 P09 | about 1h | 3 tasks | 15 files |
| Phase 18 P10 | about 2h | 3 tasks | 19 files |
| Phase 18 P11 | about 1h20m (final session) | 4 tasks | 15 files |
| Phase 18.1 P01 | 20 min | 2 tasks | 11 files |
| Phase 18.1 P02 | 25 min | 1 tasks | 3 files |
| Phase 18.1 P03 | 25 min | 2 tasks | 11 files |
| Phase 18.1 P04 | several sessions | 3 tasks | 20 files |
| Phase 18.1 P05 | about 5h 25m (four live-check runs) | 2 tasks | 6 files |
| Phase 19 P01 | multi-session | 3 tasks | 11 files |
| Phase 19 P11 | multi-session | 2 tasks | 2 files |
| Phase 19 P02 | one session | 3 tasks | 19 files |
| Phase 20 P01 | 17 min | 3 tasks | 9 files |
| Phase 20 P02 | 6 min | 3 tasks | 5 files |
| Phase 20 P03 | 8 min | 2 tasks | 12 files |
| Phase 20 P15 | 14 min | 3 tasks | 5 files |
| Phase 19 P30 | multi-session | 5 tasks | 31 files |
| Phase 19 P34 | 25 min | 3 tasks | 9 files |
| Phase 19 P35 | 60 min | 2 tasks | 3 files |
| Phase 19 P36 | 12 min | 3 tasks | 4 files |
| Phase 19 P37 | 90 min | 3 tasks | 9 files |
| Phase 19 P38 | 20 min | 3 tasks | 5 files |
| Phase 19 P39 | 15 min | 2 tasks | 9 files |
| Phase 19 P40 | 25 min | 2 tasks | 12 files |
| Phase 19 P41 | 12min | 2 tasks | 8 files |
| Phase 19 P42 | 100min | 3 tasks | 6 files |
| Phase 19 P43 | 200min | 3 tasks | 4 files |
| Phase 19 P44 | 15h40min (incl. owner wait) | 3 tasks | 6 files |
| Phase 19 P45 | 40min | 3 tasks | 6 files |

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- Roadmap: Combine→async/await (Phase 4) stays in this milestone, sequenced after the isolated dep removals.
- Roadmap: WaterfallGrid→Layout (Phase 2) and SwiftUIPager→native paging ScrollView (Phase 3, construct per D-04 not a TabView) are spike-first — validate feasibility before committing.
- Roadmap: Fold cookies→Keychain + networking/cookie/image tests + `.private.filterValue` fix into their open seams (Phases 8–9); defer Parser/Download refactors.
- Roadmap: LINT-01 split — mechanical rules sweep last (Phase 11); refactor-gated rules land with their refactors (`optional_try`→Phase 9; binding/lifecycle/unchecked-subscript→Phases 5–7).
- [Phase 04]: 04-01: Every Request conformer stores an injected URLSession, including DataRequest, with .shared as the behavior-preserving default.
- [Phase 04]: 04-02: Parity capture accepts a closure formed on each concrete request type to avoid protocol-extension static dispatch.
- [Phase 04]: Fetch errors map inside fetch; parse errors map after fetch returns, so parse failures never retry. — Preserves Combine retry placement and one AppError mapping per thrown boundary.
- [Phase 04]: TagTranslator retries metadata but performs its payload download once. — Preserves the frozen two-step Combine chain asymmetry.
- [Phase 04]: Native URLSession structured cancellation remains attached to the caller task. — Stops cancelled HTTP work while TCA preserves identical user-visible behavior.
- [Phase 04]: Login preserves an optional HTTP response while Igneous requires an HTTP response and maps a failed cast to unknown. — Matches the distinct frozen map and compactMap semantics.
- [Phase 04]: Account form and JSON assembly remains duplicated beside temporary publishers until publisher deletion. — Keeps each intermediate commit compiling while frozen structural assertions prove parity.
- [Phase 04]: Async gallery metadata preserves 25-pair chunks, two in-flight requests, and input-order reconstruction. — These are existing flood-control and presentation-order guarantees around the shared gdata transport.
- [Phase 04]: Metadata task-group children return typed Result values. — Preserves AppError typing and structured cancellation across the task-group boundary.
- [Phase 04]: Detail chains retry their first fetch and leave their second fetch un-retried. — Preserves the frozen publisher retry placement for reverse lookup and archive funds.
- [Phase 04]: Image refetch retries its complete three-step chain four times. — Matches the publisher-level genericRetry placement and frozen per-URL attempt counts.
- [Phase 04]: Image fan-out uses a Sendable result record in its throwing task group. — The compiler crashes on the equivalent labeled-tuple expression; the record preserves identical semantics.
- [Phase 04]: Reducer Done actions and handlers remain Result-based during the async consumer switch. — Limits the migration to request acquisition and preserves literal state-machine parity.
- [Phase 04]: TCA request effects use explicit do throws AppError with no casts or unknown fallback. — Keeps typed catch binding load-bearing and makes every failure send explicit.
- [Phase 04]: Reader image effects preserve cancellation identifiers and send ordering during acquisition conversion. — Protects the highest-frequency request path from reducer behavior drift.
- [Phase 04]: DownloadClient and file-operation run/catch effects remain outside the request consumer sweep. — They do not call the request facade and changing them would exceed the plan boundary.
- [Phase 04]: TagTranslator noUpdates remains an explicit failure action during the typed consumer switch. — Exactly preserves the previous inline Result switch outcome.
- [Phase 04]: Throwing DownloadClient functions await typed responses directly while Result-returning APIs rebuild Result explicitly. — Preserves public signatures and minimizes orchestration changes.
- [Phase 04]: Request now requires typed throws and the package source tree is Combine-free. — Makes the compiler enforce async conformance completeness and removes all publisher bridges.
- [Phase 04]: The D-11 scope expanded to all 66 compiler-reported TCA deprecations. — The owner authorized the authoritative compiler inventory so CONC-02 reaches zero warnings.
- [Phase 04]: Presentation modifiers and reducer behavior remain unchanged while scope arguments use TCA 1.26 forms. — Argument-only migrations preserve UI anchors and state-machine semantics.
- [Phase 05]: DeviceType is the sole device-identity representation; boolean isPad is derived only at branch sites.
- [Phase 05]: Gallery navigation accepts the injected main-actor deviceType closure and resolves it inside its effect.
- [Phase 05]: Removed obsolete AppDelegateClient test overrides with the deleted target. — A test-only compatibility target would preserve dead architecture; affected tests pass without it.
- [Phase 05]: AppComponents declares DeviceClient directly because TagSuggestionView owns the injected device fact. — Direct Swift package dependencies make module ownership explicit and compilable.
- [Phase 05]: EhSetting fractions use current container dimensions instead of the old orientation-independent short edge. — This is the locked adaptive-layout delta for rotation and resized containers.
- [Phase 05]: Alert and placeholder widths use the nearest SwiftUI container while preserving their existing factors.
- [Phase 05]: NewDawnView observes only container width and keeps its iPad-specific factor through the injected DeviceClient.
- [Phase 05]: Direct detail width fractions use containerRelativeFrame without geometry state. — This keeps direct fractions container-relative while avoiding unnecessary view state and invalidation.
- [Phase 05]: Archive cells receive the grid's size-class-selected width. — A single selected value keeps adaptive grid metadata and rendered cell frames identical.
- [Phase 05]: Preview thumbnail downsampling uses a fixed 660-pixel cap. — The former regular-width maximum preserves fidelity without coupling image decoding to layout.
- [Phase 05]: Carousel card width, card pitch, and symmetric peek inset derive from one observed container width. — Keeps the coupled view-aligned geometry consistent during rotation and container resizing.
- [Phase 05]: Ranking layout follows horizontal size class while Toplists and title trimming retain device-class semantics through DeviceClient. — Separates adaptive layout decisions from parity-sensitive device identity branches.
- [Phase 05]: Live Text OCR paths and interactive overlays share one captured nonzero size; Canvas uses its closure size only for the full-surface tint. — This preserves normalized coordinate alignment while guarding the initial geometry pass.
- [Phase 05]: Reader gesture math consumes one outer-container size while existing gesture sources continue supplying locations until Plan 05-09.
- [Phase 05]: PageHandler requires isLandscape at every call site; the construction-time resume seed uses portrait mapping until observed geometry is available.
- [Phase 05]: Reader pinch gestures use MagnifyGesture.startAnchor directly while double taps derive their anchor from SpatialTapGesture.location. — Each native gesture source now supplies the coordinate representation its baseline-locked arithmetic expects.
- [Phase 05]: Reader landscape eligibility derives from captured container width greater than height. — One local size now governs dual-page mapping and reader controls under rotation and resized containers.
- [Phase 05]: ApplicationClient selects the last key window from foreground-active scenes, then falls back to the last window of the last scene, preserving the former behavior locally.
- [Phase 05]: Defaults.FrameSize keeps only the device-independent card height and no longer needs main-actor isolation.
- [Phase 05]: Runtime rotation and Live Text visual checks remain explicit manual gates for phase verification rather than being inferred from static or unit-test evidence.
- [Phase 05]: About metadata is the leading Form section so every navigation-bar style preserves it in the scrollable reading order.
- [Phase 05]: Reader placeholders preserve the full vertical container extent while applying the dual-page divisor only to the horizontal axis. — This lets the fixed aspect ratio choose height-bounded sizing in landscape without changing dual-page behavior.
- [Phase 05]: 05-13: CardSlideSection remains the sole owner of carousel card width, pitch, and centered peek; GalleryCardCell fills the proposed slot.
- [Phase 05]: SettingTextField uses its title only as a localized accessibility label; promptText is the sole visible placeholder source.
- [Phase 05]: Each reusable sheet root owns an untitled cancellation-role button at the stable cancellationAction toolbar placement.
- [Phase 05]: Favorites category switching remains direct while sort, date seek, and quick search move into ToolbarFeaturesMenu.
- [Phase 05]: DateSeekButton continues to own its nil-navigation disabled state, and Favorites reducer behavior remains unchanged.
- [Phase 05]: Reader window-control compensation uses the iOS 26 top-leading container corner exclusion and folds in safe-area dimensions only when that exclusion is nonzero.
- [Phase 05]: Home declares systemBackground at its content root so systemGray6 cards stay distinct without changing normal-window appearance.
- [Phase 05]: Multiple-scene support is disabled while every scene would share the single AppDelegate-owned store.
- [Phase 05]: No non-pad gallery-detail entry path bypassed GalleryNavigation; source inventory and reducer probes all resolved phone entries to push. — The no-repro branch requires human confirmation instead of a speculative source change.
- [Phase 05]: Deep-link, URL, and clipboard gallery entries remain the intentional device-independent modal baseline. — These app-route presentations are documented behavior and are separate from host gallery-tap routing.
- [Phase 07]: 07-01: The privacy-mask blur is transient in-memory state and starts at a true zero on every launch.
- [Phase 07]: 07-01: The privacyMask modifier owns a read-only SharedReader so callers need no store scope or blur argument.
- [Phase 07]: loadUserSettingsDone is the single cold-launch clipboard-detection owner; the active scene branch handles later foreground entries. — Pre-load active transitions are ignored, preventing duplicate cold-launch clipboard detection while preserving later foreground behavior.
- [Phase 07]: privacyMaskIntensity remains a version-1 Setting field with default 10 and no migration. — The pre-release schema policy accepts resetting the renamed key to its parity default.
- [Phase 07]: The Privacy Mask slider owns a localized accessibility label and treats its eye icons as decorative. — This keeps the native adjustable control concise for VoiceOver without announcing redundant symbols.
- [Phase 07]: Detail routing blur inputs temporarily default to zero so Home and Favorites can remove drilling before the DetailFeature sweep. — This keeps sequential module commits compiling without retaining blurRadius tokens in migrated modules; plan 07-06 removes the temporary inputs.
- [Phase 07]: DownloadsView keeps the plan-specified ReadingView blurRadius: 0 bridge until 07-07 while all Downloads-owned blur inputs are removed. — ReadingFeature still requires the parameter until its scheduled sweep.
- [Phase 07]: Both Detail-owned ReadingView presentations retain literal blurRadius zero bridges until 07-07. — ReadingView still requires the compatibility parameter; DetailFeature no longer owns or propagates blur state.
- [Phase 07]: 07-07: Privacy-mask coverage is counted as forty application call sites; the public function declaration and shared-key documentation remain valid non-call matches.
- [Phase 07]: 07-07: The AppActivityLogs mask stays on the RunPickerSheet presented root so native sheet accessibility and stable modal coverage are preserved.
- [Phase 07]: The no-content-leak gate combines automated forty-site coverage with owner device-level approval. — Static checks cannot prove App Switcher snapshot concealment or presentation behavior.
- [Phase 07]: Privacy-mask coverage counts forty executable application calls rather than forty-two raw tokens. — The public function declaration and shared-key documentation are valid non-application matches.
- [Phase 07]: The owner post-checkpoint refinement scopes blur animation to the blur transform and keeps Privacy Mask in the first Appearance section. — The owner intentionally refined presentation after verification; current HEAD was rebuilt and retested without rewriting the commit.
- [Phase 07]: 07-09: Scene-phase privacy writes and background latching run before the settings-loaded guard; settings-dependent effects remain gated. — Protects cold-launch App Switcher snapshots without changing initialization-dependent side-effect semantics.
- [Phase 07]: 07-11: Privacy-mask coverage is derived from 39 explicit runtime roots and reconciled against all 41 source presentation modifiers. — A duplicate can no longer compensate for an uncovered root, and preview-only presentations remain explicit exclusions.
- [Phase 07]: 07-11: Privacy blur transitions use no animation when Reduce Motion is enabled. — The true-zero blur and hit-testing threshold remain unchanged.
- [Phase 07]: 07-10: Foreground tests explicitly pause the long-lived activity-log pump after receiving every expected action, preserving TestStore exhaustivity without skipping effects.
- [Phase 07]: 07-10: Clipboard cardinality counts the unconditional changeCount dependency seam; the URL remains nil to isolate foreground dispatch behavior.
- [Phase 08]: QUAL-01 covers cookie-logging privacy only; the former at-rest migration is out of milestone rather than deferred. — D-01 reconciles the milestone contract with the sideload-distribution reliability tradeoff.
- [Phase 08]: D-06 retains URLUtil and FileUtil as pure namespaces instead of adding thin client wrappers. — Pure deterministic helpers gain no substitutability from a client wrapper.
- [Phase 08]: Host-derived Defaults.URL helpers accept GalleryHost explicitly while existing global properties remain available during caller migration.
- [Phase 08]: URLUtil uses AppUtil.galleryHost only as a transitional default; every host-dependent builder body constructs from its GalleryHost argument.
- [Phase 08]: Gallery-list reducers snapshot setting.galleryHost at request construction time. — This matches existing filter and keyword snapshot semantics while making the shared Setting the sole host source for each request.
- [Phase 08]: Setting reducers snapshot setting.galleryHost when constructing each host-dependent effect. — A request keeps one construction-time host across its asynchronous work.
- [Phase 08]: EhSettingFeature state reads shared Setting directly because it previously had no host source. — The reducer now resolves its host explicitly without retaining a global fallback.
- [Phase 08]: Account and routine request baselines use an explicit deterministic E-Hentai host. — Tests no longer depend on the transitional global host mirror.
- [Phase 08]: Detail reducers snapshot setting.galleryHost when constructing each host-dependent effect. — Each in-flight request keeps one consistent construction-time host even if shared settings change later.
- [Phase 08]: CookieClient apiuid reads the selected host URL supplied by its caller. — Explicit caller-owned host selection removes the hidden transitional global-host dependency.
- [Phase 08]: Account request baselines use an explicit deterministic E-Hentai host. — Parity tests should not depend on the transitional mutable global host mirror.
- [Phase 08]: Snapshot GalleryHost at async request construction boundaries. — A stable value keeps in-flight requests tied to the selected origin without consulting mutable global state.
- [Phase 08]: Use saved-download manifest hosts for refreshes and the current shared host for live DownloadClient fetches. — Each flow retains its existing source of truth while making host selection explicit.
- [Phase 08]: Views use existing store settings where available and read-only SharedReader state only in leaf views without store access.
- [Phase 08]: Detail download payloads snapshot state.setting.galleryHost when the start action is handled.
- [Phase 08]: GalleryInfosView reads the active host from SharedReader(.setting) at render time. — The leaf view has no parent Setting state and this matches the established host seam.
- [Phase 08]: Test-only URL fallbacks use an explicit E-Hentai host. — Deterministic tests must not recreate the removed mutable host default.
- [Phase 08]: Use one canonical DataCache actor for the live dependency and system-purge observer. — Preserves coherent cache identity while removing the public singleton seam.
- [Phase 08]: Use UUID-scoped temporary DataCache instances for the default test dependency. — Prevents cross-test cache pollution while allowing explicit per-test injection.
- [Phase 08]: Exercise ImageClient through an injected cache and URLSession while keeping one isolated DataCache actor per test. — This prevents process-global cache pollution and makes every client-layer behavior deterministic.
- [Phase 08]: Render image-test PNG fixtures at scale 1 before asserting decoded pixel dimensions. — UIImage point canvases inherit the simulator display scale; an explicit unit scale keeps the fixture exactly 2 by 2 pixels.
- [Phase 08]: 08-11: Use synthetic credential fixtures and clear every live cookie store after each test. — Keeps credential-shaped test data isolated and short-lived while exercising production cookie parsing.
- [Phase 08]: 08-11: Query skip-server cookies at their /s/ path. — Matches the production cookie path and verifies Foundation URL path filtering rather than bypassing it.
- [Phase 08]: 08-12: Resolve CookieClient at each view owner, including a function-local read in the cross-file Detail toolbar extension. — Private stored dependencies are file-scoped in Swift; local resolution preserves render-time reads without widening access.
- [Phase 08]: 08-12: Keep every login condition and control modifier unchanged apart from its predicate source. — The migration is a seam swap at behavior, appearance, accessibility, and dialog-anchor parity.
- [Phase 08]: 08-13: Preserve the legacy-device sound sequence and modern UIKit feedback calls verbatim inside HapticsClient.live.
- [Phase 08]: 08-13: Keep AppUserDefaults in AppTools as the shared key type while removing only the redundant UserDefaultsUtil wrapper.
- [Phase 08]: 08-14: Preserve Bundle metadata keys, null fallbacks, and XCTestConfigurationFilePath detection when relocating them to AppInfo. — Maintains exact About metadata and test-launch behavior while eliminating AppUtil.
- [Phase 08]: 08-14: Model AppInfo as an uninhabited pure namespace instead of an injected client. — Read-only app facts require no substitution, and a client would be a thin wrapper.
- [Phase 08]: Carry GalleryHost in refetchNormalImageURLsDone so both completion paths preserve request identity. — Response cookie routing must remain tied to immutable request-construction context across shared-host changes.
- [Phase 08]: Observe the isolated CookieClient testing store as the host-routing spy. — The behavior-level assertion proves the destination host without adding a production callback solely for tests.
- [Phase 08]: Track cookie-bearing local assignments for the rest of each Swift file so ordinary alias names cannot bypass the privacy gate. — This conservative file-scoped taint closes the demonstrated data-flow evasion while the production source scan remains green.
- [Phase 08]: Skip the production-only getCookiesDescription consumer inventory when an explicit fixture scan root is supplied. — Fixture scans should fail only for the cookie-logging rule they exercise, while the no-argument production scan retains the clipboard invariant.
- [Phase 08]: Carry GalleryHost in fetchEhProfileIndexDone and createDefaultEhProfile so every profile side effect retains request identity. — Profile completion must not re-read mutable shared host state.
- [Phase 08]: Observe selected-profile routing through an isolated CookieClient testing store while asserting default-profile routing at the follow-up action boundary. — This proves host behavior without process-global cookies or a production-only test callback.
- [Phase 16]: 16-05: [Phase 08]: 08-17: Model the clipboardChangeCount UserDefaults read as a stored @Sendable endpoint (not a generic instance method) so overrides control reads exactly as they control writes; UserDefaults.standard is read only inside live.
- [Phase 09]: Keep AppError's 12-case enum unchanged and carry per-incident diagnostics in ErrorInfo.
- [Phase 09]: Offer recovery suggestions for networking, authentication, IP restriction, quota, and not-found errors.
- [Phase 09]: Use Self.Context in SwiftUI representables so the public diagnostic Context type cannot shadow protocol context.
- [Phase 09]: 09-02: Treat Category.private as display-only: report filter-math misuse and contribute zero instead of trapping.
- [Phase 09]: 09-02: Keep filter iteration on Category.allFiltersCases, whose ten searchable cases sum to all 1023 filter bits.
- [Phase 09]: 09-03: Keep ErrorInfoView native and data-minimal: Form, LabeledContent, and only whitelisted context/environment values.
- [Phase 09]: 09-03: Route error-toast activation through a modifier closure and accessibility button trait; the Action == Never store never sends an action.
- [Phase 09]: 09-03: Declare AppModels directly on SystemNotificationExt because its public toast API exposes ErrorInfo.
- [Phase 09]: 09-04: Use PresentationFeature rather than PresentationReducer because repository reducers must carry the Feature suffix.
- [Phase 09]: 09-04: Rename appRouteState/appRoute to presentationState/presentation across the complete app-root source surface.
- [Phase 09]: 09-04: Gallery failure diagnostics expose only the action, localized reason, and URL path.
- [Phase 09]: FileClient uses fixed operation descriptors in AppError context so failures never disclose a file path.
- [Phase 09]: Missing cached translations recover through the existing remote fetch, while removal failures reach SettingFeature state.
- [Phase 09]: HTML repair, greeting, archive funds, and Chinese conversion remain optional because each has an explicit behavior-preserving fallback.
- [Phase 09]: All 16 scoped try? sites are intentional probe, metadata, validation, or cleanup fallbacks; genuine manifest and page persistence already propagates through throwing APIs.
- [Phase 09]: All 20 scoped DownloadClient try? sites are intentional parsing probes, metadata probes, optional API fallbacks, cadence writes, or cleanup operations; authoritative failures already propagate.
- [Phase 09]: Cleanup and optional probe failures preserve the primary validation or download result instead of introducing a competing error surface.
- [Phase 09]: 09-08: Keep all 13 DataCache optional operations as documented cache probes, metadata fallbacks, or fire-and-forget housekeeping so failures never replace cache hit/miss outcomes.
- [Phase 09]: 09-08: Preserve the four AppTools utility optional contracts: encoding/decoding return nil, URL detector failure is invalid, and regex failure disables suggestions.
- [Phase 09]: 09-09: Keep 42 ParserFeature try? expressions as documented per-field, per-row, or per-candidate degradations.
- [Phase 09]: 09-09: Convert MPV JSON deserialization to a typed AppError boundary because invalid JSON fails the whole parse.
- [Phase 09]: 09-09: Treat the Parser+Profile BrowsingCountry? raw match as an Optional-type substring, not an optional-try expression.
- [Phase 09]: 09-10: Keep all 17 scoped client and activity-log optional failures as documented intentional fallbacks.
- [Phase 09]: 09-10: Keep image-cache and activity-log persistence failures internal so they do not replace successful image acquisition or interrupt the pump.
- [Phase 09]: 09-11: Keep JSONValue's six sequential decode attempts as type probes because failure selects the next representation.
- [Phase 09]: 09-11: Keep the final view and markdown optional failures internal because each retains an explicit presentation or validation fallback.
- [Phase 16]: 16-05: 09-12: Gallery diagnostics retain only a validated decimal gallery ID; access-bearing route components never enter Context.
- [Phase 09]: ErrorInfo-bearing toasts remain until native Button activation or downward-swipe dismissal; ordinary success and caption-error toasts retain their three-second timeout.
- [Phase 09]: ToastInteractionState consumes only the current UUID and clears it before host routing, preventing stale, repeated, replacement, and dismissal events from routing ErrorInfo.
- [Phase 09]: The diagnostic Button keeps ToastMessageView as its visible label so Voice Control names and visible text remain aligned.
- [Phase 16]: 16-05: 10-03: Uneven corner clip relocated from custom UIRectCorner param to native .rect(bottomLeadingRadius:) with default .circular style; no continuous style added (parity preserved)
- [Phase 16]: 16-05: [Phase 10]: 10-04: \.inSheet env key removed; all former consumers collapsed to the base (inSheet==false) gray per owner decision — trait and Bool-param mechanisms both rejected; the modal DetailView surfaces intentionally shift to base gray.
- [Phase 16]: 16-05: 10-05: The three ToolbarItems buttons use a two-branch Label (icon-only when hideText); no AnyLabelStyle, so icon-only is explicit not toolbar-inferred.
- [Phase 16]: 16-05: 10-05: Menu/context-menu Image+Text rows convert to Label (house style); toolbar image-only and trailing-checkmark menu rows are left (new-key/wrong-slot parity veto).
- [Phase 16]: 16-05: 10-05: Empty-string audit (criterion 9) returned zero matches across AppPackage/Sources, App, ShareExtension; documented as the deliverable.
- [Phase 16]: 16-05: 10-06: Only 3 of 35 ZStacks convert to .overlay — flexible Color/backgroundColor size-definer under an external definite frame (aspectRatio/containerRelativeFrame); the other 32 (union peers, conditional single-child, opacity-toggled equal indicators, gesture/coordinate-critical) are KEEP, the plan's intended outcome.
- [Phase 16]: 16-05: 10-07: Paired numeric-text treatment applied inline per site (pair-check grep needs both tokens co-located); animation left ungated because contentTransition(.numericText) is itself Reduce-Motion-aware.
- [Phase 16]: 16-05: 10-08: RatingView @Previewable requirement met via a Slider driving @Previewable @State (view is display-only, no Binding)
- [Phase 16]: 16-05: 10-08: built EhPanda app scheme (whole AppPackage graph) since AppPackage-Package scheme is absent; iPhone Air OS27 sim
- [Phase 16]: 16-05: 10-09: 34 remaining PreviewProvider structs migrated to named #Preview; D-07 global grep gate at zero
- [Phase 16]: 16-05: 10-10: 7 fixed-pixel fonts scale via @ScaledMetric(relativeTo:) (5 non-exact sizes) + text-style forms (20->title3, 12->caption); first ScaledMetric uses in repo
- [Phase 16]: 16-05: 10-10: DT audit is static-derived; broke-at-AX5 subset = B1-B10 (10-11 work order); owner-signed D-03 sim pass is end-of-phase authoritative gate; live frame-height risk count is 9 not RESEARCH's 35
- [Phase 16]: 16-05: 10-11: text-bearing fixed frame(height:) reflowed via @ScaledMetric(relativeTo: dominant style) not minHeight — literal==scaled at .large for exact default parity while frame grows with Dynamic Type
- [Phase 16]: 16-05: 10-11: B1-B10 broke-at-AX5 all reflowed within D-02 (drop lineLimit/fixedSize for wrap, @ScaledMetric fixed heights); minimumScaleFactor 8->7 (B2 inert shrink removed); device D-03 pass deferred to 10-12
- [Phase 16]: 16-05: ParserFeature Group A/B optional-try removal routes through one shared Parser.degrading(_:_:) helper — inline do/catch is not expressible inside guard-let chains without changing evaluation order
- [Phase 16]: 16-05: D-04 group counts corrected: 21 Group A + 12 Group B + 9 Group C (not 23/13/6) — plan 11-02 must propagate 9 sites
- [Phase 11]: 11-02: parseDisplayMode returns String? — a missing display-mode selector is the normal toplist case, not an error
- [Phase 11]: 11-02: parseScriptVariable rebuilt with RegexBuilder — removes the runtime regex-compile failure path entirely
- [Phase 16]: 16-05: 11-03: DownloadClient manifest identity probes collapse onto one named probeManifest helper with a deliberately silent catch; scans walk arbitrary user folders so logging would be noise
- [Phase 16]: 16-05: 11-04: DownloadClient probe sites collapse onto two named helpers (probeHTMLDocument, probeFileData) — inline do/catch is not expressible in guard/if-let chains
- [Phase 16]: 16-05: 11-04: DownloadStore.closeReadHandle promoted to internal for coordinator reuse instead of duplicating the helper
- [Phase 16]: 16-05: 11-06: Activity-log pump append failures stay silent: logging inside a pump that reads its own OSLog self-feeds
- [Phase 16]: 16-05: 11-06: LogsClient's two directory guards collapse onto one helper returning [] — both fallbacks derive from an empty list
- [Phase 16]: 16-05: Presentation-driven lifecycle uses two shapes: pushed screens get onPresented from the presenting reducer's append; tab roots get it from AppReducer on tab activation and at launch-ready
- [Phase 16]: 16-05: appendGuardingDuplicate now returns the new StackElementID? so a deduped push starts nothing
- [Phase 16]: 16-05: Detail load pairing lives on GalleryPath.State.onPresentedAction + GalleryNavigation.presentationEffect, so a new gallery screen cannot silently skip a host
- [Phase 16]: 16-05: PostCommentView lost its onAppearAction parameter: focus is raised by the presenting reducer
- [Phase 16]: 16-05: Reader lifecycle: 3 of 6 sites migrated to presentation-driven; 3 kept as reason-annotated D-02 exception candidates (lazy-container prefetch, .task(id:) cancellation, view-owned handler teardown)
- [Phase 16]: 16-05: swiftlint:disable:next directives cannot land before 11-11 uncomments lifecycle_modifiers (trips superfluous_disable_command); 11-11's flip commit must carry the rule AND every exception directive atomically
- [Phase 16]: 16-05: Setting/Filters/Downloads lifecycle migrated with zero D-02 exceptions; StackAction.popFrom is the dismissal-teardown seam
- [Phase 16]: 16-05: Pitfall 4 resolved by observation: AccountSetting's jar subscription outlives the login push, so no re-check re-fire is needed
- [Phase 16]: 16-05: lifecycle_modifiers and binding_initializer flipped to error atomically with the last fixes and all six D-02 directives — a disable directive cannot precede its rule (superfluous_disable_command)
- [Phase 16]: 16-05: Toast's ToastInteractionState deleted rather than exempted: it mirrored the presentation binding, and its two lifecycle callbacks existed only to maintain the mirror
- [Phase 16]: 16-05: 11-12: unchecked_subscript_index_access directive deferred to 11-17's flip commit — a directive naming an unregistered rule is a superfluous_disable_command warning
- [Phase 16]: 16-05: 11-12: AppModels' Gallery.preview/previews/mockGalleries still mint random UUIDs; left for the owner (AppModels→PreviewSupport dep is architectural)
- [Phase 16]: 16-05: ReadingFeature subscript matches resolved by honest 'page' renames (60 Dictionary sites) + enumerated() restructure (1 Array site); no exception sites, nothing for 11-17 to insert
- [Phase 16]: 16-05: Draft rule's excluded: '[validatedIndex]' entry confirmed inert (file-path regex); recommend 11-17 delete it or move the escape into the rule regex
- [Phase 16]: 16-05: ParserFeature's 20 Parser+Detail subscript matches were one design defect: parseInfoPanel returned an 8-slot positional [String]. Replaced with a named-field InfoPanel struct.
- [Phase 16]: 16-05: parseGalleryTitle now extracts gid/token inside the guard that validates pathComponents.count >= 4, so four list-mode call sites stop indexing a scraped URL on trust.
- [Phase 16]: 16-05: Plan 11-14 created zero precondition-checked exception sites — 11-17 has no directive to insert in ParserFeature.
- [Phase 16]: 16-05: 11-16: 22 of ImageColors' 25 subscript matches were one defect — proposed[0...3] was a positional record; replaced with a named-field ProposedColors struct (11-14's pattern, 2nd use)
- [Phase 16]: 16-05: 11-16: histogram pixel walk rebuilt on makeIterator() + four-way while-let — index arithmetic removed rather than precondition-checked; tally is order-independent so parity holds
- [Phase 16]: 16-05: 11-16: doc_comment rule defect independently reproduced (2nd confirmation); no clarity loss this time only because the code change made the old subscript wording obsolete
- [Phase 16]: 16-05: 11-16: zero exception sites again — 4 waves / 172 matches with the sanctioned precondition form never once used; flagged to owner as an untested exception idiom before the flip
- [Phase 16]: 16-05: 11-16: ImageColors.colors tie-breaks nondeterministically (unstable sort over hash-seeded Dictionary keys) — pre-existing, load-bearing in the parity argument, left unchanged
- [Phase 16]: 16-05: unchecked_subscript_index_access live at error; doc-comment kind is 'doccomment' not 'doc_comment' (invalid entries silently discard the whole rule config)
- [Phase 16]: 16-05: Inert validatedIndex excluded entry deleted; 240 matches over 5 waves needed only 2 exception sites
- [Phase 16]: 16-05: labeled_tuple_elements: draft regex was mis-tuned both ways — its bracket-excluding element class hid 11 genuine sites (incl. a same-typed ([Int: URL], [Int: URL]) pair) while flagging 11 non-sites (tuple assignments via newline-crossing \s, and function-type parameter lists where Swift forbids labels)
- [Phase 16]: 16-05: (String, TagTranslation?) became a named struct TagTranslationLookup in AppModels, not a labeled typealias — a typealias satisfies the rule but leaves .0/.1 legal, and three sites read .1
- [Phase 16]: 16-05: Labeling a public positional return creates a constraint the unlabeled version silently absorbed: parseMPVKeys had to adopt ReadingReducer's pre-existing key: label, since differently-labeled tuples do not convert
- [Phase 16]: 16-05: FileClient.live became a function with injectable Application Support / Caches roots (production defaults); FileClientTests dropped .serialized for per-test UUID roots
- [Phase 11]: Plan 11-20: no Kingfisher seam needed — the production read path resolves @Dependency(\.dataCache), so the two DownloadImageParsing suites were primed against a cache the code no longer reads (their nil assertions were trivial misses, now bracketed by pre/post cache probes)
- [Phase 11]: Plan 11-20: DidLoginKey.subscribe now creates its jar stream synchronously instead of inside the consuming task, fixing a real 1-in-4 flake where a mutation published to zero subscribers was lost
- [Phase 16]: 16-05: DownloadsFeatureTests fully de-serialized: all 38 traits removed, none retained; .serialized is within-suite only, so no trait could have guarded cross-suite state
- [Phase 16]: 16-05: DownloadCoordinator gained an injectable clock (now:, defaults to Date()) so the progress-flush throttle's wall-clock branch can be frozen off in tests
- [Phase 16]: 16-05: TCA TestStore is main-actor-bound; 85/104 DownloadsFeatureTests cases legitimately require @MainActor — the sweep's ceiling is the library, not annotation hygiene
- [Phase 16]: 16-05: Annotate members, never the suite type: a @MainActor type carries a main-actor protocol conformance that @Sendable dependency closures cannot call
- [Phase 16]: 16-05: Test plan gap: EhPanda scheme silently skipped CookieClientTests, ImageClientTests and ReadingFeatureTests; added (523 -> 565 tests)
- [Phase 16]: 16-05: ImageClientTests needs no @MainActor: UIGraphicsImageRenderer/UIImage fixture rendering is not main-actor-bound; all 9 cases freed
- [Phase 16]: 16-05: DownloadsFeatureTests reaches zero optional-try; 2 of 155 sites became plain try (1.3%) — the target is IO-heavy, 83% are defer-cleanup which cannot throw
- [Phase 16]: 16-05: removeTemporaryItem moved from the DownloadFeatureTestCase protocol extension to a free function; 7 suites declare no conformance and could not reach it
- [Phase 16]: 16-05: No hidden broken tests surfaced in this target, unlike 11-09 and 11-20
- [Phase 16]: 16-05: optional_try flipped to error repo-wide (D-15, no Tests exclusion); doccomment added to excluded_match_kinds because the drafted pair flagged a real doc comment; zero exception directives repo-wide
- [Phase 16]: 16-05: sorted_imports live at error, 893 violations resolved 100% by --fix across 325 files
- [Phase 16]: 16-05: Stale top-level excluded: EhPanda/App/Generated removed — the path died with the modularization, nothing replaced it
- [Phase 16]: 16-05: 325-file autocorrect reviewed by diff-shape assertion (only import lines changed; Swift half net-zero) rather than reading every file
- [Phase 16]: 16-05: 11-26: single_line_trailing_closure Sources half — 145 sites (not ~149) rewrapped, 130 parenthesized / 7 multi-line; config untouched, flip stays with 11-27
- [Phase 16]: 16-05: 11-27: single_line_trailing_closure live at error, 0 across all four roots; Tests half was exactly 70 sites (215 phase total)
- [Phase 16]: 16-05: 11-27: doccomment added to the drafted excluded kinds — the rule contrasts two syntactic forms, so a doc comment quoting the rejected one must not fire; 0 matches today
- [Phase 16]: 16-05: 11-27: no nested-closure trap in Tests — 4 of 6 nested sites sit in accessor braces, 2 in an unpoliced dependency-override closure; parenthesizing was the only fix, not a silencing shortcut
- [Phase 16]: 16-05: multiline_function_chains live at error (SwiftLint defaults) — the seventh and final LINT-01 rule flip; 43 chained-call sites reformatted across 19 Sources files
- [Phase 16]: 16-05: The rule's ~85 raw violations deduplicate to 43 real sites — it reports once per chain-link pair, so the headline count double-counts
- [Phase 16]: 16-05: 11-31: Page-count icon parity is restored with .imageScale(.medium), not the plan's .small — .small undershoots the pre-sweep glyph by 3.25pt (~20%)
- [Phase 16]: 16-05: 11-31: The Label icon inflation is list-specific; free-standing, a Label's icon already matches a bare Image exactly (20x16). Re-deriving this outside a List gives the wrong answer.
- [Phase 16]: 16-05: 11-31: No automated parity test ships — rendering a List for measurement needs a UIWindow, and every scene-free UIWindow initializer is deprecated on iOS 26 with no window scene available in the test host
- [Phase 16]: 16-05: 12-01: AppError.cloudflareChallengeFailed carries no associated value — per-incident diagnostics stay in ErrorInfo.context, which structurally keeps the clearance value out of every user-visible string
- [Phase 16]: 16-05: 12-01: The new error's recovery suggestion names the real screen (Account Configuration), not the plan's placeholder wording, so the suggestion points somewhere reachable
- [Phase 16]: 16-05: 12-01: An unsolved Cloudflare wall is account-level fatal in the page-download batch guard — it blocks every request and the case is non-retryable; unreachable today but the safe arm when D-05 detection widens
- [Phase 16]: 16-05: 12-01: The clearance pair is a named Sendable struct, not a tuple (labeled_tuple_elements at error), and lives in an InMemoryKey whose strategy IS the C5 no-persistence guarantee
- [Phase 16]: 16-05: 12-03: ChallengeWebViewController is its own WKHTTPCookieStoreObserver — the store does not retain observers, and the view hierarchy already keeps the controller alive
- [Phase 16]: 16-05: 12-03: Observer teardown runs in dismantleUIViewController, not deinit — a MainActor-isolated deinit cannot touch WKHTTPCookieStore
- [Phase 16]: 16-05: 12-03: LoginClient.live is a named function, not a closure literal, so LoginRequest's typed throws(AppError) survives the seam
- [Phase 16]: 16-05: Folded the Cloudflare challenge flow into LoginReducer rather than a child feature: one destination, one counter and four actions would need the parent's credentials, loginState and CancelID anyway
- [Phase 16]: 16-05: One shared login effect serves the first POST and every retry, so a retry can never take a path that skips challenge classification
- [Phase 16]: 16-05: 12-05: Per-case InMemoryStorage override isolates the process-wide @Shared(.cloudflareClearance) holder — isolation by construction, no teardown a future case can forget
- [Phase 16]: 16-05: 12-05: The challenge bound is proven by walking two full rounds through the reducer, not by asserting on challengeRounds
- [Phase 16]: 16-05: 12-05: D-02 silence is proven by an exhaustive TestStore receiving nothing after the dismissal — no negative assertion to keep in sync
- [Phase 16]: 16-05: 12-05: LockIsolated mutates via withValue; withLock belongs to the @Shared projection (first-compile error worth remembering)
- [Phase 16]: 16-05: 12-06: The Cloudflare clearance is captured by polling the web view's cookie store — WKHTTPCookieStoreObserver alone never fired for page-set cookies on the live wall, and a didFinish check read an empty jar before WebKit propagated it
- [Phase 16]: 16-05: 12-06: A swipe-dismissal of the challenge sheet is detected by reading the destination BEFORE BindingReducer applies the write — every Destination case is @ReducerCaseIgnored, so PresentationAction.dismiss is never routed and SwiftUI echoes the reducer's own dismissals through the same binding
- [Phase 16]: 16-05: 12-06: loginDone applies the response's credentials before consulting didLogin — 12-02's clearance retry sets httpShouldHandleCookies = false, so URLSession no longer files the response's Set-Cookie and didLogin saw pre-login state
- [Phase 16]: 16-05: 12-06: Every login failure arm raises a toast; only the Cloudflare arm had one, and the missing surface is why the didLogin bug presented as total silence
- [Phase 16]: 16-05: 12-06: AppError.loginCaptchaRequired is deliberately separate from .cloudflareChallengeFailed — both are Cloudflare, but only the edge challenge is clearable by the in-app surface, so conflating them would point at the wrong recovery
- [Phase 16]: 16-05: 12-06: The login response body is parsed for the forum's error box under BOTH labels it uses; reading only the first is how the Turnstile requirement went unreported through several rounds of diagnosis
- [Phase 13]: GalleryURLParser.Route carries normalized url, gid, pageIndex, commentID, and isGalleryImageURL as the call-site migration contract. — Centralizes normalization and eliminates optional round-trips and empty-string failure sentinels.
- [Phase 13]: Gallery hosts are derived from Defaults.URL anchors and matched exactly with computed www variants. — Preserves the canonical hosts while rejecting substring spoofing and accepting real-world www share links.
- [Phase 16]: 16-05: 13-02: Context.unsupportedLink(url:) stores a URLComponents-sanitized rendering under ContextKey.link.
- [Phase 16]: 16-05: 13-02: Unsupported-link diagnostics retain scheme, host, and first path component only; deeper paths become one ellipsis.
- [Phase 16]: 16-05: 13-02: AppError.unsupportedDeepLink is non-retryable and non-fatal to account-wide download batches.
- [Phase 13]: Use GalleryURLParser route.url after parsing custom-scheme links. — Preserves the former HTTPS normalization while removing the injected client.
- [Phase 13]: Keep fallback, timing, cancellation, and no-op behavior unchanged during the parser seam swap. — Failure policy and deterministic timing changes belong to later Phase 13 plans.
- [Phase 13]: Reducer tests now exercise production GalleryURLParser behavior directly. — The removed deterministic dependency no longer needs noop or custom test overrides.
- [Phase 13]: Clipboard discovery validates route support before entering the explicit-open handler, preserving silence for unsolicited URLs.
- [Phase 13]: Unsupported explicit input uses the sanitized unsupported-link context directly so raw access-bearing URLs do not enter ErrorInfo.
- [Phase 13]: ShareExtension rewrites only URLComponents.scheme and completes the request when conversion cannot produce a URL.
- [Phase 13]: SwiftUI reports sheet dismissal completion as a fact; PresentationFeature alone decides whether to re-present a pending gallery.
- [Phase 13]: Gallery fetching begins immediately while only the final presentation waits for dismissal completion.
- [Phase 13]: A later deep link clears any pending replacement and cancels the superseded fetch so the latest request wins.
- [Phase 16]: 16-05: 13-06: Toast overlay animation follows the presented AppAlertState UUID, covering presence and replacement at one scoped boundary.
- [Phase 16]: 16-05: 13-06: Gallery failure reducers replace loading toasts synchronously; only successful resolution clears before routing.
- [Phase 16]: 16-05: 13-06: The existing id-keyed auto-dismiss task remains unchanged so replacement cancellation and timer restart semantics stay intact.
- [Phase 13]: Use Synchronization.Mutex for the URLProtocol fixture directory. — Foundation URLProtocol callbacks are synchronous, so checked synchronous state is the correct concurrency boundary.
- [Phase 13]: Override clipboard reads only and preserve live save endpoints. — The seam bypasses the paste prompt without changing application write behavior.
- [Phase 13]: Attach reading_page_indicator to ControlPanel's numeric Text. — That is the actual page-index element whose existing label carries current and total pages.
- [Phase 13]: Cold UI-test delivery uses XCUIApplication.open(_:) after the Xcode 26.6 / iOS 26.5 probe proved both URL and hermetic environment delivery.
- [Phase 13]: Warm UI-test delivery uses XCUIDevice.shared.system.open exactly; runner-bundled fixtures keep the UI suite offline and credential-free.
- [Phase 13]: Cold scheme tests explicitly terminate before URL delivery; warm tests prove foreground state and never relaunch after opening.
- [Phase 13]: Reader and toast identifiers are assigned after forming explicit accessibility containers so nested destination markers remain distinct.
- [Phase 13]: Comment deep-link coverage proves detail remains beneath comments by navigating back after locating the linked comment.
- [Phase 14]: D-15: the full eleven-case Category enum ships, including imageSet and private — D-07's nine-name parenthetical was incomplete recitation, not deliberate narrowing
- [Phase 14]: D-16: per-namespace tag counts ship as exact Int values, not through CountBucket — an amendment giving D-08 a second documented exception, at the cost of a larger aggregate re-identification surface
- [Phase 14]: D-17: a random 64-character salt is stored beside the app ID in the gitignored Analytics xcconfig; the value is write-once because changing it after release permanently resets retention and DAU/MAU
- [Phase 14]: D-18: the SwiftLint custom rule rejecting the TelemetryDeck SDK import outside AnalyticsClient is approved, putting plan 14-17's conditional lint task in scope
- [Phase 14]: D-19: TagNamespaceCounts(tags:) and SearchShape(keyword:) live inside AnalyticsClient as the audited reduction boundary — an amendment to D-09 permitting exactly one String parameter on the module's public API
- [Phase 16]: 16-05: [Phase 14]: 14-03: TagNamespaceCounts stores exact [TagNamespaceKey: Int] counts per D-16; the plan frontmatter's four bucketing assertions are superseded and recorded, not silently diverged from
- [Phase 16]: 16-05: [Phase 14]: 14-03: TagNamespaceKey (known/unrecognized) is a new closed key type — TagNamespace has no unrecognized case, and widening the key to String would re-admit the scraped raw namespace D-06 forbids
- [Phase 16]: 16-05: [Phase 14]: 14-03: a namespace's count is the sum of its GalleryTag contents, not the number of GalleryTag values; a zero-content tag contributes no key so absent stays absent
- [Phase 16]: 16-05: [Phase 14]: 14-03: Category gained an analyticsName spelling rather than shipping its scraped display raw values, making the eleven-case D-15 set a compile-time commitment
- [Phase 16]: 16-05: [Phase 14]: 14-03: raw values are left implicit throughout the vocabulary (redundant_string_enum_value is on by default) and every spelling is pinned in tests instead — a rename fails a test naming the dashboard column it would orphan
- [Phase 16]: 16-05: [Phase 14]: 14-03: AnalyticsErrorCategory follows failure origin — thrown-exception for a failed operation, app-state for an account/host gate, user-input for what the user supplied or asked for
- [Phase 16]: 16-05: [Phase 14]: 14-03: the reflection leak probe lives in one shared test file (Mirror.leafRenderings) rather than duplicated across three suites, and every sentinel sweep carries a vacuity guard
- [Phase 16]: 16-05: 14-04: D-17's salt rides the same path as the app ID — TELEMETRYDECK_SALT, TelemetryDeckSalt, AppInfo.telemetryDeckSalt — extending plan entries written before the decision
- [Phase 16]: 16-05: 14-04: The salt is generated by the owner on the release machine, never by the plan — a generated value in the tree would either be committed or presume a write-once choice that is the owner's
- [Phase 16]: 16-05: 14-04: Committed-outer / optional-inner xcconfig confirmed on this Xcode — #include? of an absent file is a silent no-op, so a clean clone builds warning-free (research assumption A3)
- [Phase 16]: 16-05: 14-04: Bundle.main from an SPM module reaches the app bundle's substituted keys, proven by PlistBuddy against a built bundle rather than the source plist (research assumption A2)
- [Phase 16]: 16-05: 14-04: AppInfo's analytics accessors trim before testing emptiness, so a stray space or newline in the local override cannot present as a credential the SDK would reject at runtime
- [Phase 16]: 16-05: 14-05: AnalyticsSignal is a closed thirteen-case enum no reducer can escape; the single no-default rendering switch is the only site that mints an analytics name or key (D-09)
- [Phase 16]: 16-05: 14-05: both D-08 exact-Int exceptions render decimal — keyword length (D-07) and per-namespace tag counts (D-16); Task 2's 'one permitted exact Int' wording is superseded
- [Phase 16]: 16-05: 14-06: AnalyticsClient is the single SDK import site (D-12); its live value is gated on AppInfo.telemetryDeckAppID so a nil credential resolves the whole client to no-op (D-13), and it configures the SDK with both the app ID and the D-17 salt.
- [Phase 16]: 16-05: 14-06: D-11 default parameters re-read live shared settings per signal via @Shared/@SharedReader declared inside the SDK's defaultParameters closure, never snapshotted at init.
- [Phase 16]: 16-05: 14-07: hardened all 55 DownloadsFeatureTests TestStore sites to analyticsClient = .noop ahead of wave-6 instrumentation; client testValue = .unimplemented left intact
- [Phase 16]: 16-05: [Phase 14]: 14-08: Hardened all 28 SettingFeatureTests TestStore sites to analyticsClient = .noop (via factories where present) ahead of wave-6 SettingFeature instrumentation; testValue = .unimplemented left untouched.
- [Phase 16]: 16-05: [Phase 14]: 14-08: Behavioral probe PASS — a temporary real analyticsClient.send from LoginReducer.login kept the target green, proving per-store dependency resolution, then reverted with an empty git status for AppPackage/Sources.
- [Phase 16]: 16-05: 14-09: Hardened all 24 TestStores across AppFeatureTests/HomeFeatureTests/DetailFeatureTests/ReadingFeatureTests to analyticsClient = .noop; scoped-child stores in the app-root target included; behavioral probe green from all four modules.
- [Phase 16]: 16-05: 14-10: analytics SDK initialized once from onLaunchFinish reducer effect, never a view callback (D-14)
- [Phase 16]: 16-05: 14-10: tabOpened emits only on a genuine tab switch; error-detail drill-down and caption-only toasts emit nothing (T-14-13)
- [Phase 16]: 16-05: 14-11: Home section/misc taps emit homeSectionViewed through one exhaustive mapping (no default: arm)
- [Phase 16]: 16-05: 14-11: galleryDetailOpened emits on the Home push case only, avoiding double-count with the iPad modal (T-14-13)
- [Phase 16]: 16-05: 14-12: performed-search analytics emits from the fetch-completion case (result count known there); the fetch-request and history-keyword cases stay deliberately silent to avoid double-counting and keyword leakage
- [Phase 16]: 16-05: 14-12: quick-search word usage is a payload-free QuickSearchReducer.wordTapped action — the word is forbidden content (D-06), so the signal carries nothing about it
- [Phase 16]: 16-05: 15-01: UIBackgroundModes keeps processing with an in-plist rationale comment — no Apple source says it is unnecessary for continued-processing, and a wrong removal fails every submission with notPermitted.
- [Phase 16]: 16-05: 15-01: RESEARCH A2 settled by observation — $(PRODUCT_BUNDLE_IDENTIFIER) DOES expand inside a BGTaskSchedulerPermittedIdentifiers array entry (built plist prints app.ehpanda.continued.*); no literal fallback needed.
- [Phase 16]: 16-05: 15-01: Deletions took their orphans with them — AppDelegateReducer's file-scoped logger + OSLogExt import, and the test suite's stale @MainActor rationale comment.
- [Phase 15]: 15-02: Both older background-execution mechanisms are deleted outright; hasPendingWork survives as a mechanism-free schedulable-work predicate in DownloadClient+PendingWork.swift — D-01/D-02 make the deletion the design; deleting before rebuilding keeps every intermediate commit green
- [Phase 15]: 15-02: scheduleNextIfNeeded stays a forwarder over its core, with a comment recording that its tail is the single convergence point every queue mutation reaches — Plan 15-06 re-hangs a session reconcile there; collapsing the forwarder would delete the rationale with the call
- [Phase 15]: 15-02: Shared test fixtures that non-conforming suites must reach live at file scope, reaching protocol-extension factories through a private empty conformer — Seven suites in DownloadsFeatureTests declare no DownloadFeatureTestCase conformance, and a file-scope function has no receiver for a protocol default
- [Phase 16]: 16-05: [Phase 15]: 15-03: The continued-processing launch handler and expiration handler inherit main-actor isolation directly; no MainActor.assumeIsolated is needed (settles RESEARCH Assumption A3).
- [Phase 16]: 16-05: [Phase 15]: 15-03: The session store clears its task and continuation before any terminal call, making a second terminal transition structurally impossible rather than merely guarded.
- [Phase 16]: 16-05: 15-04: Card subtitle declares completed/total/galleries as named lld substitutions, so the generated symbol takes three labeled Int parameters and no String — no gallery identity can reach the system card
- [Phase 16]: 16-05: 15-04: DownloadCoordinator stores backgroundProcessingClient with a .noop default; the live composition root injects .live, keeping every pre-existing test construction compiling
- [Phase 16]: 16-05: 15-04: The session spy takes and clears its continuation in one critical section, so a double terminal transition is structurally impossible in tests as it is in production
- [Phase 16]: 16-05: 15-05: Session lifecycle methods are public, matching the module convention, so the lifecycle suite can drive them without @testable
- [Phase 16]: 16-05: 15-05: The pushed session total is held at or above the monotonic completed count, so a queue shrink cannot report a fraction above one
- [Phase 16]: 16-05: 15-06: the card's pushed subtitle is built from the same clamped counts the progress bar receives, so a queue shrink cannot show a full bar beside a zero-of-four caption
- [Phase 16]: 16-05: 15-06: expiration parity is asserted against a per-gallery pause baseline computed from an identical fixture, never against a hard-coded display status
- [Phase 16]: 16-05: 15-06: session progress rides the throttled manifest flush (one throttle for both the manifest write and the card), because steady progress reporting is what keeps the scheduler from expiring the task as stalled
- [Phase 16]: 16-05: The topology decision is enforced by a source-tree invariant that scans the app target, package sources, package tests, the extension and App/Info.plist for eight deleted background-execution spellings, demonstrated failing on a deliberate violation before acceptance
- [Phase 16]: 16-05: App/Info.plist is exempt only from the scheduler-scope assertion and is paid for by a paired count assertion, because the system key name contains the scheduler type name by construction
- [Phase 16]: 16-05: Every scanned token is assembled from fragments at run time so the invariant file is not a self-match and the repository grep gates can still read zero
- [Phase 16]: 16-05: ROADMAP Phase 15 amended to the shipped contract: no fallback tier in SC3, session seam plus coordinator in SC4, and the open scope question recorded as resolved rather than deleted
- [Phase 15]: 15-09: The continued session carries a per-session UUID minted with the liveness flag; every late-arriving teardown, event and post-suspension resume must present it, so a superseded session can no longer detach a live one (CR-02/WR-01).
- [Phase 15]: 15-09: The non-initial cancelQueuedWorkItem branch converges through scheduleNextIfNeeded rather than reconciling inline, so it inherits the reconcile tail like every other queue mutation (WR-04).
- [Phase 15]: 15-10: The background-processing seam returns an optional identified session handle; only that handle's id may complete the store session.
- [Phase 15]: 15-10: The coordinator records the client id only after its ownership re-check and leaves it nil while start is in flight.
- [Phase 15]: 15-10: A refused start rolls back only the requesting coordinator stamp so the next queue-mobilizing action can retry.
- [Phase 15]: 15-10: Shared continued-session fixtures live in DownloadFeatureTestHelpers to preserve the hard file-length gate and support plan 15-11.
- [Phase 15]: Record accepted starts completely before parking behind the deterministic one-shot gate. — The entered signal must expose the exact in-flight identity state without polling.
- [Phase 15]: Model client refusal as an observable call that creates no session identity or event stream. — The spy must reproduce the store contract so coordinator rollback and retry remain testable.
- [Phase 15]: 15-12: Capture title, subtitle, completed count, and total count from one coordinator snapshot before submitting the continued session.
- [Phase 15]: 15-12: Every card progress mutation presents the client session id read after the coordinator's post-suspension ownership re-check.
- [Phase 15]: 15-12: Stage stale progress after seam entry but before the identity guard so S1-to-S2 rejection is deterministic.
- [Phase 15]: 15-13: Preserve the vanished-record delete's not-found contract, but publish settled state and enter scheduling convergence before returning.
- [Phase 15]: 15-13: Keep activeTask as a documented fast path while routing every disk-backed schedulable-work decision through one actor-isolated authority.
- [Phase 15]: 15-13: Observe scheduling with an injected skipped-operation runner and await observer task values instead of polling.
- [Phase 15]: Queue-intent generation is distinct from active-task generation and advances only when a user action writes fresh queue intent.
- [Phase 15]: A superseded expiration pause converges only after its scheduling block is lifted, completing the queue-mobilizing user action that superseded it.
- [Phase 15]: Blocking runners release on cancellation by default while an explicit opt-out preserves a deterministic interleave window.
- [Phase 15]: Drive expiration through the real event handler so coverage includes session teardown before the per-gallery pause.
- [Phase 15]: Hold the scheduled runner after cancellation so retry lands after the first ownership guard and before settled pause writes.
- [Phase 15]: Keep user-initiated pause last-writer-wins behavior as the explicit boundary of the expiration-only generation guard.
- [Phase 15]: Owner selected option-b on 2026-07-29: remove the unread background-processing dependency registration while preserving direct injection and the macro-generated unimplemented client.
- [Phase 15]: A queue drain that cannot name the client session is early rather than authoritative; reconciliation remains debt owned by the current coordinator session.
- [Phase 15]: The session spy records every start attempt but refuses one while an identity is held, releasing that identity only through matching finish or expiration.
- [Phase 15]: Pause error exits converge unconditionally, including expiration-owned pauses, without starting a continued-processing session.
- [Phase 15]: Interrupted-download normalization may omit scheduling only when no active task exists and its caller deliberately requested notification-only reconciliation.
- [Phase 15]: Remove gallery titles from completion and enqueue logs; neither operational message needs content names.
- [Phase 15]: Hash-mask gallery identifiers so download events remain correlatable without disclosing gallery identity.
- [Phase 15]: Keep raw errors, localized descriptions, and rejected-response snippets private throughout DownloadClient.
- [Phase 15]: Scope the log-privacy invariant to DownloadClient after auditing two non-gallery BackgroundProcessingClient fields.
- [Phase 15]: 15-20: D-G2-01 — a gallery leaving the schedulable set retires exactly the pages it finished, added to both sides of the session fraction; one formula covers every departure path
- [Phase 15]: 15-20: The retirement ledger is maintained by a push-time membership sweep, not a hook in settleCompletedDownload, so all six departure paths are covered by construction
- [Phase 15]: 15-20: D-10 is extended (not reopened) — the pushed pair carries retired pages alongside live schedulable work; the user-visible contract is unchanged
- [Phase 15]: 15-21: no production code changed — D-G2-01's single formula already covered pause, delete and rejoin, and every new case passed on its first run
- [Phase 15]: 15-21: cases driving a real product primitive assert the last pushed update; cases asserting a whole pushed series use the deterministic queue-set seam
- [Phase 16]: 16-05: 15-22: D-G2B-01: the drain branch of reconcileContinuedSession emits exactly one progress push, after the client-session deferral and before markContinuedSessionEnded — a later position compiles and silently does nothing
- [Phase 16]: 16-05: 15-22: DEC-A left unresolved: the terminal push ships with an identifier-free drain log as the discriminator; rebasing galleryCount onto the session's whole coverage is a documented-contract change withheld from the executor
- [Phase 16]: 16-05: 15-22: DEC-B: nothing in this plan closes G-15-2B — 15-UAT.md test 2 stays a physical-device gate and SC2 stays PRESENT_BEHAVIOR_UNVERIFIED
- [Phase 16]: 16-05: 15-23: The drain-branch re-check guards drain-ness (hasPendingWork() == false), not session identity — identity provably cannot change inside the terminal push's main-actor hop, while drain-ness can.
- [Phase 16]: 16-05: 15-23: The client-seam test double must suspend wherever the live main-actor-confined value does; BackgroundProcessingClientSpy now yields on start/updateProgress/finish.
- [Phase 16]: 16-05: 15-23: One terminal-shaped progress push is accepted as a transient — the push's arguments are computed before the hop and re-checking ahead of the push cannot exist, because the push is the suspension.
- [Phase 16]: 16-05: 15-24: D-G4-01: a schedulable gallery's session-completed pages are its record's count only when the record reads incomplete or this session already observed it incomplete; otherwise zero
- [Phase 16]: 16-05: 15-24: The G-15-4 fix keys on the record and an earned trust set, not on queuedModes: mode-keying would mask mid-run progress and misses the bare re-enqueue route
- [Phase 16]: 16-05: 15-24: shouldSchedule is deliberately untouched: reordering its completeness check ahead of the work-item short-circuit would make every queued redo unschedulable
- [Phase 15]: 15-25: D-G5-01 — the working manifest never claims a page whose file is absent; reconciled inside prepareWorkingSeed, the one point every start mode's run converges on, so .repair, the .initial reuse and the repair-seed materialization are covered by one rule.
- [Phase 15]: 15-25: Record honesty alone is not observable — the run announces its post-preparation basis through prepareWorkingSeedAnnouncingProgress before any page work, because trust is admitted only inside a push's reconcile and no pre-existing push is guaranteed to run during the incomplete window (deterministically none at one missing page).
- [Phase 15]: 15-25: WR-03 folded in as the one recorded trust-machinery exception — ensureContinuedSession's post-re-check seed merges (formUnion / keep-observed) instead of overwriting, so an observation recorded inside the client-start main-actor hop survives; safe because the superseded-start rule is enforced by the preceding identity guard.
- [Phase 15]: 15-25: The plan's holdNextStart/releaseHeldStart spy artifact was not added — the spy's pre-existing armStartGate() already parks the next accepted start with the identical contract, so a second pair would be a thin wrapper CLAUDE.md forbids.
- [Phase 15]: 15-26 D-G6-01: a coordinator-made basis correction withdraws its counted portion from the monotonic floor in the same synchronous stretch that lowers the basis — the floor masks only movements the coordinator did not deliberately make.
- [Phase 15]: 15-26: the withdrawal lives inside reconcileWorkingManifestAgainstPageFiles (whoever blanks, withdraws), unclamped, with the session-start floor seed converted to max(snapshot + floor, 0) so a hop-window correction is folded in rather than overwritten.
- [Phase 15]: 15-26 WR-01: schedulableDownloads() unions activeGalleryID into its queue-scoped read (dedupe, empty-queue full read preserved); the predicates and scheduleNextIfNeededCore's own read are untouched.
- [Phase 15]: 15-26 WR-02: prepareWorkingSeed is private so the announcing wiring cannot silently revert — the demonstrated suite-green revert is now a compile error.
- [Phase 16]: 16-05: [Phase 15]: 15-27: The spy's single-session guard and its one-shot refuseNextStart arm are separate refusal causes with separate guards; only the arm's own branch consumes the arm (G-15-10)
- [Phase 16]: 16-05: [Phase 15]: 15-27: When the double itself is the subject under test, the regression drives the spy's own client endpoints; a coordinator fixture would add choreography that cannot discriminate the defect
- [Phase 16]: 16-05: All nine session-lifecycle mutators drop to internal, but only six get testing forwarders: a forwarder without a test consumer is the attack surface G-15-11 removes
- [Phase 16]: 16-05: Every private helper in DownloadContinuedSessionTests.swift was exclusive to the relocated expiration family, so none was lifted into DownloadFeatureTestHelpers.swift
- [Phase 16]: 16-05: 15-29: the basis withdrawal is keyed on the pre/post downloadIndex[gid] delta (D-G7-01), never on a named mechanism — one non-async bracket wrapping prepareWorkingSeed's whole preparation and writeInitialManifest's body
- [Phase 16]: 16-05: 15-29: an absent after-reading defaults to the before-count, so a record that vanished during a movement withdraws nothing — departures stay the retirement ledger's alone
- [Phase 16]: 16-05: 15-29: the bracket is module-internal because writeInitialManifest lives in another file; one implementation stops the rule forking between the run route and the enqueue route
- [Phase 16]: 16-05: 15-30: Enumeration failure is surfaced as an optional from existingAssetFileURLs; ~10 non-destructive probe callers keep their [] fallback through existingPageRelativePaths, now a pages-only forward to pageFileScan.
- [Phase 16]: 16-05: 15-30: The wholesale-blank refusal is blankedPageCount < manifest.completedPageCount — only claimed pages are blanked, so equality means every claimed page would go: the signature of per-file probe failure en masse, not proof of loss.
- [Phase 16]: 16-05: 15-30: An all-pages-vanished repair deliberately falls back to the pre-D-G5-01 arc (empty existingPages makes the run re-fetch; honesty catches up at flush time), accepted against letting one transient enumeration failure destroy every recorded hash.
- [Phase 16]: 16-05: 15-31: The scheduling block is a per-operation reference count ([String: Int]); schedulability tests ABSENCE of a key, never a stored zero, so releaseScheduling removes the entry at zero and the three readers cannot drift from the count.
- [Phase 16]: 16-05: 15-31: commitPause's not-found exit converged nowhere and its caller returns .settled verbatim — the plan's expected 'convergence owned one frame up on every path' was false in source, so the exit was fixed rather than documented as intended.
- [Phase 16]: 16-05: 15-31: An unmatched releaseScheduling logs at .error and leaves the dictionary untouched; decrementing anyway would consume a different live operation's hold and strand that operation's download.
- [Phase 16]: 16-05: 15-31: The mid-suspension teardown window is narrowed to each operation's own suspensions but deliberately left unstaged — closing it deterministically would need production suspension hooks the gap's suggested_fix does not ask for.
- [Phase 15]: 15-32: The IN-05 union staging premise was false in source — a complete record in the persisted queue reads .queued and is schedulable, so the queued remainder is made unschedulable by a live operation's scheduling block instead.
- [Phase 15]: 15-32: A doc-comment falsifiability claim is run, not asserted — the union was temporarily reverted and the new case observed failing at exactly its first expectation.
- [Phase 15]: 15-33: D-G13-01 — destroying a recorded content hash requires a positive PER-FILE probe determination on top of the positive directory-level one; a listed-but-unanswerable page file is never blanked.
- [Phase 15]: 15-33: The per-file probe is an exhaustively switched AssetFileProbeOutcome (usable / rejected / unprobeable) rather than a second Bool, so a probe exit nobody has enumerated yet cannot default into 'positively absent'; sanitizeAssetFileIfNeeded stays as its Bool forward for the ~10 non-destructive callers.
- [Phase 15]: 15-33: unprobedPages is added ALONGSIDE scanSucceeded, not in place of it — the directory-level and per-file signals answer different questions and the reconciliation consumes them independently.
- [Phase 15]: 15-34: D-G14-01 — a zero-page payload is refused at enqueue with .notFound before any folder or queue mutation, and a zero-page mid-run refetch throws at fetchLatestPayload so the run's existing catch settles the download as failed rather than fake-completing a 0-of-0 record.
- [Phase 15]: 15-34: The zero-page range-guard invariant was swept to its whole class (four sites), so each guard's module-wide comment is derivable in source rather than aspirational.
- [Phase 15]: 15-35 WR-01: a push landing while the client identity is nil is dropped, not replayed — only the drain branch records reconciliation debt, and the next flush or convergence push repaints. The flag is deliberately not set at the skip.
- [Phase 15]: 15-35 WR-02: one canonical wording — 'same-actor calls that do not suspend today; an await introduced inside them reopens this window and needs its own re-validation' — applied at every site claiming about the hasPendingWork/schedulableDownloads chain.
- [Phase 15]: 15-35 WR-04: lastPushedCompletedPageCount names five writers including markContinuedSessionEnded's teardown zero, labeled exhaustive by grep at HEAD.
- [Phase 15]: 15-36: writeSettledPauseRecord is KEPT with a traced reason — its writers are the queue-mobilizing entry points landing inside the unbounded wait, not the cancelled run's teardown
- [Phase 15]: 15-36: commitPause is non-throwing end to end by compiler enforcement; both pause-record helpers drop throws and the unread download parameter
- [Phase 15]: 15-36: an unmatched scheduling release is reported via reportIssue with a static identity-free message before the hash-masked log; the guard still returns without mutating
- [Phase 15]: 15-37: WR-09's dispositioned removal of the superseded-arm ensure was probed and REVERTED — it fails the pinned interleave regression because the mobilizing action's own ensure is swallowed by this pause's scheduling block; the gap's second authorized remedy (observable restatement) landed instead
- [Phase 15]: 15-37: The log-privacy invariant scans BackgroundProcessingClient under the download client's rules with a per-root known member, no allowlist entry and no exemption; extended before the log fix, it failed RED on the raw error value
- [Phase 15]: 15-37: The continued-session state is module-internal; testingContinuedSessionTask() is the suites' one route to the session task, both boundary greps empty
- [Phase 15]: 15-38: The throwing-submission producer asserts a defensive take-back, not the gap's cancels-nothing expectation, which predates 15-37's identity-before-submission reorder.
- [Phase 15]: 15-38: A test double's bounded rendezvous must precede its unbounded one, so the regression the case exists to catch fails at a deadline instead of hanging the suite.
- [Phase 16]: 16-05: [Phase 15]: 15-39: materializeRepairSeed carries the source scan's non-answers across the seed copy — setupWorkingFolder returns them and prepareWorkingSeed unions them into the destination scan, so the existing D-G13-01 refusal covers laundered pages with no new refusal mechanism.
- [Phase 16]: 16-05: [Phase 15]: 15-39: A scan-selected page the pre-copy guard skips joins the carried set rather than throwing — carrying re-fetches one page, throwing fails the whole preparation.
- [Phase 16]: 16-05: [Phase 15]: 15-39: PageFileScan's collapse licence is route-scoped, not call-scoped: a caller may collapse the pairs only if its output can never feed a destructive decision, in this folder or any other.
- [Phase 16]: 16-05: 15-40: WR-03 and WR-04 both took the comment-only remedy — the gap record's own premises did not survive re-derivation (four of seven probe callers read listing-derived paths, and the suggested comparison change contradicts the verification's own detail)
- [Phase 16]: 16-05: 15-40: Every inventory a doc still carries is pinned by DownloadSourceInventoryTests, whose scanner skips comment lines so a doc citing an inventory is not part of it
- [Phase 16]: 16-05: 15-41: WR-06 took both halves — dead disjunct deleted AND the function renamed clearCancellationLikeDownloadErrors, precision over normalize* prefix symmetry
- [Phase 16]: 16-05: 15-41: IN-03 took the test pin over a recorded derivation — makeInitialManifest + updateDownloadIndex reach captureCachedPage with a zero-page record without any new seam
- [Phase 16]: 16-05: 15-41: the basis suite split cut on helper usage — landPageFiles stays, restorePermissions travels, nothing promoted; 996 lines becomes 692 + 342
- [Phase 15]: 15-42: the mid-sweep regression stages BOTH galleries queued — a gallery outside the queue is not in the sweep's gid snapshot, gets no iteration, and can express neither the defect nor the fix
- [Phase 15]: 15-42: testingContinuedSessionTask's four-consumer roster replaced by the invariant it stood for (capture before firing the expiration), so an added case cannot falsify it
- [Phase 16]: 16-05: 15-43: the announcement gate replaces the completeness test rather than OR-ing with it; the one shape that loses its announcement (record incomplete, folder holds every claimed page) fetches nothing, so trusting it would breach D-G4-01's ceiling
- [Phase 16]: 16-05: 15-43: trust is granted at the run's own preparation, after prepareWorkingSeed's D-G7-01 bracket closes, so the granting movement withdraws nothing and later movements withdraw their counted portion
- [Phase 16]: 16-05: 15-43: the failed-enumeration companion uses 0o311 and five of six page files, since 0o000 blocks the manifest read and a fully-backed folder routes to .redownload instead of .repair
- [Phase 15]: schedulableDownloads() is the SHARED READ of three named callers, not an authority the scheduler reads; only the isSchedulableDownload predicate is shared. — The scheduler performs its own queue-scoped read, so widening or narrowing this read does not move it; the false claim had survived five rounds in two files.
- [Phase 15]: WR-02's post-launch BGTaskScheduler.register timing is answered with a device-verified note, not a code change. — A per-session UUID identifier under the bundle-scoped wildcard makes pre-launch registration structurally impossible, and 15-UAT.md test 1 passed on physical iOS 26 hardware.
- [Phase 15]: 15-45: restoredIndices drops its prefix(completedCount) bound — proven equal to the whole array from the two writers of completedCount (assigned results.count immediately upstream, incremented only downstream), not asserted.
- [Phase 15]: 15-45: validPageCount(folderURL:manifest:) deleted outright — zero callers repo-wide across App/, ShareExtension/, EhPandaUITests/, AppPackage/Sources and AppPackage/Tests.
- [Phase 15]: 15-45: isReadableAssetFile(at:) deleted rather than kept-with-a-reason — it was a bare forward to the PUBLIC sanitizeAssetFileIfNeeded(at:), so remedy (a)'s precondition is satisfied by its own callee, which all seven production call sites already use.
- [Phase 15]: 15-45: the attributes-throw fallback pin is rerouted, not dropped — testSanitizeAssetFileIfNeededDoesNotDeleteFileWhenAttributesLookupFails keeps the same ThrowingAttributesFileManager staging and both assertions on the production surface.
- [Phase 16]: 16-05: 15-46: A test double that drives a state-storing production route builds its payload through the production steps that read that state — never a literal. — The normalizer's equality guard returns the payload untouched, so normalizing alone leaves a nil selection and only looks repaired.
- [Phase 16]: 16-05: 15-46: The binding between a double and the route it models is owned by a named pin case, with the production event holding the state in place named in its doc comment.
- [Phase 15]: 15-47: The session announcement is gated on the run's own pending page list, not the working folder's shortfall against its manifest — the shortfall ignores payload.pageSelection and credits a selected-page retry that fetches nothing (G-15-27).
- [Phase 15]: 15-47: The pending list is derived exactly once per run, inside prepareWorkingSeedAnnouncingProgress, and handed to performDownload via PreparedWorkingRun — pinned by a fourth census in DownloadSourceInventoryTests so a second evaluation fails a build.
- [Phase 16]: 16-05: [Phase 15]: 15-48: The proof of real page work is owned by the RUN (provenPageWorkRunGIDs) and READ by whatever session is live; the session trust set is seeded from it at every start, never the owner of it.
- [Phase 16]: 16-05: [Phase 15]: 15-48: The run-end retirement sits in processDownload's defer — the only point all FIVE run exits pass — gated on 'no live run for the same gid at a different generation', because pause/delete/folder operations null activeTask mid-run.
- [Phase 16]: 16-05: [Phase 15]: 15-48: A guard that passes vacuously before a fix is not a pin until observed failing with the fix's load-bearing half removed; the lifetime pin's sensitivity was measured, not assumed.
- [Phase 15]: 15-49: the census suite's walk was widened to the downloads test target while every census stayed scoped to the client module, because a census counts over the files the scan returns
- [Phase 15]: 15-49: the retired single-authority claim is owned by a fragment-assembled prose assertion observed RED naming both offending paths before either doc was rewritten
- [Phase 15]: 15-49: the spy's parked progress update was DELETED rather than exposed, because both arming cases already pin the parked push after release through a stronger observation
- [Phase 15]: 15-50: The run's proof of page work carries the PAGES it still owes, not a membership; a trusted complete-reading record is credited its record minus that debt (G-15-30).
- [Phase 15]: 15-50: The decrement rides flushManifestPageProgress, not flushDownloadProgress — a background page landing reaches the manifest without passing the throttle.
- [Phase 15]: 15-50: A retiring run freezes its final credited basis into observedSchedulablePages before dropping its debt and its session trust, which makes the departure retirement ordering-insensitive.
- [Phase 15]: The identifier is recorded only where scheduling.register returned true; that single placement is the whole arm split, so a refused registration records nothing and a successful one is never re-registered.
- [Phase 15]: A refused identifier is never re-attempted — the conservative reading of the store's own recorded constraint, taken because departing from it needs device evidence this plan does not have.
- [Phase 15]: The awaiting-window loss of launch discrimination is dispositioned in writing rather than mitigated, because the SDK supplies nothing that could separate a leftover launch from a live one under one identifier.
- [Phase 15]: Both dissolved-subject cases are rebuilt by staging the stale delivery behind adoption, which reaches the surviving property without two identifiers.
- [Phase 15]: 15-52: The client-double census token is the seam's endpoint LABEL, not its type name — a type-name token misses the `Self(` spelling the offending double uses, so its blind spot would sit exactly where the violation lived.
- [Phase 15]: 15-52: The timing census has two halves that fail on different events — a property half (a double stops suspending) and a population half (a new double appears in a file no table knows) — and each was falsified separately before it was trusted.
- [Phase 15]: 15-52: The macro-synthesized unimplemented value and the module's public `live`/`noop` values are classified OUT of the timing obligation; a test census must not demand yields from generated or production code.
- [Phase 16]: 16-05: [Phase 15]: 15-53: The generation-less retirement arm returns true (superseded, retires nothing); the recorded reason is the asymmetry — one stale proof bounded by the owning run's exit, against dropping a live successor's proof (the G-15-26 zero-progress card).
- [Phase 16]: 16-05: [Phase 15]: 15-53: DownloadLogPrivacyInvariantTests.scannedFiles() supplies the self-exclusion's SHAPE and binding NAME only — it carries no doc comment, so 15-REVIEW.md:443-445's block quotation of its 'rationale' has no source referent and the G-15-33 gap record inherited a false premise.
- [Phase 16]: 16-05: [Phase 15]: 15-53: The plainly-worded statement of the retired single-authority claim stays inside the excluded file, so a repository grep no longer sums to zero; the prose assertion, not a grep, is the live guard.
- [Phase 15]: D-G2C-01: the pushed continued-session gallery count is the denominator's coverage — live schedulable galleries plus retiredSessionPages entries greater than zero — via one shared coverageGalleryCount both subtitle writers call. — The OS does not repaint a push issued immediately before setTaskCompleted, so a count that is only correct on the terminal frame is never reliably correct; making every frame truthful removes the render race instead of racing it.
- [Phase 15]: A zero-page retirement is not counted in the coverage, and the boundary is pinned from both sides on production-path drains. — A gallery that departed having finished nothing left no pages in Y, so nothing of it is represented by the denominator the count describes.
- [Phase 15]: A task's file ownership must close over every file of the suites its gate runs, because -only-testing filters by suite and this tree splits suites across files via extension. — LedgerRefusalTests and RunProofTests extend DownloadContinuedSessionLedgerTests, so a gate naming that suite runs files a sibling task owned.
- [Phase 15]: Third test-literal category: a synchronization predicate must key on a facet the basis still moves. — A waitUntil keyed on the gallery count crossing at a departure stopped observing once the coverage basis held that count constant, hanging the case to its deadline; the denominator still crosses at the same production push.
- [Phase 15]: D-G5B-01 — a missingFiles validation verdict reconciles the persisted manifest through the one D-G5-01 blanking loop (fresh scan as evidence, never the first-failure verdict), inside the sibling withdrawingCountedBasisMovement bracket; validationErrors is cleared on the durable arm because it outranks the manifest in displayStatus, and kept on every refusal.
- [Phase 16]: 16-05: D-G5C-01 (15-57): DownloadInspection.retryablePageIndices unions failed+pending pages exactly at .error with a fileOperationFailed code, and canRetryPages gates on that same basis — so the inspector's retry starts the refusal family, whose pages derive .pending, not .failed
- [Phase 16]: 16-05: D-G5D-01 (15-57): DetailReducer.downloadNeedsRepair reads record honesty (completedPageCount < pageCount) instead of == 0, so a mid-run file failure with landed pages offers the non-destructive repair; a complete-claiming .error record deliberately keeps the destructive redownload
- [Phase 15]: D-SSOT-01 — positive content-level evidence (a readable file whose fresh hash mismatches its record) licenses durable blanking, so corrupt-in-place reconciles exactly as a missing file does
- [Phase 15]: D-SSOT-02 — the all-or-nothing wholesale guard is evaluated over the COMBINED prospective blank set (positively absent union positively mismatched) BEFORE any removal or blanking
- [Phase 15]: D-SSOT-04 — the refuted file is removed under containment, converting corrupt-in-place into the positively-absent shape, so the one blanking loop stays the only blanking path
- [Phase 15]: D-SSOT-05/06 — validationErrors is an operation-level signal only, and AGENTS.md's SSOT invariant was revised to match the code
- [Phase 15]: D-SSOT-07: inspector page states derive from the manifest (recorded hash, recorded page failure); the directory listing is demoted to a rendering-resource resolver and buildInspectionPages makes no file-system call
- [Phase 15]: D-SSOT-08: at the .error/fileOperationFailed shape the retry basis is the FULL page-index set, because the signal is record-wide and manifest-derived pending is empty for the wholesale-refusal family
- [Phase 15]: D-SSOT-09: the run-owned measured session series is scoped OUT of the record-completeness property families, and the exclusion is structural — every fixture uses a noop background client, so no push is observable from the suite at all
- [Phase 15]: CR-02: incomplete-record observation is evidence about one queue-intent generation, not a durable property of a gallery identifier.
- [Phase 15]: Generation mismatch is the single invalidation mechanism for stale session observations; no retry path gains a clear.
- [Phase 15]: Both observation merges keep the greater generation, so a pre-hop snapshot cannot resurrect an observation an in-hop queue intent invalidated.
- [Phase 15]: CR-01: validation evidence gathering is non-mutating; the combined wholesale guard authorizes absences, rejections and mismatches together before any file is removed
- [Phase 15]: PageFileScan.rejectedPageRelativePaths records a refuted page file only while it SURVIVES, so every discarding caller stays byte-for-byte unchanged
- [Phase 15]: The one blanking loop gained a fourth per-file refusal line rather than the caller mislabelling a surviving refuted file as unprobed
- [Phase 16]: 16-05: CR-03: the rename source is admitted by exact normalization equality, never normalized — normalizing a source selects a different folder than the caller named
- [Phase 16]: 16-05: 15-63: lexical standardization and symlink resolution are separate containment questions; both are required and both re-run inside the lock that calls moveItem
- [Phase 15]: CR-04: retryPages filters a caller's page indices against the current record's page domain immediately after the fetch and refuses an empty result before mode resolution, update delegation and every queue or session mutation — The defect was the ORDER: the update delegation and the downstream filtering were each correct where they stood, so admission had to move ahead of both rather than either being replaced.
- [Phase 15]: 15-64: a page selection's PRESENCE is the restriction, so normalizeFetchedPayload keeps an explicitly supplied selection non-nil even when filtering empties it; only nil means unrestricted whole-gallery work — Absence and empty presence are different requests; sharing one value is what let an inadmissible two-index request schedule every page.
- [Phase 15]: 15-64: an update record still refreshes as a WHOLE with no page selection, but only once the request contains at least one admissible page — the exception is documented on the public API and regression-tested from both sides — An update re-fetches against a new page count, so a subset drawn against the old one names pages that may no longer be the same pages; the valid-page requirement is what keeps the exception from being a widening.
- [Phase 16]: 16-05: 15-65: the D-G7-01 bracket wraps the queue-intent MOVEMENT (advanceQueueIntentGeneration's own increment), not its four call sites, so every present and future queue-mobilizing entrance is enclosed by construction (CR-01)
- [Phase 16]: 16-05: 15-65: sibling composition is proved by construction — the bracket's closure is non-async and all four callers are async, so nesting is a compile error rather than an inspection result
- [Phase 16]: 16-05: 15-65: a below-floor masking defect is only observable one landing at a time; the regression's baseline is the re-queue frame, because a withdrawn deliberate movement is MEANT to lower the card
- [Phase 15]: 15-66 CR-03: discardingRejected flipped to non-mutating across all 10 family declarations; entitlement is a pairing (delete only where the same act blanks the record), leaving 4 entitled sites in one actor (the repair seed); scanCompletedFolder deleted and sanitizeLocalFilesIfNeeded renamed clearStaleDownloadErrorIfNeeded
- [Phase 16]: 16-05: DEC-B (15-67): the wholesale guard's combined basis makes an authorized removal guard-NEUTRAL, so the caller's predicate and the loop's are provably one
- [Phase 16]: 16-05: DEC-C (15-67): materializeRepairSeed's SOURCE scan stays discarding — its refusals cross a folder boundary and arrive as positive absences, so neither WR-01 nor WR-02 is reachable through it
- [Phase 16]: 16-05: DEC-E (15-67): split DownloadStore.swift and +ExecutionSupport.swift before growing their contract docs; a 1000-line ceiling reached by prose means the type or the function wants its own file
- [Phase 16]: 16-05: DEC-A (15-68): the user-folder boundary is a closure-taking function (mutatingConfinedUserFolder), so a mutation has nowhere to go but through the confined resolver
- [Phase 16]: 16-05: DEC-B (15-68): userFolderURL(name:) is deleted rather than demoted — unreachability enforced by the symbol's absence, not by an access level the same module could reach
- [Phase 16]: 16-05: DEC-C (15-68): enqueue's parent-folder create is removed as redundant (writeInitialManifest already creates it with intermediates) rather than confined, which would have made a scan-derived non-normalized folder un-enqueueable
- [Phase 16]: 16-05: DEC-D: deleteFolder keeps its existence pre-check ahead of the store so an absent folder still answers .notFound without moving scheduling state
- [Phase 16]: 16-05: DEC-E: the delete escape suite installs a foreign active task, because the staged queue intent otherwise starts a run whose failure path dequeues the gid the case asserts is untouched
- [Phase 16]: 16-05: DEC-A (15-69): only the inadmissible-selection retry exit gets a distinct error; the two absence exits keep .notFound
- [Phase 16]: 16-05: DEC-B (15-69): a fetch-time page-selection collapse throws a named error at normalizeFetchedPayload instead of returning an empty-but-present payload
- [Phase 15]: 15-70 DEC-A: the user-folder admission predicate is derived from scanDownloads' promotion rule, not from the app's own name generator; normalization stays confined to sites that MINT a name
- [Phase 15]: 15-70 DEC-D: moveDownload admits its picked destination raw — rewriting a listed name created a near-duplicate folder beside the one the user picked
- [Phase 15]: 15-71: materializeRepairSeed's source page scan takes the non-mutating default (WR-02) — the source folder is the gallery's currently indexed record and nothing on that route writes its manifest, so no act there was entitled to delete; the destination's own reconciliation records the absence, and the orphan zero-byte file is accepted as IN-03's known unswept population.
- [Phase 15]: 15-71: the destructive-read entitlement rule is now a CENSUS (testDiscardingRejectedSitesMatchTheEntitlementCensus) rather than a per-site comment — exactly two production discardingRejected: true sites remain, both covers, and the census was probed by reintroducing a third site and observing both halves fail.
- [Phase 15]: DEC-A (15-72): the shared recover-once core is `recoveredBlanking` itself, made module-internal and BRACKET-FREE; `blankingPass` lost its bracket and the validate route now supplies ONE spanning bracket around both attempts, which mirrors the seed route's already-open bracket — withdrawingCountedBasisMovement composes as SIBLINGS only, so a self-bracketing helper could not be called from prepareWorkingSeed. One span withdraws exactly what two siblings would: the credited reading does not move between the attempts and both deltas are downward, so max(d1,0)+max(d2,0) == max(d1+d2,0). It opens BELOW the removal, preserving D-G7-01's rule that no deletion happens inside a bracket.
- [Phase 15]: DEC-C (15-72): exit 3 returns a Result out of prepareWorkingSeed's bracket instead of throwing through it — The bracket reads the credited count before and after the movement; a throw unwinds past the second reading and withdraws nothing. Exit 3's compensation can SUCCEED, lowering the record from C to C-k while the monotonic floor keeps holding C — G-15-7's masking shape, reintroduced through the very recovery added to close WR-03. Pre-removal steps still throw straight through, because nothing they can fail after has moved the record.
- [Phase 15]: DEC-D (15-72): scanSucceeded STAYS sourced from the post-removal rescan (15-67's DEC-F is not reverted); WorkingSeed.removedPages is subtracted in BOTH inheritedPages branches instead — Reverting the source would re-split the seed's evidence — credit rule on the pre-removal probe, blanking rule on the post-removal one — which is exactly the defect DEC-F closed. The subtraction instead ranks a removal ABOVE a rescan in the evidence order: a page whose file this pass deleted is positively absent by this pass's own act, and no probe's health can overrule an act. The basis can still under-report toward re-fetching (D-G4-01's chosen direction) and can no longer over-report at all.
- [Phase 16]: 16-05: DEC-A (15-73): the pause failure arm reuses the retry branch's mapping verbatim (toast then reload), renamed actionFailureToast for its two families
- [Phase 16]: 16-05: DEC-B (15-73): the disposition sweep is stated ONCE per reducer as a type-level enumeration, with per-case one-line anchors, so a new outcome-carrying action with no disposition contradicts a doc
- [Phase 16]: 16-05: DEC-C (15-73): DownloadsReducer.toggleDownloadPauseDone is recorded as SILENT-AND-WEAKEST rather than deliberately silent; reporting it needs a toast surface the list does not own, so it is logged as an open item instead of given a justification it does not have
- [Phase 16]: 16-05: 15-74: the counted-basis bracket's SIBLINGS-only rule is a convention with a runtime depth-counter detector (reportIssue, never a trap), not a type-system guarantee — 15-65-SUMMARY corrected in place
- [Phase 16]: 16-05: 15-74: IN-01's one-second detector bound declined on recorded evidence (13.2s wall under contention at that exact case); ten-second default kept and the derivation written at the call site — owner ratification requested
- [Phase 15]: 15-75: DownloadClient's module-local string catalog is deleted, not emptied — all 10 keys moved to the shared Resources catalog with hand-written RLocalizable symbols — The bare key-access spelling IN-02 tracked was only possible because a module-local catalog generated module-scoped symbols. Deleting it makes a bare access a compile error (falsified: BUILD FAILED with 'inaccessible due to internal protection level'), so the split closes at the type level rather than by convention.
- [Phase 15]: 15-75: the DownloadClient key-access census is 25 sites (13 prefixed, 12 rewritten), not the plan's 19 or the review's 18 — Both prior counts matched single-line 'String(localized: .X)'. Three accesses live outside that shape: one line-broken call and two '.missingFiles(LocalizedStringResource)' producers. The plan's own acceptance regex was blind to all three, in the very file the review cited for the split.
- [Phase 16]: 16-05: DEC-A: the both-exist test gate stages two case variants rather than probing fileExists — the iOS simulator reports case-SENSITIVE lookups over a case-INSENSITIVE backing store, a third regime the plan does not describe
- [Phase 16]: 16-05: DEC-B: logs-migration regime classification is a pure total function, so the merge regime is pinned by test on a host whose volume cannot represent it
- [Phase 16]: 16-05: DEC-C: the legacy logs directory name is a frozen literal, not derived from the current constant, so a future rename cannot silently redefine the migration's source
- [Phase 16]: 16-05: DEC-D: the device regime keeps a single atomic moveItem; staging is used only where atomicity is unavailable anyway
- [Phase 16]: 16-05: DEC-E: a logs merge skips a colliding name and keeps the destination copy, because run-log names embed day+time+count so a shared name is the same run and the destination copy may be live
- [Phase 16]: 16-05: DEC-F: the plan's 'no "logs" literal' criterion was replaced — a migration must name the directory it reads FROM; exactly one private literal survives, used only as a move source
- [Phase 16]: Four zero-violation SwiftLint rules (accessibility_hardcoded_string, no_dynamic_type_size_modifier, no_fixed_system_font_size, no_geometry_reader) land now; no_minimum_scale_factor deferred to 16-12 until the owner's five removals land (D-14/D-16/D-23).
- [Phase 16]: accessibility_hardcoded_string deliberately does NOT exclude the 'string' match kind — the string literal itself is the violation (D-30).
- [Phase 16]: 16-02: 16-SWEEP.md is the round-1 state machine: all 42 inventory surfaces are matrix screens (504 pending cells), partial exclusions live in the D-11 column of the host row rather than deleting the row, which is what makes plans 16-04…16-09 add up to 78/84/90 rows per device
- [Phase 16]: 16-02: The sweep's status vocabulary is written as a brace-comma set, not a pipe-separated list, so the mechanical 'no verdict cell reads pass yet' check stays meaningful
- [Phase 16]: 16-03: BUNDLE_ID = app.ehpanda.personal is derived from the project's resolved PRODUCT_BUNDLE_IDENTIFIER on this machine, never chosen; app.ehpanda is never swept
- [Phase 16]: 16-03: IPAD_LOGIN=none — iPad rows of login-gated screens are blocked: no iPad session and surfaced by 16-10; one-row amendment if the owner logs in before 16-07
- [Phase 16]: 16-03: sim-use is the primary sweep driver; § Protocol keeps agent-device vocabulary with a ### Tooling mapping table
- [Phase 16]: D-01 amended by owner in chat: agent extracts a reflow-pattern catalogue and proposes pattern→finding mappings after the sweep; owner still hand-writes every fix; no diffs/patches
- [Phase 16]: 16-05: Detail stats-strip and tag-cloud D-13 cases reproduce; the reader page-counter case does not — the indicator vanishes rather than wrapping (finding #22)
- [Phase 16]: 16-05: Findings #11 and #23 stay separate: two download-delete confirmations fail in different containers (Downloads popover in portrait vs Detail alert in landscape) for different reasons
- [Phase 16]: 16-05: The D-15 collision did not materialise — the Detail header's 0.72 shrink does not visibly engage at .large for a seven-character category, and the badge never truncates at any sampled size
- [Phase 16]: 16-06: Preserve the logged-in simulator and record native Login as blocked instead of forcing logout.
- [Phase 16]: 16-06: D-13 observations move from matrix pending to open once iPhone evidence is recorded; owner disposition remains for closeout.
- [Phase 16]: 16-06: Leave the download progress-spinner D-04 site pending until a legitimate active-transfer state is available.
- [Phase 16]: Watched, Favorites, and FolderManager remain blocked because IPAD_LOGIN=none; no credential seam was used.
- [Phase 16]: Shared iPhone/iPad defects retain Findings #1, #3, #4, #5, #6, and #10; the iPad-only badge/timestamp collision is Finding #32.
- [Phase 16]: The sweep-created eight-page download remains preserved in its Default folder under the user-owned-download invariant.
- [Phase 16]: 16-08: Honor IPAD_LOGIN=none as a hard reachability boundary; no credentials and no inferred iPad modal or regular-width verdicts.
- [Phase 16]: 16-08: Record the Reading Setting sheet as blocked because its Group B entry point is the unavailable live Reading control panel.
- [Phase 16]: 16-09: Honor IPAD_LOGIN=none as a hard reachability boundary for EhSetting; no credentials and no inferred iPad verdict.
- [Phase 16]: 16-09: Block the unseen 20-point download-spinner D-04 site because no active transfer existed and user-owned downloads must not be altered solely for evidence.
- [Phase 16]: 16-09: Preserve the empty Quick Search state; an unsaved editor was sufficient to judge the iPad layout without persisted test data.
- [Phase 16]: D-01 amendment 2 (owner, chat): executor agents implement round-1 reflow fixes in root-cause batches A-F + standalones; owner reviews before/after comparison images per batch; 16-11 protocol unchanged with 'owner batch' = 'fix batch'
- [Phase 16]: Owner reflow quality bar: HStack→VStack fallbacks need deliberate vertical spacing + horizontal padding, not just fitting; A–E get a polish pass after round-I review
- [Phase 16]: Round-I review directions (owner, chat, 2026-09-03): hero card ≤ 50 % of container height, cover+title stay horizontal, only rating drops, title truncates inside the budget; Archives footer scrolls with content when short; Torrents counters wrap, never ellipsise; wrapped titles/keywords leading-aligned; list-row badge radius and cover scale with the text (no fixed points); Detail cover stacks above title at AX, namespace chip above its children; log chip on its own line when the row is short; batch-2 composites pair identical page states only
- [Phase 16]: Round-II review directions (owner, chat, 2026-09-03): thumbnail grid floor = 2 columns; Filters category cell radius scales with text; Filters evidence must show the whole sheet; reader upper panel one line with an owner-authorised Dynamic Type cap (lint exception at that site), lower-panel page numbers one line; Detail action buttons grow with their symbols; Detail stats strip keeps its horizontal ScrollView, a column ≤ 90 % width
- [Phase 16]: Thumbnail cell title = 5 lines at every size (owner, chat, 2026-09-03) — supersedes D-15 for that property (default size goes 3→5) because the designed cap never met a half-width column at an accessibility size; a repaired design, not a D-04 exemption; the tail is reached by opening the gallery
- [Phase 16]: Detail title = 3 lines at every size until expanded (owner, chat, 2026-09-03) — round-I's uncapped-above-.large policy withdrawn; the cap's remedy is in place (title is its own expand button), default-size parity untouched
- [Phase 16]: A sheet-presented screen uses a plain large title, never .inlineLarge (owner, chat, 2026-09-03) — SettingView is the only such site and the only one changed; the four tab roots keep .inlineLarge; applied via navigationTitleDisplayMode so the AX-size inline fallback (finding #7) still holds
- [Phase 16]: List gallery cell keeps cover+title on one line when the row is wide (owner, chat, 2026-09-04) — the AX-size cover-above-text stack is gated on measured row width (<550pt), so landscape phones and iPad (both orientations) stay side-by-side; portrait phones still stack
- [Phase 16]: Round 1 closed on owner ROUND1-CLEAR (2026-09-11T08:04Z); D13-4 and #28 fixed on recorded evidence; matrix labelled historical, targeted rechecks sampled
- [Phase 16]: Round 1 signed off: owner approved 2026-09-11T08:35Z covering HEAD 45f1496f, recorded as text in 16-SWEEP.md § Owner sign-off; closes 10-UAT.md test 7 (D-03), ROADMAP Phase 16 criterion 5 and A11Y-01; round 2 unblocked (D-23)
- [Phase 16]: no_minimum_scale_factor lands at error severity only with the tree at 0 sites (zero-then-ban); all five Dynamic Type lint rules live
- [Phase 16]: 16-14: better-of contrast rule exposed on a Double (contrastingForeground(forRelativeLuminance:)); Color.Resolved is Float-backed so the 0.1791 tie is pinned at the Double level (orchestrator option A)
- [Phase 16]: 16-14: category backgrounds pinned by SHA-256 in two groups — standard-44 f940492a…5363 (never re-pinned) and contrast-high-40 e81b0604…0937 (re-pin only under D-27)
- [Phase 16]: 16-15: CategoryCell excluded-state text is chosen against the linear composite over secondarySystemGroupedBackground (elevated card, verified from pixels); one excludedOpacity constant feeds wash and composite; no catalog key under CATEGORYCELL=A
- [Phase 16]: 16-15: HC=A applied — 19 contrast:high entries rewritten values-only; HC-40 pin re-derived to 84accf72…9407, standard-44 pin f940492a…5363 byte-identical; 0/40 HC variants below standard
- [Phase 16]: 16-16: comment cells are combined AX elements carrying the vote as a conditional accessibilityValue; per-link Open link actions via the accessibilityActions builder; Torrents flowed glyphs hidden (not combined) because checkmark.circle reads as 'Selected'; Hath banner is a Button with a parity ButtonStyle
- [Phase 16]: 16-16: sim-use describe-ui --point is the instrument for VoiceOver label/value/trait/custom-action evidence; the agent-device node dump lists AX-hidden nodes and Menu label nodes, so it cannot prove hidden-ness
- [Phase 16]: 16-17: Setting root rows are Buttons with SettingRowStyle drawing the pressed background from isPressed (plan's first option; .isButton fallback not needed)
- [Phase 16]: 16-17: cookie validity is an accessibilityValue on the key Text (glyph hidden, TextField kept separate) — combining a row over a TextField would remove its editing role, a value on the field would replace its text
- [Phase 16]: 16-17: custom on/off cells (ExcludeToggle, Laboratory cell) use accessibilityRepresentation { Toggle(isOn:) } with the visible/positional title; App Icon rows are plain Buttons with .isSelected and a hidden checkmark
- [Phase 16]: 16-18: reader Next/Previous page named actions are direction-agnostic +1/-1 into jump(toPagerIndex:) (the data source stays forward; RTL flips only the paging axis); the assistive zoom maps to the direction-guarded double-tap toggle, not stepped magnify calls
- [Phase 16]: 16-18: a slider's accessibilityValue string is read from agent-device snapshot -i --json (sim-use reports the numeric AXValue); .accessibilityAction(named:) on a container propagates to every descendant element
- [Phase 16]: 16-19: swipe actions are not mirrored as named accessibility actions — SwiftUI exposes .swipeActions as custom actions and does not de-duplicate (measured duplicates on 67377A20…); only context-menu-only items (Downloads row Detail, Detail tag chips) are mirrored via accessibilityActions { <menu builder> }
- [Phase 16]: 16-19: RatingView value uses a named %#@rating@ substitution with formatSpecifier .1f (generated Float parameter, locale-aware); whole ratings read 5.0 out of 5 — owner may prefer the positional formatted() fallback
- [Phase 16]: 16-20: Reduce Motion gates read the environment at the animating view and substitute nil / a non-repeating .default / an opacity-only path / .symbolEffect(.pulse); crossfades and numericText stay ungated (D-29)
- [Phase 16]: 16-20: the reader control panel has a single lower offset (the top bar is the native ReadingToolbar); under Reduce Motion the hidden offset collapses to 0 so the existing .visible(showsPanel) fade carries the transition alone
- [Phase 16]: 16-20: Reduce Motion on the simulator is toggled through the real Settings switch (knob at the row's trailing edge) and read back from com.apple.Accessibility ReduceMotionEnabled; agent-device snapshots wedge on the reader and Settings, so heavy screens are driven with sim-use and simctl
- [Phase 16]: 16-21: Home popularLoadingState animation gated (card insertion pushes sections down; crossfades kept); FolderManager editingField gated with folders; Quick Search listEditMode gated
- [Phase 16]: 16-21: ReduceMotionGatingSourceTests pins D-29 as five two-directional equalities (reads 17, ternaries 22, withAnimation 2, mentions 52, numericText 11 none gated); RepositoryWalk shared in AppToolsTests
- [Phase 16]: 16-22: six distinct level shapes for the Activity Logs glyph (ant / info.circle.fill / bell.fill / exclamationmark.triangle.fill / xmark.octagon.fill / questionmark.circle.fill) via a private view-side OSLogEntryLog.Level.symbol in SettingFeature — AppModels gains no SFSafeSymbols dependency
- [Phase 16]: 16-22: Laboratory cell carries a checkmark.circle.fill / circle state glyph leading the title, accessibilityHidden because the Toggle representation carries the state; cell height unchanged (358 × 71 pt)
- [Phase 16]: 16-22: the .error glyph colour (.orange, 2.31:1 on white in light) is handed to 16-23 as D-28 row log-glyph-error; AppModels untouched
- [Phase 16]: 16-22: absent log levels (debug, info, fault, undefined) measured source-derived from UIKit-resolved iOS 26 colours validated against the rendered gray / orange / indigo / red; labelled per row
- [Phase 16]: 16-23: STARS=B lands as the RatingStar colorset (light #A38100 stands — the Home card re-measured 3.0102, no escalation); CommentLink colorset (light #54832A) + underline at all three link-run sites; Color.mix(with: .black, by:) factors Pages 0.3 / Move 0.35 / Update 0.3 / error glyph 0.15 / NewDawn 0.25 / warning yellow 0.3 chosen from SwiftUI's own mix output and confirmed byte-exact on the simulator
- [Phase 16]: 16-24: audit runs one call per stable type (.hitRegion, .sufficientElementDescription, .trait); .contrast/.dynamicType/.textClipped/.elementDetection removed by owner (2026-09-14)
- [Phase 16]: 16-24: allow-lists are ContentUnavailableView.symbol (system-owned) and E-1.hidden-content (E-1=approve, 2026-09-13); E-2..E-9 and O-2 retired
- [Phase 16]: 16-24: gate runtimes iPhone 17 iOS 26.5 + iPad (A16) iPadOS 26.5 (owner 2026-09-15); iPadOS 27 beta excluded, its Gallery Detail stall deferred
- [Phase 18]: 18-01: DIST-18-01 stays Pending in REQUIREMENTS.md after MKSellsDigitalGoods landed; its marketplace build flavor is Phase 20 work. IN-02/IN-03 are closed (52d0624ad, 53b0bb7b1) and have no REQUIREMENTS.md entry. — A shared requirement reads Complete only when every phase that owns a part has finished it.
- [Phase 18]: 18-02: the deferred launch (liveness observation, loadUserSettings, the withheld scene-phase report) runs once, after both the age confirmation and the launch's cookie maintenance (new internal action launchPreparationFinished). Only a phase withheld while locked is replayed; a link queued while locked routes once the settings load. The hosted visual-test preset lives in configureVisualTestHost, because the prepared dependencies and the store each get their own in-memory suite. — The settings load must never precede the cookie maintenance, and an unlocked launch must keep its old order with no extra download-client call. AGE-18-01 and CONSENT-18-01 stay Pending: 18-03, 18-06 and 18-09 share them.
- [Phase 18]: 18-04: the comment report URL is rebuilt as https://<host>/g/<gid>/<token>/?report=select only for an exact GalleryHost host and a gallery path (nil otherwise); the bundled filter list is stored in natural form and normalised on load, every language group applies to every comment; block helpers are labelled author: and ignore empty names; sessionCookies(for:) reuses the cookiesForURL seam and drops expired cookies. UGC-18-01 stays Pending: 18-05, 18-10, 18-11 and later plans share it. — Pure, tested moderation core for the reducers and UI (18-05, 18-10, 18-11) to build on; T-18-09 and T-18-11 are enforced at the lowest layer.
- [Phase 18]: 18-06: the 38 approved Phase 18 keys are in the Resources, Resources Constant and DetailFeature catalogs verbatim in six languages, with RLocalizable/RConstant forwarders; 18-copy-check.py derives the expected values and the 48 retired texts from the copy files (Revision 6, 5, 2 > first table > first-launch file) and matches the retired level name only as a consent.* value. shareAnalyticsData/shareAnalyticsDataFooter stay in SettingFeature's catalog for 18-10. AGE-18-01, CONSENT-18-01 and UGC-18-01 stay Pending: later plans share them. — One script is the gate for copy drift (T-18-14), re-run in 18-12; nothing in a catalog is retyped by hand.
- [Phase 18]: 18-03: AnalyticsClient.start is now apply(level). No level does nothing; Minimal sends only the own InstallSignalSender's App.installed request (seven fields, payload App.installSource only, settled once per install) and never initialises the SDK, terminating it if running; Basic and Full initialise it once. send reads the stored level live; minimumLevel puts the 10 screen, feature and error signals at Basic and the 3 reading and download signals at Full; the five App.* parameters ride at Full only. TelemetryDeck is imported only by TelemetrySDK.swift and MarketplaceKit only by InstallSourceClient.swift. AppReducer applies the stored level in the deferred launch and the chosen level on levelChosen once that has run. CONSENT-18-01 stays Pending: 18-09 and 18-10 share it. Phase 20 carries OI-4 (newInstallDetected vs App.installed) and ANALYTICS-02 (reuse InstallSourceClient, verify on the marketplace build and a device, add the source to Basic/Full). — Minimal's description promises only an install signal, so the SDK's device payload must never leave under it (D-06b, D-06c, D-06f).
- [Phase 18]: 18-05: one CommentModerationFeature child, scoped as `moderation` into CommentsReducer and DetailReducer, owns the posting warning, Report, Block, Unblock and Show/Hide. postTapped checks CommentFilter before anything is sent; the reducer (not the view) closes the editor after .postComment, and Edit keeps the text and refocuses (P-8). Report asks with the site and author, then presents Destination.reportPage(?report=select); a gallery with no report target gets no alert (owner to confirm). Block adds the author once and re-collapses their revealed comments; Unblock is immediate; revealedCommentIDs is per screen and never stored. Own comments (editable or the signed-in name) get neither action; no moderation action sends a signal. Alerts use AppAlertState (one mechanism per screen). UGC-18-01 stays Pending: 18-10, 18-11 and Phase 20 share it. — The views (18-11) only send these actions and read this state.
- [Phase 18]: 18-08: five DEBUG-only launch keys, read only for stubbed launches: EHPANDA_UITEST_FIRST_LAUNCH=analytics (age answered, level cleared), EHPANDA_UITEST_BLOCKED_AUTHORS (JSON array; absent or malformed is empty) and EHPANDA_UITEST_DISPLAY_NAME (absent is none), both reset at every stubbed launch that is not the visual host, EHPANDA_UITEST_REQUEST_LOG (one `METHOD host path` line per stubbed request) and EHPANDA_UITEST_DROP_INITIAL_IDLE (sets ReaderUITestOptions, the default of 18-07's seam; ReadingFeature reads no key). LocalizedLaunch uses launch arguments only. ReaderRebuildUITests guards G1 (reload then turn, with and without the first idle report; direction change after auto-play, restarted because a sheet stops it) and G2 (LTR/RTL/LTR). — Later UI plans (18-09 to 18-11) isolate storage through these keys, never test order; 18-12 re-checks the keys stay out of Release.
- [Phase 18]: 18-09: RootView renders FirstLaunchGateView (age wall, then analytics choice) instead of TabBarView until both answers exist, so nothing of the app renders and no request is made before the age wall's Continue; links opened at the gate are queued (DD-07). Continue is pinned in a .safeAreaBar at every text size (D-17b, owner decision, designer); at AX sizes the age-wall footnote is the last scroll item. The titles carry a widow guard (lead decision): the last two words are joined with U+00A0 when the pair fits the measured width in bold .title1, otherwise left as is; catalog strings unchanged. 48-row title table: 46 pass, 2 phone-AX5 rows (en analytics "shares", de age wall "Erwachsene") accepted by the owner. AGE-18-01 and CONSENT-18-01 stay Pending: 18-10 and 18-12 share them. — Later UI plans reuse FirstLaunchPage/FirstLaunchTitle patterns; 18-12 reruns both first-launch UI suites and carries the two accepted rows.
- [Phase 18]: 18-10: General → Analytics is a menu Picker over Minimal, Basic and Full (no Recommended label) with the selected level's approved description as its footer and a Privacy Policy row; shareAnalyticsDataFooter is gone. A pick sends analyticsLevelPicked, and GeneralSettingReducer stores the level and calls analyticsClient.apply once (picking the current level does nothing), so lowering to Minimal stops the SDK at once (DD-09a). Account has a Blocked Users row (count, signed in or out) pushing SettingPath.blockedUsers; the list is in localizedStandardCompare order, unblocks by full swipe or context menu with no confirmation, and switches in place to the C-12 empty state. TitleWidowGuard moved to AppComponents (with ResolvedAppLanguage) and guards the empty-state title in bold .title3. 24-row title table: 22 pass, 2 phone-AX5 rows (en "anyone.", de "blockiert.") accepted by the lead under the same principle as an owner decision. CONSENT-18-01 and UGC-18-01 stay Pending: 18-11, 18-12 and Phase 20 share them. — 18-11 can reuse TitleWidowGuard from AppComponents; 18-12 reruns SettingsModerationUITests and BlockedUsersTitleLayoutUITests and carries the two accepted rows.
- [Phase 18]: 18-11: comment moderation UI on 18-05's reducers. Report opens ReportPageSheet, a SessionWebView (AppComponents) on WKWebsiteDataStore.nonPersistent() seeded, before load, with sessionCookies(for:) for the report host only; nothing is written back, and stubbed launches never load. CommentModerationMenu is one item table (Report, Block / Unblock, Hide on a revealed card) for the list's AX-hidden `…` Menu, the cell and strip-card context menus and their accessibilityActions, which are declared reversed because SwiftUI hands them over last first. BlockedCommentRow (C-6/C-7) and BlockedCommentCard (C-8) take no author. The strip lost .drawingGroup() and takes a scoped StoreOf<CommentModerationFeature> (a state copy went stale on Show/Hide). PostCommentView sends postTapped and the views no longer dismiss the editor (P-8). The parser now trims the author (the site's trailing &nbsp; broke every name match). CommentModerationUITests 7/7 on phone and pad; mockups 05 to 11 match on both; the list `…` renders in the tint, not .secondary (left for the lead). UGC-18-01 stays Pending: 18-12 and Phase 20 share it. — 18-12 reruns CommentModerationUITests on both devices.
- [Phase 18]: 18-12 (owner decision): comment blocking matches the poster's E-Hentai member ID, read from the `forums.e-hentai.org/index.php?showuser=<digits>` link on the author line (GalleryComment.authorMemberID), never the display name. The list is [BlockedCommentUser] (member ID + name last seen) under the new key blockedCommentUsers; blockedCommentAuthors is dropped without migration (it never shipped in a release tag). A comment without a member ID gets no Block and never collapses; Report stays. A blocked ID seen under a new name stays blocked and its stored name is refreshed by the Detail fetch. CommentModerationMenu takes CommentBlockStatus (.blocked, .notBlocked, .noMemberID). The decode is strict, so a malformed list resets to []. EHPANDA_UITEST_BLOCKED_AUTHORS became EHPANDA_UITEST_BLOCKED_USERS (JSON array of {memberID, name}). The 18-12 gate passed on c46b381f0 (FeatureTests and UITests on phone and pad, lint 0, copy checks, Release scan PASS, no network before Continue). AGE-18-01, CONSENT-18-01 and UGC-18-01 stay Pending until the owner's report-page check. — Phase 19/20 screenshots and fixtures use member IDs for blocked comments.
- [Phase 18.1]: 18.1-01: the report POST is sent once (attempts: 1) to the gallery's ?report=<type> URL, never the page's form action; a reply is sent only when it is not a site error page and no longer shows #reportform. The form GET keeps the default retries. — Research F-1 and DD-02/DD-03: a retried POST can file duplicate reports, a page's action could point elsewhere, and an error page has no #reportform.
- [Phase 18.1]: 18.1-02: 22 report.* keys ship in DetailFeature's catalog in six languages, verbatim from 18.1-COPY-REPORT-FORM.md; report.reason.choose does not ship (lead: C-13 has no picker). 18.1-copy-check.py fails on a missing, reworded, empty or unapproved report.* key and on any of the six gallery-only keys or report.reason.choose. — 18.1-04 uses the generated symbols and retires comment.report.confirm_title/_body.
- [Phase 18.1]: 18.1-03: Report on a foreign comment sends CommentModerationFeature.delegate(.openReportForm(ReportFormFeature.State)) and Comments/Detail present destination .reportForm; the confirm alert is gone. ReportFormFeature.State has a failable init (nil without a report target); phases loading/ready/sending/sent/unavailable, a failed send returns to ready with Retry / Open Report Page / Cancel; canSend needs a reason, a trimmed non-empty email and Details beyond the prefill; DD-05 email check on Send; isDismissLocked while sending or edited (not once sent); the email lives only in state. — 18.1-04 renders the form, presents .reportForm in both views, removes reportPage(URL) and the retired confirm keys, and updates CommentModerationUITests (its report case expects the old alert until then).
- [Phase 18.1]: 18.1-04: ReportFormView renders every C-13 state in a NavigationStack sheet with only the leading Close, the inline "Report on {site}" title and a pinned .safeAreaBar .glassProminent button with no background (soft scroll edge top and bottom). Comments and Detail present .reportForm, and presenting sends the form's .task from the reducer. The failed alert is built in the view so Retry is the default, in the reducer's Retry / Open Report Page / Cancel order. Open Report Page presents ReportPageSheet over the kept form. reportPage(URL) and comment.report.confirm_title/_body are gone, and 18-copy-check.py lists the two keys as retired. EHPANDA_UITEST_REPORT_SCENARIO (ready, slowLoad 6 s, holdSend 10 s, failSend, unavailable) is DEBUG and stubbed-launch only. ReportFormUITests has one test per state (frames 25–31, 33, 34) and passes on both devices. — 18.1-05 runs the gate (whole UITests plan on both devices, Release scan for EHPANDA_), then the Proxyman live check. Open: at AX5 a comment link's scrollTo sometimes stops short of the comment (Phase 18 code; the tests now scroll to it).
- [Phase 18.1]: 18.1-05: the gate is green at 717032666 after two fixes to 18.1-04 test code (the report stubs' held answer without nonisolated(unsafe); ReportFormView in the Reduce Motion inventory). The live check runs behind a local mitmdump (owner decision; tool change, the developer's technical call, because Proxyman connects upstream on each HTTPS CONNECT and the owner declined handshake-only connections): connection_strategy=lazy, upstream_cert=false, every flow answered in the request hook (three saved GET pages, a local 403 for the rest), upstream connections refused, sockets of mitmdump and the app sampled; the Mac's Wi-Fi proxy is on only for each app run. Send made exactly one POST to /g/4308676/<token>/?report=other with report_type=other, r_email, r_details and sendreport, answered locally; 693 flows, 0 upstream attempts, 0 non-loopback sockets. — The pattern for any later check that must touch the real site without sending anything; mitmproxy 12.3.1 stays installed on the Mac.
- [Phase 20]: 20-01: the channel stamp is the build setting EHPANDA_DISTRIBUTION_CHANNEL, `source` in Flavor.xcconfig and `altstorePAL` only in Marketplace.xcconfig; Beta.xcconfig keeps no stamp line. The privacy manifest declares UserDefaults CA92.1 and FileTimestamp C617.1 and three data types (ProductInteraction, DeviceID, OtherDiagnosticData; unlinked, untracked, Analytics); test_privacy_manifest.py fails on any undeclared required-reason use in the shipped sources. — The PAL build is signed before upload, so it cannot be stamped afterwards (D-12 amended); App Store Connect requires the declarations (D-18).
- [Phase 20]: 20-02: deploy.yml's build-number check reads main's three Classic-side sources and not AltStorePAL.json; build 159 = main's highest (158) + 1. bump-version.sh treats a configuration with TEST_HOST or TEST_TARGET_NAME as a test one (the old app.ehpanda.tests bundle ID matches no target). — Research §3, pitfall 4; REL-18-01.
- [Phase 20]: 20-03: the PAL entry is the filter's Classic entry with `assetURLs` after `downloadURL` and no `sha256`. The filter reads `sha256` through `$ARGS.named` (required without `assetURLs`) and drops `application-identifier` and the team identifier from a given `entitlements` list. The PAL source's public address is https://ehpanda.app/AltStorePAL.json (owner decision); it is not written into the JSON. — Research §4; DIST-18-02.
- [Phase 20]: 20-04 (names since renamed, see the 20-04 status entry): deploy-pal.yml is workflow_dispatch only; the submit job runs in environment pal-notarization with contents: read. asc.py allows only builds/preReleaseVersions/appStoreVersions/reviewSubmissions(Items)/ADP-read paths plus GET /v1/apps/{id}/appStoreVersions (no top-level version list in OpenAPI 4.6); POST /v1/alternativeDistributionPackages is refused. Secrets: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8, DIST_CERT_P12, DIST_CERT_PASSWORD, PROFILE_APP, PROFILE_SHARE_EXTENSION, TEAM_ID; variables PAL_MARKETPLACE_ID (also the --app ID), ASC_KEY_ROLE. — Research §5, §6; D-07, D-21, D-26.
- [Phase 20]: 20-05: the publish job (`inputs.mode == 'publish'`, environment pal-notarization, contents: write) reads the ADP ID, has AltStore process it, fetches it and runs pal_publish.py publish; dry_run defaults to true. ADP files map by name (manifest.json → manifest, signature, <uuid>.ipa → <uuid>); any other file, a duplicate name, a symlink or an escaping zip entry fails. Assets are never replaced (same bytes are reused, other bytes fail); a build older than the source's newest entry is refused. — Research §4, §5; D-07, D-19.
- [Phase 20]: 20-12: the 3.0 analytics vocabulary is signed off (OQ-E): FirstLaunch.completed, Analytics.levelChanged, Moderation.reportOutcome (outcome only, no reason), Moderation.posterBlocked, Moderation.posterUnblocked, Moderation.blockedCommentShown, Moderation.postingWarningAnswered, all at Basic; App.distributionChannel is a default parameter at Basic and Full; App.installed is the install count (OI-4 A); SC8 reads "nothing is sent before a level is chosen". — product lead decision; owner decision; Research §10.
- [Phase 19]: 19-01: iPadOS 27 refuses in-process orientation changes (UISceneErrorDomain 101), so an iPad matrix process captures the one orientation its device was turned to before launch (EHPANDA_SNAPSHOT_ORIENTATIONS); iPhone turns in process. iPad units double to 36, shard units become 54. The block confirmation is reached through the row's own accessibility action, which needs the app accessibility runtime on; iPad pins need Full Screen Apps. — Research section 3 leaves the rotation mechanism to the developer; XCUIDevice is not authorized in an app-hosted test.
- [Phase 19]: 19-30: dialogs are opened by steps after growth; cannot-cover:popover is a classification; the posting warning keeps its keyboard still: stage

### Phase 16 transition decisions (2026-09-23)

- Owner round-2 sign-off `76ed6c3846` and goal verification passed; A11Y-01/A11Y-02 are complete under the explicit best-effort scope.
- Native iOS 27 title/search policy and reader index logic remain; W-38 is accepted on the mock VoiceOver 1-to-41 recording.
- Preserve accepted/deferred/unmeasured limits and historical evidence-retention warnings in `phases/16-dynamic-type-accessibility/16-VERIFICATION.md` and `16-CLOSEOUT-NOTES.md`.

### Phase 17 transition decisions (2026-11-05)

- Phase 17 closes at its reduced scope (owner decision). The moved work (CAP-17-02, CAP-17-03, CAP-17-05 and the moved parts of CAP-17-01/04/06) is recorded as moved to Phase 18, never as satisfied.
- CAP-17-04 is met by the current website image set: the 2026-11-04 recapture, 118 files serving the 192 coordinates (owner decision). The iPad axis and the 384 export are moved to Phase 18.
- The size-class layout migration landed before snapshot coverage existed. It is accepted on reducer tests, one simulator pass and the idiom census, and the owner kept all five remaining idiom reads.
- Known limit accepted: at `a9b6e1185` the reader page-sync stress ran ×5 on phone and iPad (owner decision). The reader page-tracking rework and committed G1/G2 UI tests are Phase 18 Step 4b.
- Review: WR-01 and IN-01 are fixed, WR-02 is not a gap (owner decision), and IN-02/IN-03 are deferred to Phase 18 Step 7. Full log: PROJECT.md Key Decisions.

### Pending Todos

[From .planning/todos/pending/ — ideas captured during sessions]

None yet.

### Blockers/Concerns

[Issues that affect future work]

- Closed 2026-11-22 (from Phase 8 UAT): the dead legacy haptic code (`isLegacyTapticEngine`, `generateLegacyFeedback`) was already removed with all of its call sites in `222530629` (2026-07-14); a search of `App`, `AppPackage`, `ShareExtension` and `EhPandaUITests` finds neither name.
- Closed 2026-11-22 (from Phase 11 UAT, G-11-7; owner decision: fix now): the `lastAutoFetchCount` latch itself was already gone (`24017c18b`, 2026-10-15); both layouts now fetch when the last gallery becomes visible. What was left was the same failure one level down: list requests rebuilt their cursor from the last gallery on screen, so a page of galleries already listed changed nothing, no scroll could ask again, and asking again fetched the same page. Now `PageNumber.nextCursor` holds the site's own `next` value (Favorites' whole `gid-timestamp`), every fetch-more request sends it, and the six list reducers share one rule: a page that adds nothing fetches on at once only when `PageNumber.advances(from:)` (the site's paging moved and has more), so a repeating cursor cannot loop. Fixed on the way: an empty first page dropped its cursor, so its chained fetch did nothing; and Toplists, a numbered pager, never went past page 1 because `hasNextPage()` read only the cursor pager's flag (since 2022). Tests: `GalleryPagingTests`, `PaginationContinuationTests`, `GridPaginationTests`, three parser cases, and `GalleryLayoutUITests` `testListLoadsPastARepeatedPage`/`testGridLoadsPastARepeatedPage`, which drive a stubbed repeated Favorites page through both `listDisplayMode` values (old code would stop there: its rebuilt cursor gets a 404 from the stub). FeatureTests for eight targets and 12 layout and Library UI tests pass. Not done: no device check against the live site.
- Standing verification item (from Phase 11 UAT, G-11-7): every future UAT touching gallery list pagination must exercise BOTH `Setting.listDisplayMode` values, `detail` and `thumbnail`. The two modes render through structurally different layouts with different fetch-more triggers, and `detail` being the default masked the thumbnail path historically and masked this regression in reverse. Testing one mode proves nothing about the other.
- Carry-forward (Phase 12 UAT, 12-06): the forum gates its login form behind Cloudflare Turnstile, which contributes a `cf-turnstile-response` field a credential POST cannot produce. While the gate is active, native username/password login cannot complete whatever the password. It is detected, named (`AppError.loginCaptchaRequired`), localized in all six locales, and routed to the web-login fallback. C1 was owner-verified PASS on the live host BEFORE the gate appeared, so Phase 12's goal was met — but C1 is not currently reproducible while the gate is active. Making native login survive an active Turnstile gate needs the form rendered in a web view to obtain a token; that is new scope for a future phase.
- Closed 2026-11-22 (housekeeping, 12-06): `.planning/research/.cache/` is already gitignored and untracked. `ce9352794` (2026-07-23) removed it from the index and added the `.gitignore` entry; `git ls-files .planning/research/.cache` lists nothing. The three files from 056fdf4011 stay in published history only.
- Closed 2026-11-22 (12-06, owner decision: remove): both `diag(12-06)` commits are reverted in effect. `cc69da076`'s response-shape log line and the `credentialHeader=` field of the login classification log are gone, and so is `84ec7be5f`'s DEBUG-only dump: `dumpLoginExchange`, which wrote `login-response-dump.txt` to the Documents folder that the Files app shows, the `redactedCredentialHeader` helper and its `CredentialHeaderRedactionTests` suite. The login path keeps its classification log and the credential check from later phases. `NetworkingFeatureTests` and `SettingFeatureTests`: 258 passed, 0 failed, no warnings; strict SwiftLint clean.
- Closed 2026-11-22: `DownloadContinuedSessionTests.swift` had been at 996-999 of its 1000 allowed lines. The sanctioned remedy from 15-22-SUMMARY.md is applied: `testEmptySchedulableSetStillPushesAPositiveTotal` moved, whole and with its doc comment, into `DownloadContinuedSessionLedgerTests` beside the zero-denominator case it hands over to. The file is now 936 lines and the ledger suite 796. `DownloadsFeatureTests`: 594 passed, 0 failed, no warnings; strict SwiftLint clean on both files.
- Phase 16 accepted coverage limit: Tag Detail sheet (#21) is unreachable in the English fixture because translated descriptions are empty; six historical matrix rows remain unavailable. This is not an open Phase 16 sign-off blocker.
- Phase 16 evidence limits: fifteen unreached sites, spoken Voice Control, nonreader native double-tap, W-21 and W-24 retain their owner-approved dispositions. Historical reference warnings are listed in `phases/16-dynamic-type-accessibility/16-CLOSEOUT-NOTES.md`.
- Closed 2026-11-22 ([Phase 17] Nyquist gaps G1 and G2): Phase 18 Step 4b committed the UI tests (`f06010c33`, 18-08). `ReaderRebuildUITests` covers Reload All Images then a turn (with the R5-1 drop-idle variant), a direction change during Auto-Play (G1) and the LTR/RTL switch (G2); all passed on both devices in the 18-12 full UITests gate at `c46b381f0` (`18-VERIFICATION.md` truth 8). The iPad two-page spread stays an owner-accepted known limit (DD-03). `17-VALIDATION.md` is updated to `nyquist_compliant: true`.
- Closed 2026-11-22 ([Phase 17] fixture repository commits `8ee4fc2` and `f71d108`, R4-3): both are already on `origin/main` of `EhPanda-Team/ehpanda-fixture` (checked with `git ls-remote`; remote `main` is `a8671d3`, which contains both). No push decision is left.
- Closed 2026-11-22 ([Phase 17] Debug negative-control Release scan): Phase 20 ran it on the final 3.0 source. `20-14-RELEASE-SCAN.md` (`1724e11c3`) built Release and the Debug control for both flavors at `482eedde4`: `release-isolation.json` passed with 0 findings, the Release probe launch stayed alive and the Debug control launch ended. That supersedes the `3325b3fb7` run in 17-FINAL-VALIDATION.md section 9.
- 19-47 (2026-12-07): `EhPanda-Team/ehpanda-snapshot` is deleted (the owner confirmed, then deleted it with his own sign-in; `gh api` answers 404) and the two phase simulators are deleted; the local checkout was already gone. `19-47-DELETION.md`, T-19-89 and T-19-90 in `19-SECURITY.md`. The develop merge had reopened V-1 (7 unmarked lines in `actions-tool/tests/test_workflows.py`, none naming the repository); `898c97943` fixes it and the search is clean again (`19-VALIDATION.md`). Phase 19 stays open until 19-46's items (V-11 stabilization of the hosted UI tests, V-19 live check) are settled; no phase verification yet.
- 19-48 to 19-50 (2026-12-07): the hosted stability gap closure (D-42, D-43). 19-48: `DailyLiveCheckTests` records `results.json` after each page and `run-live-check.sh` names one fixed failure class from the result bundle (V-19). 19-49: `requireLoadedGalleryDetail` gives Detail's load its own stage in four UI tests; Detail's hidden loading and error views are not reachable by assistive technologies (a hosted test reads the real screen in its three states), so the app is unchanged. 19-50: the iPhone leg is three shards, the runner log names the busiest processes, the simulator is waited for and four unused services are switched off, terminate latency and lifecycle reruns are counted in the job summary, a lost simulator leaves its logs. Locally green; V-11 and V-19 need a hosted run (see the three summaries). `Scripts/visual/hosted-simulator.sh` was not changed.

### Quick Tasks In Progress

| # | Status | Next decision | Record |
|---|---|---|---|
| 261028-hi0 | Bottom edges, Archives safeAreaBar and persistent Library title menu implemented; Release `-O` restored with preview cleanup retained; normal test plans parallel | Owner deferred the three device-bound serialization exceptions; runner migration remains partial | [Checkpoint](quick/261028-hi0-adopt-native-bottom-bars-enforce-paralle/261028-hi0-SUMMARY.md) |

### Quick Tasks Completed

| # | Description | Date | Commit | Directory |
|---|-------------|------|--------|-----------|
| 261123-bcj | Tests no longer read stale app storage: every suite that reaches it gets its own plain-named UserDefaults suite (trait, SwiftLint rule, lint-gate check); bounded waits stop on cancellation; two webtoon tests use TestClock | 2026-11-23 | b442eb915 | [261123-bcj-isolate-test-app-storage-and-stop-cancel](./quick/261123-bcj-isolate-test-app-storage-and-stop-cancel/) |
| 261123-1dk | Downloads list's waiting group follows queue order (Part A: never specified to match); Download Now/Next, Move Up/Down, Download Last in the context menu and VoiceOver actions; VoiceOver reads the waiting place | 2026-11-23 | b10138c54 | [261123-1dk-download-queue-order-and-queue-operation](./quick/261123-1dk-download-queue-order-and-queue-operation/) |
| 261113-h72 | Port #462 (dyphire) parts 1 and 2: favorites sort order, cache caps, tag prefixes, dyphire in About; saved search tag suggestions, favorite/rated/expunged marks, Read button progress; merged into develop 2026-11-22 (`ac0888095`) | 2026-11-13 | 008f84d78 | [261113-h72-port-462-dyphire-part-1](./quick/261113-h72-port-462-dyphire-part-1/) |
| 20260908-slideshow-viewport-cap | Revised small 70%/80%, large 50%/40%; title/rating VStack, top-aligned Toplists, large landscape three-column floor; 30 new captures across five six-configuration views; owner review pending | 2026-09-08 | f24e482a | [20260908-slideshow-viewport-cap](./quick/20260908-slideshow-viewport-cap/REVISION.md) |
| 260818-ek3 | Fix G-15-2D/2E: intra-page progress + session heartbeat, and the activity-logs pump duplication race | 2026-08-18 | 5209fad281 | [260818-ek3-fix-g-15-2d-2e-intra-page-progress-sessi](./quick/260818-ek3-fix-g-15-2d-2e-intra-page-progress-sessi/) |
| 260818-mjs | Fix G-15-2F/2H: freeze the gallery folder leaf across runs (no repair rename), and overlay a live run's credited page set on the published row so the Download Status sheet reads the run, not the stale record (D-SSOT-10) | 2026-08-18 | e9219c6371 | [260818-mjs-fix-g-15-2f-and-g-15-2h](./quick/260818-mjs-fix-g-15-2f-and-g-15-2h/) |
| 260819-12o | Never delete a user's download folder: retire the completion sweep's cross-folder deletion and the repair-seed materialization (G-15-2H, guard the invariant only; no rename resolution) | 2026-08-19 | b4557f653a | [260819-12o-never-delete-a-user-s-download-folder-re](./quick/260819-12o-never-delete-a-user-s-download-folder-re/) |
| 260819-lq3 | Fix G-15-2I: abandon and retry a page transfer that goes 60 s without bytes (2e50815e74), and give the continued-processing card a bounded stall nudge — one sub-unit per stalled heartbeat, cap 30, no second work condition (c90df842b2); device verification pending | 2026-08-19 | c90df842b2 | [260819-lq3-fix-g-15-2i-stall-abandon-and-card-nudge](./quick/260819-lq3-fix-g-15-2i-stall-abandon-and-card-nudge/) |
| 260819-n3y | Close DEF-15-05/06/08/09/11: the downloads list reports a refused Pause/Resume through a toast sharing the inspector's mapping (f13c0ff0b1); `fetchDownloads`/`fetchFolders` made non-throwing at the interface, four `try` sites and the unreachable `.failed` list branch removed (89470fc119); `EHPANDA_UITEST_FORCE_PAUSE_REFUSAL` seam forces either refusal arm on both surfaces (8eba5a7df0); the two convergence detectors fenced by a sentinel instead of a wall clock (c0958cc081); the row dialog pinned against reorder and leave-then-return ticks (5947d4ed25); doc-comment polish (1536d46b18) | 2026-08-19 | 1536d46b18 | [260819-n3y-fix-def-15-05-06-08-09-11-toast-fence](./quick/260819-n3y-fix-def-15-05-06-08-09-11-toast-fence/) |
| 260819-ovp | Close DEF-15-04/10: the pad UI test reads the idiom in the main-actor test method via `guard`/`throw XCTSkip` (the `setUpWithError` override is nonisolated, so the class `@MainActor` never reached it) — UITests build-for-testing 4 → 0 warning lines (bcb730f5a7); all 43 `ResourceStringSymbols` accessors forward to Xcode's generated catalog symbols with signatures and `count:`/`page:` labels unchanged, no key literal, `table:`, `defaultValue:`, bundle description or `#bundle` left, a renamed key now a compile error at its forwarder (observed, reverted) (c109a5bf8e); 1020 tests, 0 failures, unchanged | 2026-08-19 | c109a5bf8e | [260819-ovp-close-def-15-04-10-idiom-skip-forwarders](./quick/260819-ovp-close-def-15-04-10-idiom-skip-forwarders/) |
| 260907-n39 | Unify cover roles with bounded Dynamic Type scaling and stable carousel layout; build, regression and simulator checks passed | 2026-09-07 | 9d4e4d8e | [260907-n39-unify-cover-sizing-with-bounded-dynamic-](./quick/260907-n39-unify-cover-sizing-with-bounded-dynamic-/) |
| 260921-f5u | Migrate to iOS/iPadOS 27 with native APIs and every-page soft top edges; tests verified with W-38 carried | 2026-09-21 | 6704494e94 | [260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod](./quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/) |
| 260923-nnu | Build, test and lint cleanup: zero build/lint/runtime warnings; 1,057 feature passes plus 11 expected failures; 104 UI passes and 2 skips, with one intermittent iPad autoplay failed attempt passing on retry (still unresolved) | 2026-09-23 | 8fc04ac101 | [260923-nnu-build-and-test-resolve-all-warnings-erro](./quick/260923-nnu-build-and-test-resolve-all-warnings-erro/) |
| 260923-shl | Restore gallery cell vertical centering; remove the uncommitted spacer/minimum-height attempt; zero build/lint diagnostics and iPhone/iPad Dynamic Type visual checks passed | 2026-09-23 | 2da84a63b0 | [260923-shl-restore-vertical-centering-in-gallery-de](./quick/260923-shl-restore-vertical-centering-in-gallery-de/) |
| 260930-o3m | Align Live Text with Apple's localized names (de Live-Text, ja テキスト認識表示, zh-Hant 原況文字; en/ko/zh-Hans already matched); audit found no other string naming it; builds clean, 1,057 feature passes plus 11 expected failures, UI tests 51 + 2 skips on iPhone Air and 53 on a fresh iPad mini 6; 24 localized reader toolbar and Large Content Viewer captures untruncated | 2026-09-30 | 68af5832 | [260930-o3m-align-live-text-localized-names-with-app](./quick/260930-o3m-align-live-text-localized-names-with-app/) |
| 261013-ja0 | Live Text translation overlay accepted and integrated; translate symbol uses monochrome off and accent palette with repeating pulse on; 336 tests and 16 revert-isolation checks passed; JA0-D1 first-request stall remains deferred | 2026-10-14 | 67b0d356a2 | [261013-ja0-live-text-translation-overlay](./quick/261013-ja0-live-text-translation-overlay/261013-ja0-SUMMARY.md) |
| 14 | Translate the single-pass proposal into English; verify all 11 GSD documents from the appshot integration task, preserving commands, paths, commit IDs and evidence. | 2026-10-15 | 40020aaeba | [Proposal](./phases/17-localized-screenshot-capture-harness/17-SINGLE-PASS-PROPOSAL.md) |
| 261015-tx1 | Implement shared Library categories and independent row/grid layouts | 2026-10-16 | af8c6f39fc | [261015-tx1-implement-library-with-shared-favorites-](./quick/261015-tx1-implement-library-with-shared-favorites-/) |

| 261017-pjj | Implement B Home sections with selected C slideshow and shared simplified titles | 2026-10-17 | fe5340975b | [261017-pjj implementation](./quick/261017-pjj-implement-b-home-sections-with-selected-/261017-pjj-SUMMARY.md) |
| 16 | Integrate all 107 app-design commits into feature/gsd-phase-17 by fast-forward; preserve SHAs and pending prototype boundaries | 2026-10-27 | 7d344f01ec | [D143 integration](./quick/261015-duo-session-record/SUMMARY.md#phase-17-integration--d143) |
| 261027-ci-cleanup | Remove unrequested privacy, disclosure and toolchain checks, visual tooling checks from app tests, and the visual capture workflow; squash all five prior CI commits | 2026-10-27 | 47bf250806 | — |
| 261027-vgt | Make CI builds independent of private local capture tooling while preserving local captures | 2026-10-27 | fe53fc4eea | [261027-vgt-make-ci-builds-independent-of-private-lo](./quick/261027-vgt-make-ci-builds-independent-of-private-lo/) |
| 261031-sim | Record the iOS simulator rule in AGENTS.md: create a project-prefixed simulator when a task needs one, delete it when no task does, and never delete simulators outside this project's scope (owner request) | 2026-10-31 | 679cd7031 | — |
| 261101-ipad-reload-row | Keep Home's Reload in the iPad top tab bar row by hosting the Duo sheet presenter inside Home's NavigationStack; UI regression assertion; iPad, iPhone and Duo verified | 2026-11-01 | 8209f063a | [261101-ipad-reload-row](./quick/261101-ipad-reload-row/SUMMARY.md) |
| 261103-test-plan-repairs | Repair the 17-14 T2 test failures: the UI-test stub answers `gdata`; More matches iOS 27's overflow identifiers; UITests skips the two capture-only suites; stale capture-scene, tracer and reader-orientation tests; download helpers use a test clock and 30 s hang bounds; galleries found in any layout. Final runs have 0 failures on iPhone Air and iPad Pro 11-inch (M5), and 6 tests have passed only on a retry | 2026-11-03 | 698e716ad | [261103-test-plan-repairs](./quick/261103-test-plan-repairs/SUMMARY.md) |
| 16 | Commit website screenshot recapture records and discard incomplete Phase 17 drafts | 2026-11-04 | 5a8fbcc0b | — |
| 261104-website-recapture | Regenerate ten website screenshots with no home indicator in capture launches | 2026-11-04 | d9e1cbee5 + capture policy | [261104-website-recapture](./quick/261104-website-recapture/SUMMARY.md) |
| 16 | Replace agent names, chat message IDs, a page link and chat routes in planning records and comments with roles and plain wording | 2026-11-17 | — | — |
| 261117-tyj | Fix the Library picker reset (remember the compact picker's choice) and the download card's galleries count (a user deletion leaves the session) | 2026-11-18 | 1c90da99c | [261117-tyj-fix-library-picker-reset-and-download-ca](./quick/261117-tyj-fix-library-picker-reset-and-download-ca/) |
| 261121-jps | Split PAL CI: Deploy uploads the PAL build, Publish AltStore PAL takes only the ADP ID | 2026-11-21 | 2636bda26 | [261121-jps-split-pal-ci-into-deploy-upload-and-adp-](./quick/261121-jps-split-pal-ci-into-deploy-upload-and-adp-/) |
| 261121-ifi | Make error signals reach TelemetryDeck: send errorSurfaced on state change with a closed screen value, for toasts and inline errors | 2026-11-21 | 21ce6f6d2 | [261121-ifi-make-error-signals-reach-telemetrydeck](./quick/261121-ifi-make-error-signals-reach-telemetrydeck/) |
| 261121-neo | Design v1.1.0 on develop: 16 pt around the History grid notice, one ring size and glyph scale for the detail header, the queued download on the ring (dashed track, saved pages, Pause) | 2026-11-21 | fecefa1a6 | [261121-neo-design-v1-1-0-on-develop-history-grid-no](./quick/261121-neo-design-v1-1-0-on-develop-history-grid-no/) |
| 261121-m6q | Inject gallery list and detail fetches through GalleryClient so tests state each outcome; remove the 261121-ifi errorSurfaced filters | 2026-11-21 | 41b6a791d | [261121-m6q-inject-gallery-list-and-detail-fetches-s](./quick/261121-m6q-inject-gallery-list-and-detail-fetches-s/) |
| 261122-iew | E-Hentai Settings saves each option on its own | 2026-11-22 | d1045db60 | [261122-iew-e-hentai-settings-saves-each-option-on-i](./quick/261122-iew-e-hentai-settings-saves-each-option-on-i/) |
| 261121-ovv | Design v1.1.0 on `port/462`: grey favorite hearts (the grid's on the page-count line), plain stars in lists and on Detail, Edit Rating once the gallery is rated, the Read ring's 2.5-pt stroke; merged into develop 2026-11-22 (`ac0888095`) | 2026-11-21 | 13fde0d88 | [261121-ovv-design-v1-1-0-on-port-462-grey-favorite-](./quick/261121-ovv-design-v1-1-0-on-port-462-grey-favorite-/) |
| 261122-317 | Port #462 (dyphire) item (9) on `port/462`: Always Read Webtoons Vertically (one reading setting); with it on, the reader samples three pages around the current one and reads a gallery whose pages are all at least 2.5 times as tall as wide vertically, for that gallery only, with a toast when it switches; the verdict is kept on the history entry; the direction picker is locked with a footer saying why; merged into develop 2026-11-22 (`ac0888095`) | 2026-11-22 | f455f8ec0 | [261122-317-port-462-item-9-always-read-webtoons-ver](./quick/261122-317-port-462-item-9-always-read-webtoons-ver/) |
| 261122-fv8 | Port #462 (dyphire) item (10) on `port/462`: My Tags, built to the design session's Screens v1.1.0 design (owner-approved 2026-11-22); a cached copy of `/mytags` drives an eye / eye.slash / tag symbol on every tag of an enabled tag set (Detail, list and grid cells; lists no longer fill tags with the site's colour); Add to My Tags / Remove from My Tags in a tag's context menu; a native My Tags page behind the Account row (tag set Enabled and Default Color editable, Add Tag / Edit Tag sheets, swipe to remove, Open in Browser on errors); not tried in the app or on the live site; merged into develop 2026-11-22 (`ac0888095`) | 2026-11-22 | 2fde95ba7 | [261122-fv8-port-462-item-10-my-tags-page-and-watche](./quick/261122-fv8-port-462-item-10-my-tags-page-and-watche/) |
| 261123-c7r | A tap on a gallery's cover reads, on every gallery list and grid (D146, owner decision 2026-11-23); a tap elsewhere still opens Detail; one shared `GalleryReadingFeature` replaces Favorites' private reader launch | 2026-11-23 | 63c78b2af | [261123-c7r-cover-tap-reads-on-every-gallery-list-and-grid](./quick/261123-c7r-cover-tap-reads-on-every-gallery-list-and-grid/) |
| 261123-1ep | Save Search on the Search and Detail search results pages: an overflow-menu action after Quick Search opens a New Saved Search sheet prefilled with the keyword, with no name; disabled when the keyword is empty, already saved or at the limit; owner decisions D-01 to D-07. The UI check found the editor clipping its search terms, fixed with a native multi-line text field | 2026-11-23 | 1303298af | [261123-1ep-save-the-current-search-keyword-as-a-sav](./quick/261123-1ep-save-the-current-search-keyword-as-a-sav/SUMMARY.md) |
| 261123-3tn | Refactor About view: remove AltStore source; Code Contributors load live from GitHub (top 5 all time, bots/maintainers/translators excluded); Translation Contributors stay fixed (owner decision) | 2026-11-23 | 0ad090306 | [261123-3tn-refactor-about-view-remove-altstore-sour](./quick/261123-3tn-refactor-about-view-remove-altstore-sour/) |
| 261123-3wz | Introduce Sentry crash reporting with privacy-preserving settings | 2026-11-23 | dfc70f707 | [261123-3wz-introduce-sentry-crash-reporting-with-pr](./quick/261123-3wz-introduce-sentry-crash-reporting-with-pr/) |
| 261123-355 | Pointer hover effects on every interactive element; needs review: the owner's iPad pointer pass and one unexplained Search capture | 2026-11-24 | 0eab2ec41 | [261123-355-pointer-hover-effects-on-every-interacti](./quick/261123-355-pointer-hover-effects-on-every-interacti/) |
| 261126-0b9 | The release path now submits the AltStore PAL build for notarization: wait for processing, create or reuse the Notarization version, fill What's New from the release notes, attach and submit (owner decisions 2026-11-26); the develop push trigger is gone | 2026-11-26 | 42f903614 | [261126-0b9-automate-the-altstore-pal-notarization-s](./quick/261126-0b9-automate-the-altstore-pal-notarization-s/) |
| 261126-dkv | The AltStore PAL CI uses the owner's individual App Store Connect key (sub user, no issuer) and uploads the exported IPA through the Build Upload API with MD5 checksums, resending failed parts (owner decisions 2026-11-26) | 2026-11-26 | 06b8c6e71 | [261126-dkv-use-an-individual-app-store-connect-api-](./quick/261126-dkv-use-an-individual-app-store-connect-api-/) |
| 261126-iq9 | Webtoon detection samples the middle pages, toast clears its host's bottom chrome once, About links show the external arrow | 2026-11-26 | 5fd4db254 | [261126-iq9-fix-the-findings-and-release-a-new-beta-](./quick/261126-iq9-fix-the-findings-and-release-a-new-beta-/) |
| 261126-pfh | My Tags gains New Tag Set: an alert names the set, the site creates it, the page selects and reads it; needs the owner's device check | 2026-11-26 | db37b86b5 | [261126-pfh-add-a-new-tag-set-action-to-the-native-m](./quick/261126-pfh-add-a-new-tag-set-action-to-the-native-m/) |
| 261126-pfr | Native continued-session subtitle: the continued-processing card's six locale values drop the decorative middle dot (written and blind-reviewed per locale); DownloadsFeatureTests literals updated | 2026-11-26 | a9eee2eb5 | [261126-pfr-native-continued-session-subtitle](./quick/261126-pfr-native-continued-session-subtitle/) |
| 261126-trf | Passive webtoon detection: more than two thirds of the known pages extremely tall (at least three known) turn the gallery into a webtoon, a recorded "not a webtoon" included; the middle-page fetch stays; owner device check pending | 2026-11-26 | 1968971d0 | [261126-trf-add-passive-webtoon-detection](./quick/261126-trf-add-passive-webtoon-detection/) |
| 261126-udx | My Tags gains Delete Tag Set: shown while the set's page offers deleting it, confirmed on its row, the site deletes the set and the page shows the site's first listed set; needs the owner's device check | 2026-11-27 | c9a01767c | [261126-udx-add-delete-tag-set-to-native-my-tags](./quick/261126-udx-add-delete-tag-set-to-native-my-tags/) |
| 261126-wzg | The tag editor suggests the site's tags (with their canonical names), flags an invalid colour code under the field, and takes a typed weight beside the Stepper; needs the owner's device check | 2026-11-27 | 3e711e0de | [261126-wzg-my-tags-editor-suggestions-color-weight](./quick/261126-wzg-my-tags-editor-suggestions-color-weight/) |
| 261126-wzf | My Tags gains Rename Tag Set (the alert opens with the name filled in, not selected; the site renames the set from its own form), and an expired session shows Log In instead of an error, reading every set again after a sign-in; the Tag Set picker shows no counts (owner 2026-11-27); needs the owner's device check | 2026-11-27 | d97456398 | [261126-wzf-my-tags-tag-set-rename-counts-and-sessio](./quick/261126-wzf-my-tags-tag-set-rename-counts-and-sessio/) |
| 261126-wzj | My Tags gains a tag context menu (Select; Edit and Show Galleries; Remove, regrouped 2026-11-29), select mode with Select All, Move to another tag set with counts and bulk Delete, each showing progress in its own control; Gallery Detail's Show Galleries was withdrawn 2026-11-29 (`e09011639`); needs the owner's device check | 2026-11-29 | 590ee885e | [261126-wzj-my-tags-select-move-and-context-menu](./quick/261126-wzj-my-tags-select-move-and-context-menu/) |
| 261130-epk | Publish AltStore PAL takes the version: ProcessADP reads the ADP ID from App Store Connect and asks AltStore to process it, then the keyless Publish job pushes (owner decisions 2026-11-30) | 2026-11-30 | 2c3e6173d | [261130-epk-find-and-process-the-pal-adp-from-the-ve](./quick/261130-epk-find-and-process-the-pal-adp-from-the-ve/) |
| 261202-kus | Load the accessibility runtime in hosted view tests and narrow the custom-height compare | 2026-12-02 | 814d21e96 | [261202-kus-fix-hostedviewtests-and-revealsteptests-](./quick/261202-kus-fix-hostedviewtests-and-revealsteptests-/) |
| 261202-nu4 | Stop the UI tests app logging into xcodebuild and keep a stopped run's evidence | 2026-12-02 | 315d0336c | [261202-nu4-stop-the-ui-tests-app-logging-into-xcode](./quick/261202-nu4-stop-the-ui-tests-app-logging-into-xcode/) |
| 261202-oxt | Keep HostedViewTests within the time allowance by hosting fewer windows on the shared main actor | 2026-12-02 | 5e197978e | [261202-oxt-keep-hostedviewtests-within-the-time-all](./quick/261202-oxt-keep-hostedviewtests-within-the-time-all/) |
| 261202-qa1 | Stream the UI tests progress, read the runner's processor, and close a cancelled run's result bundle | 2026-12-02 | f6bee471a | [261202-qa1-stream-the-ui-tests-progress-and-close-a-](./quick/261202-qa1-stream-the-ui-tests-progress-and-close-a-/) |
| 261202-sr1 | Run the UI tests workflow on one simulator at a time, as the owner approved | 2026-12-02 | 6ab133f28 | [261202-sr1-run-the-ui-tests-workflow-on-one-simulat](./quick/261202-sr1-run-the-ui-tests-workflow-on-one-simulat/) |
| 261204-qfp | Run the Test workflow on one simulator at a time, pending the owner's approval | 2026-12-04 | 797d70063 | [261204-qfp-run-the-test-workflow-on-one-simulator-a](./quick/261204-qfp-run-the-test-workflow-on-one-simulator-a/) |
| 261205-30d | Stabilize hosted UI tests: S2 launch-automation wait, S3 mdutil, S4 lighter health monitor | 2026-12-05 | 56596f6b3 | [261205-30d-stabilize-hosted-ui-tests-s2-launch-auto](./quick/261205-30d-stabilize-hosted-ui-tests-s2-launch-auto/) |
| 261207-mns | Group the Downloads context menu into sections | 2026-12-07 | 2be5642ef | [261207-mns-group-the-downloads-menu-into-sections](./quick/261207-mns-group-the-downloads-menu-into-sections/) |
| 261207-xb5 | Draw the queued download ring's twelve dashes apart | 2026-12-07 | ea86d6b6f | [261207-xb5-draw-the-queued-download-ring-s-twelve-d](./quick/261207-xb5-draw-the-queued-download-ring-s-twelve-d/) |
| 261207-xay | Rename the gallery page from Detail to Gallery across the code (GalleryFeature, GalleryView, GalleryReducer and the names around them) | 2026-12-07 | 69fcc8600 | [261207-xay-rename-the-gallery-page-from-detail-to-gallery](./quick/261207-xay-rename-the-gallery-page-from-detail-to-gallery/) |
| 261207-xav | Edit in My Tags in the gallery tag menu for a tag already in My Tags | 2026-12-08 | 43e7529a7 | [261207-xav-edit-in-my-tags-from-the-gallery-tag-menu](./quick/261207-xav-edit-in-my-tags-from-the-gallery-tag-menu/) |
| 261208-0bp | Seed Match Screen Orientation at launch for UI tests (EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION) instead of pressing the switch as a precondition | 2026-12-08 | 029652ffe | [261208-0bp-seed-match-screen-orientation-at-launch-](./quick/261208-0bp-seed-match-screen-orientation-at-launch-/) |
| 261208-ezo | Count the install ping under the SDK's user at Basic and Full, and give the Minimal ping the system version | 2026-12-08 | 5f4fcb981 | [261208-ezo-count-the-install-ping-under-the-sdk-use](./quick/261208-ezo-count-the-install-ping-under-the-sdk-use/) |
| 261208-fvp | A domain-fronted request never finishes without a response: deliver it at the end of the stream, stop after a trust failure, keep the request's headers with cookies | 2026-12-08 | da19af91b | [261208-fvp-fix-dfurlprotocol-finishing-without-a-re](./quick/261208-fvp-fix-dfurlprotocol-finishing-without-a-re/) |
| 261208-g5u | Translate a Live Text group through the public Translation presentation, driven by one state, instead of the private _translate: call | 2026-12-08 | bae31fca3 | [261208-g5u-translate-a-live-text-group-through-the-](./quick/261208-g5u-translate-a-live-text-group-through-the-/) |
| 261208-gco | Recognize Live Text one page at a time, nearest the reading page first, and never restart a running page | 2026-12-08 | e073ae1fe | [261208-gco-recognize-live-text-one-page-at-a-time-a](./quick/261208-gco-recognize-live-text-one-page-at-a-time-a/) |
| 261208-li7 | Show the Laboratory option as a quiet card: a grouped Form row with the symbol tile, title and native switch, then the description and cost line | 2026-12-08 | 3147e7d71 | [261208-li7-quiet-card-laboratory-row](./quick/261208-li7-quiet-card-laboratory-row/) |

### Roadmap Evolution

- Phase 10 edited: renamed to UI Polish; added POLISH-02 (ZStack->overlay/background)
- Phase 10 edited: edited fields: goal, success_criteria
- Phase 10 edited: added success criterion: remove \.inSheet environment value
- Phase 10 edited: added success criterion: sweep deprecated SwiftUI APIs (e.g. foregroundColor)
- Phase 10 edited: added success criterion: remove custom cornerRadius(_:corners:) modifier, use standard clipShape API
- Phase 10 edited: added success criterion: replace empty string literals passed to views with meaningful strings/hidden labels
- Phase 10 edited: added success criterion: convert text-only/image-only/text+image button labels to Label where fitting
- Phase 10 edited: scoped criterion 10: text+image->Label applies to all buttons; text-only/image-only->Label applies to toolbar buttons only
- Phase 11 edited: added success criterion: remove .serialized from all tests via dependency injection, run suite in parallel
- Phase 11 edited: renamed 'Lint Capstone' -> 'Infra Refactor & Lint Capstone'; goal updated to cover infra refactors (test-isolation) alongside lint ratchet
- Phase 11 edited: criterion 4: also remove @MainActor from tests unless a real main-actor need exists; run in parallel on any thread
- Phase 12 added: added Deep Link Hardening: code-review + durability fixes for deep-link routing, backed by UI automation tests
- Phase 10 edited: added success criterion: rename SystemNotificationExt module -> SystemNotification (full impl, not an extension)
- Phase 13 added: Analytics Instrumentation (TelemetryDeck) - privacy-first opt-in analytics *(historical wording — D-01 then chose on-by-default with no opt-out; the owner reversed D-01 during 14-18, so the phase shipped as Phase 14 on-by-default with a runtime opt-out in General Settings)*
- Phase 12 added (integer, Cloudflare Login Restoration): restore username/password login broken by the Cloudflare challenge wall (403 + cf-mitigated on forums.e-hentai.org); in-app browser clearance capture, in-memory cf_clearance. Cascaded existing phases: Deep Link Hardening 12→13, Analytics/TelemetryDeck 13→14, Dynamic Type Accessibility 14→15 (owner chose integer over decimal 12.1)
- Phase 15 inserted after Phase 14: Continued Background Downloads (BGContinuedProcessingTask); Dynamic Type Accessibility renumbered 15 to 16
- Phase 17 added: Localized Screenshot Capture Harness — all-language / light+dark deterministic marketing screenshots from owner-chosen real-gallery mock data under a locked clock, for the EhPanda website and AltStore
- Phase 17 edited: Expanded existing Phase 17: real-gallery fixtures, full language/Dynamic Type/orientation/device/color-scheme capture matrix, website and AltStore exports, snapshot regression tests, iOS/iPadOS 27 native API migration and app-wide soft top scroll-edge effect. Phase 16 remains active.
- Phase 17 edited (2026-11-03, owner decision): reduced scope. CAP-17-04 and CAP-17-07 amended; 17-07 to 17-13, 17-15 and 17-20 to 17-22 superseded and moved to Phase 18; 17-14 reduced to T2; 17-16 to 17-19 reduced to verification and census; 17-23 rewritten.
- Phase 18 added (2026-11-03): 3.0 Release Readiness: Age Wall, Consent, Marketplace Distribution & Visual Regression — the remaining 3.0 phase, with the work moved from Phase 17 (owner decision).
- Phase 18 edited: 2026-11-05 (owner decision): split into three phases. Phase 18 renamed In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework (directory renamed); its visual-regression and marketing-export work moved to Phase 19 and its distribution work to Phase 20
- Phase 19 added: Visual Regression & Marketing Export: the snapshot, CI gate, preview and 384 work from the original Phase 18 (moved there from Phase 17)
- Phase 20 added: 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks: the original Phase 18's distribution, release-mechanics and device-check work, ending with the analytics revision (ANALYTICS-02)
- Phase 18.1 inserted after Phase 18: Native report form: EhPanda's own report form for comments (owner decision); the site's report page stays as the fallback. Planned 2026-11-06 (5 plans); no gallery reports (owner decision)

Continuation corrections (2026-09-16): W-13's earlier `pid=61210` crash/loading-error claim is withdrawn; lifecycle evidence identifies `pid=61450` as the explicit relaunch and the saved `w13-showall.png` as normal Detail. Its prior Reader return used VoiceOver off and is not a valid pass. W-22 v3 provenance is invalid because source was restored during execution; v3b completed with exit 0 in 39.433 seconds and restored five temporary files byte-exactly, with only the cold S2 AX5 second row confirmed so far. W-29 remains a read-only proposal targeting the first Frontpage gallery and profile Picker. W-35 has an approved, unimplemented title-focus probe; runtime and the W-8 idle check remain open.

## Deferred Items

Items acknowledged and carried forward from previous milestone close:

| Category | Item | Status | Deferred At |
|----------|------|--------|-------------|
| Test infrastructure | Group the deep-link accessibility identifiers into one shared constants file (e.g. `AccessibilityIdentifiers.readingView`, plus a `commentCell(id:)` for the interpolated one). Today the 7 identifiers are literals in `AppPackage/Sources` and are re-typed as 18 literal call sites across the 5 `EhPandaUITests` files, with no compile-time link between the two sides — a rename fails at runtime, not at build time. | Done 2026-11-22: the new dependency-free `AutomationIdentifiers` module holds `AccessibilityIdentifiers` (`detailView`, `readingView`, `readingPageIndicator`, `commentsView`, `toastMessage`, `errorInfoView` and `commentCell(id:)`). The six app views and every UI-test use read it; they now appear 85 times in 24 `EhPandaUITests` files (the literals had spread well past the 18 call sites first counted), and the two local copies in `CommentModerationUITests` and `ReportFormUITests` are gone. The UI-test target links the module as a package product. Extended 2026-11-22: every other identifier the app and the UI tests both spelled, 54 more (report form, reader controls, Home, gallery lists, Library, Search, first launch, Settings, the session web view and the capture diagnostics), now comes from `AccessibilityIdentifiers` too. Per-item ones are functions of the item's ID, with a `…Prefix` constant where a test matches all of them; the tests' local aliases are gone. Identifiers no UI test reads stay literal in the app. The 17 UI-test classes that read them ran: 92 passed, 9 skipped (gated); 3 failed under the parallel load (layout anchor, slider thumb, carousel rotation) and passed when rerun alone. The Duo suites were not run (env-gated, need a posed device). | Phase 13 UAT (2026-07-23) |
| Comments | Keep a comment's styles and link targets when editing it. The edit form pre-fills `GalleryComment.plainTextContent`, plain text without BBCode, so saving an edit in the app removes them. Prefer the source text the site's own edit form uses; verifying a save needs a logged-in account. See `quick/261102-comment-parser/SUMMARY.md`. | Done 2026-11-22: Edit now asks the site for the comment's source (`geteditcomment`, the call the site's own Edit link makes, via `EditableGalleryCommentRequest`) and opens the editor with it; when that fails the editor stays shut behind an error toast rather than falling back to the rendered text. `plainTextContent` is gone. Checked on the live site on 2026-11-22 with a second, signed-in account: a test comment with `[b]` and `[url]` came back from `geteditcomment` with both tags, and saving that source plus a word through the app's `edit_comment` POST kept the bold on the page and both tags in the source. The parser and request tests use that real answer. Not covered: the edit was saved from the browser with the same form fields, not from the app on a device. | 2026-11-02 |
| Compliance | **Age wall (standard for every build, not only AltStore).** On first launch, before any content is shown or any network request is made, the user must confirm they are an adult, and legally allowed to view explicit content under every law that applies to them, wherever it comes from (for example where they are, where they live, or their citizenship). Owner decision: not just "18 or older", and not only the law of the place they live; e.g. an American citizen living abroad. Until they do, nothing else in the app works, and there is no skip. Answering no keeps them on that screen. The answer is stored on the device. Reference: Hot Tub's onboarding; notarization guideline on honest age rating and verified or declared age (the compliance advisor). Owner decision, spec by the product lead. The website's adult-mode declaration should use this same wording (the product lead), which today says only "declares they are an adult" (the product lead). | Done: shipped in 3.0 (Phase 18, AGE-18-01; owner decision). Verified 2026-11-05 at `00a9e2c27` (`18-VERIFICATION.md`, passed 10/10, truth 1): the gate renders before `TabBarView` and runs the deferred launch only after `.ageConfirmed`; `FirstLaunchGateTests` (31 cases) and `FirstLaunchUITests` (no content and no request at the wall, Continue dimmed until ticked); 18-12 saw no socket or URL task for 30 s on a fresh Release install. The approved declaration uses this wording in all six locales (`18-COPY-FIRST-LAUNCH.md`). `REQUIREMENTS.md`: Complete. The website's matching declaration is website work and was not checked here | 2026-11-02 |
| Privacy | **Analytics consent (standard for every build).** No analytics are collected until the user chooses. A first-launch screen offers a few levels of sharing, including none, as in Hot Tub. The choice can be changed later in Settings. This replaces today's "on by default, switch off in Settings". Guideline 5.1.1: consent is needed even for anonymous usage data (the compliance advisor). Owner decision, spec by the product lead. | Done: shipped in 3.0 (Phase 18, CONSENT-18-01; owner decision). Verified 2026-11-05 (`18-VERIFICATION.md`, truths 2 and 3): Minimal, Basic and Full, none pre-selected, no SDK call before the choice or under Minimal (`AnalyticsLevelGateTests`, `AnalyticsClientGateTests`, `FirstLaunchUITests`); Settings has the three-level picker and the old footer is gone. "None" became Minimal by owner amendment. `REQUIREMENTS.md`: Complete | 2026-11-02 |
| CI / release gate | **19-10 Task 4: a green snapshot-gate run.** A hosted run of `snapshot-gate.yml` whose `aggregate` job passes and whose `triage` names only the injected shards (their retries pass); plan step 4's persistent-crash run is owed too. **No longer a release blocker, still deferred work (owner decision):** `deploy.yml`, `deploy-beta.yml` and `deploy-pal.yml` no longer call the gate or read the `aggregate` check (the `snapshot-gate` job, its `needs:` and the `require-snapshot-gate.sh` steps are removed; `snapshot-gate.yml` and its scripts stay for pull requests and manual dispatch; restore by re-adding the job and the step, see the git history of the commit that turned it off). Run 42951290351 (`a100173b5`, faults `s03=crash,s20=no-artifact`) ended `failure`: all 27 shards captured; `native policy` failed on iPhone and iPad (UI-test failures, e.g. "Home is off screen at AX5", "Cold Large: height=0.0"), the `s03` retry lost its runner, so `aggregate` failed. Owner decision, product lead decision; `19-10-SUMMARY.md`. | Deferred (not blocking the release) | 2026-11-11 |
| CI / visual regression | **19-12: the full hosted candidate run and the public snapshot repository.** Every shard in candidate mode on the hosted runner, and `EhPanda-Team/ehpanda-snapshot` created with its README. Needs the GitHub screenshot check. Not done; owner decision. Carries T-19-24 (repository created without consent) and T-19-25 (personal data in the repository), accepted-deferred (owner decision). | Deferred | 2026-11-11 |
| CI / visual regression | **19-13: the owner's approval, the pinned baseline and a green compare run.** The owner approves the candidate set once; the approved pictures are pushed and pinned (`fingerprints.json`, `manifest.json`); a hosted compare run is green. Needs the GitHub screenshot check. Not done; owner decision. Carries T-19-26 (real content in a public picture) and T-19-27 (inferred approval), accepted-deferred (owner decision). | Deferred | 2026-11-11 |
| Security (Phase 19) | **T-19-25, T-19-26, T-19-27, accepted-deferred:** carried with the deferred 19-12/19-13 screenshot publishing; must be closed before any baseline publication (owner decision). Each closes with its evidence when 19-13's push runs (`19-SECURITY.md`, Accepted-deferred threats). **T-19-24 closed 2026-11-22** (owner decision): the publisher never pushes by itself, and `EhPanda-Team/ehpanda-snapshot` was created public after the owner's go-ahead with one README-only commit `14a6b03`. **UF-3 resolved:** run 42951290351 ended on 2026-11-11 and `ci/snapshot-gate` was deleted on 2026-11-12. | Accepted-deferred (3 of 4) | 2026-11-11 |
| CI / visual regression | **19-17: the controlled regression on the hosted runner (D-18).** A one-point layout-token change on the proof branch fails the hosted gate with exactly the affected coordinates as picture changes; restoring it makes the next run green; both run IDs in `19-17-REGRESSION.md`. Needs the GitHub screenshot check with the approved baseline. 19-17's local parts are not deferred. Owner decision. | Deferred | 2026-11-11 |
| Contributions | **Port #462 (dyphire) by hand, as promised on the PR** (owner decision). #462 was opened on the pre-3.0 develop and no longer merges; only its 9 dyphire commits are new work (the downloads and date-jump commits are already in 3.0). Port in this order: (1) favorites sort order is never detected, a real 3.0 bug (`parseFavoritesSortOrder` looks for links the page no longer has; read the `inline_set=fs_` select, add a parser test); (2) cap the image caches, a real 3.0 bug (`DataCache`, Kingfisher and SDWebImage have no disk size limit; #462 uses 2 GB and 1 GB); (3) tag suggestions understand `~tag` and `-tag`; (4) tag suggestions in the saved search editor (check Chinese and Japanese typing on device); (5) to (7) as one change: favorite state and folder colour in lists and on Detail (and the right folder colours in EhSetting), the user's own rating coloured on the stars (any `ir*` class), expunged galleries with a struck-through date; fix #462's bugs on the way (`favoriteTagIndex` never set, unchecked colour index, stale history snapshot, `Gallery` decoding of old JSON); (8) reading progress on the Read button, redone in the current Detail design (localised, VoiceOver label, Dynamic Type); (9) webtoon galleries open vertical, as a reducer-level effective direction behind one setting (owner decision 2026-11-22: Always Read Webtoons Vertically, which is also what turns detection on); (10) My Tags: the watched-tag highlight, the site's `/mytags` page and adding or removing a tag from a tag's menu (the gallery page carries no My Tags colours, so the app caches `/mytags`). Skip #462's settings parser and fixture changes (3.0 already has them; its fixture holds the contributor's account data). dyphire is co-author (`Co-authored-by`) on each port and goes into About's contributors. Archive #462 once everything is ported. Review: the #462 review (not in the repository). **Progress:** (1) to (8) and the About credit are ported on branch `port/462` (quick `261113-h72`, parts 1 and 2; owner decisions), awaiting the owner's OK to merge; cache disk limits chosen by the owner: `DataCache` 1 GiB, Kingfisher 512 MiB, SDWebImage 128 MiB; the Read button shows a progress ring that grows once the reader's cover has closed (design decisions); Chinese and Japanese typing in the saved search editor and the search bar checked on the simulator with marked text, no defect; branch rebased onto develop `908194a5c` (backup `backup/port-462-before-rebase-261121`); rebased again onto develop `61972df00` on 2026-11-22 with dyphire as co-author on every port commit (backup `backup/port-462-before-rebase-261122`), the commit hashes in these records updated to match; the Screens v1.1.0 design applied (quick `261121-ovv`): list hearts in the secondary colour, stars without the user's rating colour except in Detail's open rating row, Edit Rating once rated, the Read ring at 2.5 pt; pending on the owner: list pages give only the user's own rating for a rated gallery, so its row cannot show the average; the same typing on a physical device; the snapshot baselines the changed screens will need; (9) ported (quick `261122-317`, owner decisions 2026-11-22): with Always Read Webtoons Vertically on, the reader samples pages c-1, c and c+1 (c to c+2 on the first page, c-2 to c on the last), waits for their known sizes, and reads the gallery vertically for that gallery only when all three are at least 2.5 times as tall as wide, with a toast when it switches; the verdict, webtoon or not, is kept as an optional field on the gallery's history entry, so a gallery is checked once; the reading-settings direction picker and the toolbar's two-page menu are locked for a detected gallery, with a footer saying why; the user's own direction is never written; the reading-settings snapshot scenarios need re-recording; (10) ported (quick `261122-fv8`, the design session's Screens v1.1.0 design approved by the owner 2026-11-22; three commits ending `2fde95ba7`): one cached copy of `/mytags` (every tag set and tag, an optional field on the persisted user) is read at launch when signed in, after login, after each My Tags change and on host change; every tag of an enabled tag set gets an eye, eye.slash or tag symbol in its colour on Detail and in every list and grid cell, the chip keeping its own colours (lists drop the site's tag fill); a tag's context menu, signed in, adds Add to My Tags (the Add Tag sheet, prefilled, state Watched, into the tag set last chosen) or Remove from My Tags (at once), with toasts; the Account row pushes a native My Tags page (still hidden with Bypass SNI Filtering on): tag set picker, editable Enabled and Default Color, Add Tag and Edit Tag sheets, swipe to remove, ErrorView with Open in Browser; pending on the owner: trying it in the app and against the live site (the tag set update request and the colour and weight edits are untested live), and the Account-screen snapshot scenarios, which are expected not to change; every item is now ported, so #462 can be archived once the branch is merged. **Merged 2026-11-22:** `port/462` merged into develop as `ac0888095` (the owner's decision to merge with the in-app, live-site, physical-device and snapshot checks above still pending); #462 thanked, retargeted to a temporary `pr-462` branch at dyphire's fork point and closed as merged by fast-forwarding it to dyphire's head `c2d404374`; `pr-462` and `port/462` deleted; dyphire's `57eebfcca` (Home top cards) and `cbe398971` (reader slider previews) deliberately not ported (owner decision). | Done: merged into develop (owner decision) | 2026-11-22 |

Follow-ups carried from the v3.0.0 close (owner decision 2026-12-09: acknowledged and carried, not fixed in v3.0.0):

| Category | Follow-up | Source |
|----------|-----------|--------|
| Visual review (Phase 19) | Render the first preview in `DownloadsView+Subviews.swift` in two locales with Xcode's preview tools and validate each response with `Scripts/visual/validate-preview.py`, the next time the owner is at the Mac with Xcode open | `19-UAT.md` test 1, deferred by the owner |
| CI (Phase 19) | Read the first scheduled UI tests run on main after develop reaches main: build and the four test jobs green, every skip named, the 10 NativeVisualPolicyUITests passing on iPhone and iPad | `19-UAT.md` test 3, deferred by the owner |
| Live check (Phase 19) | When a live page first breaks, read the live-check issue and the run after the fix: one `Live check: <Page> parser` issue with fixed-template text that closes on the next clean run | `19-UAT.md` test 4, deferred by the owner |
| Copy (Phase 18) | The 6 findings of `18-copy-check.py --readmes` (18-12) are superseded by Phase 20 | Phase 18, owner's close list |
| Release tooling | 3 `test_asc` `CertificateFailureTests` fail under the system Python 3.9.6 (an SSL handshake failure is reported instead of a certificate failure) and pass under Python 3.15.2 | `v3.0.0-MILESTONE-AUDIT.md`, owner's close list |
| Visual review | Stale committed page heights: `settings-pages-reading` en-large iPhone needs 972 pt (> 920) and de-accessibility5 iPhone dark 3330 pt (> 3237); `settings-pages-site-settings-error` de-accessibility5 iPhone dark 914 pt (> 912) | Owner's close list |
| Visual review | `run-snapshot-local.sh`: the first UI-test session races SpringBoard's accessibility load after its `defaults write`; it needs the reboot `hosted-simulator.sh` does | Owner's close list |
| Visual review | New iPadOS 27.2 simulators start in Windowed Apps, while the pin needs Full Screen Apps | Phase 05 truths 9 and 10 check (2026-12-09) |
| Visual review | `Scripts/visual/snapshot_advisory.py` raises `ValueError` on its last log line (`relative_to(ROOT)`) when the worktree's `.capture` is a symlink; the outputs are complete, only the final log line fails | Owner's close list |

Items acknowledged and deferred at milestone close, most recent first (v3.0.0 close, 2026-12-09: 59 items acknowledged
through `audit-open acknowledge`; the 11 rows of Phase 15's DEF-15 index table, which repeat entries already recorded
under their own headings, could not be acknowledged by the writer and were rewritten as plain lines, so they are not
listed here):

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| debug_sessions | artwork-continuous-clip | resolved-source-mask-with-landscape-seam-followup | 2026-12-09 | v3.0.0 |
| debug_sessions | continued-session-ends-on-first-gallery-completion | diagnosed | 2026-12-09 | v3.0.0 |
| debug_sessions | continued-session-gallery-count-basis | diagnosed | 2026-12-09 | v3.0.0 |
| debug_sessions | continued-session-subtitle-stuck-at-one-gallery | diagnosed | 2026-12-09 | v3.0.0 |
| debug_sessions | dark-xs-viewport-parity | resolved-original-coordinate-with-followup-seam-checkpoint | 2026-12-09 | v3.0.0 |
| debug_sessions | equal-viewport-glass-seam | checkpoint-equal-read-glass-seam | 2026-12-09 | v3.0.0 |
| debug_sessions | g-11-7-fetch-more-broken | investigating | 2026-12-09 | v3.0.0 |
| debug_sessions | ipad-ax5-downloads-seam | resolved-with-follow-up-artwork-extent | 2026-12-09 | v3.0.0 |
| debug_sessions | iphone-ax5-artwork-extent | resolved-extent-with-clip-verification-followup | 2026-12-09 | v3.0.0 |
| debug_sessions | phase-05-ipad-window-navigation | diagnosed | 2026-12-09 | v3.0.0 |
| debug_sessions | phase-05-layout-regressions | diagnosed | 2026-12-09 | v3.0.0 |
| debug_sessions | repair-unstartable-after-validate | diagnosed | 2026-12-09 | v3.0.0 |
| quick_tasks | slideshow-viewport-cap | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 260923-nnu-build-and-test-resolve-all-warnings-erro | incomplete | 2026-12-09 | v3.0.0 |
| quick_tasks | 261014-swift-64-migration | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261015-duo-session-record | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261022-comment-card-background | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261022-search-section-placeholders | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261028-hi0-adopt-native-bottom-bars-enforce-paralle | incomplete | 2026-12-09 | v3.0.0 |
| quick_tasks | 261029-cover-ratio | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-copy-audit | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-home-adaptive-tags-covers | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-home-poses-review | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-ipad-reload-row | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-live-text-review | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-phone-slideshow-review | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-remove-legacy-search-toggles | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-slideshow-dark-ceiling | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-slideshow-light-tint | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-tag-database-support | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261101-website-review | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-comment-parser | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-home-test-repairs | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-rating-display | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-readme-copy-audit | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-search-range-setting | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261102-tag-database-consolidation | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261103-test-plan-repairs | unknown | 2026-12-09 | v3.0.0 |
| quick_tasks | 261104-website-recapture | unknown | 2026-12-09 | v3.0.0 |
| uat_gaps | 01/01-COLORFUL-UAT.md | unknown | 2026-12-09 | v3.0.0 |
| uat_gaps | 03/03-UAT.md | passed | 2026-12-09 | v3.0.0 |
| uat_gaps | 04/04-UAT.md | passed | 2026-12-09 | v3.0.0 |
| deferred_items | 01/deferred-items.md: From 01-05 (DEP-03 markdown migration) - Acknowledgements still credit SwiftCommonMark, not swift-markdown. - ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 01/deferred-items.md: From 01-07 (DEP-07 Colorful update) - ColorfulView is deprecated upstream in Colorful 1.1.x with no ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 05/deferred-items.md: Deferred Items - AppPackage/Sources/TestingSupport/HTMLFilename.swift: the DownloadsFeatureTests build ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 14/deferred-items.md: Pre-existing flaky test (out of scope for plan 14-07) - Test: ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 14/deferred-items.md: Search success-bucket test coverage gap (surfaced by plan 14-12) - Gap: ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 14/deferred-items.md: updateDownloadDone has no expressible outcome (surfaced by plan 14-15) - Gap: DownloadsReducer has an ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 15/deferred-items.md: DEF-15-07 - AppPackage/Package.swift exceeds the 1000-line file_length ERROR limit - CLOSED, NOT A DEFECT ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-16 - AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings is not strict JSON: the ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-17 - AppPackage/Sources/HomeFeature: on the Home tab the Frontpage / Toplists thumbnail grid ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-18 - AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift + ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-19 - AppPackage/Sources/DetailFeature/DetailView+Subviews.swift ActionSection: the ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-20 - AppPackage/Sources/DetailFeature/DetailView+HeaderSection.swift download button: in the ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-21 - AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-22 - AppPackage/Sources/DetailFeature LinkColoredText (comment link runs): the ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-23 - AppPackage/Sources/DownloadsFeature/DownloadsView.swift swipe actions: on iOS 26 the ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-24 - AppPackage/Sources/HomeFeature Toplists section on the stubbed (offline) Home: the four ... | acknowledged | 2026-12-09 | v3.0.0 |
| deferred_items | 16/deferred-items.md: Found during 16-25 - AppPackage/Sources/DetailFeature/DetailView.swift (hermetic fixture Detail on the iOS ... | acknowledged | 2026-12-09 | v3.0.0 |

## Session Continuity

Last session: 2026-12-08T11:03:00.092Z
Stopped at: Phase 05 verification passed (05-UAT.md 13/13); all phases complete, next /gsd-complete-milestone v3.0.0
Resume file: None

Earlier stop (2026-10-13T10:50:00Z, historical): 17-06 revision re-shot, 16/16 captured (`.capture/17-06-t-native-*`); superseded by the owner's 2026-11-02 approval of the 192-image website set.

The dated feedback below is historical and superseded by the Phase 16 verification and final owner sign-off.

**2026-09-17 listening feedback (recorded 2026-09-17T12:00:44Z).** With repository documentation HEAD `e3471a8c8cd82c19050960ff479e396a0689f09c` and measured source `85ca55dabca079489ce3900d6d8c719861434d5c`, the user said:

> Mebibytes 聽起來沒錯
> PM 那句太長了我不太確定

W-34 is accepted only for MiB pronunciation; W-33 remains uncertain. The user separately accepted only the W-31 empty uploader button capsule under Button Shapes, not other blank controls. This is follow-up status, not phase or A11Y-02 approval.

**2026-09-18 owner decision follow-up (recorded 2026-09-17T16:01:34Z).** The user accepted D-25 finding #39 as an Apple native-search bug with no app fix requested; the nine-cell result remains eight pass cells plus one accepted finding. W-8, W-35, VO-3, and W-13 require root-cause investigation; W-38 awaits an operation demonstration. W-33 is in revision toward ordinary P M pronunciation; W-34 and W-31 retain their scoped confirmations. This does not approve the phase or A11Y-02.

D101–D103 (`43dc9a58ee0e999d7586128140a1a7e2fc1d541d`) correct Home card footnotes, Toplists uploader and
rating foregrounds. [Native verification](quick/261017-pjj-implement-b-home-sections-with-selected-/FOLLOW-UP-20261022.md)
passes two focused iPad UI cases and build/lint; review iPad is updated in place. D104 has
[three landscape slideshow proposals](sketches/002-landscape-slideshow/README.md) with portrait
preserved and no selection. Phase 17 owner gates and baselines remain unchanged.

D105–D106 (`971f5cc8f2b184637f5eca50609c36a22be4ef28`) implement the selected narrow landscape slideshow
and roomier Toplists information. [Verification and native screenshots](quick/261017-pjj-implement-b-home-sections-with-selected-/SLIDESHOW-A.md)
record 3/3 passing native iPad UI tests and clean build/lint. This supersedes D104's pending
selection; portrait, navigation and Phase 17 owner gates/baselines remain unchanged.

D107–D109 (`345b4c10795f478cbfd3b8028a9a558c3fb40085`) refine ranking spacing, slideshow aspect-fill and adaptive
tag backgrounds. [Native evidence and final-build scope](quick/261017-pjj-implement-b-home-sections-with-selected-/HOME-CELL-FINISHES.md)
record the three passing behavioral cases and final foreground-only visual verification. Review
iPad updated in place. D111 resolves the separate gradient proposal: adjust only tags in this pass,
retaining card-wide gradient brightness/color variation and title/metadata foregrounds. The observed
contrast limitation stays recorded; no additional source change or validation run is required.

D110 (`9179cf0d2586a58e7589c2001c0643949a8eec8d`) reproduces and fixes the comment preview background/frame mismatch.
[Investigation and native comparisons](quick/261022-comment-card-background/SUMMARY.md) record nine
passing test identities and sixteen render configurations; review iPad updated in place.

D112 (`69b823e23a9cf16670b22cdcf85a353db5a0507b`) aligns only the stacked comment metadata row to trailing. Two native
render tests pass with 16 configurations, plus clean lint/build and visual alignment checks.
[Evidence](quick/261022-comment-card-background/SUMMARY.md); review iPad updated in place.

D113 supplies [native slideshow tag container alternatives](sketches/003-slideshow-tag-containers/README.md):
Liquid Glass and regular Material, with six light/warm-dark/cool-dark captures. The comparison page
retains the native comparison. D114 below selects A; the D113 restoration is historical. No Phase 17
approval is implied.

D114 (`99260c1a69dc8e9a856fba1977227657543e7146`) implements the selected A Liquid Glass tags in both appearances.
The final source matches the reviewed prototype; fresh strict lint/native build pass and the review
iPad is updated normally. [Exact scope and evidence](sketches/003-slideshow-tag-containers/README.md).

D115 (`821907dcf566449c909a1988e6b99de7e0c812df`) switches Home Frontpage covers to aspect-fill for rich and compact arrangements.
Strict lint and a clean native build pass; the review iPad is updated normally. No new UI run is
claimed. [Exact scope and evidence](quick/261017-pjj-implement-b-home-sections-with-selected-/HOME-CELL-FINISHES.md).

D116 (`55ce5864e64364ff003a670c3b5ec1016a632f4c`) applies aspect-fill to Home Toplists covers in rich and compact arrangements.
Strict lint and a clean native build pass; the review iPad is updated normally. No new UI run is
claimed. [Exact scope and evidence](quick/261017-pjj-implement-b-home-sections-with-selected-/HOME-CELL-FINISHES.md).

D117 (`a1670c3b27f18608ace56a189bc0ccebb62d92d6`) brings slideshow Pages/Category closer; D118
(`8e9a8bf81e6fb7f9712bb61c2abe488c7e727b38`) uses official tab-placement and toolbar-title APIs to hide
Home's title only for iPad top tabs, restoring it when tabs move below. The owner-directed API
investigation, native resizing captures and two passing final-source UI tests are recorded in
[Home title/tab placement](quick/261017-pjj-implement-b-home-sections-with-selected-/HOME-TITLE-TAB-PLACEMENT.md).
Review iPad updated normally; Phase 17 review gates remain unchanged.


Website screenshot preparation is complete (192/192 verified; owner review pending): see `quick/261101-website-review/PLAN.md` and
`SUMMARY.md`. Owner revisions include tags-visible Home center, populated Comments, default
Filters, Chinese 全年齡/全年龄, screenshot-only enabled rating appearance, and the corrected
2026-10-31 adult selection. The local review is not publication or baseline approval.

Slideshow tags now exclude title-bracket duplicates and non-solid vote tiers, prioritize eligible
artist/group tags, and retain source order within the strong tier (owner confirmed). Focused tests
pass; one broader, tag-independent rich-card height assertion remains recorded for investigation.
See `quick/261101-website-review/SUMMARY.md`.

Both slideshow sets now have all 31 center candidates captured in light/dark (124 native iPhone Air
images), with paired local review and two original-image ZIPs. Full capture audit and browser review
checks pass; the existing 192-screen review remains intact. Owner selected centers 4284679 (nonexplicit) and 1320054 (explicit). See `quick/261101-website-review/SUMMARY.md`.

Frontpage review now has twenty native light-mode Home screenshots: ten seeded random arrangements
per group, with the approved center excluded from Frontpage. Capture audit and browser checks pass;
owner choice of each Frontpage version remains pending. See `quick/261101-website-review/SUMMARY.md`.

Owner Frontpage choices are applied to capture fixtures: nonexplicit version 05 and a custom explicit
six-gallery first viewport (4286547, 4294199, 4281489 / 4291491, 3760512, 3002185 in reading order).
Both centers remain fixed and fixtures validate. Custom explicit recapture and Toplists selection
remain pending; see `quick/261101-website-review/SUMMARY.md`.

### 2026-11-01 — slideshow tag translation review

Shared slideshow tags now use existing translation settings/data. Corrected the full-color
Traditional Chinese exception to match raw tag identity. Eight native light-mode screenshots
(four supported tag languages × two groups) are ready at
http://127.0.0.1:8774/tag-translations/; 31 focused tests passed. Current centers and Frontpage
choices preserved. See quick task `261101-website-review/SUMMARY.md`; owner visual review pending.

Website screenshot refresh is held at the owner’s request until the parallel app-copy update
finishes. The eight translated slideshow cards were approved; review-task changes are being committed.


### 2026-11-02 — complete website copy refresh

Owner released the copy-update hold. All 192 iPhone Air website coordinates were recaptured from
`b00a2873d`, with approved fixtures and unified tag database `v7.29536.1`. Native evidence audit
and all 192 browser routes pass; prior screenshots remain unchanged. New owner-review page:
http://127.0.0.1:8774/refresh-20261102/. No publication or baseline approval is implied.
See `quick/261101-website-review/REFRESH-20261102.md` for capture recovery and provenance.


### 2026-11-02 — global title preference and language-specific website review

Show Japanese Titles now applies across Home and shared gallery lists/grids, including downloads,
and Detail. Both title variants are retained; HTML list requests enrich titles through existing
batch metadata. 22 focused tests, builds and strict lint pass. Website captures use Japanese titles
for ko/ja/zh-Hant/zh-Hans, original titles for en/de; this is capture-only, not a new app default.
All 192 coordinates pass the capture audit. Review: http://127.0.0.1:8774/titles-20261102/.
See `quick/261101-website-review/TITLE-PREFERENCE-20261102.md`. Owner review remains pending.
