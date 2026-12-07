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
  they take turns on one main actor; since `814d21e96` each case also goes to that actor first, in the
  `.accessibilityRuntime` trait. A function's time, which the allowance bounds, can last until the target's work on
  that actor is done: traced locally, the calibration's 30 cases ran between 11 s and 29 s into the target, and the
  function was reported at 208 s, as were 30 of the target's 43 functions. Once the target's main-actor work runs
  past the allowance, a function not yet reported is stopped, whatever it does itself.
- Hosting does not hang: traced locally, `HostedView.withRoot` never nested, and each window took 0.25 to 1.2 s.
- `FrontPageCellPageCountTests` has 96 cases, each hosting three windows (the measures, the wall for its cells, the
  same wall again for its picture). In run 46792261048, before `814d21e96` (load the accessibility runtime before
  reading elements), 69 of them found no cells (`cells.count → 0`) and ended before checking each cell, and the
  function still ran to 388 s, while the 42 other functions of the target had ended by 61 s. Since `814d21e96` every
  case finds its cells and checks each one, testing every pixel of each row it reads: locally 288 windows, about
  105 s of window time and 182 s of main-actor time.
- HostedViewTests alone, locally, at `9e6517086`, on an iOS 27.2 simulator:
  - the default allowance: passed, 342 s of testing, 17 of the 43 functions reported at 244 s;
  - a 60-second allowance: the case stopped was the `LeadingEdgeTests` case that hosts nothing;
  - a 180-second allowance: failed after 244 s of testing, stopping `HeaderSectionDownloadLabelTests` at 180.000 s;
  - `CatalogTextCalibrationTests` alone: its 30 cases passed in 77 s of testing, about 0.3 s of window time each.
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
