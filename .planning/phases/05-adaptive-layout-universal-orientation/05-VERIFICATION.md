---
phase: 05-adaptive-layout-universal-orientation
verified: 2026-12-08T19:58:38+08:00
status: human_needed
score: 11/13 must-haves verified
covered_files:
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-01-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-01-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-02-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-02-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-03-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-03-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-04-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-04-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-05-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-05-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-06-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-06-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-07-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-07-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-08-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-08-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-09-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-09-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-10-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-10-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-11-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-11-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-12-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-12-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-13-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-13-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-14-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-14-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-15-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-15-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-16-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-16-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-17-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-17-SUMMARY.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-18-PLAN.md"
  - ".planning/phases/05-adaptive-layout-universal-orientation/05-18-SUMMARY.md"
  - "App/Info.plist"
  - "AppPackage/Sources/DeviceClient/DeviceClient.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryNavigation.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardCell.swift"
  - "AppPackage/Sources/HomeFeature/HomeView.swift"
  - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift"
  - "AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift"
  - "AppPackage/Sources/ReadingFeature/Support/PageHandler.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift"
  - "AppPackage/Sources/SettingFeature/Components/AboutView.swift"
covered_digest: "v4:sha256:5844563191aaea14cc954bd838f7324d98f0adfec0e530de42500a6633c8f355"
behavior_unverified: 0
overrides_applied: 0
behavior_unverified_items: []
re_verification:
  previous_status: human_needed
  previous_score: 7/13
  gaps_closed: []
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "iPad freeform reader toolbar"
    expected: "Reader toolbar and page controls clear the window traffic-light region in a freeform window; full-screen pad and phone spacing unchanged."
    why_human: "The UAT-passed inset padding was replaced by the native toolbar in Phase 16; no test covers freeform window controls."
  - test: "Home card contrast in a freeform window"
    expected: "Home cards stay visible in a freeform window in light, dark and Increase Contrast."
    why_human: "The UAT-passed root background was removed by 7c4e3f098 after the UAT; only full-screen rendering was measured since."
---

# Phase 05: Adaptive Layout & Universal Orientation Verification Report

**Phase Goal:** Replace device-global layout reads with container-relative layout, let the OS own rotation on every device family, and keep the reader's logical state across size changes.
**Verified:** 2026-12-08 (re-verification of the 2026-07-13 report)
**Status:** human_needed
**Re-verification:** Yes. The previous report was human_needed 7/13; its human checks were then run in 05-UAT.md (11/11 pass, committed 2026-07-13 19:50). `verification.status` read the report as stale because later commits changed files it relied on. Every truth was re-checked against the current tree (develop `d29ccc437`, code identical to `3db67e285`). Two truths rest on code that later phases removed after the UAT, so their UAT pass no longer covers the shipped code.

## Goal Achievement

### Observable Truths

| # | Truth (Success Criterion) | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Device identity is one injected fact | ✓ VERIFIED | `DeviceClient.swift` still owns the device fact; layout no longer branches on it (see truth 12). |
| 2 | No process-global screen or window metrics, no `GeometryReader` in production layout | ✓ VERIFIED | Zero `GeometryReader`, `UIScreen` and `screen.bounds` under `AppPackage/Sources`. |
| 3 | No device-derived layout size in runtime defaults | ✓ VERIFIED | Unchanged since the previous report. |
| 4 | One reader container size drives landscape, dual-page, gestures, mapping and placeholders | ✓ VERIFIED | `ReadingView` feeds `GestureHandler` and `PageHandler`; `GestureHandlerTests` and `PageHandlerTests` passed in Test run 48033268618. |
| 5 | Orientation lock infrastructure removed; all orientations declared | ✓ VERIFIED | Zero `DeviceUtil`, `TouchHandler`, `AppOrientationMask`, `AppDelegateClient`, `setOrientationPortrait`, `enablesLandscape`. `App/Info.plist` lists all four orientations for phone and pad. |
| 6 | Native gesture composition keeps tap, zoom, pan, paging and assistive technology | ✓ VERIFIED | Gesture handler suites passed in run 48033268618; UAT test 2 passed. |
| 7 | Live Text overlays stay aligned | ✓ VERIFIED | Live Text suites passed in run 48033268618; UAT test 3 passed. |
| 8 | The six G-05-1 layout and sheet fixes hold at runtime | ✓ VERIFIED | 05-UAT.md passed each of them; no later change removed them. |
| 9 | iPad freeform reader controls clear the window controls without changing full-screen or phone spacing | ⚠️ HUMAN NEEDED | The UAT passed the 05-16 fix (`containerCornerInsets` padding in `ControlPanel`). 3b51dca25 (Phase 16, 2026-09-02) removed that padding: the reader now uses the native toolbar (`ReadingToolbar.swift` toolbar item placements) and safe-area insets. `NativeVisualPolicyUITests.testReaderToolbarKeepsPriorityAtEveryWidth` passed on iPhone and iPad in run 47952060622, but no test or recorded check covers a freeform window's traffic-light region since the change. |
| 10 | Home cards keep normal contrast in freeform and full-screen appearances | ⚠️ HUMAN NEEDED | The UAT passed the 05-17 fix (`Color(.systemBackground)` on Home's root). 7c4e3f098 ("Resolve layout issues", 2026-07-13 20:04, 14 minutes after the UAT commit) removed it. Cards now draw `Color.homeCardFallback` (`Color.gray.opacity(0.2)`) under the gradient. Phase 16's 16-CONTRAST-AUDIT.md measured the rendered full-screen card (`#E8E8E9` light); no freeform-window check exists after the removal. |
| 11 | Single-window experience | ✓ VERIFIED | `UIApplicationSupportsMultipleScenes` is false; UAT passed. |
| 12 | Gallery hosts route detail consistently, with no host-specific bypass | ✓ VERIFIED (amended) | Idiom routing (phone push, pad present) was replaced by size-class routing in 36c38fdea (quick task 261015-duo-session-record), recorded by the CAP-17-07 amendment in REQUIREMENTS.md. `GalleryNavigation` is the shared helper; `GalleryDetailRoutingTests`, `AppDownloadGalleryRoutingTests` and `CaptureRouteTests` passed in run 48033268618, and `DeepLinkPadUITests` passed in run 47952060622. |
| 13 | OS-controlled rotation, reader state preserved, representative adaptive layouts correct | ✓ VERIFIED | UAT passed rotation and reader-state checks; the reader data flow is unchanged in kind. |

**Score:** 11/13 truths verified; 2 need a new human check because the verified code was later replaced.

### Required Artifacts

| Artifact | Status | Details |
| --- | --- | --- |
| `AppPackage/Sources/ReadingFeature/ReadingView.swift` | ✓ VERIFIED | single container-size source |
| `AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift`, `PageHandler.swift` | ✓ VERIFIED | pure arithmetic, tested |
| `AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift`, `ReadingToolbar.swift` | ⚠️ CHANGED | window-inset padding replaced by the native toolbar |
| `AppPackage/Sources/HomeFeature/HomeView.swift`, `GalleryCardCell.swift` | ⚠️ CHANGED | root background removed; card fallback colour |
| `AppPackage/Sources/GalleryFeature/GalleryNavigation.swift` | ✓ VERIFIED | shared routing helper |
| `App/Info.plist` | ✓ VERIFIED | all orientations, single scene |

### Behavioral Spot-Checks

No local test ran in this pass (the Mac is shared). Evidence is hosted: Test run 48033268618 (develop `3db67e285`, same code), `** TEST SUCCEEDED **`, and UI test run 47952060622 (develop `237b57267`; the 25 app files changed between it and `3db67e285` touch analytics, networking, Live Text and Laboratory only).

### Requirements Coverage

| Requirement | Status | Evidence |
| --- | --- | --- |
| Phase 05 layout and orientation requirements | ✓ SATISFIED, with the two runtime checks below open | truths 1 to 13 |

### Anti-Patterns Found

None.

### Human Verification Required

1. **iPad freeform reader toolbar:** open the reader in a freeform iPad window; the toolbar and page controls clear the traffic-light region, and full-screen pad and phone spacing look unchanged.
2. **Home card contrast in a freeform window:** Home cards stay visible in a freeform window in light, dark and Increase Contrast.

### Gaps Summary

No code gap. Two runtime checks reopened because later phases replaced the code the July UAT passed (truths 9 and 10).

---

_Verified: 2026-12-08_
_Verifier: gsd-verifier role, run inline by the orchestrator (no separate agent was dispatched)_
