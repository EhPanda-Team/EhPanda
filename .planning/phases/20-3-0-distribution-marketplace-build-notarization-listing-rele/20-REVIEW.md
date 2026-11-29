---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 2
files_reviewed: 22
files_reviewed_list:
  - .github/workflows/deploy.yml
  - .github/workflows/marketplace-upload.yml
  - actions-tool/asc.py
  - actions-tool/marketplace-signing.sh
  - actions-tool/pal_publish.py
  - actions-tool/tests/test_asc.py
  - actions-tool/tests/test_pal_publish.py
  - actions-tool/tests/test_privacy_manifest.py
  - actions-tool/tests/test_workflows.py
  - Config/Marketplace.xcconfig
  - AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchFeature.swift
  - AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift
  - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersFeature.swift
  - AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift
  - AppPackage/Sources/SettingFeature/SettingPath.swift
  - AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift
  - AppPackage/Tests/SettingFeatureTests/BlockedUsersFeatureTests.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog+Browsing.swift
  - AppPackage/Tests/VisualSnapshotTests/Matrix/TracerSnapshotTests.swift
findings:
  critical: 0
  warning: 0
  info: 4
  total: 4
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 2)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 22
**Status:** issues_found

## Summary

I reviewed the changes in `b56867d17..HEAD` to the 22 listed files, and read the README changes of the same range for accuracy. The 11 iteration-1 findings are all resolved, and the fixes did not break anything I could find. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (399 tests) and `actionlint` is clean on `deploy.yml` and `marketplace-upload.yml`. I ran no Swift build or simulator command, as instructed. The Swift changes are mechanical renames, and `git grep` finds no `FirstLaunchReducer` or `BlockedUsersReducer` outside `.planning`.

What I checked against the review brief:

- **`Announce` job.** `Deploy.outputs.notes_path` (a repo-relative path) and `release_url` (the release page URL) cannot contain a registered secret, so GitHub's rule that drops job outputs containing secrets does not touch them. `Announce` needs only `Deploy`, as does `AltStorePAL`, so a failed post can no longer skip the PAL upload. `Announce` checks out the dispatch commit, which holds `ReleaseNotes/<version>.md` and `actions-tool/`, and recreates `/tmp/action-builds` itself, so it depends on nothing left in `Deploy`'s workspace. Both outputs reach `env:` only, never an inline `run:` interpolation, so no injection. "Re-run failed jobs" on `Announce` alone still sees `Deploy`'s outputs.
- **Masked step output.** `key_path` contains the `APP_STORE_CONNECT_KEY_ID` secret. GitHub drops secret-bearing outputs only when they cross a job boundary (job `outputs:`). A step output read by a later step of the same job, through `${{ steps.<id>.outputs.* }}` in its `env:`, keeps its real value; logs show it masked. This is the same path any token produced by an earlier step takes, so `ASC_KEY_PATH` reaches `asc.py`. If the output were ever empty, `asc.py` stops at once with `Missing environment: ASC_KEY_PATH`, so it fails closed.
- **Key write and remove order.** Key written, `Check build number` (repo code only), `Remove the key before the build` (`if: always()`), then `Install iOS 27 Platform`, `Set up signing`, `Xcode archive`, `Export .ipa file`, `Tear down signing` (`if: always()`), key written again, upload and the `asc.py` steps, `Upload the call record`, `Remove the API key` (`if: always()`). No xcodebuild or `nick-fields/retry` step runs with the key on disk. A failure at any point leaves either no key or a key the next `always()` step removes. `teardown` is idempotent and safe before anything exists, and the work folder is recreated by `setup` and `api-key`. `ASC_CALL_RECORD` stays in `$RUNNER_TEMP` outside the removed folder, so the call record survives.
- **Retry semantics in `asc.py`.** A non-GET never reaches the retry branch: both the lost-connection path and the 429/5xx path require `method == "GET"`. A lost non-GET raises `AscTransientError` after one send, and `test_a_create_is_never_sent_twice_after_a_lost_connection` asserts one request. `Tolerance` wraps only the two poll GETs, resets on a good poll, and re-raises non-transient errors at once.
- **Tests.** Each change has tests that exercise it, and the workflow tests pin the new step order, the step-output hand-off and the three-job shape.

Nothing rises to a blocker or a warning. The four items below are small and none of them affects a release.

## Info

### IN-01: `APPLE_TOKEN_MAXIMUM` is used only by tests, and the test that uses it cannot fail on a real skew

**File:** `actions-tool/asc.py:75`, `actions-tool/tests/test_asc.py:274-285`
**Issue:** `APPLE_TOKEN_MAXIMUM` is read by nothing in production code. It exists so a test can state Apple's limit. The test loop over `skew` in `(0, 30, 60, 120)` only checks `exp - now_base <= 1200` for `now = base + skew`. That is `TOKEN_LIFETIME + skew <= 1200`, which restates `1080 + 120 <= 1200` and passes for any constants that satisfy the single `assertLessEqual(TOKEN_LIFETIME, APPLE_TOKEN_MAXIMUM - 120)` below it. The loop adds nothing, and the "clock up to two minutes ahead" claim is the one inequality.
**Fix:** Drop the loop and keep the one assertion with a comment that a 120 second margin is the tolerated skew. Keep the constant only if production code uses it, for example `assert TOKEN_LIFETIME <= APPLE_TOKEN_MAXIMUM - 120` at import time.

### IN-02: The `submit` refusal says "other items" when the cause can be an unreadable item

**File:** `actions-tool/asc.py:659-663`
**Issue:** `foreign` also holds an item that has no `relationships` at all, or an `appStoreVersion` relationship without `data` (the test `"an item without relationships"` pins this). That is a fail-closed choice and a sound one. The message, though, tells the operator the submission "already holds items other than version ...", which sends them to look for someone else's draft in App Store Connect when the real cause may be that the API did not return the linkage for this version's own item. The item's ID is not in the message either.
**Fix:** Name the offending item IDs and say what was seen, for example `items i-1, i-2 are not version {version_id} or could not be read`. The wording then covers both cases and the operator knows which items to open.

### IN-03: Idempotent PATCHes after the upload are never retried, so one dropped call still strands a run that cannot be repeated

**File:** `actions-tool/asc.py:263-266`, `:622`, `:628`, `:676`
**Issue:** This is what is left of iteration-1 WR-03, and it follows the stated rule that a non-GET is never sent twice. After the upload, `check-build` refuses the build number, so a failed workflow cannot be rerun. `whats-new`, `attach-build` and the final `submitted: true` are PATCHes that set a value, so sending one again after a lost response cannot create a duplicate. A single dropped connection on one of them ends the run and leaves the version for the collaborator to finish by hand. This is a design choice, not a defect, and POST creates must stay unretried.
**Fix:** If the owner wants it: let `request()` take `idempotent=True` for those three PATCH calls and retry them like a GET. Otherwise add one line to the workflow summary or the `asc.py` header saying the post-upload steps are not retried, so the manual recovery is expected.

### IN-04: Certificate and other TLS failures are retried and counted as transient

**File:** `actions-tool/asc.py:252-260`
**Issue:** `except (URLError, HTTPException, OSError)` also catches `ssl.SSLCertVerificationError`, which is an `OSError`. A bad certificate chain, for instance behind a TLS-intercepting proxy, is deterministic. A GET with it is slept on and retried twice, then raised as `AscTransientError`, and a poll then tolerates it three more times. The wait ends with an error all the same, a minute or two late, and the message calls it transient.
**Fix:** Catch `ssl.SSLError` first and raise a plain `AscError` without retry.

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
