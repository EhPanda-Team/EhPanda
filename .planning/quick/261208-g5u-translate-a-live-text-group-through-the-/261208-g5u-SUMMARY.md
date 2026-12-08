---
quick_id: 261208-g5u
status: complete
commits:
  - bae31fca3
  - bae31df02
  - 6d1b35ce3
---

# Quick 261208-g5u: translate a Live Text group through the Translation framework

Tapping a Live Text group presents the system's translation of its text through the public
`translationPresentation(isPresented:text:attachmentAnchor:)` modifier, driven by one state, so a second tap while a
translation is showing cannot present it again. The private `_translate:` call is gone.

## What changed

- `LiveTextView` holds `LiveTextTranslationPresentation` (`isPresented`, `text`, `anchor`) as one `@State`. A tap does
  nothing while `isPresented` is true; otherwise it focuses the group (`tapAction`, as before) and presents the group's
  text, anchored at the group's rectangle. The modifier clears `isPresented` through its binding when the person
  dismisses the translation.
- `HighlightView` (the clear `UITextView`, its coordinator, content inset, `selectAll`, `NSSelectorFromString`) is
  removed. The tap targets are clear views with the same frames and positions, the system pointer highlight over the
  group, the group's text as accessibility label, and the button trait with an activation action; the highlight drawn
  on the page is the canvas's and is untouched.
- A target answers a tap with `PageTapGesture`, the reader's own double-tap-or-single-tap (`ReadingView+Gestures.swift`),
  so a single tap on a group presents its translation once the double tap has failed, and a double tap on it zooms the
  page at the point tapped, as one beside it does. The reader's page tap is the same gesture with its own single-tap
  action. The reader gives the targets its zoom (`readerZoom`, environment) and its coordinate space
  (`readerSurface`).
- Why not a `Button`: inside the page's double-tap-or-single-tap a `Button` never received the touch. Real taps on
  groups toggled the panel instead (0 of 6 reached the button, on the commit before this one), and with the page's
  double tap taken out the `Button` fired and presented the translation. A gesture on the target itself is nearer the
  touch and takes it from the page's, so the page's tap is not changed and no simultaneous gesture, allowance or delay
  is involved. A `highPriorityGesture` on the target does not help while the page is zoomed (below).
- The emoji filter that the text view applied when it was made now applies to what is translated; an emoji-only group
  presents nothing.
- `PointerHoverAuditTests` is unchanged: `ReadingView+Gestures.swift` still holds two spatial taps (now in
  `PageTapGesture`), covered by the allowance it already has.

## Conflicts checked

- The package minimum is iOS 27 (`Package.swift`); `translationPresentation` needs 17.4.
- `.translationTask` (`liveTextTranslations(for:)`, applied to the reader's root) owns the reader's page translation
  session and its model-download prompt. `translationPresentation` has its own presentation and uses no configuration
  or session of that task, so they share no state. Whether the system accepts a translation popover while the page
  translation's own download prompt is up is not verified.

## Tests

- `LiveTextTranslationPresentationTests` (5): a tap presents the text once with the group's anchor; a second tap while
  it is showing changes nothing; a tap after the dismissal presents the new text; emoji are left out; an emoji-only
  group presents nothing.
- `ReadingFeatureTests`, `LiveTextTranslationTests` and `AppToolsTests` (the FeatureTests plan on an iOS 27.2 iPhone
  simulator of its own), run on the tree with the next change (261208-gco) applied: 293 tests, all passed, 0 compiler
  warnings. SwiftLint over the touched modules and tests with `--strict`: no finding. The app-storage isolation check:
  0 breaks.
- `ReaderLiveTextTapUITests` (1), real touches on the stubbed numbered page with Live Text on: a tap beside the group
  hides the panel, a double tap on the group zooms the page, a single tap on it presents the system's translation (the
  translation's navigation bar appears in the accessibility tree) with the panel still hidden. The page waits for the
  recognized group to show its highlight in a screenshot, so the test has no sleep. On the commit before this one (the
  `Button` version) the same test fails at the last step, "A tap on the group showed no translation", after the
  steps before it passed. It was run on the iPhone Air simulator only.
- After the gesture change: `ReadingFeatureTests`, `LiveTextTranslationTests` and `AppToolsTests` passed on an iOS 27.2
  iPhone simulator (the hover audit included), `ReaderLiveTextTapUITests` passed on an iPhone Air simulator, and the
  repository's lint gate (`Scripts/lint/lint_check.py`, every plan built) found no warning or violation.
- No snapshot covers the Live Text tap targets; no snapshot was re-recorded. The approved snapshot baseline
  is not kept in this repository, and the clear tap targets draw nothing, so the screens do not change.

## Not verified

- On a device: the popover itself (its anchor on iPad, the sheet on iPhone), a second tap during its present and
  dismiss animations, and VoiceOver reading the targets (the reader's pages are one accessibility element with their
  children ignored, so the targets are not reached separately). A second real tap while the sheet shows lands outside
  the sheet and dismisses it by the system's own behaviour; the guard against presenting twice is under unit test only.
- Zoomed pages: while the page is zoomed the reader's own gesture (a high-priority drag with the tap, which carries
  the pan and the page tap at that scale) takes every touch, so a tap on a group does nothing until the page is
  zoomed back. A `highPriorityGesture` on the target did not change that (tried, reverted). Giving the zoomed state
  the same precedence would mean changing how the reader pans while zoomed, which this task does not do.
- iPad and landscape runs of the UI test.
- That the iOS 27.3 assertion is gone: the report came from one beta device, and the private call it came from no
  longer exists.
