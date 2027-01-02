---
phase: "32"
slug: mac-distribution
title: "Mac Distribution"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2027-01-01"
design_coverage: "complete for macOS menu bar, Settings > General Updates section, and update status alerts; zero iOS/iPadOS/visionOS surface"
platforms: "macOS (strictly excluded from iOS, iPadOS, and visionOS)"
created: "2027-01-01"
updated: "2027-01-01"
---

# Phase 32 - UI Design Contract

> Sizes, colours, materials, and typography live only in `../ehpanda-design/app/ehpanda-app.pen` (Updated: 2027-01-01). This file is a strict index into the design: it cites the sections, boards, and behavior documents and summarizes pointer, keyboard, accessibility, and localization contracts with zero token values. Open the cited board and behavior files before building and again before verification.

## 1. Design Coverage Index

| Requirement | Section / Surface | Boards (`../ehpanda-design/app/ehpanda-app.pen`) | Behavior Docs (`../ehpanda-design/app/`) | Status |
|---|---|---|---|---|
| `MACDIST-03` (App menu check) / `MAC-08` closure | macOS App-Wide Menu Bar | System macOS menu bar (`EhPanda` app menu) | `behavior/20-app-wide.md` (`macOS Menu Bar Commands`) | Ready |
| `MACDIST-03` (Auto-update setting) | macOS Settings > General | `Settings-Mac` | `behavior/18-settings.md` (`Settings-Mac`) | Ready |
| `MACDIST-03` (Platform exclusion) | iOS / iPadOS / visionOS Settings > General | `General-iPhone`, `General-iPad`, `Settings-Vision` | `behavior/19-settings-pages.md` (`General-iPhone, General-iPad`), `behavior/18-settings.md` (`Settings-Vision`) | Ready |
| `MACDIST-04` (Update dialog & release notes) | Sparkle standard macOS updater UI & app-owned status alerts | System macOS alert & Sparkle standard dialog | `behavior/18-settings.md` (`Settings-Mac`), `behavior/20-app-wide.md` (`macOS Menu Bar Commands`) | Ready |

Components referenced: `MacForm`, `MacFormRow`, `Toggle` (system macOS switch), standard macOS `CommandGroup`, native macOS `.alert`, and Sparkle's standard macOS update dialog (`SPUStandardUpdaterController`).

## 2. macOS UI Surfaces

### 2.1 App Menu (`EhPanda > Check for Updates…`)

- Placed in the `EhPanda` application menu immediately after `About EhPanda` (`CommandGroup(after: .appInfo)` in `AppPackage/Sources/AppFeature/View/Mac/MacCommands.swift`).
- Always visible in the macOS menu bar; follows standard macOS command conventions where unavailable commands stay visible and disabled rather than disappearing.
- When Sparkle is configured with a feed URL and public EdDSA key (`UpdaterClient.canCheckForUpdates` is true), activating `Check for Updates…` invokes Sparkle's interactive check flow (`SPUStandardUpdaterController.checkForUpdates(_:)`), which shows Sparkle's native macOS progress, up-to-date, error, or available-update dialog (including localized HTML release notes from `appcast.xml`).
- When updates are unavailable (such as a local build from source or an unsigned build without a configured feed/key), the command either stays disabled when Sparkle reports checks cannot run or, if triggered via an unconfigured path, surfaces the app-owned `"Updates Unavailable"` alert explaining that automatic update checks are only available in official macOS releases of EhPanda.

### 2.2 macOS Settings > General (`Settings-Mac`)

- Adds a grouped `Updates` section to `GeneralSettingView` inside the macOS `Settings` window (`#if os(macOS)` only).
- Contains one native switch row: `"Check for Updates Automatically"`, bound to `UpdaterClient`'s automatic-check preference (persisted by Sparkle in `UserDefaults` under `SUEnableAutomaticChecks`, default enabled on official builds).
- Section footer beneath the switch: `"EhPanda periodically checks for new versions in the background and lets you know when an update is ready."`
- Manual `"Check for Updates…"` stays in the `EhPanda` app menu rather than duplicating a button inside the `Updates` form section.
- Platform exclusion contract: the `Updates` section, toggle, footer, and alerts are **strictly macOS-only**. On iOS (`General-iPhone`), iPadOS (`General-iPad`), and visionOS (`Settings-Vision`), zero update controls, sections, or Sparkle code appear.

### 2.3 Update Dialogs and Status Alerts

- **Sparkle update available dialog (`MACDIST-04`):** Presented by Sparkle's native macOS user driver (`SPUStandardUpdaterController`). Renders the localized `<description xml:lang="...">` release notes for the user's language (fallback English) from `appcast.xml`, with Sparkle's standard Skip / Remind Me Later / Install Update controls.
- **App-owned fallback/status alerts (macOS only, `behavior/18-settings.md` `Settings-Mac`):**
  - Unavailable: title `"Updates Unavailable"`, message `"Automatic update checks are only available in official macOS releases of EhPanda."` (uses `macOS`, not `Mac`).
  - Check failed: title `"Update Check Failed"`, message `"EhPanda couldn’t reach the update server. Check your network connection, then try again later."`
  - Up to date: title `"EhPanda Is Up to Date"`, message `"EhPanda <version> is currently the newest version available."`

## 3. Pointer, Keyboard, and Accessibility Contract

### 3.1 Pointer (macOS)

- **Menu bar:** Standard macOS NSMenu pointer highlight and click activation on `EhPanda > Check for Updates…`.
- **Settings > General `Updates` section:** Standard system macOS grouped form switch interaction (`Toggle` with `.toggleStyle(.switch)` inside `MacForm`). No custom hover chrome, no secondary-click context menu, no drag interaction, and default system arrow pointer.

### 3.2 Keyboard (macOS)

- **Menu bar:** Reachable via standard macOS menu bar keyboard navigation (`Control-F2` or Help search); no competing custom global key equivalent is assigned to `Check for Updates…` so existing shortcuts (`⌘,` Settings, `⌘1`..`⌘4`, `⌘R`, `⌘F`, `⌘W`, `⌘Q`) remain conflict-free.
- **Settings > General:** With macOS Full Keyboard Navigation enabled, `Tab` moves focus sequentially through the grouped form controls into the `"Check for Updates Automatically"` switch; `Space` toggles the switch on or off.
- **Dialogs and alerts:** `Return` activates the default button and `Escape` dismisses any open alert or Sparkle dialog safely.

### 3.3 Accessibility & Motion

- **VoiceOver:**
  - The `Updates` form section announces its section header (`"Updates"`), the native switch announces `"Check for Updates Automatically"` with its current on/off value, and the section footer reads immediately after the row.
  - The app menu item announces `"Check for Updates…"` and reports its dimmed/disabled trait whenever checks are unavailable.
- **Voice Control:** Spoken names match the visible localized labels (`"Check for Updates"`, `"Check for Updates Automatically"`), with no duplicate spoken labels in the same view or menu.
- **Dynamic Type / Text Scaling:** Uses standard system SwiftUI `Form` / `Section` / `Toggle` text styles so labels and the multi-sentence footer wrap cleanly without truncation or clipping at every macOS text size.
- **Reduce Motion:** Uses native macOS switch and alert presentation without custom spring animations; under Reduce Motion, transitions remain instantaneous or standard system fades.
- **Contrast & Non-Color Cues:** Relies exclusively on native macOS semantic label, switch, menu, and alert styles in both Light and Dark appearances; state is never conveyed by color alone.

## 4. Approved Six-Language Copy Index

All Phase 32 user-facing strings are reviewed and approved across all six shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) and verified by `Scripts/catalog/check_catalogs.py`.

| Logical Key | Catalog | English Value | Used In |
|---|---|---|---|
| `menu.check_for_updates` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` (forwarded in `ResourceStringSymbols.swift`) | `Check for Updates…` | `MacCommands.swift` (`EhPanda` menu) |
| `updates.section_header` | `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings` | `Updates` | `GeneralSettingView.swift` (`#if os(macOS)`) |
| `automatically_check_for_updates` | `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings` | `Check for Updates Automatically` | `GeneralSettingView.swift` (`#if os(macOS)`) |
| `automatically_check_for_updates_footer` | `AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings` | `EhPanda periodically checks for new versions in the background and lets you know when an update is ready.` | `GeneralSettingView.swift` (`#if os(macOS)`) |
| `updates.unavailable_title` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `Updates Unavailable` | `AppFeature` / `SettingFeature` (macOS alert) |
| `updates.unavailable_message` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `Automatic update checks are only available in official macOS releases of EhPanda.` | `AppFeature` / `SettingFeature` (macOS alert) |
| `updates.check_failed_title` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `Update Check Failed` | `AppFeature` / `SettingFeature` (macOS alert) |
| `updates.check_failed_message` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `EhPanda couldn’t reach the update server. Check your network connection, then try again later.` | `AppFeature` / `SettingFeature` (macOS alert) |
| `updates.up_to_date_title` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `EhPanda Is Up to Date` | `AppFeature` / `SettingFeature` (macOS alert) |
| `updates.up_to_date_message` | `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` | `EhPanda %@ is currently the newest version available.` | `AppFeature` / `SettingFeature` (macOS alert) |

Note on locale punctuation: `menu.check_for_updates` preserves shipped per-locale ellipsis conventions (`en`/`ja`/`ko`/`zh-Hans`: `…`, `de`: ` …`, `zh-Hant`: `⋯`), and `updates.unavailable_message` consistently uses `macOS` across all six locales.

## 5. Verification Index

| Surface / Board | Built By | Verification Path |
|---|---|---|
| `EhPanda > Check for Updates…` (`20-app-wide.md`) | `32-01` | `MacCommandsTests`, `platform_build_check.py --platform macos`, live macOS run in `32-04` |
| `Settings-Mac` (`Updates` section in `GeneralSettingView`) | `32-01` | `GeneralSettingUpdateTests`, `check_catalogs.py`, `platform_build_check.py --platform macos`, live macOS inspection in `32-04` |
| `General-iPhone`, `General-iPad`, `Settings-Vision` (exclusion) | `32-01` | `platform_build_check.py --platform visionos`, iOS `lint_check.py`, `UpdaterClientTests` + `bundle_keys.py` |
| Sparkle update dialog & localized release notes (`MACDIST-04`) | `32-02`, `32-04` | `test_appcast.py`, `test_release_notes.py`, real-Mac A -> B Sparkle upgrade check in `32-04` |
