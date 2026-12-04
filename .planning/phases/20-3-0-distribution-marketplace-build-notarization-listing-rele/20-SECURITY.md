---
phase: "20"
slug: "3-0-distribution-marketplace-build-notarization-listing-rele"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-11-30"
---

# Phase 20 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail. The register is the one the 14 plans
> authored at plan time (`<threat_model>` in each `20-NN-PLAN.md`); the evidence is the gsd-security-auditor's
> verification of 2026-11-30 at ASVS level 1, block on high. The audit of 2026-12-04 adds T-261204-01 to -10 for the
> code changed after `434b4f617` (the UAT fixes and review iteration 8's fix, up to `346d7e199`) and brings the rows
> that code touches up to date. Paths are repository-relative; record names are in this folder.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| share extension → app | the hand-off URL scheme (20-01) | gallery links |
| build → App Store Connect | the privacy manifest's declarations (20-01) | required-reason API use, collected data types |
| release workflow → published sources | build numbers users' stores compare (20-02) | AltStore, SideStore and PAL source entries |
| this machine → the organisation's GitHub | repository creation with the owner's sign-in (20-02) | repository settings |
| workflow → published PAL source | what AltStore PAL users' devices download and verify (20-03) | `AltStorePAL.json` |
| GitHub environment secrets → runner | signing certificate, profiles and API key (20-04, 20-06) | signing material, high |
| runner → App Store Connect | API calls under the owner's individual key (20-04, 20-08) | builds, versions, submissions |
| AltStore → runner, runner → GitHub release and `main` | the processed ADP, assets and the PAL source (20-05, 20-08) | signed app packages |
| collaborator's account ↔ agents | every Apple record and agreement (20-06) | account records |
| website → App Store Connect and users | URLs Apple and users rely on (20-07) | privacy and support pages |
| this machine → owner's devices | installs with the owner's signing (20-09) | development builds |
| designer handoff → listing, this machine → assets repository | decorated screenshots (20-10) | listing images |
| check runs → release | the snapshot gate's verdict as a release precondition (20-11) | check conclusions |
| app → TelemetryDeck | what leaves the device (20-12, 20-13) | analytics signals |
| Release build → users | what ships (20-14) | the app binary |
| hand dispatch → AltStore PAL upload | the `build` input of `marketplace-upload.yml` (2026-12-04) | a build number to submit |
| App Store Connect answers → client | `links.next` page links and error details that `asc.py` follows or prints (2026-12-04) | the API token's destination, log text |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-20-01 | Spoofing | a link handed to the wrong installed flavor | low | mitigate | own scheme per flavor (`Config/Flavor.xcconfig:14`, `Config/Beta.xcconfig:17`, `Config/Marketplace.xcconfig:24`); parser `AppPackage/Sources/AppTools/GalleryURLParser.swift:100` with `GalleryURLParserTests.swift:44,101`; CI matches app and extension schemes (`marketplace-upload.yml`) | closed |
| T-20-02 | Repudiation | manifest under-declares an API | medium | mitigate | grep-backed `actions-tool/tests/test_privacy_manifest.py`; CI refuses an archive without the manifest; App Store Connect accepted 3.0.0 (163) and processed 164 and 169 | closed |
| T-20-03 | Tampering | stamp missing or wrong in a channel | medium | mitigate | `App/Info.plist` reads `$(EHPANDA_DISTRIBUTION_CHANNEL)`; signed-build stamp checked in `marketplace-upload.yml`; `actions-tool/package-channel.sh` unchanged since before the phase; both archives checked (`20-01-SUMMARY.md`) | closed |
| T-20-04 | Denial of service | a repeated build number never offered as an update | medium | mitigate | check before tests in `deploy.yml` with `actions-tool/check-build-number.sh`; tests in `test_workflows.py`; bump from main's real highest (`20-02-RECORD.md`) | closed |
| T-20-05 | Repudiation | repository created without consent | high | mitigate | blocking checkpoint (`20-02-PLAN.md`); consent recorded (`20-02-RECORD.md`) | closed |
| T-20-06 | Tampering | tag operations slipping into workflows | medium | mitigate | `TagOperationTests` in `test_workflows.py` scan every step of every workflow; only `softprops/action-gh-release` sets `tag_name`. The guard now also catches refspec tag pushes and `gh api … refs/tags` (`a22cd9589`), and, since plan 20-15, there is no exception: no workflow runs a tag command (see Notes) | closed |
| T-20-07 | Tampering | entry pointing at a non-manifest URL | medium | mitigate | `actions-tool/altstore-add-version.jq`, `actions-tool/altstore_languages.py`; publish sets `downloadURL` to the manifest asset and checks the source (`actions-tool/pal_publish.py`) | closed |
| T-20-08 | Denial of service | stale Classic entitlements make AltStore refuse the app | medium | mitigate | the list is replaced (`altstore-add-version.jq`, `test_altstore_add_version.py`); since the owner decision of 2026-11-21 it comes from the project's `CODE_SIGN_ENTITLEMENTS` and `INFOPLIST_FILE`, held to `project.pbxproj` by `test_workflows.py` | closed |
| T-20-09 | Tampering | regression in Classic or SideStore output | medium | mitigate | golden byte comparison in `test_altstore_add_version.py` against `tests/fixtures/add-version-golden/` | closed |
| T-20-10 | Information disclosure | key or token in logs or artifacts | high | mitigate | log and record carry method, path, status, key ID and query-less part URL only (`actions-tool/asc.py`); `test_asc.py` greps output and record for every token segment and key line; no `secrets.` in `run`, no `set -x`; the key is off disk while `xcodebuild` runs (review WR-02, `marketplace-upload.yml`, `test_workflows.py`) | closed |
| T-20-11 | Elevation of privilege | code creating Apple records | high | mitigate | endpoint allow-list in `asc.py`, enforced before any request, tested in `test_asc.py`; manual signing only (`marketplace-signing.sh`, `ExportOptions-marketplace.plist`); no `allowProvisioningUpdates` in `.github` or `actions-tool`. The list covers upload, version, What's New, attach and submit (owner decisions 2026-11-26), none of which creates an app, bundle ID, certificate, profile, user or key | closed |
| T-20-12 | Information disclosure | keychain or key left on a runner | medium | mitigate | `if: always()` teardown steps in `marketplace-upload.yml`; work under `RUNNER_TEMP`, key written with umask 077, temporary keychain with a random password, teardown removes all and exits 0 (`marketplace-signing.sh`); tests in `test_workflows.py` | closed |
| T-20-13 | Spoofing | a non-reviewed dispatch using secrets | high | mitigate | `marketplace-upload.yml` runs in environment `app-marketplace` with the owner as required reviewer, checked live (`20-06-ACCOUNT.md`); `test_workflows.py` asserts the environment | closed |
| T-20-14 | Tampering | ADP altered in transit or by tooling | high | mitigate | `pal_publish.py` hashes on fetch, re-verifies, byte-copies with a hash, requires existing assets to match and downloads every upload again to compare; tests in `test_pal_publish.py`; the live run matched SHA-256 on all four (`20-08-SUBMISSION.md`) | closed |
| T-20-15 | Repudiation | assets attached to a release that is not the version's | medium | mitigate | `pal_publish.py` finds the release by tag only, requires a published release with an equal `tag_name`, never creates one; `test_pal_publish.py` | closed |
| T-20-16 | Denial of service | concurrent pushes to `main` | low | mitigate | five-attempt retry with a fresh `main` (`pal_publish.py`, `test_pal_publish.py`) | closed |
| T-20-17 | Elevation of privilege | agent creating Apple records | high | mitigate | account work done by the collaborator and the owner outside the agent (owner decision 2026-11-25, `20-06-PLAN.md`); the agent read through Helm only (`20-06-ACCOUNT.md`); CI-created versions need a per-run environment approval | closed |
| T-20-18 | Information disclosure | secret values in files or chat | high | mitigate | names-only checks (`20-06-ACCOUNT.md`); a repository and history scan found only the fake test keys | closed |
| T-20-19 | Repudiation | irreversible bundle ID chosen silently | high | mitigate | the owner confirmed on 2026-11-30 that `app.ehpanda.store` was approved before the app record was created (`20-06-ACCOUNT.md`) | closed |
| T-20-20 | Repudiation | submission with a dead support URL | medium | mitigate | `20-08-PLAN.md` depends on 20-07; the support URL, the GitHub repository page, was live throughout (`20-07-WEBSITE.md`) | closed |
| T-20-21 | Spoofing | "Apple-approved" claims | low | mitigate | `actions-tool/tests/test_no_apple_approved.py`; page grep in `20-07-WEBSITE.md` | closed |
| T-20-22 | Repudiation | submission without consent | high | mitigate | 3.0.0 submitted by the collaborator on the owner's decision (`20-08-SUBMISSION.md`); CI submits only inside `app-marketplace`, and `submit` defaults to false on a hand dispatch (`marketplace-upload.yml`, `test_workflows.py`). Since `ac7fdc444` a hand dispatch can also submit an uploaded build with the `build` input; that path needs `submit` on and runs in the same job and environment (T-261204-02) | closed |
| T-20-23 | Denial of service | early submission consumes 3.0.0 | medium | mitigate | 3.0.0 was submitted once, with the final build 163 after the Classic release (D-26); `deploy.yml` (`needs: Deploy`) and `pal_publish.py` (Classic must list the same build) guard the order | closed |
| T-20-24 | Tampering | ADP layout differs from assumption | medium | mitigate | the real layout was recorded, the one difference (encrypted variants) failed closed, the fixture now has the real layout (`9803c7bdf`) and a dry run rebuilds `main`'s source byte for byte (`20-08-SUBMISSION.md`). The first update ADP (3.1.0) added deltas; the check failed closed in `Publish` before any upload (dry run 47310832190) and `ba81019db` publishes them under the same checks (T-261204-06) | closed |
| T-20-25 | Information disclosure | personal data in shared screenshots or logs | low | mitigate | evidence with device names or adult content stays out of the repository (`20-09-DEVICE.md`); no UDID, serial, email or account data in the record | closed |
| T-20-26 | Repudiation | install without consent | medium | mitigate | blocking checkpoint per device (`20-09-PLAN.md`); consent recorded per device (`20-09-DEVICE.md`) | closed |
| T-20-27 | Tampering | store picture showing content other than the approved scenario | medium | mitigate | superseded: 20-10 closed on the designer's set the owner approved (`20-10-SUMMARY.md`, `20-VALIDATION.md` row 20-10-02); there is no render pipeline, and the picture content is covered by T-20-28's approval | closed (superseded) |
| T-20-28 | Repudiation | listing published without approval | high | mitigate | the owner's approval of the PAL screenshots (`20-10-SUMMARY.md`); the decision to keep the Classic copy (D-25 dropped, `20-08-SUBMISSION.md`) | closed |
| T-20-29 | Tampering | release of a commit whose gate did not pass | medium | mitigate | superseded: the gate is off in the release workflows since 3.0 (owner decision 2026-11-11, extended 2026-11-30, `20-11-GATE.md`); accepted risk AR-02 | closed (accepted) |
| T-20-30 | Spoofing | a same-named check from another workflow | low | mitigate | superseded with T-20-29; the app-and-name match stays in `actions-tool/require-snapshot-gate.sh` for when the gate returns; accepted risk AR-02 | closed (accepted) |
| T-20-31 | Information disclosure | a parameter carrying content | high | mitigate | per-signal rules table and sign-off in `20-12-VOCABULARY.md`, committed (`ac03a2ca6`) before the first code commit (`b46bc23e7`) | closed |
| T-20-32 | Information disclosure | moderation data in parameters | high | mitigate | closed enums rendered as raw values (`AppPackage/Sources/AnalyticsClient/AnalyticsVocabulary.swift`, `AnalyticsSignal+Rendering.swift`); `ContentLeakProbe` used across the analytics, comment-moderation and report-form tests | closed |
| T-20-33 | Repudiation | signals before consent | high | mitigate | every new signal is `.basic` (`AnalyticsSignal+Level.swift`); `AnalyticsLevelGateTests` prove nothing before a level and nothing at Minimal | closed |
| T-20-34 | Elevation of privilege | test or capture code active in Release | high | mitigate | scan both flavors with the launch probe (`Scripts/visual/verify-release.py`). The 20-14 scan ran on `3c844a2bd`, 75 commits before 3.0.0; by owner decision the re-scan covered `develop` (2026-11-30, `20-14-RELEASE-SCAN.md`). It found the capture identifier `capture_diagnostics` in Release (added 2026-11-22, after 3.0.0); with `b0ec7a0f2` both flavors pass with 0 findings, Release alive and the Debug control ended under the probe. 3.0.0 itself: accepted risk AR-01 | closed |
| T-20-35 | Tampering | a published tag repointed at other code (`git tag -f`, force push) | high | mitigate | no tag write in any step or script: `FORBIDDEN` in `test_workflows.py` has no exception and `git grep` finds no `git tag` or tag push in `.github` or `actions-tool` outside tests; the tag is created by the release step on `github.sha`; `release-tag.sh` only reads (20-15) | closed |
| T-20-36 | Tampering | a release reusing a tag already on another commit | high | mitigate | `release-tag.sh release` stops `deploy.yml` before the archive; `verify` runs after the release and before the sources are written. Run against the real remote: `release 3.0.0` on another commit fails with exit 1; `test_release_tag.py` (20-15) | closed |
| T-20-37 | Spoofing | two betas sharing one tag and one asset | medium | mitigate | one `x.y.z-beta.<n>` per commit, reuse only on the same commit, `verify` after the release (`deploy-beta.yml`); against the real remote `beta 3.1.0` prints `3.1.0-beta.1` for its commit and `3.1.0-beta.2` for another (20-15) | closed |
| T-20-38 | Denial of service | the 3.1.0 beta holding `refs/tags/3.1.0` blocks a 3.1.0 release | medium | accept | superseded: the owner renamed the beta's tag to `3.1.0-beta.1` by hand (`434b4f617`), 3.1.0 was released with `refs/tags/3.1.0` on its built commit `74675e229` (Deploy run 46385995556, `20-UAT.md` test 5), and a beta can no longer take a release's tag: `release-tag.sh beta` gives `x.y.z-beta.<n>` (T-20-37; checked 2026-12-04 against the real remote: `beta 3.1.1` gives `3.1.1-beta.1`). The verification beta release and its tag were deleted at the owner's request after UAT test 5, so the beta asset URL that `AltStoreBeta.json` lists now answers 404 (see the notes) | closed (superseded) |
| T-261130-epk-01 | Information disclosure | the owner's individual key in `ProcessADP` | high | mitigate | secrets only in `app-marketplace`; `api-key` writes the key with umask 077 and returns only its path as a step output; only "Read the ADP ID" takes it; `teardown` runs under `if: always()` right after the read, before the record upload and the AltStore call (`publish-pal.yml`, `marketplace-signing.sh`; tests in `test_workflows.py`) | closed |
| T-261130-epk-02 | Elevation of privilege | `asc.py` `ALLOWED` | high | mitigate | each entry is matched with `re.fullmatch`, and an ID segment is `[A-Za-z0-9-]+`. The list has 18 entries (`asc.py:118`): 17 at the 2026-11-30 audit, including the ADP GET, plus `PATCH /v1/appStoreVersions/{id}` (`64018e186`; T-261204-01). It has no ADP create or change, no DELETE, and nothing that creates an app, bundle ID, certificate, profile, user or key. Pinned entry for entry by `test_the_allow_list_is_exactly_what_the_commands_call` and checked by `test_the_allow_list_has_no_record_making_endpoint` (`test_asc.py`) | closed |
| T-261130-epk-03 | Tampering | the `version` dispatch input | high | mitigate | reaches the shell only through `env`, checked against `^[0-9]+(\.[0-9]+){1,2}$` before the key is written; `asc.py` checks it again | closed |
| T-261130-epk-04 | Tampering | the ADP ID into outputs, the AltStore body and URL | high | mitigate | `adp-id` prints only a bare UUID; "Check the ADP ID" checks it again before AltStore and `Publish`; `pal_publish.py` keeps its check and quotes the URL part | closed |
| T-261130-epk-05 | Spoofing | AltStore `POST /adps` | medium | mitigate | fixed https host; `ALTSTORE_API_URL` refused unless a loopback fake and never set in the workflows (`grep` finds it in no workflow); the body is the ADP ID only | closed |
| T-261130-epk-06 | Repudiation | the call record of `ProcessADP` | medium | mitigate | `ASC_CALL_RECORD` set with the key; the record is uploaded under `if: always()` as `asc-call-record-<version>-publish` | closed |
| T-261130-epk-07 | Elevation of privilege | `Publish` (deploy key, `contents: write`) | high | mitigate | `needs: ProcessADP`, no environment, names only `DEPLOY_KEY` and the repository variable (`grep` of `secrets.` and `vars.` in `publish-pal.yml`); tests pin it | closed |
| T-261130-epk-08 | Denial of service | publishing a version Apple has not accepted | low | mitigate | a 404 or `data: null` fails `ProcessADP`, so `Publish` never starts | closed |
| T-261130-epk-09 | Information disclosure | the ADP ID in logs and the summary | low | accept | an identifier AltStore shows; no credential. The acceptance was made at plan time (`261130-epk-PLAN.md`), and the Accepted Risks Log has no entry for it. Until the owner records one, it stays open below the high threshold; it is not accepted on the owner's behalf | open — below high threshold (non-blocking) |
| T-261204-01 | Elevation of privilege | `PATCH /v1/appStoreVersions/{id}`, the 18th allow-list entry (`64018e186`) | high | mitigate | only `reuse_version` sends it (`asc.py:712`). The body is `type: appStoreVersions` with the version's own ID. Its attributes are only `reviewType` and `releaseType`, taken from the constant `NOTARIZATION_VERSION_SETTINGS` (`asc.py:708`), and only those that differ. It is sent only for a version in an editable state, after the ID check (T-261204-05). An answer that keeps another value is refused. Tests: `test_ensure_version_switches_both_attributes_in_one_patch` pins the whole body; `test_a_version_that_is_already_right_is_not_patched` and `test_a_non_editable_version_is_not_patched` | closed |
| T-261204-02 | Tampering | the `build` dispatch input of `marketplace-upload.yml` (`ac7fdc444`) | high | mitigate | declared for `workflow_dispatch` only, so the call from `deploy.yml` cannot pass it. It reaches the shell only through `env` (`BUILD_INPUT`); no `run:` block in the workflow holds a `${{ }}` expression. `Check the reuse request` (`marketplace-upload.yml:107`), the first step after the checkout, refuses the run unless `submit` is on and the input matches `^[0-9]+$`, before any output is written. `asc.py` checks it again as a whole number (`number`), and `wait-build` finds the build only for the app, the project's version and that number. The job runs in `app-marketplace` (reviewer). Test: `test_a_reuse_run_submits_an_uploaded_build_and_builds_nothing` | closed |
| T-261204-03 | Repudiation | a reuse run submitting a build other than the release's (`ac7fdc444`) | medium | mitigate | the run submits only a build App Store Connect lists as VALID for the project's version and the given number (`wait-build`). The PAL source can list it only if `AltStore.json` on `main` lists that version with the same build: `pal_publish.py` refuses otherwise (D-26, `test_a_version_the_classic_source_does_not_list_is_refused`). The dispatch needs the environment reviewer's OK | closed |
| T-261204-04 | Information disclosure | `links.next`: a page link that sends the API token elsewhere (`0b18a2d5a`) | high | mitigate | `Client.link_target` (`asc.py:353`) follows a link only on the API's own scheme and host, under its base path. The link's path then goes through `request`, so the allow-list applies, and its query is re-encoded. `list_all` stops after `MAX_PAGES` (20) pages. Tests: `test_the_fallback_follows_the_next_page_of_the_list`, `test_a_next_page_link_to_another_host_is_not_followed`, `test_a_next_page_link_to_a_path_off_the_allow_list_is_refused`. Probe run on 2026-12-04 (not a committed test): http, `host@evil` userinfo, another port, a scheme-relative link, a relative link and a non-string were all refused; a host in other letter case was followed; `../../users` was refused by the allow-list; the page bound stopped at 20 | closed |
| T-261204-05 | Tampering | a listed version without an ID handed on as the text `None` (review iteration 8, IN-01) | low | mitigate | `reuse_version` refuses an ID that is not a non-empty string, after the state check and before the PATCH or any print (`asc.py:727`, `346d7e199`); `adp-id` has the same check (`asc.py:951`). Tests: `test_ensure_version_refuses_a_listed_version_without_an_id` (missing, empty and non-string IDs; only the GET is sent; nothing on stdout), `test_a_refused_create_that_finds_a_version_without_an_id_fails_clearly`, `test_adp_id_refuses_a_listed_version_without_an_id` | closed |
| T-261204-06 | Tampering | an update ADP's deltas published to the PAL source (`ba81019db`) | medium | mitigate | `manifest_packages` (`pal_publish.py:306`) requires `variants` and `deltas` to be lists whose entries each have an `.ipa` `assetPath`. The manifest must list at least one variant and no path twice, and exactly the `.ipa` files the ADP has (`pal_publish.py:345-356`). Deltas go through the same byte-copy and SHA-256 checks as variants: at fetch, at staging, against an existing asset and after upload. The source's `size` stays a variant's. Tests: `test_an_updates_adp_publishes_its_deltas_with_its_variants`, `test_a_delta_the_manifest_does_not_list_is_refused`, `test_a_delta_the_manifest_lists_but_the_adp_lacks_is_refused`, `test_a_manifest_whose_variants_or_deltas_are_malformed_is_refused`, `test_an_updates_adp_keeps_its_deltas_unchanged` | closed |
| T-261204-07 | Tampering | the dry-run flag of `Publish to AltStore PAL` under the runner's bash 3.2 (`d5d10df18`) | medium | mitigate | `dry_run` defaults to true (`publish-pal.yml:41`); only the exact value `false` leaves out `--dry-run`. The empty array expands with `${dry_run[@]+"${dry_run[@]}"}` (`publish-pal.yml:217`), so the step neither fails nor drops the flag. Test: `test_the_publish_step_runs_in_the_runners_bash_with_and_without_dry_run` runs the step in `/bin/bash` with both values | closed |
| T-261204-08 | Information disclosure | Apple's error details in logs and the call record (`f35d9b3f4`) | low | mitigate | `describe_error` (`asc.py:441`) prints only the `code`, `title` and `detail` strings of the answer's errors and of `meta.associatedErrors`. The message carries the method and path, never a header or the token, and a shape it does not expect is skipped. Tests: `test_associated_errors_are_rendered_with_their_resource`, `test_associated_errors_of_an_unexpected_shape_are_ignored_not_fatal` | closed |
| T-261204-09 | Elevation of privilege | a notarization version released on approval instead of by hand (`64018e186`) | medium | mitigate | Apple refuses a manual release setting for a notarization version (`RELEASE_TYPE_NOT_ALLOWED`), so `ensure-version` uses `AFTER_APPROVAL` (`asc.py:766`). A submission still needs `submit` on inside `app-marketplace` (T-20-22). Users get a version only through `AltStorePAL.json`, which only the `Publish` job of `publish-pal.yml` writes: a hand dispatch on `main`, after `ProcessADP` in `app-marketplace`, with `dry_run` on by default (T-261130-epk-07, T-261204-07) | closed |
| T-261204-10 | Repudiation | the release announcement split into two Telegram posts (`210ee2204`) | low | mitigate | the loop (`deploy.yml:364`) runs under `set -euo pipefail` with `curl --fail-with-body`, so the English post goes out only after the 繁體中文 one succeeded; each post has its own file. The bot token stays in `env` as before. `release_notes.py telegram` accepts only `zh-Hant` and `en`. Tests: `test_telegram_gets_two_posts_traditional_chinese_first_then_english`, `test_a_failed_first_telegram_post_stops_before_the_second` | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-01 | T-20-34 | The shipped 3.0.0 build (tag `0b15a14bc`) was not scanned itself: the 20-14 scan ran 75 commits earlier. 3.0.0 is already out, and the UI-test sources changed in between are `#if DEBUG`-guarded. The current `develop`, which the next release ships from, is scanned instead. | owner | 2026-11-30 |
| AR-02 | T-20-29, T-20-30 | The release workflows do not require Phase 19's snapshot gate, since 3.0 and for later releases until the owner restores it. A release can ship a commit whose screenshot check did not pass. | owner | 2026-11-30 |

*Accepted risks do not resurface in future audit runs.*

---

## Notes outside the register

Recorded for the owner; none counts toward `threats_open`.

- **The tag-move exception (T-20-06), closed.** `deploy.yml` used to force-move the release tag onto the source update commit. Plan 20-15 (D-27) removed it: a release is tagged once on the commit it was built from, a beta has its own `x.y.z-beta.<n>` tag, and the tests allow no exception.
- **The individual App Store Connect key.** Since the owner decisions of 2026-11-26, CI holds the owner's individual key with the owner's full permissions, not the App Manager team key the plans assumed. The allow-list and the key-off-disk rule limit what the code does with it; a leaked key would expose more.
- **Environment review.** `app-marketplace` has no deployment branch policy, admins can bypass it, and `prevent_self_review` is false while agents run `gh` as the reviewer's own account, so a review cannot tell an agent from the owner. `publish-pal.yml` uses `DEPLOY_KEY` outside any environment by recorded owner decision (`20-CONTEXT.md`), on `main` only, with `dry_run` on by default.
- **Secrets set by the agent.** On 2026-11-22 the agent set `DISTRIBUTION_CERTIFICATE` and `APPLE_TEAM_ID` from the owner's files on the owner's instruction (`.planning/STATE.md`); the values were re-set on 2026-11-26.
- **Run 46245014319** (2026-11-29, `submit` on) created version 3.1.0 for notarization and left an open review submission with no 3.1.0 Classic release; its approver is only in GitHub's deployment history.
- **Leftovers below the threshold.** Profiles under `~/Library` survive only a killed runner (T-20-12); the install with the `[]` entitlements list was done by the owner and completed (UAT check 1; T-20-08); the privacy URL entered for 3.0.0 is not recorded (T-20-20).
- **Plan-time acceptances (2026-12-04).** The plans set two `accept` dispositions without an Accepted Risks Log entry: T-20-38 and T-261130-epk-09. T-20-38 is now superseded, because a beta can no longer take a release's tag. T-261130-epk-09 stays open below the threshold until the owner records it; this audit accepts nothing on the owner's behalf.
- **The `build` input when `deploy.yml` calls the workflow (2026-12-04).** `inputs.build` is not declared for `workflow_call`, so in the call from `deploy.yml` it is null. GitHub's loose comparison treats null as equal to `''`, so the reuse check is skipped and every build step runs. No release has taken that path since `ac7fdc444`; the next release is the first to run it. The dispatched path is the one UAT test 2 proved.
- **The ID of a newly created version (2026-12-04, not registered).** `ensure_version`'s create path prints `created["data"]["id"]` without the check `reuse_version` has (T-261204-05). A 201 with no `data` fails with a traceback. A null ID would print `None`, and the later calls would then send `/None` as the version's ID. No App Store Connect ID has that form, so they would most likely be refused, and no other resource is named. This is the same class as review iteration 8's IN-01, on the path where App Store Connect itself returns the ID; it is recorded for the owner and does not count toward `threats_open`.
- **Dead beta download link (2026-12-04).** `AltStoreBeta.json` on `develop` (3.1.0 (171)) and on `main` (3.1.0 (169)) names `.../releases/download/3.1.0-beta.1/EhPanda-Beta.ipa`, which answers 404 since the verification beta was deleted at the owner's request. Beta users see a dead link until the next beta or a cleanup.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-30 | 34 | 29 + 4 superseded | 1 | gsd-security-auditor (claude-opus-5-5) |
| 2026-11-30 | 34 | 34 (4 superseded, 2 accepted as AR-01 and AR-02) | 0 | orchestrator: owner decisions, `develop` Release isolation re-scan, `b0ec7a0f2`, `a22cd9589` |
| 2026-11-30 | 47 | 47 (4 superseded, 2 accepted as AR-01 and AR-02) | 0 | verification run: T-20-35 to T-20-38 (plan 20-15) and T-261130-epk-01 to -09 (quick 261130-epk) checked against the code at `434b4f617` |
| 2026-12-04 | 57 | 56 (5 superseded, 2 accepted as AR-01 and AR-02) | 1 below high (T-261130-epk-09), 0 blocking | gsd-security-auditor, run inline: T-261204-01 to -10 for the code changed after `434b4f617` (up to `346d7e199`), checked against the code at `fc2d72a9a` (`actions-tool` suite 512 tests, only the 3 known `CertificateFailureTests` fail); T-20-22, T-20-24, T-20-38 and T-261130-epk-02 brought up to date |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [ ] Accepted risks documented in Accepted Risks Log (T-261130-epk-09, low and non-blocking, awaits the owner's entry)
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-30; re-audited 2026-12-04 (`threats_open: 0`)

## Security Audit 2026-11-30

| Metric | Count |
|---|---|
| Threats found | 47 |
| Closed | 47 |
| Open | 0 |

## Security Audit 2026-12-04

| Metric | Count |
|---|---|
| Threats found | 57 |
| Closed | 56 |
| Open | 1 |
