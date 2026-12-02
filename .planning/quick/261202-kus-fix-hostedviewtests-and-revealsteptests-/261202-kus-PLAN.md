---
quick_id: 261202-kus
mode: quick
description: Load the accessibility runtime in hosted view tests and narrow the custom-height compare
---

# Load the accessibility runtime where tests read elements

The Xcode 27.2 CI run of FeatureTests failed nine tests on a fresh iPhone Air simulator (iOS 27.2,
24B8117): `RevealStepTests` (3), six HostedViewTests suites (`ArchiveFileSize`, `TorrentFileSize`,
`FrontPageCellPageCount`, `NewDawnLayout`, `HeaderSectionDownloadLabel`, `ActivityLogsTitle`) and
`VisualTracerTests.testSnapshotTestingCustomHeightPreservesHomeLayout`. Base is `69ebb6daa`.

## Diagnosis (recorded before planning)

- Eight failures read accessibility labels. A process has the accessibility runtime only when the
  simulator-wide `ApplicationAccessibilityEnabled` setting is on. The local capture scripts turn it
  on; a simulator made for one CI run, and its parallel clones, have it off.
- `AccessibilityElements.enable()` switches the runtime on from a synchronous `@MainActor` test.
  The runtime loads from the main queue, so only once the main actor is free (about 0.4 s after an
  `await`); a read in the same synchronous test, or a spun run loop, finds an empty tree.
  `RevealStepTests` never switches it on.
- Reproduced with the CI messages on a freshly erased simulator. Not new in 27.2: run 46686540699
  (Xcode 27.1, iOS 27.0) failed `RevealStepTests` and `NewDawnLayout` the same way.
- The VisualTracer failure is an exact image compare. In the CI attachment 101 pixels inside the
  Liquid Glass refresh button differ by one level (maximum CIE Lab delta E 1.31). It failed the
  same way on iOS 27.0 (run 46324340563) and does not reproduce locally.

## Task 1: Load the runtime before reading elements

- `AppPackage/Sources/VisualSnapshotSupport/AccessibilityRuntime.swift` (new): a public main-actor
  `AccessibilityRuntime` with `load(library:symbol:timeout:) async throws`, which switches the
  runtime on and suspends until a UIKit label reports its accessibility label, and `isLoaded`.
- `AppPackage/Tests/HostedViewTests/AccessibilityElements.swift`: the same `load(timeout:)` and
  `runtimeIsLoaded`; a new `Failure.runtimeNotLoaded(timeout:)`; `read` throws it instead of
  reading an empty tree; a `.accessibilityRuntime` suite and test trait (`TestScoping`) that loads
  the runtime before each test.
- Give every HostedViewTests suite that reads elements `@Suite(.accessibilityRuntime)` (15 suites).
- `RevealStepTests.setUp` becomes `async throws` and awaits `AccessibilityRuntime.load()`.
- Done when the nine tests' code paths read elements only after the runtime is loaded.

## Task 2: Narrow the custom-height compare to the measured noise

- The matrix tolerance (precision 0.9999, perceptual precision 1, D-10) is too loose for this
  test: at 1260 x 2736 it allows 1378 differing bytes, and a 3-pixel move of the small "Pages"
  column differs in only 1254 to 1332 bytes, so it would pass. Do not reuse it here.
- Use `.image(precision: 1, perceptualPrecision: 0.98)`: every pixel must stay within delta E 2.
  The CI noise peaks at 1.31; moving text or the glass button by one pixel reaches 21 to 96.
- Check the strategy on the simulator against the CI pair and synthetic one- and three-pixel
  shifts before committing.

## Task 3: Verify and record

- Build for testing once, then run the full FeatureTests plan with parallel testing, as CI does,
  on a dedicated, freshly erased iPhone Air (iOS 27.2) simulator with accessibility off.
- Inspect the result bundle for failures, skips and expected failures; delete the simulator after.
- Commit the code with explicit paths, then the summary and the STATE.md record.

<threat_model>
Test-only change plus one test-support source file. No new data boundary, network access,
persistence or authorization flow. The runtime switch is a private libAccessibility symbol already
used by the tests; it is loaded through `dlopen` and fails with a named error when missing.
</threat_model>
