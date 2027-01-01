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
  - SwiftUI.tbd arrowEdges Edge.Set popover fix across 9 macOS popover views and AppDelegateReducer Release branch cleanup
affects: [32-04]
actuals:
  tasks: 3
  commits: 3
  plan_head_before: 3b87b30b5
  plan_head_after: 74db9ee64
tech-stack:
  added: []
  patterns:
    - "Strict key isolation: xcodebuild archive runs without Notary, Sparkle EdDSA, or DEPLOY_KEY secrets; DEPLOY_KEY stays isolated in PublishMac"
    - "SwiftUI.tbd Edge.Set popover overload (arrowEdges:) replaces singular arrowEdge: across all macOS popovers for clean Release linking"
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
key-decisions:
  - "Pinned Sparkle 2.10.1 CLI release tarball SHA-256 (1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27) in mac-release.yml for sign_update verification"
  - "Skipped local xcodebuild archive dry-run packaging step per host policy; coordinator runs ad-hoc dry-run packaging and appcast validation on the Mac mini"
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
    description: "Ad-hoc dry-run xcodebuild archive + package_macos_dmg.py + appcast.py validation"
    requirement: MACDIST-02
    verification:
      - kind: build
        ref: "Deferred to Mac mini build host (coordinator will run ad-hoc dry-run archive, DMG/zip packaging, appcast validation, and macOS Release build/test)"
        status: pending_xcode
    human_judgment: false
completed: 2027-01-01
status: implemented_pending_mac_mini_dry_run
---

# Phase 32 Plan 03: Protected macOS Release Workflow and Dry-Run Packaging Summary

**Added `.github/workflows/mac-release.yml`, wired the `Mac` job into `.github/workflows/deploy.yml`, updated `.github/workflows/actions.lock` and `actions-tool/tests/test_workflows.py`, and switched all macOS popovers to SwiftUI's `arrowEdges:` (`Edge.Set`) overload alongside the `AppDelegateReducer` Release branch cleanup.**

## Accomplishments

- Created `.github/workflows/mac-release.yml` with protected `mac-distribution` environment jobs `BuildMac` (archive, dSYM upload/artifact, Developer ID or ad-hoc `.app` export, inside-out signing + notarization + stapling + Gatekeeper assessment, Sparkle EdDSA signing with SHA-256-verified Sparkle 2.10.1 CLI tools, and appcast candidate generation) and `PublishMac` (`needs: BuildMac`, gated on `!inputs.dry_run && inputs.signing_mode == 'developer-id'`, `DEPLOY_KEY`-isolated `main` checkout, checksum verification, release asset upload + re-download SHA-256 check, and 5-attempt `appcast.xml` push).
- Updated `.github/workflows/deploy.yml` to expose `Deploy.outputs.version` and invoke `Mac` (`needs: Deploy`, `uses: ./.github/workflows/mac-release.yml`) with explicit 13-secret forwarding, and recorded `.github/workflows/mac-release.yml` in `.github/workflows/actions.lock`.
- Updated `actions-tool/tests/test_workflows.py` (`RELEASE_WORKFLOWS`, `RELEASE_NEEDS`, `RELEASE_USES`, `ReleasesDoNotTestTests`, `DeployWorkflowTests`, and `MacReleaseWorkflowTests`) verifying secret isolation, `mac-distribution` environment gating, `workflow_dispatch` dry-run defaults, `always()` teardowns, zero post-signing re-stamping, and `Contents/Info.plist` verifications.
- Updated all 11 macOS `.popover(...)` sites across 9 files (`GalleryView+MacHeroHeader.swift`, `GalleryView+HeaderSection.swift`, `DateSeekPickerView.swift`, `AppActivityLogsView.swift`, `MacReaderChrome.swift`, `DownloadGalleryItem.swift`, `NewSavedSearchView.swift`, `QuickSearchView.swift`, and `FiltersView.swift`) to use `arrowEdges:` (`Edge.Set`), and scoped `resolvedUpdaterClient` inside `#if DEBUG` / `#else` in `AppDelegateReducer.swift`.

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Popover & Release fix | `3bbab3e1c` | `fix(macOS): use arrowEdges Edge.Set popover overload and scope skipsAgeAssurance` |
| Task 1 | `7df481580` | `ci(macOS): add mac-release.yml workflow, deploy.yml Mac job, and actions.lock entries` |
| Task 2 | `74db9ee64` | `test(ci): add MacReleaseWorkflowTests and update release workflow graph tests` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

Local checks run after final edits (with Homebrew Python 3.15 in `PATH`):

- `Scripts/lint/fast_check.sh`: **PASSED** (exit 0; 621 tests in `actions-tool/tests` including 185 in `test_workflows.py`, 9 tests in `Scripts/release/test_package_macos_dmg.py`, `check_repo.py`, `check_catalogs.py`, cookie audit, Ruff, ShellCheck, shfmt, and `actionlint`).
- `python3 Scripts/lint/lint_check.py --swiftlint all`: **PASSED** (`SwiftLint: no violation.`).

Pending on the Mac mini build host (coordinator will run Task 3 dry-run packaging + appcast validation and Release build/tests there; local `xcodebuild` was skipped per host policy):

- Ad-hoc dry-run `xcodebuild archive` + `Scripts/release/package_macos_dmg.py --signing-mode adhoc --dry-run` + `actions-tool/appcast.py update --dry-run` / `validate --allow-placeholder`
- `xcodebuild build -scheme EhPanda -configuration Release -destination 'generic/platform=macOS' -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`
- `python3 Scripts/lint/platform_build_check.py --platform macos` and `--platform visionos`
- `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda-macOS -testPlan FeatureTests-macOS -destination 'platform=macOS' -only-testing:UpdaterClientTests -only-testing:SettingFeatureTests -only-testing:AppFeatureTests -skipMacroValidation -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO`

## Deviations from Plan

- Skipped local Task 3 `xcodebuild archive` dry-run packaging execution per host policy; deferred to the Mac mini build host.
- Included commit `3bbab3e1c` converting all 11 macOS `.popover(...)` sites to `arrowEdges:` (`Edge.Set`) and fixing the Release `skipsAgeAssurance` dead-branch warning in `AppDelegateReducer.swift` based on Mac mini `SwiftUI.tbd` diagnostics.

## Next Phase Readiness

- Ready for Mac mini Release build/test verification and ad-hoc dry-run DMG/zip + appcast validation, followed by Wave 4 (`32-04`) once live Developer ID, Team Notary API, and Sparkle EdDSA credentials are provisioned.
