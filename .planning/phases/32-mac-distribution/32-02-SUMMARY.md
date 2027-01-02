---
phase: 32-mac-distribution
plan: "02"
type: execute
subsystem: macos-signing-packaging-and-appcast
tags: [macos, developer-id, dmg, sparkle, appcast, notarization, release-notes]
requires: [32-01]
provides:
  - actions-tool/ExportOptions-macOS.plist for Developer ID archive exports without version/build mutation
  - actions-tool/mac-signing.sh managing temporary keychain, generated xcconfig/ExportOptions, Team Notary key, Sparkle EdDSA key, ad-hoc dry-run config, and teardown
  - Scripts/release/package_macos_dmg.py performing bundle verification, inside-out Sparkle signing, ditto zip + hdiutil DMG creation, notarization, stapling, Gatekeeper assessment, and SHA-256 manifest output
  - actions-tool/release_notes.py appcast HTML formatter for all 6 shipped locales
  - actions-tool/appcast.py supporting check-build, sign, update, and validate for Sparkle 2.10.x feeds
affects: [32-03, 32-04]
actuals:
  tasks: 4
  commits: 3
  plan_head_before: 0b828516f
  plan_head_after: f0cb402d5
tech-stack:
  added: []
  patterns:
    - "Inside-out Developer ID signing of Downloader.xpc, Installer.xpc, Autoupdate, Updater.app, Sparkle.framework, and EhPanda.app without --deep"
    - "Team Notary .p8 key and Sparkle EdDSA private key written under umask 077 and passed only via GITHUB_OUTPUT"
    - "Deterministic Sparkle 2.10.x RSS 2.0 XML generation with untagged English fallback plus 6 localized CDATA descriptions"
key-files:
  created:
    - actions-tool/ExportOptions-macOS.plist
    - actions-tool/mac-signing.sh
    - actions-tool/appcast.py
    - actions-tool/tests/test_appcast.py
    - actions-tool/tests/test_mac_signing.py
    - Scripts/release/package_macos_dmg.py
    - Scripts/release/test_package_macos_dmg.py
  modified:
    - actions-tool/release_notes.py
    - actions-tool/tests/test_release_notes.py
key-decisions:
  - "Added --signing-mode adhoc --dry-run path in package_macos_dmg.py to validate bundle metadata, Sparkle symlink preservation, rpath linkage, and archive outputs without Developer ID certificates"
  - "Normalized appcast.py update output cleanly across existing items in strictly descending sparkle:version order"
requirements-completed: [MACDIST-01, MACDIST-02, MACDIST-03, MACDIST-05]
coverage:
  - id: T1
    description: "ExportOptions-macOS.plist, mac-signing.sh, and test_mac_signing.py"
    requirement: MACDIST-01
    verification:
      - kind: unit
        ref: "actions-tool/tests/test_mac_signing.py (4 tests), ShellCheck, shfmt"
        status: pass
    human_judgment: false
  - id: T2
    description: "Scripts/release/package_macos_dmg.py and test_package_macos_dmg.py"
    requirement: MACDIST-02
    verification:
      - kind: unit
        ref: "Scripts/release/test_package_macos_dmg.py (9 tests), Ruff"
        status: pass
    human_judgment: false
  - id: T3
    description: "release_notes.py appcast formatter, appcast.py, and unit tests"
    requirement: MACDIST-03
    verification:
      - kind: unit
        ref: "actions-tool/tests/test_appcast.py (4 tests), actions-tool/tests/test_release_notes.py (48 tests)"
        status: pass
    human_judgment: false
  - id: T4
    description: "Full Scripts/lint/fast_check.sh verification"
    requirement: MACDIST-05
    verification:
      - kind: lint
        ref: "Scripts/lint/fast_check.sh (passed: 1515 Python tests across 7 directories, Ruff, ShellCheck, shfmt, actionlint)"
        status: pass
    human_judgment: false
completed: 2027-01-01
status: complete
---

# Phase 32 Plan 02: macOS Signing, DMG/Zip Packaging, and Sparkle Appcast Tooling Summary

**Implemented and unit-tested `actions-tool/mac-signing.sh`, `ExportOptions-macOS.plist`, `Scripts/release/package_macos_dmg.py`, `actions-tool/release_notes.py appcast`, and `actions-tool/appcast.py` for notarized Developer ID macOS releases and ad-hoc dry runs.**

## Accomplishments

- Created `actions-tool/ExportOptions-macOS.plist` (`method: developer-id`, `signingStyle: manual`, `manageAppVersionAndBuildNumber: false`, `stripSwiftSymbols: true`) and `actions-tool/mac-signing.sh` (`setup`, `adhoc-config`, `notary-key`, `sparkle-key`, `teardown`, `xcconfig-only`, `export-options-only`) with `umask 077` private key handling and `GITHUB_OUTPUT`-only key path propagation.
- Created `Scripts/release/package_macos_dmg.py` verifying bundle metadata (`EhPandaDistributionChannel == github`, `LSMinimumSystemVersion == 27.0`, `SUFeedURL == https://ehpanda.app/appcast.xml`, `SUEnableInstallerLauncherService`, `SUEnableAutomaticChecks`), `Sparkle.framework/Versions/Current` symlink integrity, `otool` `LC_RPATH`/`@rpath` linkage, inside-out Developer ID signing without `--deep`, entitlements (`app-sandbox` + `-spks`/`-spki` on app, no `app-sandbox` on `Installer.xpc`), `ditto` `.zip` + `hdiutil` `.dmg` creation, notarization (`notarytool submit --wait`), stapling, `spctl --assess`, and SHA-256 manifest generation.
- Extended `actions-tool/release_notes.py` with `appcast_html`, `appcast`, and CLI subcommand `appcast <file>` producing HTML-escaped, CDATA-safe fragments for all 6 shipped languages (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
- Created `actions-tool/appcast.py` (`check-build`, `sign`, `update`, `validate`) generating deterministic Sparkle 2.10.x `appcast.xml` entries with `minimumSystemVersion = 27.0`, GitHub release `.dmg` enclosure URLs, EdDSA signatures, and 6-locale `<description xml:lang="...">` elements plus untagged English fallback.
- Added offline unit test suites `actions-tool/tests/test_mac_signing.py` (4 tests), `Scripts/release/test_package_macos_dmg.py` (9 tests), `actions-tool/tests/test_appcast.py` (4 tests), and extended `actions-tool/tests/test_release_notes.py` (48 tests).

## Task Commits

| Task | Commit | Description |
| --- | --- | --- |
| Task 1 | `b9ae27d67` | `feat(release): add macOS Developer ID signing helper and export options` |
| Task 2 | `9600a76de` | `feat(release): add macOS DMG/zip packaging, notarization, and Gatekeeper script` |
| Task 3 | `f0cb402d5` | `feat(release): add 6-locale Sparkle appcast generator and release notes HTML formatter` |

All commits are local and signed (`G`, `+08:00`); nothing was pushed.

## Verification

- `Scripts/lint/fast_check.sh` (with Homebrew Python 3.15 in `PATH`): passed with exit 0 across all 7 script test directories (including 9 tests in `Scripts/release/test_package_macos_dmg.py` and 617 tests in `actions-tool/tests`), Ruff, ShellCheck (`--severity=style`), shfmt, cookie audit, catalog checks, and actionlint.

## Deviations from Plan

None.

## Next Phase Readiness

- Ready for Wave 3 (`32-03`): `.github/workflows/mac-release.yml`, `.github/workflows/deploy.yml`, `.github/workflows/actions.lock`, and `actions-tool/tests/test_workflows.py`.
