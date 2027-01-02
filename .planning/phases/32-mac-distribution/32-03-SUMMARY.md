---
phase: 32-mac-distribution
plan: "03"
type: execute
subsystem: macos-release-ci-and-workflow-tests
tags: [github-actions, macos, release-workflow, deploy, sparkle, actions-lock]
requires: [32-02]
provides:
  - .github/workflows/mac-release.yml two-job protected mac-distribution workflow (BuildMac + PublishMac)
  - .github/workflows/deploy.yml Mac job (needs: Deploy) forwarding explicit secrets and release version tag
  - .github/workflows/actions.lock recording mac-release.yml pinned action entries
  - actions-tool/tests/test_workflows.py MacReleaseWorkflowTests and updated release workflow graph coverage
  - Concrete ModifiedContent ViewModifier popover bridges with attachmentAnchor .rect(.bounds) and non-optional arrowEdge across macOS popovers
affects: [32-04]
actuals:
  tasks: 3
  commits: 8
  plan_head_before: 3b87b30b5
  plan_head_after: 9fb9b5c13
tech-stack:
  added: []
  patterns:
    - "Strict key isolation: xcodebuild archive runs without Notary, Sparkle EdDSA, or DEPLOY_KEY secrets; DEPLOY_KEY stays isolated in PublishMac"
    - "Concrete ModifiedContent<Self, Mac*PopoverModifier<PopoverContent>> return types plus attachmentAnchor .rect(.bounds) and non-optional arrowEdge avoid cross-module Release WMO opaque type descriptor linker failures"
key-files:
  created:
    - .github/workflows/mac-release.yml
  modified:
    - .github/workflows/actions.lock
    - .github/workflows/deploy.yml
    - actions-tool/tests/test_workflows.py
    - AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift
    - AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift
    - AppPackage/Sources/DownloadsFeature/DownloadGalleryItem.swift
    - AppPackage/Sources/FiltersFeature/FiltersView.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+MacHeroHeader.swift
    - AppPackage/Sources/QuickSearchFeature/NewSavedSearchView.swift
    - AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift
    - AppPackage/Sources/ReadingFeature/Support/MacReaderChrome.swift
    - AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift
    - AppPackage/Sources/UpdaterClient/UpdaterClient.swift
    - AppPackage/Tests/AppFeatureTests/MacCommandsTests.swift
    - AppPackage/Tests/SettingFeatureTests/GeneralSettingTests.swift
    - AppPackage/Tests/SettingFeatureTests/MacSettingsTests.swift
key-decisions:
  - "Pinned Sparkle 2.10.1 CLI release tarball SHA-256 (1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27) in mac-release.yml for sign_update verification"
  - "Used concrete ModifiedContent ViewModifier helpers with attachmentAnchor .rect(.bounds) and non-optional arrowEdge across all cross-module macOS popovers so Release builds link cleanly under WMO"
  - "Ran xcodebuild Release build, platform checks, macOS unit tests, and ad-hoc dry-run packaging on the Mac mini build host"
requirements-completed: [MACDIST-01, MACDIST-02, MACDIST-03, MACDIST-05]
coverage:
  - id: T1
    description: "Create .github/workflows/mac-release.yml, update .github/workflows/deploy.yml and actions.lock"
    requirement: MACDIST-01
    verification:
      - kind: lint
        ref: "actionlint (0 findings) and Scripts/lint/fast_check.sh"
        status: pass
    human_judgment: false
  - id: T2
    description: "Update actions-tool/tests/test_workflows.py with MacReleaseWorkflowTests and release job graph updates"
    requirement: MACDIST-05
    verification:
      - kind: unit
        ref: "actions-tool/tests/test_workflows.py (185 tests passed)"
        status: pass
    human_judgment: false
  - id: T3
    description: "Ad-hoc dry-run xcodebuild archive + package_macos_dmg.py + full macOS/visionOS/iOS build and macOS unit test matrix"
    requirement: MACDIST-02
    verification:
      - kind: build
        ref: "Mac mini verification on 9fb9b5c13: platform_build_check.py (macos + visionos), Release macOS build, 777 macOS tests, iOS zero-Sparkle check, and ad-hoc dry-run packaging (EhPanda-3.2.0.dmg 21M, EhPanda-3.2.0.zip 19M)"
        status: pass
    human_judgment: false
completed: 2027-01-01
status: complete
---

# Phase 32 Plan 03: Protected macOS Release Workflow and Dry-Run Packaging Summary

**Added `.github/workflows/mac-release.yml`, wired the `Mac` job into `.github/workflows/deploy.yml`, updated `.github/workflows/actions.lock` and `actions-tool/tests/test_workflows.py`, resolved all macOS Release `.popover` linker issues and updater test expectations, and verified the full Waves 1-3 build, test, and ad-hoc dry-run packaging matrix on the Mac mini.**

## Accomplishments

- Created `.github/workflows/mac-release.yml` with protected `mac-distribution` environment jobs `BuildMac` (archive, dSYM upload/artifact, Developer ID or ad-hoc `.app` export, inside-out signing + notarization + stapling + Gatekeeper assessment, Sparkle EdDSA signing with SHA-256-verified Sparkle 2.10.1 CLI tools, and appcast candidate generation) and `PublishMac` (`needs: BuildMac`, gated on `!inputs.dry_run && inputs.signing_mode == 'developer-id'`, `DEPLOY_KEY`-isolated `main` checkout, checksum verification, release asset upload + re-download SHA-256 check, and 5-attempt `appcast.xml` push).
- Updated `.github/workflows/deploy.yml` to expose `Deploy.outputs.version` and invoke `Mac` (`needs: Deploy`, `uses: ./.github/workflows/mac-release.yml`) with explicit 13-secret forwarding, and recorded `.github/workflows/mac-release.yml` in `.github/workflows/actions.lock`.
- Updated `actions-tool/tests/test_workflows.py` (`RELEASE_WORKFLOWS`, `RELEASE_NEEDS`, `RELEASE_USES`, `ReleasesDoNotTestTests`, `DeployWorkflowTests`, and `MacReleaseWorkflowTests`) verifying secret isolation, `mac-distribution` environment gating, `workflow_dispatch` dry-run defaults, `always()` teardowns, zero post-signing re-stamping, and `Contents/Info.plist` verifications.
- Resolved the SwiftUI `SwiftUI.tbd` Release linker issue across all 11 macOS `.popover(...)` sites by passing `attachmentAnchor: .rect(.bounds)` with non-optional `arrowEdge:` and wrapping the four cross-module helpers (`QuickSearchView`, `NewSavedSearchView`, `FiltersView`, `DateSeekPickerView`) in concrete `ModifiedContent<Self, Mac*PopoverModifier<PopoverContent>>` `ViewModifier` wrappers, plus fixed the `AppDelegateReducer.swift` Release dead-branch warning and explicit `UpdaterClient.noop` closures / unit test expectations.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Popover & Release prep | `3bbab3e1c` | `fix(macOS): use arrowEdges Edge.Set popover overload and scope skipsAgeAssurance` |
| Task 1 | `7df481580` | `ci(macOS): add mac-release.yml workflow, deploy.yml Mac job, and actions.lock entries` |
| Task 2 | `74db9ee64` | `test(ci): add MacReleaseWorkflowTests and update release workflow graph tests` |
| Popover anchor fix | `10762f202` | `fix(macOS): pass attachmentAnchor .rect(.bounds) and non-optional arrowEdge on popovers` |
| Cross-module ViewModifiers | `2b87488b8` | `fix(macOS): return concrete ModifiedContent ViewModifiers for cross-module popovers` |
| Test import fix | `140ccc6c0` | `fix(tests): import LibraryClient in GeneralSettingTests for MemberImportVisibility` |
| Updater noop & tests | `fab4896d1` | `fix(tests): define explicit UpdaterClient.noop closures and fix updater test expectations` |
| Test state fix | `9fb9b5c13` | `fix(tests): restore GeneralSettingTests.togglingAutomaticUpdatesPersistsThroughUpdaterClient initial state` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

Local checks:

- `Scripts/lint/fast_check.sh` (with Homebrew Python 3.15 in `PATH`): **PASSED** (exit 0; all 7 Python script test suites including 185 tests in `test_workflows.py` and 9 tests in `Scripts/release/test_package_macos_dmg.py`, `check_repo.py`, `check_catalogs.py`, cookie audit, Ruff, ShellCheck, shfmt, and `actionlint`).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: **PASSED** (`SwiftLint: no violation.`).

Mac mini verification on `9fb9b5c13`:

- `python3 Scripts/lint/platform_build_check.py --platform macos`: **PASSED** (0 warnings, 0 errors, public API & `Contents/Info.plist` clean).
- `xcodebuild build -scheme EhPanda -configuration Release -destination 'generic/platform=macOS'`: **PASSED** (0 warnings, 0 errors; Sparkle 2.10.1 `@rpath/Sparkle.framework/Versions/B/Sparkle` embedded with `Downloader.xpc` & `Installer.xpc`, `SUEnableInstallerLauncherService = true`, `SUFeedURL = https://ehpanda.app/appcast.xml`).
- macOS unit tests (`UpdaterClientTests`, `SettingFeatureTests`, `AppFeatureTests` -- 777 tests): **PASSED 100%**.
- Ad-hoc dry-run archive + `Scripts/release/package_macos_dmg.py --signing-mode adhoc --dry-run` (Task 3): **PASSED** (produced `EhPanda-3.2.0.dmg` 21M, `EhPanda-3.2.0.zip` 19M, `EhPanda-3.2.0.sha256`, `package-manifest.json` version `3.2.0` build `172`).
- `python3 Scripts/lint/platform_build_check.py --platform visionos`: **PASSED** (0 warnings, 0 errors).
- iOS zero-Sparkle linkage verification: **PASSED** (`FOUND_SPARKLE=NONE`).

## Deviations from Plan

- Expanded the `32-01` `.popover` linker fix into concrete `ModifiedContent<Self, Mac*PopoverModifier<PopoverContent>>` wrappers with `attachmentAnchor: .rect(.bounds)` and non-optional `arrowEdge:` after Mac mini `SwiftUI.tbd` and Release WMO testing isolated the exact compiler/linker triggers.
- Executed `xcodebuild` Release builds, platform checks, macOS unit tests, and Task 3 ad-hoc dry-run packaging on the Mac mini build host per repository host policy.

## Next Phase Readiness

- Waves 1-3 (`32-01`, `32-02`, `32-03`) are complete and verified across macOS Debug, macOS Release, visionOS, iOS zero-Sparkle isolation, 777 macOS unit tests, and ad-hoc dry-run DMG/zip packaging.
- Ready for Wave 4 (`32-04`) once Developer ID, Team Notary API, and Sparkle EdDSA credentials are provisioned.
