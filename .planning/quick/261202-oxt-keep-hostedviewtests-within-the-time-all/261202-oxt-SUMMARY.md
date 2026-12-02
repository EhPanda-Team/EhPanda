---
quick_id: 261202-oxt
status: complete
date: 2026-12-02
description: Keep HostedViewTests within the time allowance by hosting fewer windows on the shared main actor
commits:
  - 5789d7c55 docs(261202-oxt) pre-dispatch plan
  - 5e197978e test: host fewer windows so HostedViewTests fits its time allowance
key-files:
  modified:
    - AppPackage/Tests/HostedViewTests/AccessibilityElements.swift
    - AppPackage/Tests/HostedViewTests/CatalogTextCalibrationTests.swift
    - AppPackage/Tests/HostedViewTests/FrontPageCellPageCountTests.swift
---

# Summary

## What changed

- `AccessibilityElements.read(of:size:withRoot:)` hands its body the elements and the hosted root view;
  `read(of:size:_:)` goes through it.
- `FrontPageCellPageCountTests`: `cellsAndInk(of:)` reads the cells and draws the picture from one hosted wall, so a
  case hosts two windows instead of three (192 instead of 288 in all); `Ink.span` stops at the first dark pixel from
  each end instead of testing every pixel of the row.
- `CatalogTextCalibrationTests`: one case a locale (6) instead of one a key and locale (30). A case hosts the texts of
  all five keys in one 1000 by 2000 pt window, each a fixed-size `Text` in a row of its own, identified
  `calibration_<key row>_<variant>`. Same keys, locales, language-tagged texts, Large size and 1 pt tolerance; each
  failure still names the key, locale and text. The suite's documentation says why.
- Nothing skipped, no key or locale dropped; the tolerance, the 600-second allowance and parallel testing are as
  they were.
- The plan's diagnosis is corrected: before `814d21e96` the front page cell cases already hosted three windows, and
  ended before checking each cell when they found none.

## Verification

Local, Xcode 27.2, a fresh iPhone Air simulator on iOS 27.2 (deleted after), on a shared Mac with load averages
between 50 and 950. Times are xcodebuild's from the start of testing to its end.

- HostedViewTests alone, all suites in parallel:
  - at `9e6517086`: 342 s with the default allowance, the slowest functions reported at 244 s; with a 180-second
    allowance it failed after 244 s, stopping `HeaderSectionDownloadLabelTests` at 180.000 s; with 60 seconds it
    stopped a `LeadingEdgeTests` case that hosts nothing.
  - with the change: 145 s with a 180-second allowance, 43 of 43 functions passed, the slowest reported at 112 s;
    159 s traced, the front page cell cases taking about 1 s each (100 s in all, 182 s before) and the calibration
    5 s (17 s before).
- The calibration test with 2 pt added to the measured width: all 6 cases failed, 32 texts, each message naming the
  key, locale, text and both widths ("Resources/Localizable/pages in de, "88 Seite": measured 49.3 pt, a hosted
  Text is 47.33333333333333 pt."). The 2 pt were then removed.
- The full FeatureTests plan as the Test workflow runs it (`xcodebuild clean test` with its flags): passed, 2306
  tests, 2152 passed, 145 skipped, 9 expected failures, 0 failed; 447 s of testing, 614 s with the build.
  HostedViewTests' slowest function was reported at 178 s.

## Open

- Whether HostedViewTests now stays within 600 s on the hosted runner, which hosts windows several times slower than
  a local Mac, needs a hosted run. At `9e6517086` the target took 244 s locally and passed 600 s on the runner;
  with the change it takes 112 to 117 s locally.
- The clone's failure to launch the runner again after the timeout ("No such process", "(ipc/mig) server died"),
  which turned 30 functions into errors, should go with the timeout; only a hosted run shows it.
