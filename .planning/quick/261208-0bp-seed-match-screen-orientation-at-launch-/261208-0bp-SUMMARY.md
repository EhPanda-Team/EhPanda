---
quick_id: 261208-0bp
status: complete
commits:
  - 029652ffe
---

# Quick 261208-0bp: seed Match Screen Orientation at launch for UI tests

The orientation UI tests no longer press the Match Screen Orientation switch to reach a starting state. A stubbed-network
launch takes `EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION` and writes it into the stored setting before the store reads it.

## Why

`ReadingOrientationUITests.testDisablingAutomationKeepsManualDirectionAfterRotation` failed in its setup, before any
rotation: the synthesized 0.05 s press on the switch was lost. On a starved runner the app's main thread can stay
unscheduled for the whole press, so touch down and up reach it inside one frame, and the iOS 27.2 switch ignores a touch
sequence that begins and ends inside one frame (measured with a 0.01 s press and with a thumb drag, with and without the
row's hover modifier). XCTest has no public way to set a switch without a touch, and a longer press or a second press
would only narrow the window or retry, so the precondition leaves the UI.

## Changes

- `UITestAutomation.StoragePreset` gains `matchesScreenOrientation`, written to `Setting.readingOrientation.isEnabled`
  (only that field; the two directions are left alone). Key `EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION`: `0` is off; `1`,
  absent, empty or anything else is on, the setting's default. It follows the block-list and display-name keys exactly:
  read inside `#if DEBUG`, applied only to a stubbed-network launch that is not a visual host, so it neither exists nor
  acts in a normal launch. Absent means on, as an absent block list means empty: a stubbed launch keeps the simulator's
  storage, so a test that turned it off cannot leave it off for the next launch.
- `UITestStubTests`: 6 parsing cases (`0`, padded `0`, `1`, absent, empty, `off`), `apply()` writes only the on/off field
  and a launch without the key undoes an earlier off, and the key is inert without a stubbed launch and in a visual host
  (it joins the existing cases of those two tests).
- `UITestConstants.matchScreenOrientationEnvironmentKey` for the UI tests.
- `ReaderPageProbe.setMatchesScreenOrientation` keeps its touch; its doc says it is for a test whose subject is the
  switch and points to the launch key for a starting state.

## Every caller of `setMatchesScreenOrientation` / `configureAutomation` (grep before and after)

| Where | Before | Now |
| --- | --- | --- |
| `ReadingOrientationUITests.testAutomaticLayoutPreservesThePageOnRotationAndReentry` | press to "on" (default) | launch seed `1`; `configureAutomation` call removed |
| `ReadingOrientationUITests.testDisablingAutomationKeepsManualDirectionAfterRotation`, start | press to "off" (the failing step) | launch seed `0`; no touch |
| same test, end | press to "on", then two pages expected | **kept, touch**: the subject is what turning the switch on does (the reader turns into two pages again) |
| `ReadingOrientationUITests.testOrdinaryPhoneOffersTwoPagesWithoutAutomaticRotation` | press to "on" (default) | launch seed `1`; no touch |
| `ReaderPageSyncUITests.testTurningTheDeviceKeepsTheResumedPageAtTheTop`, start | press to "off" | launch seed `0` through `openReader(matchesScreenOrientation:)`; no touch |
| same test, end | press back to "on" | **removed**: it only restored the default for later suites, and every launch is seeded now |

The `configureAutomation` helper of `ReadingOrientationUITests` had no caller left and is removed. The one touch on the
switch that remains is the re-enable at the end of the disabling test. It keeps the platform exposure the debug report
describes (a press lost in one frame), now for a step whose subject is the switch; removing it would drop the check that
the switch brings two-page mode back.

## Verification

Simulators of their own (iPad Pro 11 M5 and iPhone Air, iOS 27.2) on a host at load average 150 to 1000.

- Build for testing (UITests-iPad plan): 0 first-party warnings. `AppFeatureTests`: 227 tests in 23 suites pass.
  The lint gate (`Scripts/lint/lint_check.py`, every plan built fresh, SwiftLint over every module, storage isolation
  rule): no finding.
- On the tip rebased onto develop `c8423e8cc` (the Detail to Gallery rename; develop then gained only the My Tags menu
  change in `GalleryFeature`, which no file of this change touches, and the branch was rebased onto it without a new
  run), one run each, no rerun: iPad
  `ReadingOrientationUITests` plus `ReaderPageSyncUITests.testTurningTheDeviceKeepsTheResumedPageAtTheTop`: 3 passed,
  1 skipped (the phone-only test). iPhone `ReadingOrientationUITests` and all of `ReaderPageSyncUITests`: 9 passed,
  2 skipped (the two iPad tests), 0 failed.
- Before the rebase, on `e07142e54`: iPad 3 passed, 1 skipped; iPhone 8 passed, 2 skipped, 1 failed:
  `testReadingAgainResumesOnThePageLeft` at 15.33 s against its 15 s "portrait restoration" budget. That budget is
  wall-clock time of the test's own queries (the Read button lookups alone took 2.4 s, 5.1 s and 2.7 s at that load), so
  the load breaks it; the seed is not on that path. It is a finding of its own and is not widened here: the same test
  passed 4 of 4 on the base build and 4 of 4 with the change, alternating at the same load, and on the rebased tip.
- The disabling test under starvation (the app stopped 300 ms and running 100 ms for 240 s from the first tap in the
  reader, always continued at the end): 9 of 9 runs that reached the reader passed, so the setup step cannot be lost any
  more. One further run failed before the reader, in the app's launch (`Application 'app.ehpanda' does not have a
  process ID`, no crash report, starvation had not begun). The re-enable at the end of the test ran under the same
  starvation in each of the 9 and passed.
