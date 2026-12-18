# Phase 23: Reader Improvements - Context

**Gathered:** 2026-12-18
**Status:** Ready for planning (UI plans gated on design board approval)

<domain>
## Phase Boundary

Phase 23 covers five reader improvements (`READER-01` to `READER-13` in `.planning/REQUIREMENTS.md`):

1. **Thumbnail open history (`READER-01`):** opening the reader by tapping a page thumbnail records the gallery in reading history (implemented in `23-01`).
2. **Vertical edge animations (`READER-02`):** short animated pages at the very top or bottom of the vertical reader play when visible enough, without changing what counts as the current page (implemented in `23-02`).
3. **Landscape page width (`READER-03`, `READER-04`):** a percentage slider in Reading settings that narrows and centers vertical pages in landscape.
4. **Swipe to close with a liquid bubble (`READER-05` to `READER-11`):** swipe down in horizontal paging modes or in from either physical side edge in vertical mode to close the reader via a growing, arming, popping bubble with five haptic events.
5. **Volume-button paging (`READER-12`, `READER-13`):** an opt-in toggle in Reading settings that maps volume down to next page and volume up to previous page while reading, preserving normal volume behavior and failing silently if unavailable.

</domain>

<decisions>
## Implementation Decisions

### Design Workflow
- **D-01:** Update `ehpanda-app.pen` first (as in Phase 22) along with the reader and settings behavior guides (`app/behavior/17-reader.md` and `app/behavior/19-settings-pages.md`). Keep UI plan implementation (`23-03` to `23-05`) held until the updated design boards are explicitly approved.

### Landscape Page Width (`READER-03`, `READER-04`)
- **D-02:** Present a stepped `Slider` inside the `Appearance` section directly below `Page Spacing`, matching the existing `ScaleFactorRow` pattern (row title and tinted trailing percentage value, hidden min/max end labels for VoiceOver, stacked vertically at accessibility text sizes, `SliderHoverShape()` for pointer hover). Range `40%` to `100%` in `5%` steps, default `100%` (no limit).
- **D-03:** Show the explanatory note as the `Appearance` section footer whenever the row is visible, stating that the width applies when reading vertically in landscape (when `Match Screen Orientation` is off or when viewing a webtoon forced vertical).
- **D-04:** **Visibility (Option A):** show the row when `Direction == .vertical` or `locksDirection` is true (currently viewing a webtoon forced vertical). Keep it hidden when the reading direction is horizontal, including in the main Settings tab when `Direction` is horizontal and `Always Read Webtoons Vertically` is enabled. Keep it visible when `Direction == .vertical` even if `Match Screen Orientation` is enabled, relying on the footer note to explain when it takes effect.
- **D-05:** Keep the vertical reader's existing single-tap-to-toggle-control-panel behavior across the full width, including the empty side bands. Do not add new tap-to-turn zones in vertical mode.

### Swipe to Close (`READER-05` to `READER-11`)
- **D-06:** **Gesture directions and origin:**
  - Horizontal paging modes (including dual-page spread): swipe down on the page to close; the bubble emerges from the triggering finger.
  - Vertical mode (including webtoon forced vertical): swipe in from the physical left or right screen edge to close (both physical edges remain active in RTL); the bubble emerges from the edge being swiped from.
- **D-07:** **Zoom, multi-touch, and page motion:** the close swipe cannot start while zoomed in; a second finger or pinch during the drag cancels it. The page itself does not move with the drag. The existing downward drag on the Close (`X`) button stays.
- **D-08:** **Pointer and overlay exclusion:**
  - Direct touch only on iPad; ignore indirect trackpad or mouse drags.
  - Disable swipe-to-close while Live Text is active.
  - Ignore drags starting on toolbar buttons, the Close button, or the page slider; allow drags starting on the uncovered page area between bars.
- **D-09:** **Lifecycle and repeat:** dragging toward the closing direction enlarges the bubble; it stops growing at the dismissal threshold; releasing at the threshold pops the bubble and closes the reader right after. Dragging back before releasing shrinks the bubble until it disappears without popping (canceling the close). While the finger stays down, the bubble can appear and disappear any number of times.
- **D-10:** **Visual appearance and Reduce Motion (`READER-08`, `READER-11`):**
  - Growing/tracking: regular Liquid Glass bubble (`.glassEffect(.regular, in: ...)`) with a subtle drop shadow and `.primary` `xmark` (`semibold`), scaling smoothly from emergence (`20 pt`) to armed diameter (`56 pt`). Threshold distance is geometric and unaffected by Dynamic Type; the `xmark` scales with bubble size, not Dynamic Type.
  - Armed (at threshold): stops growing and shifts to a tinted filled state (accent tint fill with crisp white `xmark`) alongside the threshold haptic. Under Increase Contrast or Reduce Transparency, fall back to opaque `secondarySystemBackground` with a hairline border while tracking and a solid high-contrast accent fill when armed.
  - Reduce Motion: plain circle (no liquid edge-morph neck, no spring bounce, no pop burst) whose diameter scales linearly with drag progress, switching directly to the armed fill at threshold and crossfading out on cancel or dismiss.
  - Accessibility: mark the overlay `.allowsHitTesting(false)` and `.accessibilityHidden(true)`. Add `.accessibilityAction(.escape)` on the reader root for VoiceOver; keep the Close button available for Voice Control and Switch Control.
- **D-11:** **Five-event haptic mapping (`READER-10`):**
  1. **Appears:** `.soft` (intensity `0.4`)
  2. **Reshapes (growing or shrinking):** `.light` discrete ticks (`~12–15 pt` buckets, intensity `0.25–0.55` following normalized progress)
  3. **Reaches threshold (armed):** `.medium` (intensity `0.85`)
  4. **Pops (released at threshold):** `.heavy` (intensity `1.0`, strongest)
  5. **Disappears (dragged back to zero):** `.soft` (intensity `0.3`)

### Volume-Button Paging (`READER-12`, `READER-13`)
- **D-12:** **Step behavior:** move to the next or previous page index in vertical and horizontal modes alike, reusing the reader's existing single `turnPage(by:)` path (volume down = next `+1`, volume up = previous `-1` in every reading direction).
- **D-13:** **Edge and state behavior:**
  - Past the first or last page: silent no-op.
  - Auto-Play: stop Auto-Play on a manual volume press so an automatic turn does not double-advance right after.
  - Control panel visibility: leave unchanged.
  - Suppressed while a sheet or alert is presented, the page slider is actively scrubbed, the app is backgrounded or inactive, or a call or audio interruption is active.
- **D-14:** **Settings toggle and availability:**
  - Use Title Case matching existing `ReadingSettingView` toggles: `"Turn Pages with Volume Buttons"`, off by default.
  - Place in its own new section below `Appearance` with a short footer explaining that volume down goes to the next page and volume up goes to the previous page, in the reader only.
  - Hide on macOS and visionOS, and hide on iOS/iPadOS if `VolumeButtonClient` detects the hook is unavailable on a future iOS version (no dead switch). Fail silently without crashing or showing an error if it stops working mid-session.
- **D-15:** **Pre-plan verification and notarization:**
  - Re-verify the exact private volume-button hook and HUD-hide class/selector details on a physical iPhone before implementing Plan `23-05` (the prior spike note is prose-only).
  - Run an AltStore PAL notarization check on the volume-button build before closing Phase 23. Under the same-features-everywhere policy, if notarization rejects the hook, remove it from every build unless a future decision splits distribution.

### Strings
- **D-16:** Localize the new Reading settings labels, footers, and spoken percentage string across all six catalog languages (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`). Write each locale natively without em dashes.

</decisions>

<canonical_refs>
## Canonical References

- `.planning/REQUIREMENTS.md` (`READER-01` to `READER-13`)
- `.planning/ROADMAP.md` (Phase 23: Reader Improvements)
- `.planning/phases/23-reader-improvements/23-RESEARCH.md`
- `.planning/phases/23-reader-improvements/23-UI-SPEC.md`
- `.planning/phases/23-reader-improvements/23-01-SUMMARY.md`
- `.planning/phases/23-reader-improvements/23-02-SUMMARY.md`

</canonical_refs>
