# Phase 32: Mac Distribution - Research

**Researched:** 2027-01-01
**Domain:** macOS Developer ID distribution, notarized DMG/zip packaging, Sparkle 2.10.x sandboxed self-updates, EdDSA appcast publishing, and GitHub Actions protected release automation.
**Requirements:** `MACDIST-01`, `MACDIST-02`, `MACDIST-03`, `MACDIST-04`, `MACDIST-05`
**Confidence:** HIGH for Xcode project layout, CI workflow invariants, lint/catalog gates, `notarytool` CLI flags (verified on Xcode 27.3 / `27C47`), and Sparkle 2.10.x documented configuration; MEDIUM-LOW (spike-gated) for transitive SPM binary framework signing of `Sparkle.framework` inside `xcodebuild -exportArchive` with Developer ID + App Sandbox and whether the existing individual App Store Connect API key has Notary service permissions (`MACDIST-04`).

---

## Summary

EhPanda already builds a native sandboxed macOS 27.0 app from the single multiplatform `EhPanda` target (`EhPanda.xcodeproj/project.pbxproj`, `App/Info-macOS.plist`, `App/EhPanda-macOS.entitlements`). Phase 32 ships that Mac app outside the Mac App Store as a Developer ID Application signed, hardened-runtime, notarized, and stapled `.dmg` (plus `.zip` attached to the GitHub release), with Sparkle 2.10.x automatic and menu-bar updates backed by an EdDSA-signed `appcast.xml` committed in this repository.

Three codebase findings shape the implementation plan:

1. **Missing macOS rpath and hardened runtime settings in `EhPanda.xcodeproj/project.pbxproj`:** Today, the `EhPanda` target defines `LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks");` with no `[sdk=macosx*]` override. On macOS, bundled frameworks reside in `EhPanda.app/Contents/Frameworks/` while the executable sits in `Contents/MacOS/EhPanda`, so `@executable_path/Frameworks` resolves to `Contents/MacOS/Frameworks/` and fails to load `Sparkle.framework` at launch. `EhPanda` must add `"LD_RUNPATH_SEARCH_PATHS[sdk=macosx*]" = ("$(inherited)", "@executable_path/../Frameworks");` and enable `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES` for Release/distribution builds.
2. **Transitive Sparkle binary XCFramework spike (`MACDIST-04`):** Per `AGENTS.md` and `Scripts/lint/check_repo.py`, third-party packages belong in `AppPackage/Package.swift` (not `EhPanda.xcodeproj`, which only allows `SwiftLintPlugins`). Sparkle 2.10.1 (`platforms: [.macOS(.v12)]`) is a binary `.xcframework` containing `Sparkle.framework/Versions/B/XPCServices/Installer.xpc`, `Downloader.xpc`, `Autoupdate`, and `Updater.app`. Adding Sparkle behind `.when(platforms: [.macOS])` in a new `UpdaterClient` package module keeps iOS, iPadOS, and visionOS builds completely free of Sparkle, while `MACDIST-04` must spike whether `xcodebuild -exportArchive` (`method = developer-id`) cleanly embeds and signs all nested Sparkle XPC/helper binaries under Hardened Runtime without `codesign --deep` or sandbox contamination.
3. **CI and key-isolation architecture:** Existing release tests in `actions-tool/tests/test_workflows.py` enforce strict job lists (`["Deploy", "Announce", "AltStorePAL"]`), tag immutability, single marketing/build versions across targets, and keeping API/signing keys off disk while `xcodebuild` executes Swift macros and package plugins. While waiting on the account holder to create the Developer ID Application certificate, the entire pipeline can be built and verified in dry-run / ad-hoc signing mode, leaving only the real Developer ID export, notarization, and live N -> N+1 Sparkle upgrade check gated on the certificate.

---

## 1. Current Project Baseline (Verified in Repository)

| Component | Current State | Phase 32 Impact |
|---|---|---|
| `EhPanda.xcodeproj/project.pbxproj` | Multiplatform `EhPanda` target: `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx xros xrsimulator"`, `MACOSX_DEPLOYMENT_TARGET = 27.0`, `MARKETING_VERSION = 3.2.0`, `CURRENT_PROJECT_VERSION = 172`, `CODE_SIGN_ENTITLEMENTS[sdk=macosx*] = App/EhPanda-macOS.entitlements`, `INFOPLIST_FILE[sdk=macosx*] = App/Info-macOS.plist`, `LD_RUNPATH_SEARCH_PATHS` = `@executable_path/Frameworks` only, `ENABLE_HARDENED_RUNTIME` unset | Add `LD_RUNPATH_SEARCH_PATHS[sdk=macosx*]` containing `@executable_path/../Frameworks`; enable `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES` (or via `Config/Mac.xcconfig`) |
| `App/EhPanda-macOS.entitlements` | `com.apple.security.app-sandbox = true`, `com.apple.security.files.user-selected.read-write = true`, `com.apple.security.network.client = true` | Add `com.apple.security.temporary-exception.mach-lookup.global-name` array with `$(PRODUCT_BUNDLE_IDENTIFIER)-spks` and `$(PRODUCT_BUNDLE_IDENTIFIER)-spki` |
| `App/Info-macOS.plist` | Contains `AirFeedbackAppKey`, `CFBundleURLTypes` (`$(EHPANDA_URL_SCHEME)`), `EhPandaDistributionChannel`, `NSPrefersDisplaySafeAreaCompatibilityMode = false`, `SentryDSN`, `TelemetryDeck*`; lacks Sparkle keys and `LSMinimumSystemVersion` | Add `LSMinimumSystemVersion` (`$(MACOSX_DEPLOYMENT_TARGET)`), `LSApplicationCategoryType` (`public.app-category.entertainment` or `utilities`), `SUFeedURL`, `SUPublicEDKey`, `SUEnableInstallerLauncherService = true`, `SUEnableAutomaticChecks = true` |
| `AppPackage/Package.swift` | `swift-tools-version: 6.4`, `platforms: [.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`, no Sparkle dependency | Add `.package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1")` and module `UpdaterClient` depending on `.product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS]))`; wire into `AppFeature` (and `SettingFeature`) |
| `AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift` | Closed enum: `github`, `altstore`, `sidestore`, `altstorePAL`, `beta`, `source`; pinned by `DistributionChannelTests` | Decide whether Mac uses `.github` (paired with `SystemVersionParameters.platform == "macOS"` already in `AnalyticsClient`) or adds a dedicated case (e.g. `mac` / `githubMac`); set at build time in `Config/Mac.xcconfig` |
| `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift` | Defines `EhPanda` app commands (`New`, `Edit`, `View`, `Gallery`), no `Check for Updates…` command yet | Add `CommandGroup(after: .appInfo)` with `Check for Updates…` wired to `UpdaterClient` |
| `AppPackage/Sources/SettingFeature/` | `SettingView` renders macOS `NavigationSplitView` (`Account`, `General`, `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`); no update toggle yet | Add `"Automatically check for updates"` toggle (and optional `"Check for Updates…"` action) once `@design` and `@naming` finalize placement and 6-language copy |
| `.github/workflows/deploy.yml` | Dispatched manually on `main`; `Deploy` builds unsigned iOS IPAs, creates tag `<version>` on `github.sha`, updates `AltStore.json` & `SideStore.json`; `Announce` and `AltStorePAL` depend on `Deploy` | Add `MacDistribution` job (`needs: Deploy`, calling a reusable macOS release workflow in a protected environment) + update `actions-tool/tests/test_workflows.py` |
| `Scripts/lint/` | `check_repo.py` enforces Xcode allowlist (only `SwiftLintPlugins` in `project.pbxproj`), per-module `.swiftlint.yml`, `parallelizable: true` on all test plans; `public_api_check.py` bans `AppKit`/`UIKit` in public module APIs; `bundle_keys.py` enforces `Info-macOS.plist` rules; `uikit_boundary` bans `AppKit`/`NS*` outside `Platform/` | `UpdaterClient` needs `.swiftlint.yml`, Sparkle/AppKit imports isolated under `UpdaterClient/Platform/`, and pure-Swift public API |

---

## 2. Sparkle 2.10.x Integration Scoped Strictly to macOS (`MACDIST-03`)

### 2.1 Package Dependency & Platform Isolation

- **Sparkle version:** Pin `exact: "2.10.1"` (`https://github.com/sparkle-project/Sparkle`), matching the repo's supply-chain pinning convention (`ColorfulX`, `sentry-cocoa`, `swift-snapshot-testing`). Sparkle 2.10.x dropped CocoaPods support, requires macOS 12.0+, and distributes a signed binary `.xcframework` (`Sparkle-for-Swift-Package-Manager.zip`) via Swift Package Manager.
- **Why a dedicated `UpdaterClient` module:**
  - `check_repo.py` forbids adding third-party packages directly in `EhPanda.xcodeproj/project.pbxproj`.
  - Sparkle's `Package.swift` declares `platforms: [.macOS(.v12)]` only. Linking it unconditionally into `AppPackage` targets breaks iOS and visionOS builds.
  - Declaring `.product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS]))` on a dedicated `UpdaterClient` target in `AppPackage/Package.swift` ensures **zero Sparkle binaries, headers, or symbols are compiled, linked, or embedded** into iOS, iPadOS, or visionOS targets.
  - Exclude `UpdaterClient` from nothing special in `products` (all non-test, non-support modules are exported as libraries in `AppPackage/Package.swift`), and verify with `Scripts/lint/platform_build_check.py` for both `macos` and `visionos` plus `Scripts/lint/lint_check.py` for `ios`.

### 2.2 `UpdaterClient` Module Structure & Lint Compliance

```text
AppPackage/Sources/UpdaterClient/
  .swiftlint.yml                  # parent_config: ../../../.swiftlint.yml
  UpdaterClient.swift             # @DependencyClient neutral public Swift API (Sendable)
  Platform/
    UpdaterClient+macOS.swift     # #if os(macOS) SPUStandardUpdaterController wrapper
    UpdaterClient+Stub.swift      # #if !os(macOS) no-op liveValue
```

- **Public API surface (pure Swift / TCA `@DependencyClient`, zero `Sparkle` or `AppKit` types):**
  - `start: @Sendable () -> Void` (or initialized lazily on first access by the `@MainActor` controller holder; note `AppLaunch` runs on `@MainActor`)
  - `checkForUpdates: @MainActor @Sendable () -> Void`
  - `canCheckForUpdates: @MainActor @Sendable () -> Bool` (plus an `AsyncStream<Bool>` for SwiftUI command/button disablement via KVO on `SPUUpdater.canCheckForUpdates`)
  - `automaticallyChecksForUpdates: @MainActor @Sendable () -> Bool`
  - `setAutomaticallyChecksForUpdates: @MainActor @Sendable (Bool) -> Void`
- **Important Sparkle lifecycle & testing guard:**
  - `SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)` **immediately starts Sparkle** and reads `SUFeedURL` / `SUPublicEDKey` from `Bundle.main`.
  - Under unit tests or UI tests (`AppInfo.isTesting` or `UITestAutomation` / `#if DEBUG` without valid feed or under `TestNetworkGuard`), `UpdaterClient` must **not** trigger network requests or present Sparkle modal update dialogs! Pass `startingUpdater: !AppInfo.isTesting && !isUITesting` (or use `UpdaterClient.noop` in `AppLaunch` when `AppInfo.isTesting || configuration != nil`, matching `ageAssuranceClient = .noop`).
  - Also keep `UpdaterClient` compatible with `TestNetworkGuard`: even if `SPUStandardUpdaterController` initializes in a Release or manual Debug run, `XCTest` targets never call `SUUpdater` network fetches.
- **Public API & `uikit_boundary` checks:**
  - Putting `import Sparkle` inside `UpdaterClient/Platform/UpdaterClient+macOS.swift` keeps `import Sparkle` and any `NS*` / AppKit bridging inside `Platform/` (exempt from `uikit_boundary`) and keeps `public` APIs free of AppKit/Sparkle types (`public_api_check.py`).
  - In `App/Info-macOS.plist` vs `App/Info.plist`: `SUFeedURL`, `SUPublicEDKey`, `SUEnableInstallerLauncherService`, and `SUEnableAutomaticChecks` belong ONLY in `App/Info-macOS.plist`. `Scripts/lint/bundle_keys.py` verifies `Info-macOS.plist` is never copied into any bundle as a resource and iOS/visionOS apps only use `App/Info.plist`.

---

## 3. Spike Design: Sandboxed Sparkle 2.10.x + Developer ID + Hardened Runtime (`MACDIST-04`)

`MACDIST-04` gates the architecture of `MAC-15` (App Sandbox vs unsandboxed fallback) and CI notarization. Run this spike as the first executable step once the Developer ID Application certificate is available (with dry-run / ad-hoc preparation completed beforehand).

### 3.1 Required Sandbox & Hardened Runtime Configuration

1. **Main app entitlements (`App/EhPanda-macOS.entitlements`):**
   Keep existing three entitlements (`app-sandbox`, `files.user-selected.read-write`, `network.client`) and add Sparkle's Mach-lookup temporary exception:
   ```xml
   <key>com.apple.security.app-sandbox</key>
   <true/>
   <key>com.apple.security.files.user-selected.read-write</key>
   <true/>
   <key>com.apple.security.network.client</key>
   <true/>
   <key>com.apple.security.temporary-exception.mach-lookup.global-name</key>
   <array>
       <string>$(PRODUCT_BUNDLE_IDENTIFIER)-spks</string>
       <string>$(PRODUCT_BUNDLE_IDENTIFIER)-spki</string>
   </array>
   ```
   - `$(PRODUCT_BUNDLE_IDENTIFIER)-spks` allows communication with Sparkle's status/installer launcher service (`Installer.xpc`).
   - `$(PRODUCT_BUNDLE_IDENTIFIER)-spki` allows communication with Sparkle's installer service.
   - Note: `com.apple.security.temporary-exception.mach-lookup.global-name` is allowed by Apple Notarization / Developer ID (it is only restricted by Mac App Store review, which is out of scope).

2. **`App/Info-macOS.plist` sandbox keys:**
   ```xml
   <key>SUEnableInstallerLauncherService</key>
   <true/>
   ```
   - `SUEnableInstallerLauncherService` is **mandatory** in a sandboxed app so `Installer.xpc` can perform the replacement outside the sandbox container.
   - `SUEnableDownloaderService` is **omitted** (`NO`) because `App/EhPanda-macOS.entitlements` already grants `com.apple.security.network.client`.

3. **Build settings (`EhPanda.xcodeproj/project.pbxproj` / `Config/Mac.xcconfig`):**
   - `LD_RUNPATH_SEARCH_PATHS[sdk=macosx*] = "$(inherited)" "@executable_path/../Frameworks"`
   - `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES` (do **not** enable `com.apple.security.cs.disable-library-validation` in Release/distribution builds).

### 3.2 Critical Spike Risks & Verification Checklist

| Spike Question | Why It Must Be Tested Empirically | Pass Criteria | Mitigation / Fallback if Failed |
|---|---|---|---|
| **S1: Transitive binary `.xcframework` embedding & `exportArchive` signing** | `Sparkle` is declared inside `AppPackage` (`UpdaterClient`), not directly in `EhPanda.xcodeproj`. `xcodebuild -exportArchive` (`method = developer-id`) must embed `Sparkle.framework` in `Contents/Frameworks/` and re-sign nested `Installer.xpc`, `Downloader.xpc`, `Autoupdate`, and `Updater.app` with Developer ID + `--options runtime`, **without** `codesign --deep` (which corrupts XPC entitlements) and **without** copying `app-sandbox` onto `Installer.xpc` | `EhPanda.app/Contents/Frameworks/Sparkle.framework` exists; `codesign --verify --deep --strict` passes; `codesign -d --entitlements -` on `Installer.xpc` shows NO `app-sandbox`; `otool -L Contents/MacOS/EhPanda` resolves `@rpath/Sparkle.framework` via `@executable_path/../Frameworks` | If `exportArchive` leaves nested Sparkle components unsigned or mis-signed, run explicit inside-out re-signing after export: `Installer.xpc`, `Downloader.xpc` (`--preserve-metadata=entitlements`), `Autoupdate`, `Updater.app`, `Sparkle.framework`, then `EhPanda.app` (`--entitlements App/EhPanda-macOS.entitlements`) |
| **S2: Library Validation under Hardened Runtime** | Hardened Runtime turns on Library Validation by default; macOS refuses to load `Sparkle.framework` unless its Team ID matches `EhPanda`'s Team ID | Developer ID build launches cleanly on a clean Mac/VM with zero `dyld` Library Validation errors | Verify local Debug builds sign with `Apple Development` (same team) or document ad-hoc Debug behavior; never weaken Release hardened runtime |
| **S3: `notarytool` auth with existing ASC individual key** | Existing `app-marketplace` secret uses an **individual** App Store Connect API key (`.p8`). Verified via `xcrun notarytool submit --help` (1.1.4): `--key <path> --key-id <id>` is supported, and `--issuer` must be **omitted** for individual keys | `xcrun notarytool submit EhPanda-*.dmg --key "$ASC_KEY_PATH" --key-id "$APP_STORE_CONNECT_KEY_ID" --wait` returns `status: Accepted` and `xcrun stapler staple` + `spctl --assess` succeed | If the existing key lacks Developer ID / Notary role, create/supply a dedicated Notary key or team key (`APP_STORE_CONNECT_NOTARY_*`) in the protected GitHub environment |
| **S4: Live N -> N+1 self-update in App Sandbox** | Console errors like `deny(1) mach-lookup app.ehpanda-spks` or `Installer` permission failures only surface during a real update handoff | Signed & notarized build `N` fetches test appcast, renders release notes, downloads build `N+1`, installs via `Installer.xpc`, and relaunches as `N+1` with zero sandbox denials | Escalate to owner decision per `MAC-15`: remove `com.apple.security.app-sandbox` and add a bundle-ID path namespace in `FileUtil` + `DataCache` |

---

## 4. EdDSA Signing, Appcast XML, Release Notes & In-App Update UX (`MACDIST-03`, `MACDIST-04`)

### 4.1 EdDSA Key Management

- **One-time offline setup (account holder / maintainer):**
  1. Extract Sparkle's CLI tools (`generate_keys`, `sign_update`, `generate_appcast`) from the pinned Sparkle 2.10.1 release (`Sparkle-2.10.1.tar.xz` or SwiftPM artifact).
  2. Run `generate_keys` to produce the Ed25519 key pair.
  3. Commit the base64 public key into `App/Info-macOS.plist` under `<key>SUPublicEDKey</key>`.
  4. Export the private key (`generate_keys -x <file>`) and store it in the protected GitHub environment secret `SPARKLE_EDDSA_PRIVATE_KEY` (never committed; deleted immediately from runner temp after `sign_update`).
- **CI signing:**
  - Run `sign_update --ed-key-file "$SPARKLE_KEY_PATH" "$FINAL_STAPLED_DMG"` **after** notarization and `xcrun stapler staple` (stapling mutates the DMG file, which would invalidate an earlier length/signature).
  - Capture the `sparkle:edSignature` and `length` attributes for `appcast.xml`.

### 4.2 `SUFeedURL` and Repository `appcast.xml`

- **Recommended `SUFeedURL`:** `https://ehpanda.app/appcast.xml` (backed by a `302` redirect in `ehpanda-website/public/_redirects` to `https://github.com/EhPanda-Team/EhPanda/raw/main/appcast.xml`, matching `/AltStore.json`, `/SideStore.json`, and `/AltStorePAL.json`), or directly `https://raw.githubusercontent.com/EhPanda-Team/EhPanda/main/appcast.xml`.
  - **Tradeoff:** `ehpanda.app/appcast.xml` lets the upstream location change later even for already-shipped Mac binaries (since `SUFeedURL` is baked into `Info-macOS.plist`), and `URLSession` follows HTTP 302 redirects automatically; direct `raw.githubusercontent.com` avoids one redirect hop. Confirm choice with owner before shipping the first Mac release.
- **Appcast file (`appcast.xml` at repository root):**
  - Updated deterministically by a script in `actions-tool/` (e.g., `actions-tool/appcast.py` + unit tests in `actions-tool/tests/test_appcast.py`, following the `altstore-add-version.jq` / `pal_publish.py` pattern rather than scanning binary archives with `generate_appcast` in CI).
  - Required `<item>` fields:
    - `<title>`: release title from `ReleaseNotes/<version>.md` (or `EhPanda <version>`)
    - `<pubDate>`: RFC 2822 UTC timestamp
    - `<sparkle:version>`: integer build number (`CFBundleVersion`, matching iOS `CURRENT_PROJECT_VERSION`)
    - `<sparkle:shortVersionString>`: marketing version (`CFBundleShortVersionString`, e.g. `3.2.0`)
    - `<sparkle:minimumSystemVersion>`: `27.0` (matches `MACOSX_DEPLOYMENT_TARGET`)
    - Localized `<description xml:lang="...">` CDATA blocks for all 6 shipped languages (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) plus an untagged fallback `<description>` (English) generated directly from `ReleaseNotes/<version>.md` via a new `appcast` formatter in `actions-tool/release_notes.py`! Using inline `<description>` HTML avoids hosting 6 external HTML files and avoids `sparkle:releaseNotesLink` signature attributes.
    - `<enclosure url="https://github.com/EhPanda-Team/EhPanda/releases/download/<version>/EhPanda-<version>.dmg" length="<bytes>" type="application/octet-stream" sparkle:edSignature="<sig>" />`
  - **History retention:** Prepend new `<item>` entries (or keep recent items in descending `sparkle:version` order) so users on any older Mac release receive release notes and update cleanly.

### 4.3 Automatic Checks, Menu Bar & Settings UI (`MACDIST-03`)

- **Automatic checks:**
  - Set `SUEnableAutomaticChecks = true` in `App/Info-macOS.plist` so Sparkle enables background update checks by default without showing Sparkle's first/second-launch permission prompt.
  - Expose `automaticallyChecksForUpdates` in Settings so users can turn automatic checks off or back on (persisted by Sparkle in `UserDefaults` under `SUEnableAutomaticChecks` - no `Setting` schema migration needed).
- **Menu bar (`AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift`):**
  - Already specified in `ehpanda-design/app/behavior/20-app-wide.md` (`EhPanda > Check for Updates…`, right after `About EhPanda`).
  - Add `CommandGroup(after: .appInfo)` with `Button(.RLocalizable.menuCheckForUpdates) { ... }.disabled(!updaterState.canCheckForUpdates)` (and `Divider()` if needed for native macOS grouping).
- **Settings UI & `@design` / `@naming` Needs:**
  - **From `@design`:** Specify where the macOS `"Automatically check for updates"` toggle (and optional `"Check for Updates…"` button) appears in the macOS Settings window (`Settings-Mac` / General Settings vs `Settings-About-Mac` in `ehpanda-design`). Note that `AboutView.swift` on macOS currently displays `"EhPanda <version> (<build>)"` in `.navigationTitle(...)` while `19-settings-pages.md` describes `"EhPanda"` + `.navigationSubtitle`; confirm whether About or General hosts the update controls on `Settings-*-Mac`.
  - **From `@naming` (6-language copy in `de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`):**
    1. `Check for Updates…` (menu bar item, trailing ellipsis `…`, localized in `Resources/Resources/Localizable.xcstrings` and forwarded via `ResourceStringSymbols.swift`)
    2. `Automatically check for updates` (Settings toggle label on macOS)
    3. Optional section header / footer (e.g., `Software Update` / description if `@design` places it in its own section in General or About). Note: Sparkle's own updater alert/progress/release-notes dialog ships localized in `Sparkle.framework` for `en`, `de`, `ja`, `ko`, `zh-Hans`, and `zh-Hant`.

---

## 5. Packaging, Developer ID Signing, Notarization & CI Pipeline (`MACDIST-01`, `MACDIST-02`, `MACDIST-05`)

### 5.1 Distribution Channel, Versions & No Post-Signing Re-Stamping

- **Same marketing version and build number as iOS (`MACDIST-05`):**
  - `deploy.yml` already extracts `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` from `EhPanda.xcodeproj/project.pbxproj`. Because the multiplatform `EhPanda` target shares both settings across iOS and macOS, the Mac archive automatically matches the iOS release without any separate version source.
  - Also verify `CURRENT_PROJECT_VERSION` is strictly greater than any `<sparkle:version>` already in `appcast.xml` before building (extend `actions-tool/check-build-number.sh` or add a check in the Mac pre-build step).
- **Channel stamp at compile time (`Config/Mac.xcconfig`):**
  - Signed builds must **never** modify `Info.plist` after signing (`package-channel.sh` explicitly refuses signed bundles).
  - Create `Config/Mac.xcconfig` (parallel to `Config/Marketplace.xcconfig`) setting:
    - `EHPANDA_DISTRIBUTION_CHANNEL = ...` (compile-time stamp read by `App/Info-macOS.plist`).
    - `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`
    - `CODE_SIGN_STYLE = Manual`
    - `CODE_SIGN_IDENTITY[sdk=macosx*] = Developer ID Application`
    - `OTHER_CODE_SIGN_FLAGS = --timestamp $(inherited)`
  - **Open decision for `DistributionChannel`:** Either reuse `.github` (and rely on `SystemVersionParameters.platform == "macOS"` in `AnalyticsClient` + `Device: Mac` in `CrashReporting` / `AirFeedback`) OR add a dedicated case (e.g. `mac` / `githubMac`) to `DistributionChannel.swift` and `DistributionChannelTests.swift`. Note that `DistributionChannel` is an analytics dashboard dimension (`App.distributionChannel`) and `CrashReporter` uses `channel.rawValue` as `options.environment`.

### 5.2 Packaging, Signing, Notarization & Verification Steps

1. **Archive & dSYMs:**
   - `xcodebuild archive -skipMacroValidation -skipPackagePluginValidation -scheme EhPanda -destination 'generic/platform=macOS' -archivePath "$MAC_ARCHIVE_PATH" -xcconfig "$MAC_SIGNING_XCCONFIG" OTHER_CODE_SIGN_FLAGS="--timestamp --keychain $MAC_KEYCHAIN" GCC_OPTIMIZATION_LEVEL=s SWIFT_OPTIMIZATION_LEVEL=-O TELEMETRYDECK_APP_ID=... TELEMETRYDECK_SALT=... SENTRY_DSN=... AIRFEEDBACK_APP_KEY=...`
   - Verify `SentryDSN`, `TelemetryDeck*`, `AirFeedbackAppKey`, and `EhPandaDistributionChannel` in `Contents/Info.plist`.
   - Upload dSYMs with `actions-tool/upload-dsyms.sh` and upload `EhPanda-macOS-dSYMs` artifact (Sentry `CrashReporter` already supports macOS).
2. **Export `.app`:**
   - `xcodebuild -exportArchive -archivePath "$MAC_ARCHIVE_PATH" -exportOptionsPlist "$MAC_EXPORT_OPTIONS" -exportPath "$MAC_EXPORT_PATH"` using `actions-tool/ExportOptions-macOS.plist` (`destination = export`, `method = developer-id`, `signingStyle = manual`, `signingCertificate = Developer ID Application`, `manageAppVersionAndBuildNumber = false`).
   - Run pre-package verification:
     - `codesign --verify --deep --strict "$APP_PATH"`
     - `codesign -dvv "$APP_PATH"` checks `Authority=Developer ID Application: `, `TeamIdentifier=$APPLE_TEAM_ID`, and `flags=...(runtime)` (Hardened Runtime).
     - `codesign -d --entitlements - --xml "$APP_PATH"` verifies `com.apple.security.app-sandbox = true`, `com.apple.security.temporary-exception.mach-lookup.global-name` contains `app.ehpanda-spks` & `app.ehpanda-spki`, and `com.apple.security.get-task-allow` is absent/false.
     - Verify `Contents/Frameworks/Sparkle.framework` is present, symlink structure is intact, and `Installer.xpc` is signed with Hardened Runtime without `app-sandbox`.
3. **Create `.zip` & `.dmg` (`MACDIST-02`):**
   - **`.zip`:** `ditto -c -k --keepParent "$APP_PATH" "$MAC_ZIP_PATH"` (`EhPanda-<version>.zip`). `ditto` preserves macOS resource forks, permissions, and symlinks inside `Sparkle.framework` (`zip -r` without `--symlinks` flattens symlinks and breaks Gatekeeper!).
   - **`.dmg`:** Create a clean staging directory containing `EhPanda.app` (copied via `ditto`) and an `Applications` symlink (`ln -s /Applications "$STAGING/Applications"`), then `hdiutil create -volname "EhPanda" -srcfolder "$STAGING" -ov -format UDZO "$MAC_DMG_PATH"` (`EhPanda-<version>.dmg`).
   - Sign the `.dmg`: `codesign --force --sign "Developer ID Application" --timestamp --keychain "$MAC_KEYCHAIN" "$MAC_DMG_PATH"`.
4. **Notarize, Staple & Assess (`MACDIST-01`):**
   - Tear down the signing keychain first; write the `.p8` key file only for the notary step (mirroring `marketplace-upload.yml` secret hygiene).
   - Submit DMG: `xcrun notarytool submit "$MAC_DMG_PATH" --key "$ASC_KEY_PATH" --key-id "$APP_STORE_CONNECT_KEY_ID" --wait --timeout 30m` (omit `--issuer` if individual key; include `--issuer` only if team key).
   - Staple DMG: `xcrun stapler staple "$MAC_DMG_PATH"` and validate with `xcrun stapler validate "$MAC_DMG_PATH"`.
   - Gatekeeper assessment (`MACDIST-01`):
     - `spctl --assess --type open --context context:primary-signature --verbose=4 "$MAC_DMG_PATH"`
     - Attach DMG (`hdiutil attach "$MAC_DMG_PATH" -nobrowse -readonly`), verify `spctl --assess --type execute --verbose=4 "/Volumes/EhPanda/EhPanda.app"` and `codesign --verify --deep --strict "/Volumes/EhPanda/EhPanda.app"`, then `hdiutil detach`.
5. **EdDSA Sign & Publish (`MACDIST-02`, `MACDIST-03`, `MACDIST-05`):**
   - Write `SPARKLE_EDDSA_PRIVATE_KEY` only after notarization/stapling, run `sign_update --ed-key-file` on the stapled `EhPanda-<version>.dmg`, remove the key immediately.
   - Attach `EhPanda-<version>.dmg` and `EhPanda-<version>.zip` to the existing GitHub release for tag `<version>`, and update + push `appcast.xml` on `main`.

### 5.3 CI Protected Environment & Ad-Hoc / Dry-Run Preparation (`MACDIST-01`, `MACDIST-05`)

- **Protected environment job & secret isolation:**
  - Add a reusable workflow `.github/workflows/mac-release.yml` (parallel to `marketplace-upload.yml`), called by `deploy.yml` as job `Mac` (`needs: Deploy`, parallel to `Announce` and `AltStorePAL`).
  - `mac-release.yml` runs in a dedicated protected GitHub environment (e.g., `mac-distribution`) with a required reviewer, `concurrency: { group: mac-release, cancel-in-progress: false }`, and `workflow_dispatch` inputs (`dry_run: boolean`, default `true`; `signing_mode: adhoc | developer-id`, default `developer-id` on release / `adhoc` for prep dry runs).
  - **Key isolation rule (from `marketplace-upload.yml`):**
    - `APP_STORE_CONNECT_PRIVATE_KEY` and `SPARKLE_EDDSA_PRIVATE_KEY` must **never** exist on disk while `xcodebuild` runs (because SwiftLintPlugins / macros execute during the build).
    - Furthermore, `DEPLOY_KEY` (which can push to `main`) should stay in a separate follow-up job (`PublishMacRelease`, `needs: BuildMac`, `permissions: contents: write`, checking out with `DEPLOY_KEY`, downloading the DMG/zip/appcast-item artifacts, uploading to the GitHub release, and committing `appcast.xml`), so build-time package plugins never share a runner step/environment with `DEPLOY_KEY`!
- **Ad-hoc + dry-run preparation while waiting on Developer ID certificate:**
  - Until `DEVELOPER_ID_CERTIFICATE` and `DEVELOPER_ID_CERTIFICATE_PASSWORD` secrets exist, `mac-release.yml` (`dry_run: true`, `ad_hoc` mode) exercises:
    1. `Config/Mac.xcconfig` build-time channel stamp and version/build match against `Deploy`.
    2. `xcodebuild archive` (`CODE_SIGN_IDENTITY="-"`, `ENABLE_HARDENED_RUNTIME=YES`), verifying `Contents/Info.plist`, `Contents/Frameworks/Sparkle.framework`, and entitlements (`app-sandbox`, `-spks`, `-spki`).
    3. `ditto` `.zip` and `hdiutil` `.dmg` creation, symlink integrity check inside `Sparkle.framework`, and dry-run `appcast.xml` generation + XML/schema validation (with placeholder signature when `dry_run: true`).
    4. Upload `.dmg`, `.zip`, `dSYMs`, and generated `appcast-preview.xml` as workflow artifacts without attaching to a GitHub release, pushing `appcast.xml`, or calling `notarytool`.
- **Workflow test suite impact:** Updating `deploy.yml` requires updating `actions-tool/tests/test_workflows.py` (which currently asserts `list(self.deploy["jobs"]) == ["Deploy", "Announce", "AltStorePAL"]`) and adding a dedicated test class for `mac-release.yml` covering secret/key isolation, `dry_run` safety, and `actions.lock` compliance (`gh actions-lock` if any action changes, though all needed actions `checkout@v7`, `upload-artifact@v7`, `download-artifact@v8`, `action-gh-release@v3` are already in `actions.lock`).

---

## 6. Website Handoff Details (`ehpanda-website`)

When Phase 32 ships the first notarized Mac release, hand these exact facts to `ehpanda-website`:

| Handoff Item | Exact Value / Pattern | Notes |
|---|---|---|
| **Lowest supported macOS version** | `27.0` (macOS 27) | Matches `MACOSX_DEPLOYMENT_TARGET = 27.0` in `EhPanda.xcodeproj/project.pbxproj` and `.macOS(.v27)` in `AppPackage/Package.swift` (string `'27.0'`, never coerced to number `27`, matching `ehpanda-website/app/facts.ts`) |
| **DMG filename** | `EhPanda-<version>.dmg` (e.g., `EhPanda-3.2.0.dmg`) | Release zip sibling: `EhPanda-<version>.zip` |
| **GitHub release asset URL pattern** | `https://github.com/EhPanda-Team/EhPanda/releases/download/<version>/EhPanda-<version>.dmg` | Can be derived from `FACTS.appVersion` in `ehpanda-website/app/facts.ts` (or `https://github.com/EhPanda-Team/EhPanda/releases/latest/download/...` if preferred, though versioned filename matches `EhPanda-<version>.dmg`) |
| **Appcast URL** | `https://ehpanda.app/appcast.xml` (302 redirect to `https://github.com/EhPanda-Team/EhPanda/raw/main/appcast.xml`) | Same pattern as `/AltStore.json`, `/SideStore.json`, and `/AltStorePAL.json` in `ehpanda-website/public/_redirects` (canonical `appcast.xml` committed to `main` in `EhPanda-Team/EhPanda`) |

---

## 7. Exact Account Holder / App Store Connect Prerequisites

Before live `MACDIST-01` notarization and `MACDIST-04` end-to-end Sparkle testing can execute:

1. **Developer ID Application Certificate** (created by the Apple Developer Account Holder - Admin/Developer roles cannot create Developer ID Application certificates):
   - Export as password-protected `.p12` with private key.
   - Populate protected GitHub environment secrets:
     - `DEVELOPER_ID_CERTIFICATE` (base64-encoded `.p12`)
     - `DEVELOPER_ID_CERTIFICATE_PASSWORD`
     - `APPLE_TEAM_ID` (can mirror `app-marketplace` secret)
   - No App ID record and no provisioning profile are required for Developer ID distribution using only standard sandbox + temporary mach-lookup exceptions.
2. **Notary Service API Key Access:**
   - Verify whether the existing individual App Store Connect API key (`APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_PRIVATE_KEY`) can invoke `xcrun notarytool submit` (without `--issuer`). If not, generate/supply a key with Developer/Admin Notary access in the protected environment.
3. **Sparkle EdDSA Signing Key Pair:**
   - Generate once offline via Sparkle 2.10.1 `generate_keys`.
   - Commit the public key string to `App/Info-macOS.plist` (`SUPublicEDKey`).
   - Store the private key in the protected GitHub environment secret `SPARKLE_EDDSA_PRIVATE_KEY`.
4. **GitHub Protected Environment (`mac-distribution`):**
   - Create environment `mac-distribution` on `EhPanda-Team/EhPanda` with required reviewer enabled (same reviewer policy as `app-marketplace`) and configure the secrets above (plus repository secrets `TELEMETRYDECK_APP_ID`, `TELEMETRYDECK_SALT`, `SENTRY_DSN`, `AIRFEEDBACK_APP_KEY`, `SENTRY_AUTH_TOKEN`, `DEPLOY_KEY`).

---

## 8. Recommended Wave / Plan Breakdown

1. **Wave 1 (Code & Design Prep - Unblocked):**
   - `@design` & `@naming`: Confirm Settings UI placement for `"Automatically check for updates"` and lock 6-language strings (`Check for Updates…`, `Automatically check for updates`).
   - Fix `EhPanda.xcodeproj/project.pbxproj` (`LD_RUNPATH_SEARCH_PATHS[sdk=macosx*]` with `@executable_path/../Frameworks`, `ENABLE_HARDENED_RUNTIME[sdk=macosx*] = YES`), update `App/EhPanda-macOS.entitlements`, `App/Info-macOS.plist`, and `Config/Mac.xcconfig`.
   - Add `Sparkle` `2.10.1` + `UpdaterClient` module in `AppPackage/Package.swift` (with `.when(platforms: [.macOS])`), wire `MacCommands` (`Check for Updates…`) and Mac Settings toggle; verify `Platforms` (`macos`, `visionos`) and iOS `lint_check.py` / `check_repo.py` / `check_catalogs.py` all pass.
2. **Wave 2 (Packaging, Appcast Tooling & Dry-Run CI - Unblocked):**
   - Add `actions-tool/mac-signing.sh`, `actions-tool/ExportOptions-macOS.plist`, `actions-tool/appcast.py`, `appcast` output in `actions-tool/release_notes.py`, and `appcast.xml` version/build checks.
   - Add `.github/workflows/mac-release.yml` (with `dry_run` + `adhoc` preparation mode) and hook `Mac` job into `.github/workflows/deploy.yml` + update `actions-tool/tests/test_workflows.py`.
3. **Wave 3 (Developer ID Spike & End-to-End Verification - Blocked on Certificate):**
   - Run `MACDIST-04` spike with real Developer ID Application `.p12`, `notarytool`, `stapler`, and `spctl --assess`.
   - Execute live N -> N+1 Sparkle sandboxed update test with release notes rendered in the update dialog; escalate to unsandboxed `MAC-15` fallback only if `Installer.xpc` cannot function in sandbox.
   - Hand off final Mac metadata to `ehpanda-website` and enable `/appcast.xml` redirect before release.
