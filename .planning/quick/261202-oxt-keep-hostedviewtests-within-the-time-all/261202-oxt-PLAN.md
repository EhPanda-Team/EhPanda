---
quick_id: 261202-oxt
mode: quick
description: Keep HostedViewTests within the time allowance by hosting fewer windows on the shared main actor
---

# Keep HostedViewTests within the time allowance

The Test workflow's run 46829626732, at `ed8482833`, failed one test:
`CatalogTextCalibrationTests/theMeasuredWidthAgreesWithAHostedTextWithinOnePoint(key:locale:)` "failed on 'Clone 2
of iPhone Air' (600.000 seconds)", the default time allowance (the FeatureTests plan turns test timeouts on). Then 30
HostedViewTests functions, this one, `FrontPageCellPageCountTests` and a `LeadingEdgeTests` case that hosts nothing
among them, "encountered an error (Failed to install or launch the test runner)": the clone could not launch the
runner the timeout had stopped ("No such process", "(ipc/mig) server died"). In the run before, 46792261048 at
`69ebb6daa`, all 30 calibration cases passed in 55 to 58 seconds each. Base is `9e6517086`.

## Diagnosis (recorded before planning)

- Every HostedViewTests suite is `@MainActor`, and Swift Testing starts the target's suites and cases together, so
  they take turns on one main actor. A case's time, which its allowance bounds, includes the time it waits for that
  actor. Once the target's main-actor work runs past the allowance, the case still waiting is stopped, whatever it
  does itself.
- Hosting does not hang: traced locally, `HostedView.withRoot` never nested, and each window took 0.25 to 1.2 s.
- `814d21e96` (load the accessibility runtime before reading elements) turned `FrontPageCellPageCountTests` from
  cases that ended at once on an empty tree (69 of 96 failed `cells.count → 0` in run 46792261048) into 96 cases
  that each host three windows (the measures, the wall for its cells, the same wall again for its picture) and test
  every pixel of each row they read: 288 windows, about 105 s of window time and 182 s of main-actor time locally.
- HostedViewTests alone, locally, at `9e6517086`, on an iOS 27.2 simulator:
  - the default allowance: passed in 350 s, most cases reported about 244 s;
  - a 60-second allowance: the case stopped was the `LeadingEdgeTests` case that hosts nothing;
  - a 180-second allowance: failed in 257 s, stopping `HeaderSectionDownloadLabelTests` at 180.000 s;
  - `CatalogTextCalibrationTests` alone: its 30 cases passed in 77 s, with about 0.3 s of window time each.
- So the calibration test was stopped for the time of the whole target, and the hosted runner, much slower than a
  local Mac at hosting windows, took the target past 600 s.

## Task 1: Host fewer windows

- `AccessibilityElements.read(of:size:withRoot:)`: the read that also hands its body the hosted root view;
  `read(of:size:_:)` goes through it.
- `FrontPageCellPageCountTests`: the cells and the picture come from one hosted wall (`cellsAndInk(of:)`), two
  windows a case instead of three; `Ink.span` looks for the first dark pixel from each end instead of testing the
  whole row.
- `CatalogTextCalibrationTests`: one case a locale (6) instead of one a key and locale (30). Each hosts the texts of
  all five keys in one window, each a fixed-size `Text` in a row of its own, identified by key and variant, so no
  width depends on another. Same keys, locales, language-tagged texts, Large size, 1 pt tolerance, and failure
  messages that name the key.
- No test is skipped, no locale or key dropped; the tolerance, the allowance and parallel testing are unchanged.
- Done when HostedViewTests passes locally with a 180-second allowance (it fails at `9e6517086`), the calibration
  test fails for every text when the measurement is 2 pt off, and the full FeatureTests plan has run as the Test
  workflow runs it.
