---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-29T00:00:00Z
depth: standard
files_reviewed: 81
files_reviewed_list:
  - .github/actionlint.yaml
  - .github/workflows/deploy.yml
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
  - AppPackage/Sources/DetailFeature/Moderation/ReportFormFeature.swift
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
  - actions-tool/tests/test_require_snapshot_gate.py
  - actions-tool/tests/test_source_templates.py
  - actions-tool/tests/test_workflows.py
findings:
  critical: 0
  warning: 6
  info: 5
  total: 11
  necessity: 1
status: issues_found
---

# Phase 20: Code Review Report

**Reviewed:** 2026-11-29
**Depth:** standard
**Files Reviewed:** 81
**Status:** issues_found

## Summary

The phase adds the marketplace (AltStore PAL) build, its App Store Connect client and signing scripts, the privacy manifest, the analytics level gate with the first-launch gate in `AppReducer`, comment moderation, and the download run-exit and Verify write-backs. I read every listed source file, the diffs against the phase base, and the `marketplace-upload.yml` the deploy workflow now calls (context only). The Python suite under `actions-tool/tests` passes (375 tests).

Nothing rises to a blocker. The analytics gating, the closed signal vocabulary, the first-launch ordering in `AppReducer` (both orders of age confirmation and launch preparation converge on one run of the deferred launch) and the download write-backs are sound. The write-backs only blank manifest hashes under the existing positive-signal guards and delete no folder, so the download-folder deletion invariant holds. The test census numbers in `DownloadSourceInventoryTests` and `DownloadLogPrivacyInvariantTests` add up against the source.

The defects are in the release pipeline's robustness and hardening: one announcement failure can strand the PAL upload, the App Store Connect key is on disk while untrusted build-time code runs, and `asc.py` dies on common transient network errors at a point where a rerun is impossible. There is also one project-convention violation and some stale or imprecise documentation.

## Warnings

### WR-01: A failed Telegram or Discord post blocks the AltStore PAL upload

**File:** `.github/workflows/deploy.yml:319` and `.github/workflows/deploy.yml:353-354`
**Issue:** `AltStorePAL` declares `needs: Deploy`, and the announcements are the last steps of `Deploy` (`Post release notes`, line 319). If Telegram or Discord is down, or a secret is wrong, `Deploy` fails after the GitHub release, the tag and the catalogue commit are already published. `AltStorePAL` is then skipped. A rerun of `Deploy` cannot recover, because `Check build number` rejects the already-published build. The only way to get the PAL build out is a hand dispatch of `marketplace-upload.yml`. A side channel that nothing else depends on should not gate the notarization submission.
**Fix:** Move the announcements into their own job and let both follow `Deploy`:
```yaml
  Announce:
    needs: Deploy
    # same runner and steps as today's "Post release notes"
  AltStorePAL:
    needs: Deploy        # no longer waits on the announcements
```
Pass the notes path and release URL through `Deploy`'s job `outputs`. Alternatively keep the step in `Deploy` and give it `continue-on-error: true`, since nothing downstream reads its result.

### WR-02: The App Store Connect API key is on disk and in the environment while `xcodebuild` runs build-time code from dependencies

**File:** `actions-tool/marketplace-signing.sh:154-165`, `.github/workflows/marketplace-upload.yml:114` and `:161-172`
**Issue:** The workflow header says `xcodebuild` runs "with no API key", but the `Write App Store Connect key` step runs before `Xcode archive`. `marketplace-signing.sh api-key` writes the `.p8` under `$RUNNER_TEMP` and appends `ASC_KEY_PATH` to `GITHUB_ENV`, so every later step inherits it, including the archive. The archive passes `-skipMacroValidation -skipPackagePluginValidation`, so Swift macros and SwiftPM plugins from third-party packages run unreviewed in that step. At that moment the process can read the individual API key, which carries the owner's full App Store Connect permissions, and also the distribution certificate imported into the temporary keychain. Only the signing material is removed after the export, the key stays until the final step. A compromised or malicious dependency release is the exposure.
**Fix:** The early `check-build` call is the only use before the upload. Write the key just for that step, remove it, and write it again after `Tear down signing`:
```yaml
- name: Check build number   # api-key, check-build, then: bash "$SIGNING_SCRIPT_PATH" teardown
- ... Set up signing, Xcode archive, Export .ipa, Tear down signing ...
- name: Write App Store Connect key   # again, right before "Upload to App Store Connect"
```
Do not export `ASC_KEY_PATH` through `GITHUB_ENV` for the build steps. Pass it to the steps that need it with `env:`. This also makes the header comment true.

### WR-03: `asc.py` lets common transient network errors escape, killing a run that cannot be rerun

**File:** `actions-tool/asc.py:233-253` (and `describe_errors`, line 301)
**Issue:** `request()` retries and wraps only `urllib.error.URLError`. `urllib` raises connection failures that happen after the request was sent (`RemoteDisconnected`, `ConnectionResetError`, a read `TimeoutError`, `IncompleteRead`) as raw exceptions, not as `URLError`. I confirmed this with a local server that closes the connection: the exception arrives as `RemoteDisconnected`, not `URLError`. `upload()` and `wait_build()` poll for up to 60 and 90 minutes through this path. One dropped connection in that window ends the process with a Python traceback instead of a retry, and without the `::error::` annotation `main()` produces. The upload has already happened by then, and `check-build` makes build numbers single-use, so rerunning the workflow is refused. The collaborator has to finish the version by hand in App Store Connect. Two related gaps: `json.loads(raw)` (line 249) raises `ValueError` on a non-JSON body, for example an HTML 502 from a proxy that outlasts the GET retries, and `describe_errors` raises `AttributeError` if an entry in `errors` is not an object.
**Fix:** Treat the transport family as one case and retry reads on it:
```python
except urllib.error.HTTPError as error:
    status, raw = error.code, error.read()
except (urllib.error.URLError, http.client.HTTPException, OSError) as error:
    self.note(method, path, 0)
    if method == "GET" and attempt < attempts:
        time.sleep(attempt * 5)
        continue
    reason = getattr(error, "reason", error)
    raise AscError(f"{method} {path} failed: {reason}") from None
```
Wrap `json.loads` so a bad body becomes an `AscError`. The poll loops in `upload()` and `wait_build()` should survive a few consecutive failed polls, because the state they wait for is already decided server-side.

### WR-04: `submit` can crash on a `null` relationship and submits other people's items

**File:** `actions-tool/asc.py:578-595`
**Issue:** Two problems in the open-submission branch.
1. `((item.get("relationships") or {}).get("appStoreVersion") or {}).get("data", {}).get("id")` breaks when the key exists with value `null`. `.get("data", {})` returns `None`, and `None.get("id")` raises `AttributeError`. A review submission item of another kind (for example a custom product page) has `appStoreVersion` with `data: null`, so a non-version item in the open submission turns into a traceback.
2. The code reuses any `READY_FOR_REVIEW` submission and then submits it. If someone prepared an unrelated draft there, for example items for another version, `PATCH submitted: true` sends all of those to review together with this release. Nothing checks the existing items before the final PATCH.
**Fix:**
```python
data = ((item.get("relationships") or {}).get("appStoreVersion") or {}).get("data") or {}
...
foreign = [item for item in items if (data_of(item).get("id")) != args.version_id]
if foreign:
    raise AscError(f"Review submission {submission_id} already holds other items; "
                   f"resolve it in App Store Connect before submitting.")
```
Create a fresh submission only when none is open, as today. Refuse, with a clear message, to submit one that holds anything besides this version.

### WR-05: New reducer `BlockedUsersReducer` breaks the project's `Feature` naming convention

**File:** `AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersReducer.swift:18`
**Issue:** `CLAUDE.md` requires reducers to carry a `Feature` suffix, and says this overrides TCA's default naming. The same phase adds `ReportFormFeature` and `CommentModerationFeature` correctly, but `BlockedUsersReducer` (and its test file `BlockedUsersReducerTests.swift`, plus `FirstLaunchReducer` outside this file list) are new types named the old way. Old types in the tree that predate the rule are a separate matter. This one is new in this phase, and a rename is cheapest now, before more call sites and the `SettingReducer` destination case depend on it.
**Fix:** Rename to `BlockedUsersFeature` and update the references, the test suite name and the file names. Do the same for `FirstLaunchReducer` while the type is new.

### WR-06: Impossible-state guard on `Deploy`'s job condition

**File:** `.github/workflows/deploy.yml:49`
**Category:** necessity
**Issue:** `if: github.event_name == 'workflow_dispatch'` guards a state that cannot occur. The workflow's only trigger is `on: workflow_dispatch` (`deploy.yml:11-12`), and `AltStorePAL` is a job of the same workflow, so `github.event_name` is always `workflow_dispatch` when `Deploy` is evaluated. The condition is dead weight and suggests to a reader that other triggers were once planned. The separate `Refuse to run off main` step is not part of this finding: a manual dispatch can still pick a non-`main` ref, so that guard defends a real state.
**Fix:** Remove the line. If a second trigger is ever added, the condition belongs with it.

## Info

### IN-01: Stale workflow reference in `Config/Marketplace.xcconfig`

**File:** `Config/Marketplace.xcconfig:2`
**Issue:** The header says the file is used by the `AltStorePAL` job in `.github/workflows/deploy.yml`. That job now only calls `marketplace-upload.yml`, which holds the archive, signing and upload steps (`marketplace-signing.sh`'s own header already says so). The reference sends a reader to the wrong file.
**Fix:** Name `.github/workflows/marketplace-upload.yml` (called by `deploy.yml`).

### IN-02: README statements about "nothing is sent" omit crash reporting

**File:** `README.md:35` (and the five translations under `READMEs/`)
**Issue:** The Analytics section says nothing is sent until the person chooses how much to share, and that builds from source send nothing. The privacy-manifest test documentation and `CrashReporter` state that crash reporting starts at launch under every analytics level, before any choice, and that reports are sent on the next launch after a crash. The README text is about TelemetryDeck usage data, so it is not false, but it never mentions crash reports at all, in any of the six languages. A reader will take "nothing is sent" as unconditional. The linked privacy policy may cover it, which I could not check from the repository.
**Fix:** Add one sentence to each language: crash reports (stack traces with device and build facts, scrubbed, not linked to the person) go to Sentry in official builds regardless of the analytics level. Alternatively scope the bold sentence explicitly to usage data.

### IN-03: `pal_publish.py` version check accepts a trailing newline

**File:** `actions-tool/pal_publish.py:78` and `:494`
**Issue:** `VERSION = re.compile(r"^...$")` is used with `.match`, and `$` also matches before a final newline, so `3.0.0\n` passes. The value comes from the ADP's `manifest.json` and is then used in a notes file name and a `gh api repos/.../releases/tags/<version>` path. Every other check in this module and in `asc.py` uses `re.fullmatch`.
**Fix:** `if not VERSION.fullmatch(version):` (or end the pattern with `\Z`).

### IN-04: JWT lifetime equals Apple's maximum exactly

**File:** `actions-tool/asc.py:74`
**Issue:** `TOKEN_LIFETIME = 1200` is Apple's 20-minute maximum. A runner clock a few seconds ahead of Apple's makes `exp` more than 20 minutes in Apple's time and the token is refused. The refresh at 900 s already renews tokens long before expiry, so the extra lifetime buys nothing.
**Fix:** Use a lifetime with margin, for example `TOKEN_LIFETIME = 1080`, keeping `TOKEN_REFRESH = 900` below it.

### IN-05: `check_build` formats a list that its own sort key tolerates but `join` does not

**File:** `actions-tool/asc.py:408` and `:412`
**Issue:** The sort key guards against `None` (`n and n.isdigit()`), but `", ".join(...)` raises `TypeError` if any build's `version` attribute is `None`, and `item["attributes"]` raises `KeyError` if a build has no attributes. Both only matter when Apple returns an unexpected shape, which is exactly when a clear error is most useful.
**Fix:** Filter first: `numbers = [v for v in (item.get("attributes", {}).get("version") for item in builds) if v]`.

---

_Reviewed: 2026-11-29_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
