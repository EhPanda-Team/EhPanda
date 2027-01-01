---
phase: 32-mac-distribution
verified: "2027-01-01T19:05:06Z"
status: human_needed
verdict: partial_waves_1_to_3_verified
score: "Waves 1-3 verified (code, packaging, CI, and Mac mini dry-run/test evidence); Wave 4 (32-04) owner credentials, notarized Gatekeeper check, and real-Mac Sparkle A -> B upgrade pending"
branch: feat/phase-32-mac-distribution
verified_code_head: 9fb9b5c13
verified_branch_head: c03783cca
---

# Phase 32: Mac Distribution Verification Report (Waves 1-3)

**Phase Goal:** Mac users can download a notarized EhPanda from GitHub or the website and keep it current through Sparkle updates (`MACDIST-01` through `MACDIST-05`, plus Phase 27 `MAC-08` `Check for Updates...` closure).

**Verified:** `2027-01-01T19:05:06Z`
**Status:** `human_needed` (`partial_waves_1_to_3_verified`)
**Branch / Code HEAD:** `feat/phase-32-mac-distribution` (code HEAD `9fb9b5c13`, summary HEAD `c03783cca`)
**Design Baseline:** `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2027-01-01` in `../ehpanda-design/app/STATUS.md`; `32-UI-SPEC.md` citing `behavior/18-settings.md` `Settings-Mac`, `behavior/20-app-wide.md` `macOS Menu Bar Commands`, and `General-iPhone` / `General-iPad` / `Settings-Vision` exclusion)

## Verdict Summary

- **Waves 1-3 (`32-01`, `32-02`, `32-03`): VERIFIED.** Source inspection, fast static checks (`fast_check.sh --no-tests`, `check_catalogs.py`, `lint_check.py --swiftlint all`, `app_storage_isolation.py check`, targeted Python unit suites), and cross-checked Mac mini build/test/dry-run evidence from `32-03-SUMMARY.md` confirm that Sparkle 2.10.1 macOS-only isolation, `UpdaterClient`, macOS menu/settings UI, 6-locale localization, Release popover/warning fixes, DMG/zip + inside-out signing + appcast tooling, and the protected `mac-distribution` GitHub Actions release pipeline are implemented and verified in ad-hoc/dry-run mode.
- **Wave 4 (`32-04`): HUMAN NEEDED (OWNER-GATED).** Real Developer ID signing/notarization/Gatekeeper (`MACDIST-01`), real-Mac sandboxed Sparkle A -> B end-to-end upgrade with localized release notes (`MACDIST-04`), committed `SPARKLE_PUBLIC_ED_KEY` (`MACDIST-03`), live protected-environment CI publish (`MACDIST-05`), and final website Download page handoff (`MACDIST-02`) remain blocked on Account Holder credentials and physical-Mac release verification.

---

## 1. Requirement Coverage Matrix

| Requirement | Plan(s) | Waves 1-3 Verification Basis | Remaining Wave 4 Gate (`32-04`) | Status |
| --- | --- | --- | --- | --- |
| `MACDIST-01` | `32-02`, `32-03`, `32-04` | `Config/Mac.xcconfig` + `EhPanda.xcodeproj/project.pbxproj` (`ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`, `--timestamp`); `App/EhPanda-macOS.entitlements` (`app-sandbox`, `network.client`, `-spks`/`-spki`); `actions-tool/mac-signing.sh` + `ExportOptions-macOS.plist`; `Scripts/release/package_macos_dmg.py` (inside-out 6-step Sparkle signing without `--deep`, entitlements check, `notarytool`, `stapler`, `spctl --assess`); dry-run verified on Mac mini | Provision `Developer ID Application` `.p12` + `APPLE_TEAM_ID` + Team Notary API key (`KEY_ID`, `ISSUER_ID`, `.p8`); run live `notarytool submit --wait`, `stapler`, `spctl --assess`, and quarantined real-Mac launch | **Partial (Waves 1-3 verified; human_needed)** |
| `MACDIST-02` | `32-02`, `32-03`, `32-04` | `package_macos_dmg.py` produces `EhPanda-<version>.dmg` (`hdiutil` UDZO + `/Applications` symlink) + `EhPanda-<version>.zip` (`ditto -c -k --keepParent` preserving `Sparkle.framework/Versions/Current` symlink) + `.sha256` + `package-manifest.json`; `PublishMac` in `.github/workflows/mac-release.yml` uploads & re-downloads both assets for SHA-256 verification; Mac mini dry-run produced `EhPanda-3.2.0.dmg` (21M) and `EhPanda-3.2.0.zip` (19M) | Live release asset attachment on `EhPanda-<version>` GitHub Release + website Download page handoff (`27.0`, `EhPanda-<version>.dmg`, release URL pattern, `https://ehpanda.app/appcast.xml` 302 redirect) | **Partial (Waves 1-3 verified; human_needed)** |
| `MACDIST-03` + `MAC-08` (`Check for Updates...`) | `32-01`, `32-02`, `32-03`, `32-04` | `AppPackage/Package.swift` pins Sparkle `2.10.1` behind `.when(platforms: [.macOS])` on `UpdaterClient` (zero Sparkle in `pbxproj` or non-macOS builds); `import Sparkle` isolated in `UpdaterClient/Platform/UpdaterClient+MacLive.swift`; `App/Info-macOS.plist` sets `SUFeedURL`, `SUPublicEDKey`, `SUEnableAutomaticChecks`, `SUEnableInstallerLauncherService`; `App/Info.plist` has 0 Sparkle keys (`bundle_keys.py`); `MacCommands.swift` adds `Check for Updates...` after `About EhPanda`; `GeneralSettingView.swift` adds `#if os(macOS)` `Updates` section; 6-locale strings pass `check_catalogs.py`; `appcast.py` + `release_notes.py appcast` generate/validate 6-locale RSS 2.0 XML; Mac mini verified macOS Release linkage, `visionos` build, iOS `FOUND_SPARKLE=NONE`, and 777 macOS unit tests | Commit real `SPARKLE_PUBLIC_ED_KEY` in `Config/Mac.xcconfig`; store `SPARKLE_EDDSA_PRIVATE_KEY` in `mac-distribution`; publish live EdDSA-signed `appcast.xml` on `main` | **Partial (Waves 1-3 verified; human_needed)** |
| `MACDIST-04` | `32-02`, `32-04` | Sandboxed entitlement exceptions (`$(PRODUCT_BUNDLE_IDENTIFIER)-spks`, `-spki`) and `SUEnableInstallerLauncherService = true` wired in `App/EhPanda-macOS.entitlements` + `App/Info-macOS.plist`; `release_notes.py appcast` + `appcast.py` tested offline for 6-locale HTML CDATA release notes and `sign_update` parsing | Real-Mac signed & notarized Build A -> Build B Sparkle end-to-end upgrade with localized release notes displayed and zero sandbox `Installer.xpc` denials (or escalate `MAC-15` unsandboxed fallback) | **Blocked on Wave 4 real cert & Mac UAT** |
| `MACDIST-05` | `32-01`, `32-02`, `32-03`, `32-04` | `Config/Mac.xcconfig` stamps `EHPANDA_DISTRIBUTION_CHANNEL = github` at compile time (`package-channel.sh` never invoked); `.github/workflows/mac-release.yml` runs `BuildMac` and `PublishMac` in `environment: mac-distribution`, reads `MARKETING_VERSION` + `CURRENT_PROJECT_VERSION` from `project.pbxproj`, verifies `release_tag == version`, isolates Notary/EdDSA keys from `xcodebuild`, isolates `DEPLOY_KEY` in `PublishMac`; wired via `.github/workflows/deploy.yml` `Mac` job (`needs: Deploy`); verified by `actionlint` and `MacReleaseWorkflowTests` | Configure GitHub protected environment `mac-distribution` with required reviewer + 7 secrets and verify live workflow execution | **Partial (Waves 1-3 verified; human_needed)** |

---

## 2. Detailed Code-Level Verification (Waves 1-3)

### 2.1 Sparkle 2.10.1 Platform Isolation & Bundle Configuration (`MACDIST-03`, `MACDIST-05`)

- **SwiftPM & Xcode project scoping:**
  - `AppPackage/Package.swift` declares `.package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1")` and defines `.sparkle` with `condition: .when(platforms: [.macOS])`, attached exclusively to `.updaterClient`. No third-party Sparkle entry exists in `EhPanda.xcodeproj/project.pbxproj` (matching `AGENTS.md` and enforced by `Scripts/lint/check_repo.py`).
  - Both `AppPackage/Package.resolved` and `EhPanda.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` pin `sparkle` `2.10.1` (revision `ab7d71291238df6e0492143b120c9b696a35f603`).
  - `EhPanda.xcodeproj/project.pbxproj` sets `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES` and `LD_RUNPATH_SEARCH_PATHS[sdk=macosx*] = ("$(inherited)", "@executable_path/../Frameworks")` across both `Debug` and `Release` configurations.
- **Bundle plists, entitlements, and xcconfig:**
  - `App/Info-macOS.plist` declares `LSMinimumSystemVersion = $(MACOSX_DEPLOYMENT_TARGET)`, `SUFeedURL = https://ehpanda.app/appcast.xml`, `SUPublicEDKey = $(SPARKLE_PUBLIC_ED_KEY)`, `SUEnableAutomaticChecks = true`, and `SUEnableInstallerLauncherService = true`. `SUEnableDownloaderService` is omitted because `App/EhPanda-macOS.entitlements` already grants `com.apple.security.network.client` alongside `com.apple.security.app-sandbox` and `com.apple.security.temporary-exception.mach-lookup.global-name` (`$(PRODUCT_BUNDLE_IDENTIFIER)-spks`, `$(PRODUCT_BUNDLE_IDENTIFIER)-spki`).
  - `App/Info.plist` (shared by iOS/iPadOS/visionOS) contains zero `SU*` Sparkle keys, enforced by `Scripts/lint/bundle_keys.py` and `Scripts/lint/test_bundle_keys.py`.
  - `Config/Flavor.xcconfig` defines empty `SPARKLE_PUBLIC_ED_KEY =` for local builds from source; `Config/Mac.xcconfig` sets `EHPANDA_DISPLAY_NAME = EhPanda`, `EHPANDA_URL_SCHEME = ehpanda`, `EHPANDA_DISTRIBUTION_CHANNEL = github`, `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`, and `OTHER_CODE_SIGN_FLAGS = --timestamp $(inherited)`.
- **`UpdaterClient` isolation:**
  - `AppPackage/Sources/UpdaterClient/UpdaterClient.swift` exposes a pure-Swift `@DependencyClient` (`isConfigured`, `checkForUpdates`, `canCheckForUpdates`, `canCheckForUpdatesStream`, `automaticallyChecksForUpdates`, `setAutomaticallyChecksForUpdates`) plus `UpdaterConfiguration.isValid(feedURL:publicEDKey:isTesting:)`, with `DependencyKey` (`liveValue = Self.live`, `previewValue = Self.noop`, `testValue = Self.noop`) and explicit `.noop` closures.
  - `AppPackage/Sources/UpdaterClient/Platform/UpdaterClient+MacLive.swift` isolates `import Sparkle` inside `#if os(macOS)` (returning `.noop` in `#else`), creates `SPUStandardUpdaterController(startingUpdater: isConfigured, ...)` gated by `UpdaterConfiguration.isValid(...)`, and bridges `canCheckForUpdatesStream` via MainActor-managed `NSKeyValueObservation` with `onTermination` invalidation.

### 2.2 macOS UI Surface, 6-Locale Strings, and Release Compiler/Linker Fixes (`MACDIST-03`, `MAC-08`)

- **Menu bar (`MacCommands.swift` + `AppDelegateReducer.swift`):**
  - `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift` places `Button(.RLocalizable.menuCheckForUpdates) { launch.checkForUpdates() }.disabled(!launch.canCheckForUpdates)` inside `CommandGroup(after: .appInfo)` with no competing keyboard shortcut.
  - `AppLaunch` (`AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift`) guards `skipsAgeAssurance` inside `#if DEBUG`, keeps `resolvedUpdaterClient = .noop` when testing or running UI automation, and starts `MacUpdaterController.startObserving()` on macOS in `finishLaunching()` when `!AppInfo.isTesting`.
- **Settings > General (`GeneralSettingView.swift` + `GeneralSettingReducer.swift` + `SettingReducer+Body.swift`):**
  - `GeneralSettingView.swift` renders `updatesSection` strictly inside `#if os(macOS)` (`Section` header `.updates`, `AppToggle(.automaticallyCheckForUpdates, ...)` tagged with `AccessibilityIdentifiers.settingAutomaticUpdates`, footer `.automaticallyCheckForUpdatesFooter`). Zero update controls appear on iOS, iPadOS, or visionOS.
  - `SettingReducer.macScreenInitializationEffect(for: .general)` merges `.send(.macGeneral(.refreshAutomaticUpdates))`, hydrating `automaticallyChecksForUpdates` via `updaterClient.automaticallyChecksForUpdates()` and persisting changes via `updaterClient.setAutomaticallyChecksForUpdates(enabled)`.
- **Six-locale copy & alert keys:**
  - `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings` defines `updates`, `automatically_check_for_updates`, and `automatically_check_for_updates_footer` across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
  - `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` + `ResourceStringSymbols.swift` define `menu.check_for_updates` (`menuCheckForUpdates`) plus `updates.unavailable_title`, `updates.unavailable_message`, `updates.check_failed_title`, `updates.check_failed_message`, `updates.up_to_date_title`, and `updates.up_to_date_message` across all 6 locales.
  - `updates.unavailable_message` consistently says `macOS` (not `Mac`) in every locale (`de`: `macOS-Versionen`, `en`: `macOS`, `ja`: `macOS版`, `ko`: `macOS용`, `zh-Hans`: `macOS 版`, `zh-Hant`: `macOS 版`). Zero em dashes (`U+2014`) appear in any Phase 32 user-facing string.
  - Observation: `updatesUnavailableTitle`/`Message`, `updatesCheckFailedTitle`/`Message`, and `updatesUpToDateTitle`/`Message` are cataloged and exported on `LocalizedStringResource.RLocalizable` (`ResourceStringSymbols.swift`), while runtime behavior disables `Check for Updates...` when `!canCheckForUpdates` (`MacCommands.swift`) and relies on Sparkle's native `SPUStandardUpdaterController` UI for check-failed and up-to-date states.
- **Xcode 27.3 macOS Release fixes:**
  - `2b87488b8` (building on `32ec51873`, `3bbab3e1c`, `10762f202`): converts all 11 macOS `.popover(...)` sites to pass `attachmentAnchor: .rect(.bounds)` and non-optional `arrowEdge:` (or `arrowEdges:` where appropriate), and returns concrete `ModifiedContent<Self, Mac*PopoverModifier<PopoverContent>>` types from the 4 cross-module helpers (`DateSeekPickerView.swift`, `FiltersView.swift`, `NewSavedSearchView.swift`, `QuickSearchView.swift`), eliminating the Release WMO opaque return type descriptor linker failure.
  - `32ec51873` + `3bbab3e1c`: moves `public import Foundation` and `import Synchronization` inside `#if DEBUG` in `AppPackage/Sources/SearchFeature/RecentlyViewedFrameLog.swift` and scopes `skipsAgeAssurance` in `AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift` across `#if DEBUG` / `#else` to eliminate Release compiler warnings.

### 2.3 Signing, Packaging, Appcast Tooling & Protected CI Pipeline (`MACDIST-01`, `MACDIST-02`, `MACDIST-03`, `MACDIST-05`)

- **`actions-tool/mac-signing.sh` & `actions-tool/ExportOptions-macOS.plist`:**
  - `ExportOptions-macOS.plist` specifies `method = developer-id`, `signingStyle = manual`, `signingCertificate = Developer ID Application`, `manageAppVersionAndBuildNumber = false`, and `stripSwiftSymbols = true`.
  - `mac-signing.sh` creates an isolated temporary keychain in `RUNNER_TEMP`, writes `mac-signing.xcconfig` (`#include` of `Config/Mac.xcconfig`) or `mac-adhoc.xcconfig`, validates `APP_STORE_CONNECT_NOTARY_ISSUER_ID` as UUID, writes `.p8` and Sparkle EdDSA private keys under `umask 077` inside `RUNNER_TEMP/mac-signing/private_keys`, passes paths strictly through `GITHUB_OUTPUT` (never `GITHUB_ENV`), and removes all temporary keychains/files on `teardown`.
- **`Scripts/release/package_macos_dmg.py`:**
  - Verifies `Contents/Info.plist` (`EhPandaDistributionChannel == "github"`, `LSMinimumSystemVersion == "27.0"`, `SUFeedURL == "https://ehpanda.app/appcast.xml"`, `SUEnableInstallerLauncherService == true`, `SUEnableAutomaticChecks == true`, optional `--expected-version` / `--expected-build`).
  - Verifies `Sparkle.framework/Versions/Current` is a symlink (not flattened), required Sparkle components exist, and `otool -l` / `otool -L` show `@executable_path/../Frameworks` and `@rpath/Sparkle.framework/Versions/B/Sparkle`.
  - In `developer-id` mode, runs inside-out `codesign --force --options runtime --timestamp` across `Downloader.xpc`, `Installer.xpc`, `Autoupdate`, `Updater.app`, `Sparkle.framework`, and `EhPanda.app` (never `--deep`), then verifies `codesign --verify --deep --strict`, `Developer ID Application` authority, `TeamIdentifier`, `runtime`, `app-sandbox` + `-spks`/`-spki` on `EhPanda.app`, absence of `get-task-allow`, and absence of `app-sandbox` on `Installer.xpc`.
  - Packages `EhPanda-<version>.zip` (`ditto -c -k --keepParent` + `zipinfo` symlink check) and `EhPanda-<version>.dmg` (`hdiutil create -volname "EhPanda" ... -format UDZO` with `/Applications` symlink), runs `codesign` + `notarytool submit --wait` + `stapler` + `spctl --assess` on DMG and mounted `.app` (skipped in `--signing-mode adhoc` or `--dry-run`), and writes `EhPanda-<version>.sha256` + `package-manifest.json`.
- **`actions-tool/release_notes.py` & `actions-tool/appcast.py`:**
  - `release_notes.py appcast` generates HTML-escaped, CDATA-safe fragments (`<p>...</p>`, `<ul><li>...</li></ul>`, trailing `<p><a href="...">`) for all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).
  - `appcast.py` (`check-build`, `sign`, `update`, `validate`) enforces strictly monotonic integer `sparkle:version`, `minimumSystemVersion = 27.0`, HTTPS GitHub release `.dmg` enclosure URL, positive byte length, valid base64 EdDSA signature (unless `--dry-run` / `--allow-placeholder`), English fallback `<description>`, and all 6 `<description xml:lang="...">` elements.
  - Observation: `ReleaseNotes/` currently holds `3.0.0.md` and `3.1.0.md`; `ReleaseNotes/3.2.0.md` does not yet exist and will be authored as part of preparing the `3.2.0` release.
- **`.github/workflows/mac-release.yml`, `.github/workflows/deploy.yml`, `.github/workflows/actions.lock`:**
  - Both `BuildMac` and `PublishMac` run on `xcode-27` (`DEVELOPER_DIR: /Applications/Xcode_27.3.app/Contents/Developer`) inside protected `environment: mac-distribution`.
  - `workflow_dispatch` defaults `dry_run: true` and `signing_mode: adhoc`; `PublishMac` runs only when `!inputs.dry_run && inputs.signing_mode == 'developer-id'`.
  - `APP_STORE_CONNECT_NOTARY_PRIVATE_KEY` and `SPARKLE_EDDSA_PRIVATE_KEY` are written only via step outputs after `xcodebuild archive` and `xcodebuild -exportArchive`, and torn down with `if: always()`. `DEPLOY_KEY` never reaches `BuildMac` and is confined to `PublishMac`'s `Checkout` step; `PublishMac` runs no `xcodebuild`.
  - Sparkle 2.10.1 CLI release archive (`sign_update`) is verified against pinned SHA-256 `1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27`.
  - `deploy.yml` exposes `Deploy.outputs.version` and invokes `Mac` (`needs: Deploy`, `uses: ./.github/workflows/mac-release.yml`) forwarding all 13 explicit secrets; `.github/workflows/actions.lock` records pinned actions (`actions/checkout@v7.0.1`, `actions/download-artifact@v8.0.2`, `actions/upload-artifact@v7.0.2`).

---

## 3. Verification Runs & Cross-Checked Evidence

### 3.1 Local Static Checks Executed During Verification (on `c03783cca`)

| Check | Command | Result |
| --- | --- | --- |
| String catalogs (6 locales) | `python3 Scripts/catalog/check_catalogs.py` | Exit `0`: `0 problems in 26 catalogs, 1367 keys` |
| Fast repo, lint & workflow checks | `bash Scripts/lint/fast_check.sh --no-tests` | Exit `0`: `check_repo.py`, `check_catalogs.py`, lint-suppression grep, `ruff check`, `shellcheck --severity=style`, `shfmt -d`, and `actionlint` all passed |
| SwiftLint (all modules & targets) | `python3 Scripts/lint/lint_check.py --swiftlint all` | Exit `0`: `SwiftLint: no violation.` |
| App-storage isolation | `python3 Scripts/lint/app_storage_isolation.py check` | Exit `0`: `0 break(s) of the app-storage isolation rule.` |
| Phase 32 & repository Python unit suites | `python3 -m unittest discover -s Scripts/release -p 'test_*.py'` + `actions-tool/tests` + `Scripts/lint` | Exit `0`: `9` tests (`Scripts/release`) + `621` tests (`actions-tool/tests`) + `205` tests (`Scripts/lint`) = `835` passed (including `31` in `test_bundle_keys.py`, `185` in `test_workflows.py`, `9` in `test_package_macos_dmg.py`, `4` in `test_appcast.py`, `4` in `test_mac_signing.py`, `48` in `test_release_notes.py`) |
| Privacy, timezone & GPG hygiene | `git diff develop..HEAD` + `git log --format='%h %G? %aI %cI %s' develop..HEAD` | `0` absolute home-path leaks, `0` real names/orgs, `0` machine-timezone stamps, `0` em dashes in Phase 32 user-facing copy or docs (`Config/Mac.xcconfig` line 1 carries a comment em dash mirroring `Config/Flavor.xcconfig`); all `23` commits carry `G` signatures and `+08:00` offsets |

### 3.2 Cross-Checked Mac mini Build, Test & Dry-Run Evidence (`32-03-SUMMARY.md` on `9fb9b5c13`)

Recorded in `.planning/phases/32-mac-distribution/32-03-SUMMARY.md` (not re-executed locally on this host per active hardware test policy):

- `python3 Scripts/lint/platform_build_check.py --platform macos`: **PASSED** (`0` warnings, `0` errors, public API & `Contents/Info.plist` clean).
- `python3 Scripts/lint/platform_build_check.py --platform visionos`: **PASSED** (`0` warnings, `0` errors).
- `xcodebuild build -scheme EhPanda -configuration Release -destination 'generic/platform=macOS'`: **PASSED** (`0` warnings, `0` errors; Sparkle 2.10.1 `@rpath/Sparkle.framework/Versions/B/Sparkle` embedded with `Downloader.xpc` & `Installer.xpc`, `SUEnableInstallerLauncherService = true`, `SUFeedURL = https://ehpanda.app/appcast.xml`).
- macOS unit tests (`UpdaterClientTests`, `SettingFeatureTests`, `AppFeatureTests` - `777` tests): **PASSED 100%**.
- iOS zero-Sparkle linkage verification: **PASSED** (`FOUND_SPARKLE=NONE`).
- Ad-hoc dry-run archive + `Scripts/release/package_macos_dmg.py --signing-mode adhoc --dry-run`: **PASSED** (produced `EhPanda-3.2.0.dmg` 21M, `EhPanda-3.2.0.zip` 19M, `EhPanda-3.2.0.sha256`, `package-manifest.json` for version `3.2.0` build `172`).

---

## 4. Remaining Wave 4 (`32-04`) Human-Gated Items

Phase 32 cannot be marked complete until all four Wave 4 tasks in `.planning/phases/32-mac-distribution/32-04-PLAN.md` are completed and recorded:

1. **Owner / Account Holder credential provisioning (`32-04` Task 1):**
   - Generate `Developer ID Application` certificate (`.p12` base64 + password + `APPLE_TEAM_ID`).
   - Provision Team App Store Connect Notary API key (`APP_STORE_CONNECT_NOTARY_KEY_ID`, `APP_STORE_CONNECT_NOTARY_ISSUER_ID` UUID, `APP_STORE_CONNECT_NOTARY_PRIVATE_KEY` `.p8`).
   - Generate Sparkle 2.10.1 EdDSA keypair, commit `SPARKLE_PUBLIC_ED_KEY` in `Config/Mac.xcconfig`, and store `SPARKLE_EDDSA_PRIVATE_KEY` in GitHub.
   - Create protected `mac-distribution` GitHub environment with required reviewer and all 7 Mac distribution secrets.
2. **Developer ID signing, notarization, stapling & quarantined Gatekeeper check (`32-04` Task 2, `MACDIST-01`):**
   - Run live Developer ID export + `package_macos_dmg.py` (or `mac-release.yml` with `signing_mode: developer-id`).
   - Verify `xcrun notarytool submit --wait` (`Accepted`), `xcrun stapler validate`, `spctl --assess` on both DMG and mounted `EhPanda.app`, and clean quarantined launch from `/Applications`.
3. **Real-Mac sandboxed Sparkle A -> B end-to-end upgrade (`32-04` Task 3, `MACDIST-04`):**
   - Test signed & notarized Build A (`N`) -> Build B (`N+1`) via `Check for Updates...` against an HTTPS test `appcast.xml` with localized HTML release notes displayed and zero sandbox `Installer.xpc` denials (or escalate `MAC-15` unsandboxed fallback to owner).
4. **Website handoff & phase closure (`32-04` Task 4, `MACDIST-02`, `MACDIST-03`, `MACDIST-05`):**
   - Deliver handoff values (`27.0`, `EhPanda-<version>.dmg`, GitHub release asset URL pattern, `https://ehpanda.app/appcast.xml` 302 redirect) to `ehpanda-website`, refresh `32-VERIFICATION.md` to `passed`, and close `REQUIREMENTS.md` / `ROADMAP.md` / `STATE.md`.
