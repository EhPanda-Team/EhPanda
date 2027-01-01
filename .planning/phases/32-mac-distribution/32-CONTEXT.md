# Phase 32: Mac Distribution - Context

**Gathered:** 2027-01-01
**Status:** Ready for spike and planning
**Source:** Product decisions locked following `32-RESEARCH.md`

<domain>
## Phase Boundary

Deliver notarized Developer ID macOS distribution (`MACDIST-01` through `MACDIST-05`): Sparkle 2.10.x automatic and menu-bar updates scoped strictly to macOS, an EdDSA-signed `appcast.xml` in the repository with localized release notes in the update dialog, DMG + zip release artifacts, a protected GitHub Actions release job matching iOS marketing version and build number without post-signing re-stamping, and website Download page handoff values.

Out of scope here: macOS app shell/reader features (shipped in Phases 26-27), Mac App Store or TestFlight distribution (excluded by project scope), and editing `ehpanda-website` itself (handled in the website repository using the handoff values below).
</domain>

<decisions>
## Implementation Decisions

### 1. macOS Menu & Settings UI Surface (`MACDIST-03`)
- **D-01 (Menu bar entry):** Add `Check for Updates…` in the `EhPanda` app menu (`CommandGroup(after: .appInfo)` in `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift`), disabled when `UpdaterClient` reports checks are unavailable.
- **D-02 (Settings placement):** Place the `Automatically check for updates` toggle in macOS Settings **General** (`AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift`, gated under `#if os(macOS)`). Never show update controls on iOS, iPadOS, or visionOS.
- **D-03 (Sparkle strict platform scoping):** Add `Sparkle` (`exact: "2.10.1"`) to `AppPackage/Package.swift` behind a new `UpdaterClient` module using `.when(platforms: [.macOS])`. Keep `import Sparkle` inside `UpdaterClient/Platform/` behind a pure-Swift `@DependencyClient` API so iOS, iPadOS, and visionOS never link, import, or embed Sparkle (`public_api_check.py` and `uikit_boundary` compliant).

### 2. Spike-First Gate (`MACDIST-04`)
- **D-04 (Order of execution):** Execute the `MACDIST-04` Sparkle 2.10.x sandbox + Notary API key spike **before** requesting the Developer ID Application certificate, Sparkle EdDSA keypair, and protected `mac-distribution` GitHub environment from the account holder.
- **D-05 (Sandbox vs unsandboxed fallback):** Build and validate the sandboxed configuration first (`App/EhPanda-macOS.entitlements` with `com.apple.security.app-sandbox`, `network.client`, `files.user-selected.read-write`, and `com.apple.security.temporary-exception.mach-lookup.global-name` for `$(PRODUCT_BUNDLE_IDENTIFIER)-spks` and `-spki`; `App/Info-macOS.plist` with `SUEnableInstallerLauncherService = true` and `SUEnableAutomaticChecks = true`, omitting `SUEnableDownloaderService`). Only escalate to the unsandboxed `MAC-15` fallback if the sandboxed Sparkle update cannot pass end-to-end.
- **D-06 (Project build settings fix):** Add `LD_RUNPATH_SEARCH_PATHS[sdk=macosx*] = ("$(inherited)", "@executable_path/../Frameworks")` and `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES` on the `EhPanda` target (and/or `Config/Mac.xcconfig`) so the macOS executable resolves `Contents/Frameworks/Sparkle.framework` under Hardened Runtime.

### 3. Packaging, Channel Stamping & CI Preparation (`MACDIST-01`, `MACDIST-02`, `MACDIST-05`)
- **D-07 (Compile-time channel stamp):** Create `Config/Mac.xcconfig` to stamp `EhPandaDistributionChannel` at compile time (`xcodebuild archive -xcconfig ...`), ensuring the signed macOS app binary is never modified or re-stamped after signing.
- **D-08 (Ad-hoc and dry-run preparation first):** Ahead of receiving the Developer ID Application certificate, prepare the full packaging and release tooling in `dry_run` + ad-hoc signing mode:
  - `ditto -c -k --keepParent` `.zip` packaging (preserving `Sparkle.framework` symlinks)
  - `hdiutil create` `.dmg` packaging with `/Applications` symlink
  - `actions-tool/appcast.py` + `actions-tool/release_notes.py` `appcast` formatter producing `<description xml:lang="...">` release notes for all 6 locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) from `ReleaseNotes/<version>.md`
  - `.github/workflows/mac-release.yml` (called by `.github/workflows/deploy.yml` with `needs: Deploy` in protected environment `mac-distribution` with required reviewer, keeping API keys and `DEPLOY_KEY` isolated from `xcodebuild` macro/plugin steps)
  - `actions-tool/tests/test_workflows.py` updated for the new `Mac` release job.

### 4. Website Download Page Handoff (`MACDIST-02`, `MACDIST-03`)
- **D-09 (Website handoff contract):** Provide `ehpanda-website` with these exact values when the first notarized Mac release ships:
  - Lowest supported macOS version: `27.0`
  - DMG filename: `EhPanda-<version>.dmg` (GitHub release asset URL pattern: `https://github.com/EhPanda-Team/EhPanda/releases/download/<version>/EhPanda-<version>.dmg`; sibling archive `EhPanda-<version>.zip` also attached to the release)
  - Appcast URL: `https://ehpanda.app/appcast.xml` (recommended `302` redirect in `ehpanda-website/public/_redirects` to `https://github.com/EhPanda-Team/EhPanda/raw/main/appcast.xml`, matching `/AltStore.json`, `/SideStore.json`, and `/AltStorePAL.json`).
</decisions>

<specifics>
## Repository Guardrails & Audit Notes

- **No GSD labels outside `.planning/`:** Source files, comments, localized strings, and git commit messages must never reference GSD phase numbers, wave numbers, plan IDs, or `D-xx` labels.
- **Notary API key audit note:** Apple's App Store Connect API Key documentation states that **Individual** API keys cannot use `notarytool`; `notarytool` requires a **Team** App Store Connect API key (`--key`, `--key-id`, and `--issuer` UUID) or Apple ID + app-specific password. Because `app-marketplace` currently uses an Individual API key (no issuer ID), the `MACDIST-04` spike must explicitly verify `notarytool` key compatibility so the account holder request includes a Team Notary API key if needed.
- **Six-locale compliance:** New localized keys (`Check for Updates…`, `Automatically check for updates`) require reviewed translations across all six shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) passing `Scripts/catalog/check_catalogs.py`.
- **Commit hygiene:** Commit locally with `TZ=Asia/Shanghai AIRBUILD_GIT_COAUTHOR=0 git commit -S`, verify signature `G` and `+08:00` offsets, and never push.
</specifics>

<deferred>
## Deferred to Execution / External Account Holder

- Account holder generation of Developer ID Application `.p12`, Sparkle EdDSA keypair (`SUPublicEDKey` + `SPARKLE_EDDSA_PRIVATE_KEY`), Team Notary API key (if individual key is rejected by `notarytool`), and GitHub environment `mac-distribution` secrets.
- Live `notarytool` + `stapler` + `spctl --assess` verification and end-to-end `N` to `N+1` Sparkle update verification once the Developer ID certificate is provisioned.
</deferred>

---

*Phase: 32-mac-distribution*
*Context gathered: 2027-01-01*
