---
phase: "33"
slug: "visionos-app"
status: planned
nyquist_compliant: false
wave_0_complete: false
created: "2027-01-01"
updated: "2027-01-01"
---

# Phase 33 - Validation Strategy

> How Phase 33 (visionOS App) is checked across Waves 1 through 5, mapping every requirement (`VISION-01` through `VISION-09`), roadmap success criterion, and approved Vision Pro v3 design contract to automated tests, CI gates, and simulator/signed-in/artifact sign-off checks. Plan summaries fill in executed results as each wave completes.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (package tests), XCTest (`EhPandaVisionUITests`), Python `unittest` (`actions-tool/tests/`) |
| **Test plans** | `AppPackage/Tests/FeatureTests-visionOS.xctestplan`, `UITests-visionOS.xctestplan` (plus existing `FeatureTests.xctestplan` and `FeatureTests-macOS.xctestplan` for regression parity) |
| **CI Simulator** | `Apple Vision Pro` (`platform=visionOS Simulator,name=Apple Vision Pro`, visionOS 27.3) inside `Build visionOS` (`.github/workflows/platforms.yml`) |
| **Quick local check** | `Scripts/lint/fast_check.sh` (zero local `xcodebuild` when host is reserved for quiet performance checks) |
| **Platform build gates** | `Scripts/lint/platform_build_check.py --platform visionos` and `--platform macos`, `Scripts/lint/public_api_check.py`, `Scripts/lint/bundle_keys.py` |
| **Catalog & lint gates** | `Scripts/lint/lint_check.py --swiftlint all`, `Scripts/lint/check_repo.py`, `Scripts/catalog/check_catalogs.py`, `Scripts/lint/app_storage_isolation.py check` |
| **Visual artifacts** | `EhPandaVisionUITests` PNG `XCTAttachment` screenshots kept as CI artifacts only (NO pixel baseline per `VISION-07`) |

## Wave Structure

| Wave | Plans | Focus | Parallelizable |
|------|-------|-------|----------------|
| **Wave 1** | `33-01`, `33-02` | Window scene (`1280 x 720`), push routing, Library/Settings split views, modal `LoginView` sheet, `AgeAssuranceClient` SDK check, and `VISION-05`/`VISION-06` Settings exclusions + Laboratory/About/General/Logs polish | Yes (disjoint files) |
| **Wave 2** | `33-03`, `33-04` | Two-column Setup Assistant onboarding (`AgeWallView`, `AnalyticsChoiceView`, `AgeRestrictedView` visionOS footnote) and clean full-width grids (`192 pt` cells, `16 x 24` spacing, hidden `GalleryLayoutPicker`, no `Select`, `FiltersView` 5 x 2 check) | Yes (disjoint files) |
| **Wave 3** | `33-05`, `33-06` | Direction A Gallery Detail + strictly scoped trailing 4-tab `VisionGalleryInspector` (`ShareLink`, `sidebar.trailing`, `Option-Command-I`), plus `ArchivesView` non-fill `g.circle`/`c.circle` outline symbols, `CommentsView` pinned `CommentComposer`, `TorrentsView`, and `GalleryInfoView` | Yes (disjoint files) |
| **Wave 4** | `33-07` | Spatial `ReadingView` (`visionReaderBody`), bottom `.ornament` `VisionReaderOrnament`, omitted `CloseSwipeGesture`/`SwipeCloseBubbleView`/Live Text `translate`, minimal top bar, and hardware keyboard navigation | Single plan |
| **Wave 5** | `33-08`, `33-09` | `FeatureTests-visionOS.xctestplan`, `UITests-visionOS.xctestplan`, `EhPandaVisionUITests`, `EhPanda-visionOS.xcscheme`, `platforms.yml` `Build visionOS` unit test execution; `thin-payload.sh` (`-sdk xros`), multi-app `altstore-add-version.jq`, `AltStore.json` second Vision Pro entry (6 locales), `deploy.yml` `EhPanda-VisionOS.ipa` release upload | Yes (disjoint files) |

## Sampling & Execution Rules

- Every test target in `FeatureTests-visionOS.xctestplan` and `UITests-visionOS.xctestplan` MUST set `"parallelizable": true` (`Scripts/lint/check_repo.py`); zero `@Suite(.serialized)`.
- Suites touching app storage use `@Suite(.isolatedAppStorage)`.
- Every new `Localizable.xcstrings` key ships across all 6 locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) and passes `Scripts/catalog/check_catalogs.py`.
- Zero UIKit or AppKit imports or public type leaks in shared modules (`uikit_boundary`, `public_api_check.py`).
- `Build visionOS` job name in `.github/workflows/platforms.yml` is NEVER renamed.
- No pixel baseline is created for visionOS (`VISION-07`); iOS/iPadOS `VisualSnapshotTests` stays untouched.

## Coverage: Requirements (`VISION-01` through `VISION-09`)

| Requirement | Plans | Automated Tests / CI Checks | Simulator / Artifact / Release Sign-off |
|-------------|-------|-----------------------------|------------------------------------------|
| **VISION-01** | `33-01`, `33-03`, `33-08` | `platform_build_check.py --platform visionos --scheme EhPanda`, `bundle_keys.py`, `VisionRoutingTests`, `FirstLaunchGateTests`, `Build visionOS` CI job | Native visionOS launch at `1280 x 720` (not iPad compatibility mode) + First Launch Setup Assistant screenshot artifact from `EhPandaVisionUITests` |
| **VISION-02** | `33-01`, `33-03`, `33-04`, `33-05`, `33-06`, `33-08` | `VisionRoutingTests`, `VisionSettingSplitViewTests`, `GalleryGridLayoutTests`, `GalleryLayoutPickerTests`, `GalleryInspectorTests` (incl. strict `.inspector(` / `.sidebarTrailing` scoping invariant), `ArchivesViewBalanceTests`, `VisionNavigationAndInspectorUITests` | Verify Tab Bar ornament (`Home`, `Library`, `Search`, `Settings`), clean 6-col full / 4-col split grids (no layout picker, no inspector toggle, no `Select`), pushed `13. Gallery Detail` Direction A + 4-tab `340 pt` `VisionGalleryInspector` + `Option-Command-I`, `g.circle`/`c.circle` outline symbols, and pinned `CommentComposer` via screenshot artifacts |
| **VISION-03** | `33-07`, `33-08` | `VisionReaderKeyboardTests` (LTR/RTL/vertical, `Space`/`Shift-Space`, `Escape`, no Live Text copy, source guard omitting `CloseSwipeGesture`/`SwipeCloseBubbleView`/`ControlPanel`), `VisionReaderAndSettingsUITests` | Simulator/headset check (headset only if available): look-and-tap outer 20% / center 60% zones, dual-page & vertical modes, two-hand pinch zoom, zoomed pan, bottom `VisionReaderOrnament` legibility over bright pages, minimal top bar, `Escape` sheet-first dismissal, screenshot artifact |
| **VISION-04** | `33-01`, `33-06` | `VisionSettingSplitViewTests` (`standaloneLogin` modal `VisionSheet`), `WebView.swift` / `ChallengeWebView.swift` visionOS build check | **Signed-in check**: complete E-Hentai/ExHentai sign-in + ephemeral Cloudflare `ChallengeWebView` inside modal `VisionSheet` (`640 x 640`) on visionOS Simulator/device; confirm no persistent data retained in `ChallengeWebView` |
| **VISION-05** | `33-02`, `33-08` | `VisionSettingsExclusionsTests` (cellular hidden + foreground-only footer), `BackgroundProcessingClient` non-iOS refusal tests, `check_catalogs.py` | Confirm downloading a gallery on visionOS runs while app is open with no `BGContinuedProcessingTask` system progress card and displays foreground-only footer in `Settings > Downloads` |
| **VISION-06** | `33-01`, `33-02`, `33-07`, `33-08` | `VisionSettingsExclusionsTests` (`Theme`, `App Icon`, `Privacy Mask`, `Allow Cellular Downloads`, `Automatic Layout` hidden; `LaboratoryOptionRow.isVision == true`), `VisionReaderKeyboardTests` (Live Text `translate` omitted), `VolumeButtonClientTests` / `LiveTextTranslationTests` noop verification, `VisionReaderAndSettingsUITests` | Verify `Appearance`, `Downloads`, `Reading`, `Laboratory`, `About`, `General`, `App Activity Logs`, and `Reader` screenshot artifacts show zero unsupported controls and solid purple Laboratory tile with white hairline divider |
| **VISION-07** | `33-08` | `check_repo.py` (`parallelizable: true`), `test_platforms_workflow.py`, `actionlint`, hosted `Build visionOS` CI run executing `FeatureTests-visionOS` | Confirm `FeatureTests-visionOS` passes on `Apple Vision Pro` simulator in CI; inspect `EhPandaVisionUITests` screenshot artifacts (kept as artifacts only, no pixel baseline); physical Vision Pro check only if hardware is available |
| **VISION-08** | `33-09` | `shfmt`, `shellcheck`, `actionlint`, `test_workflows.py` (verifying `generic/platform=visionOS` archive, `-sdk xros` thinning, same commit/version/build number, `EhPanda-VisionOS.ipa` release asset) | Verify first owner-authorized `Deploy` run on `main` attaches `EhPanda-VisionOS.ipa` with matching marketing version and build number beside iOS IPAs and uploads visionOS dSYMs |
| **VISION-09** | `33-09` | `test_altstore_add_version.py` (multi-app `bundleIdentifier` selection, sibling entry byte-identity, mismatch error), `test_altstore_json.py` (`app.ehpanda.visionos` 6-locale Vision Pro-only copy, untouched `apps[0]`), `check-build-number.sh` | Inspect `AltStore.json` rendered entry (on iPhone, second entry clearly reads Apple Vision Pro only; `app.ehpanda` unchanged); sideload install check only if Vision Pro hardware is available |

## Coverage: Roadmap Success Criteria

| Criterion | Plans |
|-----------|-------|
| 1. Native multiplatform visionOS app; browse Home, search, Gallery Detail, Favorites, Downloads in visionOS windows | `33-01`, `33-03`, `33-04`, `33-05`, `33-06` |
| 2. Reader with look-and-tap, dual-page/vertical modes, pinch zoom; sign-in with Cloudflare challenge | `33-01`, `33-06`, `33-07` |
| 3. Foreground-only downloads without continued-processing card; volume-button paging, haptics, app icons, Live Text hidden | `33-02`, `33-07` |
| 4. Builds cleanly; unit plan and small UI test plan pass on visionOS Simulator; UI screenshots as artifacts only | `33-08` |
| 5. Unsigned visionOS `.ipa` on GitHub Release from same commit/version/build; second Vision Pro entry in `AltStore.json` with iOS entry unchanged | `33-09` |

## Approved Vision Pro v3 Invariants & Forward Parity Notes

1. **Strictly Scoped Inspector:** Trailing `VisionGalleryInspector` and `sidebar.trailing` toggle appear **ONLY** on `13. Gallery Detail` (`GalleryView.swift` / `GalleryView+Navigation.swift`), NEVER on `01. Home`, `04. Search`, `05. Library`, `15. Settings`, or `17. Reader`. Verified by `GalleryInspectorTests` source invariant and `VisionNavigationAndInspectorUITests`.
2. **No Browse Layout Picker or Multi-Select:** `GalleryLayoutPicker` is hidden on visionOS; `Favorites` and `Downloads` omit `Select` multi-select (`G-17`).
3. **Reader Chrome Discipline:** `VisionReaderOrnament` replaces `ControlPanel`; zero `CloseSwipeGesture`/`SwipeCloseBubbleView`; zero Live Text `translate`; top bar trailing items limited to `Dual-Page Mode` and `Reading Settings`.
4. **Archives Outline Symbols & Forward Phase 30 Parity:** `ArchivesView` uses non-fill `.gCircle` and `.cCircle` symbols on visionOS (`33-06`). `AccountImageLimitSection` is not yet on `feat/phase-33-visionos` (Phase 30); when Phase 30 merges, align its visionOS balance pills to `.gCircle` / `.cCircle` as well.
5. **Phase 29 Forward Parity:** `ImageSearchView` / Image Search toolbar items belong to Phase 29 and are out of scope for Phase 33 unless Phase 29 merges first.
6. **Non-Regression:** iOS, iPadOS, and macOS layouts, schemes (`EhPanda.xcscheme`, `EhPanda-macOS.xcscheme`), `VisualSnapshotTests`, and single-app AltStore golden outputs remain unchanged.

## Open Decisions to Confirm Before Relevant Wave Execution

| Decision | Applies To | Default / Status |
|----------|------------|------------------|
| `DeclaredAgeRange` availability on visionOS 27.3 SDK vs intentional `isVisionOS: true` skip | `33-01` | Verify against visionOS 27.3 SDK during `33-01` Task 2; keep `isVisionOS: true` if unsupported |
| Whether `SideStore.json` (and `AltStoreBeta.json`) also carry `app.ehpanda.visionos` or `AltStore.json` alone | `33-09` | Default: `AltStore.json` alone (`VISION-09`) |
| Whether `EhPanda-VisionOS.ipa` reuses `altstore` channel stamp or adds a dedicated `DistributionChannel` case | `33-09` | Default: reuse `altstore` (closed enum unchanged) |
| Whether `UITests-visionOS` runs on every PR inside `Build visionOS` or via `workflow_dispatch` to stay within `90 min` timeout | `33-08` | Decide on first hosted CI timing measurement |

## Human-Check / Signed-In / Hardware Items

1. **Signed-in Cloudflare & ExHentai check (`VISION-04`):** Run `LoginView` + `ChallengeWebView` inside modal `VisionSheet` on visionOS Simulator/device with a real account (scrubbing any identifiers before saving evidence).
2. **Visual artifact review (`VISION-07`):** Review PNG `XCTAttachment` screenshots produced by `EhPandaVisionUITests` against `../ehpanda-design/app/ehpanda-app.pen` (Updated `2027-01-01`) across First Launch, Home/Library/Search grids, Gallery Detail + 4-tab `VisionGalleryInspector`, Reader + `VisionReaderOrnament`, and Settings pages.
3. **Physical Apple Vision Pro check (`VISION-03`, `VISION-07`, `VISION-09`):** Execute only if headset hardware becomes available (eye-gaze hover feel, two-hand pinch zoom, sideloaded install from second `AltStore.json` entry).
4. **First live release verification (`VISION-08`, `VISION-09`):** Verify `EhPanda-VisionOS.ipa` asset, matching version/build number, and `AltStore.json` `apps[1]` update on the next owner-authorized `Deploy` run on `main`.
