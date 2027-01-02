---
phase: 33-visionos-app
plan: "09"
subsystem: release-packaging
tags: [visionos, release, altstore, deploy, jq, shell]
requires:
  - phase: 33-visionos-app
    provides: "Native visionOS app target, FeatureTests-visionOS, and Build visionOS CI gate"
provides:
  - "SDK-parameterized Mach-O thinning script supporting iphoneos and xros with single-arch arm64 safety"
  - "Bundle-identifier-aware altstore-add-version.jq supporting multi-app AltStore sources"
  - "Second app.ehpanda.visionos Vision Pro entry in AltStore.json across all 6 shipped locales"
  - "Unsigned visionOS archive, xros thinning, EhPanda-VisionOS.ipa release asset, and AltStore.json update in deploy.yml"
affects: []
tech-stack:
  added: []
  patterns:
    - "Parameterized thin-payload.sh (<app> [iphoneos|xros]) inspecting lipo -archs before -thin arm64"
    - "Bundle-identifier index resolution in altstore-add-version.jq preserving sibling app entries"
    - "Shared add_version helper in deploy.yml parameterized by bundle ID, min OS, privacy, and entitlements"
key-files:
  created:
    - ".planning/phases/33-visionos-app/33-09-SUMMARY.md"
  modified:
    - "actions-tool/thin-payload.sh"
    - "actions-tool/altstore-add-version.jq"
    - "AltStore.json"
    - ".github/workflows/deploy.yml"
    - "actions-tool/tests/test_altstore_add_version.py"
    - "actions-tool/tests/test_altstore_json.py"
    - "actions-tool/tests/test_source_templates.py"
    - "actions-tool/tests/test_workflows.py"
decisions:
  - "Scoped the Vision Pro entry (app.ehpanda.visionos) to AltStore.json only, leaving SideStore.json and AltStoreBeta.json single-app iOS sources unchanged."
  - "Stamped EhPanda-VisionOS.ipa with the existing altstore channel via package-channel.sh without altering the closed DistributionChannel enum."
  - "Kept all existing iOS/PAL golden outputs and deploy.yml step names intact while extending workflow secret-isolation tests to allow Xcode archive (visionOS) and Upload dSYMs (visionOS) in deploy.yml."
metrics:
  completed: "2027-01-02"
---

# Phase 33 Plan 09: visionOS Release Packaging & AltStore Source Entry Summary

## One-Liner

Added unsigned visionOS release archiving (`generic/platform=visionOS`), `xros` thinning, `EhPanda-VisionOS.ipa` GitHub Release attachment, and the 6-locale `app.ehpanda.visionos` Vision Pro entry in `AltStore.json` without modifying the iOS `app.ehpanda` entry or single-app source golden outputs.

## Changes Made

### Task 1: SDK-Parameterized Thinning and Multi-App `jq` Filter
- **`actions-tool/thin-payload.sh`**: Added optional second SDK argument (`${2:-iphoneos}`, validated against `iphoneos | xros`), inspected `xcrun -sdk "$sdk" lipo -archs` so single-arch `arm64` Mach-O binaries skip `lipo -thin arm64` cleanly, and passed `-sdk "$sdk"` to `bitcode_strip`.
- **`actions-tool/altstore-add-version.jq`**: Replaced hardcoded `.apps[0]` lookups and mutations with `bundleIdentifier` index matching (`$idx`), preserved sibling entries in `.apps` untouched, and kept the `"bundle identifier mismatch"` error reporting source bundle identifiers and build bundle identifier so existing PAL and multi-app callers match cleanly.
- **`actions-tool/tests/test_altstore_add_version.py`**: Added `MultiAppSelectionTests` verifying `apps[1]` updates leave `apps[0]` byte-identical, `apps[0]` updates leave `apps[1]` byte-identical, and unknown `bundleIdentifier` values fail with `"bundle identifier mismatch"`.

### Task 2: Vision Pro Entry in `AltStore.json`
- **`AltStore.json`**: Kept `apps[0]` (`app.ehpanda`), `featuredApps` (`["app.ehpanda"]`), and top-level source metadata unchanged; appended `apps[1]` (`EhPanda (Vision Pro)`, `bundleIdentifier: "app.ehpanda.visionos"`, `versions: []`) with native 6-locale `localizedSubtitles` and `localizedDescriptions` (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) stating Apple Vision Pro-only compatibility, foreground-only downloads, and omitting Live Text translation, alternate app icons, volume-button paging, and iOS background downloads.
- **`actions-tool/tests/test_altstore_json.py`**: Verified `apps[0]` stays `app.ehpanda`, `apps[1]` (`app.ehpanda.visionos`) covers all 6 locales with Vision Pro-only copy and without iOS-only feature claims, and `actions-tool/check-build-number.sh` scans both entries.
- **`actions-tool/tests/test_source_templates.py`**: Sliced `expected["apps"]` to `expected["apps"][:1]` in `test_the_beta_template_is_altstore_json_with_only_its_own_identity` since `AltStore.json` now carries `apps[1]` (`app.ehpanda.visionos`) while `AltStoreBeta` mirrors only `apps[0]`.

### Task 3: `deploy.yml` visionOS Release Packaging
- **`.github/workflows/deploy.yml`**:
  - Added `VISION_ARCHIVE_PATH`, `VISION_PAYLOAD_PATH`, `VISION_IPA_PATH`, and `VISION_BUNDLE_ID` (`app.ehpanda.visionos`).
  - Added `Install visionOS 27 Platform` (`xcodebuild -downloadPlatform visionOS -buildVersion 27.3` via `nick-fields/retry@v4.0.0`).
  - Added `Xcode archive (visionOS)` (`-destination 'generic/platform=visionOS'`, `PRODUCT_BUNDLE_IDENTIFIER="${{ env.VISION_BUNDLE_ID }}"`, unsigned flags, and the four secret build settings), followed by `Verify analytics credentials (visionOS)`, `Verify crash reporting DSN (visionOS)`, `Verify AirFeedback App Key (visionOS)`, `Upload dSYMs (visionOS)`, and `Keep the visionOS dSYMs` (`EhPanda-visionOS-dSYMs`).
  - Updated `Export .ipa files` to thin `$VISION_PAYLOAD_PATH/$SCHEME_NAME.app` with `xros` and package `EhPanda-VisionOS.ipa` with channel `altstore` while leaving `EhPanda-GitHub.ipa`, `EhPanda-AltStore.ipa`, and `EhPanda-SideStore.ipa` unchanged.
  - Updated `Validate data` to verify the visionOS build matches `RELEASE_VERSION`, `RELEASE_BUILD_VERSION`, and `VISION_BUNDLE_ID`, and attached `${{ env.VISION_IPA_PATH }}` to `Release to GitHub`.
  - Parameterized `add_version` inside `Update AltStore.json and SideStore.json` (preserving exact step names) to update both `app.ehpanda` and `app.ehpanda.visionos` in `AltStore.json` and only `app.ehpanda` in `SideStore.json`, validating `(.versions | length) >= 1` for the targeted `$bundleIdentifier`.
- **`actions-tool/tests/test_workflows.py`**: Updated `DeployWorkflowTests`, `CrashReportingWorkflowTests`, and `AppKeyWorkflowTests` for the visionOS archive, verification, dSYM upload, `xros` thinning, `EhPanda-VisionOS.ipa` attachment, same-version/build validation, and `AltStore.json` second-entry update while keeping all iOS and PAL checks strict.

## Open Decision Resolutions

1. **Source placement (`AltStore.json` vs `SideStore.json` / `AltStoreBeta.json`)**: Placed `app.ehpanda.visionos` in `AltStore.json` only, leaving `SideStore.json` and `AltStoreBeta.json` as single-app iOS sources.
2. **`DistributionChannel` stamp**: Reused `altstore` when packaging `EhPanda-VisionOS.ipa` via `actions-tool/package-channel.sh`, leaving `DistributionChannel.swift` and `package-channel.sh` closed.

## Verification Results

- **`Scripts/lint/fast_check.sh`**: Passed (exit 0) after all final edits:
  - `Scripts/lint/check_repo.py` (dependency allowlist, `SwiftLintPlugins` pins, test plans): passed
  - `Scripts/catalog/check_catalogs.py`: passed
  - Python script unit test suites (`Scripts` and `actions-tool`): `43`, `202`, `52`, `115`, `483`, and `616` tests passed (`OK`)
  - Cookie logging gate fixtures and audit: passed
  - Lint suppression comment check: passed
  - `ruff check --no-cache`: `All checks passed!`
  - `shellcheck --severity=style`: passed
  - `shfmt -d`: passed
  - `actionlint`: passed
- **Live release run**: Not dispatched per plan rules; end-to-end release execution happens on the next owner-authorized `Deploy` workflow run on `main`.
- **Working tree state**: Changes remain unstaged in the working tree (no `git add` or `git commit` performed) to avoid racing `.git/index.lock` with sibling Plan `33-08`.
