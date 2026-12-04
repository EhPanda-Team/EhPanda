---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T14:40:00Z
depth: standard
iteration: 11
files_reviewed: 86
files_reviewed_list:
  - .github/actionlint.yaml
  - .github/workflows/deploy-beta.yml
  - .github/workflows/deploy.yml
  - .github/workflows/marketplace-upload.yml
  - .github/workflows/publish-pal.yml
  - App/Info.plist
  - App/PrivacyInfo.xcprivacy
  - AppPackage/Sources/AnalyticsClient/AnalyticsClient.swift
  - AppPackage/Sources/AnalyticsClient/AnalyticsDefaultParameters.swift
  - AppPackage/Sources/AnalyticsClient/AnalyticsSignal+Level.swift
  - AppPackage/Sources/AnalyticsClient/AnalyticsSignal+Rendering.swift
  - AppPackage/Sources/AnalyticsClient/AnalyticsSignal.swift
  - AppPackage/Sources/AnalyticsClient/AnalyticsVocabulary.swift
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift
  - AppPackage/Sources/AppTools/GalleryURLParser.swift
  - AppPackage/Sources/DetailFeature/Moderation/CommentModeration.swift
  - AppPackage/Sources/DetailFeature/Moderation/ReportFormReducer.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+Execution.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+ExecutionSupport.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+Folders.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+Manager.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+PersistenceNormalize.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+PublicAPI.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+RetryHelpers.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+Scheduling.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+Testing.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+WholesaleAbsenceEvidence.swift
  - AppPackage/Sources/DownloadClient/DownloadClient+WorkingManifestReconciliation.swift
  - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersReducer.swift
  - AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingReducer.swift
  - AppPackage/Tests/AnalyticsClientTests/AnalyticsDefaultParametersTests.swift
  - AppPackage/Tests/AnalyticsClientTests/AnalyticsLevelGateTests.swift
  - AppPackage/Tests/AnalyticsClientTests/AnalyticsSignalRenderingTests.swift
  - AppPackage/Tests/AnalyticsClientTests/AnalyticsVocabularyTests.swift
  - AppPackage/Tests/AnalyticsClientTests/ContentLeakProbe.swift
  - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift
  - AppPackage/Tests/AppToolsTests/GalleryURLParserTests.swift
  - AppPackage/Tests/DetailFeatureTests/CommentModerationReducerTests.swift
  - AppPackage/Tests/DetailFeatureTests/ReportFormReducerTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadContinuedSessionRunProofTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadInterruptedRunWriteBackTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadLogPrivacyInvariantTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadSourceInventoryTests.swift
  - AppPackage/Tests/DownloadsFeatureTests/DownloadWholesaleAbsenceTests.swift
  - AppPackage/Tests/SettingFeatureTests/BlockedUsersReducerTests.swift
  - AppPackage/Tests/SettingFeatureTests/GeneralSettingReducerTests.swift
  - Config/Flavor.xcconfig
  - Config/Marketplace.xcconfig
  - Config/Signing.xcconfig
  - EhPanda.xcodeproj/project.pbxproj
  - README.md
  - READMEs/README.chs.md
  - READMEs/README.cht.md
  - READMEs/README.de.md
  - READMEs/README.jpn.md
  - READMEs/README.ko.md
  - Scripts/bump-version.sh
  - actions-tool/ExportOptions-marketplace.plist
  - actions-tool/altstore-add-version.jq
  - actions-tool/altstore-pal.template.json
  - actions-tool/altstore_languages.py
  - actions-tool/asc.py
  - actions-tool/marketplace-signing.sh
  - actions-tool/pal_publish.py
  - actions-tool/release-tag.sh
  - actions-tool/require-snapshot-gate.sh
  - actions-tool/tests/fixtures/add-version-golden/beta.input.json
  - actions-tool/tests/fixtures/add-version-golden/beta.output.json
  - actions-tool/tests/fixtures/add-version-golden/classic.input.json
  - actions-tool/tests/fixtures/add-version-golden/classic.output.json
  - actions-tool/tests/fixtures/add-version-golden/sidestore.input.json
  - actions-tool/tests/fixtures/add-version-golden/sidestore.output.json
  - actions-tool/tests/fixtures/adp/manifest.json
  - actions-tool/tests/fixtures/adp/signature
  - actions-tool/tests/fixtures/fake-gh/gh
  - actions-tool/tests/fixtures/pal-release-assets.json
  - actions-tool/tests/test_altstore_add_version.py
  - actions-tool/tests/test_asc.py
  - actions-tool/tests/test_no_apple_approved.py
  - actions-tool/tests/test_pal_publish.py
  - actions-tool/tests/test_privacy_manifest.py
  - actions-tool/tests/test_release_tag.py
  - actions-tool/tests/test_require_snapshot_gate.py
  - actions-tool/tests/test_source_templates.py
  - actions-tool/tests/test_workflows.py
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 11)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 86
**Status:** issues_found

## Summary

This is a full pass over everything Phase 20 changed, not only the delta since iteration 10. The scope is the union of the
phase evaluation scope (`check evaluation-scope`: the task commits of the plan SUMMARYs, 63 files that exist on disk), the
`key_files` of the SUMMARYs (the 20-09 download-client fixes and the 20-11 gate script, which the resolver did not list),
and the two PAL workflows that the post-plan `ci:` commits changed (`marketplace-upload.yml`, `publish-pal.yml`). Files
the phase removed or renamed (`deploy-pal.yml`, `ReportFormFeature.swift`, the ADP test fixtures that are now generated)
are replaced by their current names (`ReportFormReducer.swift`). Iteration 10 moved to `20-REVIEW.iter10.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Reading depth differs by kind. The Python tools, shell scripts, workflows, jq filter, source template, xcconfigs, plists,
the analytics vocabulary and the three reducers that send signals were read in full. The Swift download-client files
were read where the 20-09 commits (`6d209450e`, `1fe0989f5`, `a478910e1`, `52c5c7184`) changed them, not line by line
across their 500 to 1000 lines. The large test files (`test_asc.py`, `test_workflows.py`, the Swift test suites) were
checked through their results and the tests that pin the newest fixes, not read end to end.

What I checked, and found correct:

- **The newest fixes, `18315af66` and `04ae3a294` (`asc.py:464-482`, `:634-648`, `:702`, `:752`, `:807-812`, `:842`,
  `:940`, `:955-959`, `:988`).** `resource_id` refuses an item that is not a dict and an `id` that is missing, empty, null or not a
  string. `created_resource` refuses an answer that is not a dict, and a `data` that is missing, null or not an object.
  Every place that takes an ID from an App Store Connect answer goes through them: the create path and the reuse path of
  `ensure-version`, the build upload and its file, the build `wait-build` prints, each localization `whats-new` writes,
  and the open and the created review submission in `submit`. The check comes before the next call and before any
  print, so nothing reaches stdout, and the `AscError` goes through `main`'s handler. The create path's messages tell the
  operator that the object exists and to dispatch again, which is right: the next run finds it through `locate_version`.
  The `upload` checks come before any byte is sent. I read the 96 added test lines of `04ae3a294`: each of the four bad
  IDs (missing, null, empty, numeric) is covered per call site, with the exit code, the message, no traceback, empty
  stdout, no `None` in any request path and the calls that stop.
- **`asc.py` otherwise.** The allow-list, the retry rules (a read is resent after a loss, a 429 or a 5xx; a create never;
  a fixed-value PATCH after a loss only; a certificate failure never), the `links.next` host check, the part checks of
  `upload_parts`, the DER-to-JWT conversion, the token lifetime against the refresh interval, `send_submission`'s
  re-read after a lost submit, and `adp_id`'s UUID check.
- **`pal_publish.py`.** The zip path checks, the symbolic-link refusals, the manifest-against-ADP cross-check, the hash
  checks at fetch, staging and after upload, the D-26 check against `AltStore.json`, and the retrying push.
- **Workflows.** `marketplace-upload.yml` (the key is on disk only for the steps that name it; the reuse request is
  validated before any use of its input), `publish-pal.yml` (main only, the version checked before the key is written,
  the ADP ID checked again as a UUID before AltStore or the second job sees it, dry run by default), `deploy.yml` and
  `deploy-beta.yml` (the tag checks and their order).
- **Shell, jq and Python helpers.** `marketplace-signing.sh`, `release-tag.sh`, `bump-version.sh`,
  `altstore-add-version.jq`, `altstore_languages.py`, the PAL template and the export options.
- **Swift.** The hand-off scheme in `GalleryURLParser`, the analytics vocabulary, its levels and rendering (no payload can
  carry text), the first-launch completion signal's ordering after `apply`, and the moderation reducers.
- **Repository rules.** No home path, no AirBuild identifier, no message or card ID and no machine timezone in any
  reviewed file. The 13 unpushed commits are signed and carry `+0800`.
- **Runs.** `actions-tool`: 519 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known and
  unrelated).

## Info

### IN-01: A resource ID is checked to be a non-empty string, not to have the form of an ID

**File:** `actions-tool/asc.py:464`
**Issue:** `resource_id` accepts any non-empty string. The IDs it returns are printed to stdout and written by the
workflow to `$GITHUB_OUTPUT` (`build_id`, `version_id`; `marketplace-upload.yml:362`, `:376`) or into the step summary
(`upload_id`, the submission ID). A probe with a fake client confirmed that `wait-build` prints `b-1\nforged=1` for a
VALID build listed with that `id`, which the workflow would write as a second output line. The allow-list's pattern for
a path segment (`[A-Za-z0-9-]+`) refuses such a value later, but only for an ID that goes into a path. `upload_id` goes
into a request body first and into a path only after the whole `.ipa` has been sent. `adp-id` already holds its ID to a
pattern so that "nothing else can reach the workflow's outputs"; the other four IDs have no such guard. The data comes
from Apple over TLS, so this is hardening, not an open hole.
**Fix:** In `resource_id`, also require `re.fullmatch(r"[A-Za-z0-9-]+", value)` (the form the allow-list and the
`identifier` argument type already use) and fail with the caller's `problem` message.

### IN-02: Other parts of a listed resource are still read unchecked

**File:** `actions-tool/asc.py:834`, `:933`, `:935`, `:937`, `:589`, `:679`
**Issue:** The IDs are now checked, but the answers' shape around them is not. A probe confirmed three tracebacks
(a `KeyError`, exit 1, no `::error::` line):

- `whats_new` reads `item["attributes"]["locale"]` (`:834`): a localization listed without `attributes` ends in
  `KeyError: 'attributes'`, before anything is written.
- `submit` reads `item["attributes"].get("state")` (`:933`, `:937`) and `busy[0]['id']` / `['attributes']['state']`
  (`:935`): a listed submission without `attributes`, or a busy one without an `id`, ends in a `KeyError`.
- `upload`'s `describe_upload_issues` and the COMPLETE loop call `.get` on each entry of `errors`, `warnings` and
  `infos` (`:589`, `:679`): an entry that is not an object ends in an `AttributeError`, in the message that explains why the
  upload failed.

Each case fails before a write, so the effect is a traceback instead of a message, the same class as iteration 8's and
iteration 10's IN-01. `attributes_of` (`:603`) already exists for this.
**Fix:** Read these through `attributes_of(item)` and `resource_id`, and skip a non-dict entry in the upload issue
loops; add one test per site, as `04ae3a294` did for the IDs.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
