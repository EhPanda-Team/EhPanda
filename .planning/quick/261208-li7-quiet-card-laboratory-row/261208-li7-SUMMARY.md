---
quick_id: 261208-li7
status: complete
commits:
  - 3147e7d71
  - 701798549
---

# Quick 261208-li7: the Laboratory option as a quiet card with a native switch

Built from design snapshot version `1796708818-a5d2` (design B "Quiet card", sections 1 to 6) with the Vision Pro and
Mac changes of version `1796704826-eeb7`. The Laboratory page is a grouped `Form` with one row; the tinted, glass cell
that was a button as a whole is gone and the switch is the control.

## What changed

- `LaboratorySettingView` is a `Form` with one `Section` holding `LaboratoryOptionRow`: an `AppToggle` whose label is
  the purple symbol tile and the `.headline` title, then the description (`.subheadline`, secondary), a `Divider()` and
  the cost line (`.footnote`, secondary), 10 pt apart, row insets top 16 and bottom 18. The scroll-edge style, the
  large title with its comment and the `onChange` that sends `bypassSNIFilteringChanged` are kept. `LaboratoryCell`
  (tint, glass, hover, `accessibilityRepresentation`) is removed.
- Dynamic Type: the tile is `@ScaledMetric(relativeTo: .headline)` 32 pt capped at 56 pt, corner a quarter of it,
  glyph in a square frame of 0.72 of it. Default sizes keep one line (tile, title, switch). Accessibility sizes put the
  tile and the switch on the first line, centred on each other, with the title 12 pt below at full width and the
  description 12 pt below the title.
- Accessibility: one native `Toggle` in both layouts, named by the title, with the switch trait and value. At
  accessibility sizes it hides its label (still its accessibility name) and the visible title is a text VoiceOver
  skips. No `accessibilityRepresentation`.
- Vision Pro (`ProcessInfo.isiOSAppOnVision`): solid system purple tile with a white glyph, divider white at 20%. Mac:
  the system `Toggle`, nothing drawn by hand.
- Copy: `bypass_SNI_filtering.description` and `bypass_SNI_filtering.cost` merged into the SettingFeature catalog in
  six locales, byte-exact (U+2011 in E‑Hentai).
- The Laboratory snapshot no longer waits for a glass shadow; the shadow wait's comment names the reader's controls.
- The Laboratory snapshot commits page heights instead of `.screen`: iPhone portrait 912 / 912 / 1817 and landscape
  420 / 420 / 941 (xSmall / large / accessibility5); iPad stays at the screen height (1210 portrait, 834 landscape).
  They come from `run-snapshot-local.sh --measure-heights` over all 18 configurations on iPhone (both orientations)
  and iPad portrait and landscape (144 coordinates measured, no `cannot-cover`, `did-not-converge` or `error`),
  turned into source with `snapshot_heights.py propose` and `apply --only settings-pages-laboratory`.
- The scroll-edge inventory names the Form host.

## Tests

- FeatureTests plan, only `SettingFeatureTests`, `AppToolsTests` (pointer hover and reduce-motion audits) and
  `HostedViewTests/LaboratoryOptionRowTests`: 249 tests, 248 passed, 1 expected failure, 0 failed; 0 compiler
  warnings.
- `LaboratoryOptionRowTests` (app-hosted): one switch named by the title with its value and the two texts after it at
  the default size, AX1 and AX5; at AX5 the tile line is 56 pt with the switch centred on it and the title one or two
  lines.
- `snapshot_heights.py check-sources`: 134 states, heights read back.
- Laboratory snapshot in candidate mode after the heights: iPhone `en-large` and `de-accessibility5`, portrait and
  landscape, light and dark, 8 recorded; iPad portrait, same two configurations, 4 recorded; no `page-height`, error
  or timeout. Before the heights, `de-accessibility5` portrait failed with `page-height: needs 1817 pt, committed 912 pt`.
- `Scripts/lint/lint_check.py` (every plan built, SwiftLint over every module, app-storage isolation): no warning,
  violation or break.
- No approved snapshot picture is kept in this repository, so there was no reference file to re-record; the heights
  are the only snapshot source change.

## Not verified

- The advisory report run (`snapshot_advisory.py`) over `settings-pages` was not run: its capture waits for every other
  `xcodebuild` on the host to finish, and the host was running another project's builds and tests throughout.
- Rendering on Mac and Vision Pro: the app runs there as an iOS app; the Vision Pro branch is not exercised (no
  visionOS runtime installed).
- The hover shape on the accessibility layout's label-hidden switch with a real pointer.
