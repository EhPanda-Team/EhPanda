---
quick_id: 261208-g5u
status: complete
commits:
  - bae31fca3
  - bae31df02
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
  removed. The tap targets are plain `Button`s with a clear label, the same frames and positions, and the system
  pointer highlight over the group; the highlight drawn on the page is the canvas's and is untouched. Each button's
  accessibility label is the group's text (the text view was read by VoiceOver) and the trait is the Button's own.
- The emoji filter that the text view applied when it was made now applies to what is translated; an emoji-only group
  presents nothing.
- `PointerHoverAuditTests` needs no allowance: the plain button style is followed by the hover helper (D-07, D-02 E1).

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
- No snapshot or UI test covers the Live Text tap targets; no snapshot was re-recorded. The approved snapshot baseline
  is not kept in this repository, and the clear tap targets draw nothing, so the screens do not change.

## Not verified

- On a device: the popover itself (its anchor on iPad, the sheet on iPhone), a second tap during its present and
  dismiss animations, and VoiceOver reading the targets. Only the state is under test.
- That the iOS 27.3 assertion is gone: the report came from one beta device, and the private call it came from no
  longer exists.
