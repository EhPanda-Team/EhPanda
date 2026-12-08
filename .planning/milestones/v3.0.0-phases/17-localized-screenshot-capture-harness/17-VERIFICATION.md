---
phase: 17-localized-screenshot-capture-harness
verified: 2026-12-08T20:06:11+08:00
verified_head: d29ccc437
tested_source: "3db67e285 (hosted Test run 48033268618); d29ccc437 changes planning documents only"
status: passed
score: 8/8 must-haves verified
verification_scope: "Reduced scope (owner decision 2026-11-03). Executed plans 17-01 to 17-06, 17-24, 17-14 (T2), 17-16 to 17-19, 17-23. Plans 17-07 to 17-13, 17-15, 17-20 to 17-22 and 17-14 T1/T3 are moved to Phase 18 and are not verified here."
effort: "high (resolved from .planning/config.json)"
behavior_unverified: 0
overrides_applied: 0
history_rewrite: "Two owner-approved rewrites of unpushed commits. Owner decision removed a local home path from 17-REVIEW-FIX.md; owner decision replaced local time-zone labels in the phase docs with Z offsets. Both remapped commit IDs. The tested source is 814fb819d -> 9cc6eb059 -> a9b6e1185, with identical code and tests; raw run evidence under /tmp carries 814fb819d. Refresh only; verdicts unchanged"
deferred:
  - truth: "CAP-17-02: SnapshotTesting coverage at 576 coordinates per scenario"
    addressed_in: "Phase 18"
    evidence: "VIS-18-01 (REQUIREMENTS.md); Phase 18 ROADMAP Step 5 'Snapshot test scenarios, real-app public dispatch and strict compare/report ... (VIS-18-01; from 17-08 to 17-12)'"
  - truth: "CAP-17-03: reviewed public baselines and the complete matrix on every PR and release"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 6 (one baseline approval, from 17-13) and Step 7 (CI snapshot gate on every PR and release, from 17-14 T1/T3 and 17-15)"
  - truth: "CAP-17-05: AltStore promotional composition and designer handoff"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 9 (designer promotional images, DIST-18-02, MKT-18-01; from 17-22)"
  - truth: "CAP-17-01 moved part: public regression test-data dispatch (17-11) and final 384 reacquisition (17-21)"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 5 (public dispatch, VIS-18-01) and Step 8 (final gallery selection and 384 regeneration, MKT-18-01)"
  - truth: "CAP-17-04 moved part: 384 export tooling, handoff validator and regeneration (17-07, 17-21)"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 8 'Marketing export tooling, final gallery selection and 384 regeneration (MKT-18-01; from 17-07 and 17-21)'"
  - truth: "CAP-17-06 moved part: snapshot-measured native visual policy (17-09 T2) and preview review (17-15)"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 7 'preview review docs (VIS-18-01; from ... 17-15)'; VIS-18-01 'preview review is documented (from 17-15)'"
  - truth: "17-14 T1/T3: full-matrix PR/release snapshot gate and clean-checkout acceptance"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 7; the release gate repeats the Release isolation scan on the final 3.0 build (REL-18-01)"
  - truth: "Reader page tracking rework to one source of truth, plus UI tests for the WR-01 rebuild paths"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP context item 7 and Step 4b (decided by the owner and the product lead), added in da99b5086; Step 4b links the committed analysis 17-READER-ROOT-CAUSE.md (c3e7eb175); moved with owner acceptance in 17-UAT.md test 9"
  - truth: "Code-review info items IN-02 (verify-release.py captureSystemOverlay token) and IN-03 (RootView import under #if DEBUG)"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 7 'Before that scan, close the two Phase 17 review items the owner deferred', added in da99b5086"
  - truth: "Scripts/visual/README.md rewrite for the reduced harness and the current fixture index"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP context item 8 (678e4c05d)"
  - truth: "Committed UI tests for the WR-01 rebuild paths and RTL page sync (17-VALIDATION G1, G2; the Phase 17 runtime checks used throwaway harnesses)"
    addressed_in: "Phase 18"
    evidence: "Phase 18 ROADMAP Step 4b; 17-VALIDATION.md G1 and G2 escalated to manual-only; 17-WR01-MIDTURN.md"
covered_files:
  - ".gitignore"
  - ".planning/REQUIREMENTS.md"
  - ".planning/ROADMAP.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-01-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-01-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-02-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-02-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-03-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-03-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-04-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-04-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-05-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-05-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-06-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-06-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-07-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-08-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-09-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-10-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-11-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-12-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-13-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-14-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-14-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-15-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-16-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-16-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-17-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-17-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-18-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-18-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-19-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-19-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-20-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-21-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-22-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-23-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-23-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-24-PLAN.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-24-SUMMARY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-CONTEXT.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-FINAL-VALIDATION.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-LAYOUT-AUDIT.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-READER-ROOT-CAUSE.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-RELEASE-ISOLATION.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-RESEARCH.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-REVIEW-DISPOSITION.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-REVIEW-FIX.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-REVIEW.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-SECURITY.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-SOURCE-AUDIT.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-UAT.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-VALIDATION.md"
  - ".planning/phases/17-localized-screenshot-capture-harness/17-WR01-MIDTURN.md"
  - ".planning/quick/261101-website-review/APPROVAL-20261102.md"
  - ".planning/quick/261101-website-review/PLAN.md"
  - ".swiftlint.yml"
  - "AppPackage/Package.swift"
  - "AppPackage/Sources/AppComponents/CaptureSystemOverlays.swift"
  - "AppPackage/Sources/AppComponents/ErrorInfoView.swift"
  - "AppPackage/Sources/AppComponents/GalleryCover.swift"
  - "AppPackage/Sources/AppComponents/GalleryCoverMetrics.swift"
  - "AppPackage/Sources/AppComponents/GalleryCoverStyle.swift"
  - "AppPackage/Sources/AppComponents/GalleryViewport.swift"
  - "AppPackage/Sources/AppComponents/WindowDevice.swift"
  - "AppPackage/Sources/AppComponents/WindowDeviceObservation.swift"
  - "AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift"
  - "AppPackage/Sources/AppFeature/DataFlow/WindowSizeClasses.swift"
  - "AppPackage/Sources/AppFeature/RootView.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/AppshotCapture.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureDiagnostics.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureFixtureManifest.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureLiveText.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureSceneConfiguration.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureScenePreparation.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/CaptureTagTranslation.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/UITestAutomation.swift"
  - "AppPackage/Sources/AppFeature/UITestSupport/UITestStubURLProtocol.swift"
  - "AppPackage/Sources/AppFeature/View/Library/LibraryReducer.swift"
  - "AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift"
  - "AppPackage/Sources/AppLaunchAutomationClient/AppLaunchAutomation.swift"
  - "AppPackage/Sources/AppTools/DataCache.swift"
  - "AppPackage/Sources/FiltersFeature/FiltersView.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryNavigation.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryReducer+Download.swift"
  - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardCell.swift"
  - "AppPackage/Sources/HomeFeature/HomeClient.swift"
  - "AppPackage/Sources/HomeFeature/HomeNavigationView.swift"
  - "AppPackage/Sources/HomeFeature/HomeReducer+Body.swift"
  - "AppPackage/Sources/HomeFeature/HomeReducer.swift"
  - "AppPackage/Sources/HomeFeature/HomeView+Sections.swift"
  - "AppPackage/Sources/HomeFeature/HomeView.swift"
  - "AppPackage/Sources/ImageColors/ImageColors.swift"
  - "AppPackage/Sources/LibraryClient/LibraryClient.swift"
  - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
  - "AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift"
  - "AppPackage/Sources/ReadingFeature/Support/LiveTextCapture.swift"
  - "AppPackage/Sources/ReadingFeature/Support/LiveTextHandler.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ReaderPosition.swift"
  - "AppPackage/Sources/VisualSnapshotSupport/FullContentHost.swift"
  - "AppPackage/Sources/VisualSnapshotSupport/PublicVisualFixtures.swift"
  - "AppPackage/Sources/VisualSnapshotSupport/RenderServerCapture.swift"
  - "AppPackage/Sources/VisualSnapshotSupport/RenderSettlement.swift"
  - "AppPackage/Sources/VisualSnapshotSupport/RenderedContentInspection.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureDownloadTests.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureFixtureTests.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureLiveTextRecordTests.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureRouteTests.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureSceneTests.swift"
  - "AppPackage/Tests/AppFeatureTests/CaptureScreenDiagnosticsTests.swift"
  - "AppPackage/Tests/AppFeatureTests/GalleryDetailRoutingTests.swift"
  - "AppPackage/Tests/AppFeatureTests/LibraryClientReaderCacheTests.swift"
  - "AppPackage/Tests/AppFeatureTests/TabBarSettingPresentationTests.swift"
  - "AppPackage/Tests/AppFeatureTests/UITestStubTests.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/DownloadAutomationTests.swift"
  - "AppPackage/Tests/FeatureTests.xctestplan"
  - "AppPackage/Tests/GalleryFeatureTests/GalleryCaptureRouteTests.swift"
  - "AppPackage/Tests/GalleryFeatureTests/GalleryNavigationTests.swift"
  - "AppPackage/Tests/HomeFeatureTests/HomeClientTests.swift"
  - "AppPackage/Tests/ReadingFeatureTests/CaptureLiveTextTests.swift"
  - "AppPackage/Tests/ReadingFeatureTests/PagerSeedTests.swift"
  - "AppPackage/Tests/ReadingFeatureTests/ReaderPositionTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/FixtureArtwork.swift"
  - "AppPackage/Tests/VisualSnapshotTests/FixtureArtworkTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/FullContentFeasibilityTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/GeometryTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/HostedHierarchyTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/RenderServerCaptureTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/RenderSettlementTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/RenderedContentInspectionTests.swift"
  - "AppPackage/Tests/VisualSnapshotTests/Resources/scenarios.json"
  - "AppPackage/Tests/VisualSnapshotTests/VisualMatrixTests.swift"
  - "EhPanda.xcodeproj/project.pbxproj"
  - "EhPandaUITests/CaptureIsolationUITests.swift"
  - "EhPandaUITests/MarketingCaptureUITests.swift"
  - "EhPandaUITests/ReaderPageSyncUITests.swift"
  - "EhPandaUITests/Support/CaptureLauncher.swift"
  - "Scripts/check-cookie-logging.sh"
  - "Scripts/verify-full-content-capture.py"
  - "Scripts/visual/README.md"
  - "Scripts/visual/acquire-fixtures.py"
  - "Scripts/visual/capture-native.py"
  - "Scripts/visual/contracts.py"
  - "Scripts/visual/environment.py"
  - "Scripts/visual/fixtures.py"
  - "Scripts/visual/record-live-text.py"
  - "Scripts/visual/regression-environment.json"
  - "Scripts/visual/run-regression.py"
  - "Scripts/visual/selection-review.py"
  - "Scripts/visual/test_capture_native.py"
  - "Scripts/visual/test_contracts.py"
  - "Scripts/visual/test_environment.py"
  - "Scripts/visual/test_fixtures.py"
  - "Scripts/visual/test_record_live_text.py"
  - "Scripts/visual/test_release.py"
  - "Scripts/visual/test_selection_review.py"
  - "Scripts/visual/verify-release.py"
  - "UITests.xctestplan"
covered_digest: "v4:sha256:5670d29b1fa7fa30d32d96459f416290b3fd0ab6cb96ecc90c0cb88672885a4d"
re_verification:
  previous_status: passed
  previous_score: 8/8
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 17: Localized Screenshot Capture Harness Verification Report

**Phase Goal (reduced scope):** The capture foundation, the approved website image set, size-class routing and Release isolation, with snapshot coverage, baselines and AltStore images moved to later phases.
**Verified:** 2026-12-08 (re-verification of the 2026-11-05 report)
**Status:** passed
**Re-verification:** Yes. The previous report passed 8/8. `verification.status` read it as stale because 65 covered files changed after it, through Phases 18 to 20, quick tasks, the reader position rework and the 2026-12-07 rename of `DetailFeature` to `GalleryFeature` (69fcc8600). Renamed covered files were mapped (`DetailFeature` to `GalleryFeature`, `LibraryFeature` to `LibraryReducer`, `PageModel`/`PagerTurnGate` to `ReaderPosition`); the frontmatter history above is kept. `17-APPSHOT-VERIFICATION.md` is a dated 2026-10-15 record of the appshot extraction, not a phase verification report, and was left as it is. Checked against develop `d29ccc437` (code identical to `3db67e285`).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence on the current tree |
| --- | --- | --- | --- |
| 1 | The reduced plan set has summaries; moved plans point onward | ✓ VERIFIED | Unchanged planning records. |
| 2 | The 192 approved website images are recorded as meeting amended CAP-17-04 | ✓ VERIFIED | REQUIREMENTS.md CAP-17-04 `[x]`, traceability "Complete". |
| 3 | Size-class routing passes the reducer tests and the simulator check | ✓ VERIFIED | `GalleryDetailRoutingTests`, `GalleryNavigationTests`, `CaptureRouteTests`, `GalleryCaptureRouteTests`, `ReadingCaptureRouteTests` passed in Test run 48033268618; `DeepLinkPadUITests` passed in UI test run 47952060622 (develop `237b57267`). |
| 4 | Release contains no capture code, fixtures, test assets or SnapshotTesting linkage; no flag activates capture | ✓ VERIFIED (re-run) | Release simulator build of this tree, arm64 only, in this pass; `Scripts/visual/verify-release.py`: "PASS: 0 finding(s)", 400 payload files, link maps of `EhPanda` and `ShareExtension`, `UITestAutomation` accepted as inert-shell. Launched with every capture and UI-test key set, Release stayed alive and the Debug control ended. |
| 5 | FeatureTests and UITests pass on phone and tablet, with lint | ✓ VERIFIED | Run 48033268618 `** TEST SUCCEEDED **`; run 47952060622 0 failures on iPhone and iPad; the SwiftLint plugin ran in the local builds. |
| 6 | Moved requirements are never listed as satisfied by Phase 17 | ✓ VERIFIED | CAP-17-02 and CAP-17-03 are `[ ]`, traceability "Phase 19 ... Pending"; CAP-17-05 is Complete under Phase 20. No Phase 17 record claims them. |
| 7 | Phase 17 closed through the GSD close steps | ✓ VERIFIED | Unchanged records (17-REVIEW, 17-UAT, 17-SECURITY, 17-VALIDATION). |
| 8 | WR-01: the page-turn gate starts over when the pager is rebuilt | ✓ VERIFIED (now automated) | The gate now lives in `ReaderPosition.pagerRebuilt()` (new generation, request cleared). `ReaderPositionTests` and `PagerSeedTests` passed in run 48033268618; the committed `ReaderRebuildUITests` and `ReaderPageSyncUITests` passed in run 47952060622, replacing the throwaway Phase 17 harnesses (deferred item 8 and 11). |

**Score:** 8/8 truths verified.

### Anti-Patterns Found

None.

### Human Verification Required

None.

### Gaps Summary

No gaps.

---

_Verified: 2026-12-08_
_Verifier: gsd-verifier role, run inline by the orchestrator (no separate agent was dispatched)_
