---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-11-29T23:20:00+08:00
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 1
findings_in_scope: 11
fixed: 11
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-11-29
**Source review:** .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 11 (all of Critical, Warning and Info, as the owner decided; IN-02 excluded from this agent by the orchestrator)
- Fixed: 11 (IN-02 by the orchestrator, outside the fixer agent)
- Skipped: 0

**Where the work ran:** the fixes were made and committed directly in the main checkout on `develop` (the orchestrator named it as the place to commit), not in an isolated worktree. Python tests (`cd actions-tool && python3 -m unittest discover -s tests -q`, 399 tests) and `actionlint` on `deploy.yml` and `marketplace-upload.yml` ran in that checkout. The Swift gates ran in that checkout too: `xcodebuild build -scheme AppFeature -destination 'generic/platform=iOS Simulator'` succeeded with no new warnings, and `xcodebuild test -testPlan FeatureTests -only-testing:SettingFeatureTests -only-testing:AppFeatureTests` on the dedicated simulator reported `** TEST SUCCEEDED **`, once after each rename commit. That run also compiles `VisualSnapshotTests`, which carried the renamed `FirstLaunchFeature`; those tests were not run.

## Fixed Issues

### WR-01: A failed Telegram or Discord post blocks the AltStore PAL upload

**Files modified:** `.github/workflows/deploy.yml`, `actions-tool/tests/test_workflows.py`
**Commit:** d12498c57
**Applied fix:** The posts moved into their own `Announce` job (`needs: Deploy`, `contents: read`, a checkout, then the unchanged `Post release notes` step). `Deploy` publishes the notes path and the release URL as job `outputs`, and `AltStorePAL` still needs only `Deploy`, so a failed post cannot skip the PAL upload. Post order and wording are unchanged. New test `test_a_failed_post_cannot_stop_the_pal_upload`, and the older job-list, needs and permission tests state the three-job shape.

### WR-02: The App Store Connect API key is on disk and in the environment while `xcodebuild` runs build-time code

**Files modified:** `.github/workflows/marketplace-upload.yml`, `actions-tool/marketplace-signing.sh`, `actions-tool/tests/test_workflows.py`
**Commit:** 7aa04c555
**Applied fix:** The `.p8` is written only for the steps that call App Store Connect: once for `Check build number` (removed again by `Remove the key before the build`, before any xcodebuild step) and once after `Tear down signing` (for the upload, the wait and the submission, removed by the last step). `marketplace-signing.sh api-key` now gives the path as the step output `key_path` and never writes `ASC_KEY_PATH` to `GITHUB_ENV`; each step that calls `asc.py` takes it into its own `env:`. The `teardown-signing` command is gone, because it only existed to keep the key across the export; `teardown` now removes everything and is safe to run before anything exists. The workflow header is true again. New tests: `test_the_api_key_is_on_disk_only_while_app_store_connect_is_called` (no xcodebuild step runs between a key write and its removal), `test_the_keys_path_travels_through_step_env_and_never_through_the_job_environment`, and a rewritten `SigningTeardownTests`. Status note: this changes the order of the job's steps, so the first real run after it is the first real exercise of the new shape (the new step outputs carry the key's path, which contains the key ID secret; GitHub masks it in logs but still passes step outputs within one job).

### WR-03: `asc.py` lets common transient network errors escape

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 98bed7d87
**Applied fix:** `request()` now treats `urllib.error.URLError`, `http.client.HTTPException` and `OSError` as one lost connection (reads retried, creates never sent twice), reads an `HTTPError` body safely, turns a non-JSON or non-object body into an `AscError` that keeps the status, and `describe_errors` tolerates entries that are not objects. Lost connections, 429 and 5xx raise the new `AscTransientError` (an `AscError`). The poll loops in `upload()` and `wait_build()` go through `Tolerance`, which logs and survives up to `POLL_FAILURES` (3) failed polls in a row, resets on a good poll, and re-raises anything that is not transient at once. New tests (`TransportTests`, `PollToleranceTests`, and an upload poll test in `CommandTests`) fail before the fix.

### WR-04: `submit` can crash on a `null` relationship and submits other people's items

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 772b6a18f
**Applied fix:** A new `item_version_id` reads an item's version ID with every layer tolerating `null`. `submit` raises an `AscError` (nothing is posted or patched) when the open submission holds any item other than this version, or when the item list has a `links.next` page this client has not read. It still reuses an open submission that holds only this version, and still adds the version to an empty one. Tests cover another version, this version plus another, an item of another kind (`data: null`), an item without relationships and a paged list.

### WR-05: New reducers break the `Feature` naming convention

**Files modified:** `AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersFeature.swift` (renamed from `BlockedUsersReducer.swift`), `.../BlockedUsersView.swift`, `.../SettingPath.swift`, `AppPackage/Tests/SettingFeatureTests/BlockedUsersFeatureTests.swift` (renamed from `BlockedUsersReducerTests.swift`); `AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchFeature.swift` (renamed from `FirstLaunchReducer.swift`), `AgeWallView.swift`, `AnalyticsChoiceView.swift`, `FirstLaunchGateView.swift`, `AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift`, `AppPackage/Tests/AppFeatureTests/FirstLaunchGateTests.swift`, `AppPackage/Tests/VisualSnapshotTests/Matrix/ScenarioCatalog+Browsing.swift`, `AppPackage/Tests/VisualSnapshotTests/Matrix/TracerSnapshotTests.swift`
**Commits:** 6578f6d53 (`BlockedUsersReducer` to `BlockedUsersFeature`), 350675801 (`FirstLaunchReducer` to `FirstLaunchFeature`)
**Applied fix:** Both types, their files (`git mv`), the test suite name and file, and every reference and doc comment were renamed. No other reducer was touched. Historical `.planning` documents still carry the old names on purpose.

### WR-06: Impossible-state guard on `Deploy`'s job condition

**Files modified:** `.github/workflows/deploy.yml`, `actions-tool/tests/test_workflows.py`
**Commit:** 5e81b22b9
**Applied fix:** Removed `if: github.event_name == 'workflow_dispatch'`. The workflow test that pinned it now asserts that no job carries an `if`. Fixed as a necessity finding, so it is recorded as removing code the reviewer judged unnecessary; the `Refuse to run off main` step stays. fixed: requires human verification

### IN-01: Stale workflow reference in `Config/Marketplace.xcconfig`

**Files modified:** `Config/Marketplace.xcconfig`
**Commit:** fdbd1582b
**Applied fix:** The header names `.github/workflows/marketplace-upload.yml` (called by `deploy.yml`).

### IN-03: `pal_publish.py` version check accepts a trailing newline

**Files modified:** `actions-tool/pal_publish.py`, `actions-tool/tests/test_pal_publish.py`
**Commit:** 2b5c6c721
**Applied fix:** `VERSION.match` became `VERSION.fullmatch`. New test `test_a_manifest_version_with_a_trailing_newline_is_refused` fails before the fix for `3.0.0\n`.

### IN-04: JWT lifetime equals Apple's maximum exactly

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 010748994
**Applied fix:** `TOKEN_LIFETIME` is 1080 (the new constant `APPLE_TOKEN_MAXIMUM` holds Apple's 1200), `TOKEN_REFRESH` stays 900. The existing claim assertion now expects `exp = iat + 1080`, and a new test checks that a clock up to two minutes ahead still stays inside Apple's limit.

### IN-05: `check_build` formats a list that its own sort key tolerates but `join` does not

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 12cc15c41
**Applied fix:** A new `attributes_of` helper tolerates a missing or `null` `attributes`, and `check_build` keeps only string version numbers before sorting and joining. `wait_build` reads `processingState` through the same helper, because it had the same `KeyError` shape (a small addition beyond the review's two lines). Two tests fail before the fix.

## Skipped Issues

### IN-02: README statements about "nothing is sent" omit crash reporting

**Files modified:** `README.md`, `READMEs/README.chs.md`, `READMEs/README.cht.md`, `READMEs/README.de.md`, `READMEs/README.jpn.md`, `READMEs/README.ko.md`, `actions-tool/tests/test_privacy_manifest.py` (docstring)
**Commit:** aac1fdc3e
**Applied fix:** fixed by the orchestrator under the per-locale copy rule. Each locale's section was written from a shared fact sheet by its own writer, who saw no other language, then read by its own blind reviewer, revised, aligned side by side (the zh-Hans and zh-Hant pair by shared structural decisions and a mechanical script comparison), and read again by a fresh blind reviewer. The section is now "Usage Analytics and Crash Reports" in each language: the bold statement covers usage data only, and new paragraphs say that released builds send scrubbed crash reports to Sentry from the first launch at every analytics level, what is removed and kept, that there is no setting to turn it off, and that source builds and forks send neither. The privacy manifest test's docstring names the new section.

---

_Fixed: 2026-11-29_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
