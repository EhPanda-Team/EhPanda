---
audit_acknowledged:
  milestone: v3.0.0
  at: 2026-12-09
  status: unknown
---

# Comment preview background repair — D110

> **Image evidence availability:** Image files were removed from this repository history at the owner's request. Screenshot descriptions, filenames and earlier visual checks below are historical records, not currently available image evidence. Written findings, measurements and source artifacts remain; visual review requires fresh captures.

Implementation: `9179cf0d2586a58e7589c2001c0643949a8eec8d`.

## Cause and repair

The user reports occasional square comment cards in the horizontal Detail Comments strip.
The original modifier order paints the content background before assigning the card's fixed
width. A header that falls back to stacked author/metadata, paired with a short body, can have
an intrinsic width smaller than the allocated card. Its rectangular background stays centered
inside the wider frame; the rounded clip at the frame's outer edges does not intersect those
background corners. This is content-dependent layout, not an intermittent renderer failure.

The native reproduction confirms the same narrow square background. Long comments also expose
unfilled side edges at AX3/AX5. The fix lets content fill the available width with top-leading
alignment, establishes the existing final card frame, then paints its background and applies the
existing 15-point rounded clip. Card dimensions, font scaling, header reflow, accessibility
semantics and the containing strip's drawing group remain intact.

## Verification

- Before: the two new rendering tests fail on missing side-edge background coverage. Their native
  screenshots reproduce the reported square card. The seven capture-fixture tests pass.
- After: the final single-pass run passes all nine selected test identities, with zero failures,
  skips, expected failures or runtime warnings; build/compiler/analyzer and strict lint are clean.
- The two rendering cases cover short body/stacked header and long body/short author, in light and
  dark at Large, AX1, AX3 and AX5: 16 native renders. Pixel assertions check the four straight
  edges are filled and all four rounded corners remain transparent.
- The final source-hash manifest matches the committed source tree. Evidence is retained under
  `.build/library/comment-card-final/`, including xcresult, build/test summaries, source hashes,
  exact enumeration and all render attachments. Earlier failure records remain under
  `.build/library/comment-card-before/`, `comment-card-reproduction/` and `comment-card-fixed/`.

These are native SwiftUI component renders on the test iPad runtime, not full-screen interaction
captures. This scoped change does not claim a fresh full Detail scroll/navigation or VoiceOver
sweep. The user review iPad was updated in place and launched normally with all fixture environment
keys removed; account/data remain intact. The task-created test simulator was deleted afterward.

## Verification infrastructure repairs

The initial feature build exposed a pre-existing missing required orientation argument in a probe
fixture after a local protocol dependency changed. `9c9a213b9df35c557f7ea655298c59f8c6bc3993` explicitly
sets portrait in that fixture; no application behavior changes. The affected seven test identities
are included in verification.

The first post-fix native test run passed, but the verifier rejected XCTest result URLs because they
omit empty argument parentheses that enumeration and Swift Testing retain. `c57413625328642aac029a66cfb74ee31d70cfcb`
normalizes this method spelling while preserving exact-set and duplicate checks. The final run
reruns the complete nine-test selection with the corrected verifier and matching source hashes.
No failing check was suppressed or relaxed. Raw Xcode SDK-record messages remain in build/test logs.

## Native comparisons

| Appearance | Before | After |
|---|---|---|
| Dark, Large | Narrow square background (image removed from repository history) | Full rounded card (image removed from repository history) |
| Light, Large | Before (image removed from repository history) | After (image removed from repository history) |
| Dark, AX5 | Before (image removed from repository history) | After (image removed from repository history) |

All examples use neutral synthetic comment text. No owner account/gallery content is copied into
the repository. Phase 17 gates and screenshot baselines remain unchanged.

## Stacked metadata alignment — D112, 2026-10-22

The owner requests trailing alignment for the score/date line when the header falls back to a
VStack. `69b823e23a9cf16670b22cdcf85a353db5a0507b` gives only that fallback metadata row a full-width frame with trailing
alignment. The author remains leading, and the horizontal candidate keeps its existing spacer
and measurement behavior.

Strict lint and the native build pass without compiler/analyzer warnings or errors. Both existing
CommentCardLayoutTests pass, retaining all 16 light/dark and Large/AX1/AX3/AX5 renders and rounded
background assertions. Visual review of the Large dark stacked and single-line captures confirms
the requested alignment and unchanged single-line layout. The tests assert card shape; alignment
is verified visually, not by a new pixel assertion. No fresh full-page navigation/VoiceOver sweep
is claimed. Evidence: `.build/library/comment-metadata-trailing/`.

Native stacked header with trailing metadata (image removed from repository history).
The review iPad was updated in place and launched normally; existing account/data are preserved.
The dedicated test simulator was deleted. Phase 17 gates and baselines remain unchanged.
