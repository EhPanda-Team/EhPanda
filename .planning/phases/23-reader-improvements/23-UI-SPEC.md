---
phase: 23
slug: reader-improvements
status: blocked
design_snapshot: "1796711602-1b7f"
design_coverage: incomplete
shadcn_initialized: false
preset: none
created: 2026-12-18
updated: 2026-12-18
---

# Phase 23 - UI Design Contract

## UI-SPEC BLOCKED

Phase 23 (`READER-01` to `READER-13`) cannot be planned yet against design surface `app/` in `../ehpanda-design` at snapshot `1796711602-1b7f` (Snapshot row updated 2026-12-08; Pen mirror updated 2026-12-17). Only the two behavior-only requirements (`READER-01`, `READER-02`) need no design update. All three UI-facing features in Phase 23, plus required pointer, keyboard, and accessibility lines for Section 17 and `ReadingSettingView`, are missing from the latest snapshot.

A separate designer session in `../ehpanda-design` (following `docs/designer.md`) must update the canvas, boards, and behavior files and take a new snapshot before Phase 23 UI planning proceeds.

### Exact gaps to close before unblocking

#### 1. Landscape vertical page width (`READER-03`, `READER-04`)

Missing from `ReadingSettingView.dc.html`, `Reader-Settings-iPhone`, `Reader-Settings-iPad`, `Reading-iPhone`, `Settings-Reading-Mac`, `SettingsPages-Vision`, `app/behavior/17-reader.md`, and `app/behavior/19-settings-pages.md`:

- **Control, placement, and values in `ReadingSettingView`:** No row specifying section placement (for example, inside Appearance beside Page Spacing or in a new section), control kind (stepped slider following the zoom-row pattern, menu picker, or stepper), minimum percentage, step increment, or default value (100 percent means no limit).
- **Visibility rule (hidden, not disabled):** `READER-04` requires the setting to be hidden for horizontal reading directions (unlike Page Spacing, which is disabled when not Vertical). The snapshot does not specify the exact visibility condition across Direction, `Match Screen Orientation`, and forced-vertical webtoon reading.
- **Explanatory note and copy:** No row label, value format, or note (section footer or inline text) explaining when the setting takes effect (vertical reading in landscape, when `Match Screen Orientation` is off or a webtoon is forced vertical).
- **Reader canvas board (landscape vertical):** No board showing a narrowed vertical page centered in landscape with reader-background side bands (iPhone landscape and iPad landscape with `Match Screen Orientation` off). `Reader-Vertical-iPad` currently draws a horizontal two-page spread with `Match Screen Orientation` on, and there is no landscape vertical iPhone board.
- **Dynamic Type and RTL:** No behavior line or board state covering stacked layout at accessibility text sizes (AX1 to AX5) or wrapping of the explanatory note (and confirming symmetric layout in RTL).
- **Platform notes (macOS and visionOS):** `Settings-Reading-Mac`, `SettingsPages-Vision`, and `app/behavior/19-settings-pages.md` do not include the row or state whether it is hidden or deferred for those platforms.
- **Pre-existing drift note (context for designer):** The app's `ReadingSettingView.swift` already includes the `Always Read Webtoons Vertically` toggle and the webtoon-locked direction footer, which are not yet drawn in `ReadingSettingView.dc.html` at snapshot `1796711602-1b7f`.

#### 2. Swipe-to-close liquid bubble (`READER-05` to `READER-11`)

Missing entirely from `app/behavior/17-reader.md` and all Section 17 boards and components (`17-reader.md` currently documents only the existing downward drag on `ControlPanel`'s Close button):

- **Bubble component and visual specification:** No component or board for the liquid bubble with `xmark` (surface material such as Liquid Glass or semantic fill, symbol choice and emphasis, edge-attached liquid shape vs floating teardrop/circle shape, and whether the bubble has an additional visual change on reaching the threshold beyond stopping growth).
- **Missing board states (light and dark, iPhone and iPad):**
  - Vertical mode (`READER-06`, `READER-08`): bubble emerging from the physical left or right screen edge while dragging (growing/tracking) and at the dismissal threshold (armed).
  - Horizontal and dual-page modes (`READER-05`, `READER-08`): bubble emerging from the finger touch origin while dragging down (growing/tracking) and at the dismissal threshold (armed).
  - Pop release transition (closing the reader after release at threshold) and shrink/cancel state (dragging back until it disappears without popping).
  - Reduce Motion state (`READER-11`): explicit visual specification for the size cue without morph or pop animation.
- **Interaction and gesture behavior lines (`app/behavior/17-reader.md`):**
  - Horizontal modes (including dual-page spread) vs vertical mode (including webtoon forced vertical).
  - Physical left and right edges in RTL locales (both physical edges stay active regardless of layout direction).
  - Start and cancel rules: cannot start while zoomed in (`READER-07`), cancelled on a second finger or pinch (`READER-07`), cancelled if the system claims the touch (edge gesture), ignored on slider/panel controls, and explicit behavior when the control panel is visible or Live Text is active.
  - Repeated appear and disappear within a single continuous touch without popping (`READER-09`), page remains stationary (no offset), and existing drag on the Close button stays intact.
  - Threshold scaling (geometric and unaffected by Dynamic Type) and `xmark` scaling rule.
- **Haptics contract (`READER-10`):** No behavior line defining the haptic style or progression for each of the five bubble events: appears, reshapes (light ticks following size while growing or shrinking), reaches threshold, pops (strongest), and disappears.
- **Accessibility and contrast (`READER-11`):** No behavior line specifying the escape action (`accessibilityAction(.escape)`) for VoiceOver, the non-gesture close path for Voice Control and Switch Control (Close button and escape), that the bubble overlay is hidden from hit-testing and accessibility, or how `xmark` and bubble contrast is guaranteed over both `--reader-background` and arbitrary page artwork in light and dark mode.

#### 3. Volume-button paging toggle (`READER-12`, `READER-13`)

Missing from `ReadingSettingView.dc.html`, `Reader-Settings-iPhone`, `Reader-Settings-iPad`, `Reading-iPhone`, `Settings-Reading-Mac`, `SettingsPages-Vision`, `app/behavior/17-reader.md`, and `app/behavior/19-settings-pages.md`:

- **Row, placement, and copy in `ReadingSettingView`:** No toggle row for `"Turn pages with volume buttons"` (off by default), no section placement (new section vs existing section), no toggle tint specification, and no decision on whether a footer note accompanies it. Copy capitalization also differs between `REQUIREMENTS.md` (sentence case) and existing `ReadingSettingView` toggles (Title Case).
- **Behavior lines (`app/behavior/17-reader.md`):**
  - Mapping: volume down goes to the next page and volume up goes to the previous page in every reading direction (including RTL and Vertical), active in the reader only.
  - Vertical mode step behavior (next/previous page vs viewport scroll), dual-page step behavior (spread), and first/last page boundary behavior.
  - Interaction with Auto-Play, panel visibility, active slider scrub, Live Text, and presented sheets/alerts/calls/backgrounding.
  - Silent failure when the hook stops working, and normal volume restoration outside the reader and after dismissal.
- **Platform visibility:** `READER-13` isolates the hook to an iOS-only module (and `ROADMAP.md` Phase 33 hides the volume setting on visionOS). The design does not yet state that the toggle is hidden on macOS and visionOS (`Settings-Reading-Mac`, `SettingsPages-Vision`, `app/behavior/17-reader.md`, `app/behavior/19-settings-pages.md`).
- **Dynamic Type and RTL:** No behavior line recording wrapping at AX1 to AX5 and RTL mirroring for the new toggle row.

#### 4. Missing pointer, keyboard, and accessibility lines in Section 17

Per repository UI-work rules, pointer, keyboard, and accessibility behavior must come from the section's behavior file on every platform touched. In `app/behavior/17-reader.md` (and `app/behavior/19-settings-pages.md` where it delegates `ReadingSettingView`):

- **Pointer (iPad and live pointer input on iOS):** Missing hover effects, pointer styles, secondary-click rules, and drag rules for the reader canvas and `ReadingSettingView` (including whether an indirect pointer drag on iPad triggers the swipe-to-close bubble or stays touch-only, and hover styles for the new settings controls following live input availability).
- **Keyboard (iPad with hardware keyboard and Full Keyboard Access):** Missing keyboard shortcuts, menu-bar command placement, default/cancel actions (such as Escape to close the reader on iPad), and Tab/focus order for the iOS/iPadOS reader and `ReadingSettingView` with its new rows. (Only the `Reader-Mac` proposal section currently lists keyboard shortcuts.)
- **VoiceOver:** Missing lines for the reader escape action, the bubble overlay (decorative/hidden), the landscape vertical page width label and spoken value (percentage, end labels hidden if slider), the volume-button toggle label/value, and focus order after dismissing the reader.
- **Voice Control:** Missing spoken names for the reader close action and the new `ReadingSettingView` controls.
- **Dynamic Type, Reduce Motion, and contrast:** Missing lines covering the three new UI areas above (existing lines cover only the control panel, preview tray, and zoom sliders).

---

## Snapshot Status and Verification Note

- **Design repository:** `../ehpanda-design`, surface `app/`
- **Latest snapshot version id (from `app/STATUS.md` Sync table):** `1796711602-1b7f` (Snapshot updated 2026-12-08, Complete; Pen mirror updated 2026-12-17, Complete)
- **Live canvas check:** Not verified. No Artifact tool is available in this environment to inspect the live Claude Design canvas (named in `app/STATUS.md`) for un-snapshotted changes newer than `1796711602-1b7f`. This report covers the local snapshot `1796711602-1b7f` and the current `../ehpanda-design` working tree on disk (clean).
- **Token values:** Intentionally omitted. This document is an index into the design, not a second design.

---

## Design Coverage Index (Snapshot `1796711602-1b7f`)

Files read in `../ehpanda-design`:
- `AGENTS.md`, `docs/developer.md`, `app/STATUS.md`
- **Section 17 (Reader):** `app/behavior/17-reader.md`
- **Section 19 (Settings Pages):** `app/behavior/19-settings-pages.md` (`Reading-iPhone`, `Settings-Reading-Mac`, `SettingsPages-Vision`)
- **Section 20 (App-Wide):** `app/behavior/20-app-wide.md` (checked for shared motion/accessibility/overlay conventions)
- **Components inspected:** `app/claude-design/ReadingSettingView.dc.html`
- **Screen boards referenced:**
  - Section 17 (iOS/iPadOS): `Reader-Vertical-iPhone`, `Reader-Horizontal-iPhone`, `Reader-Controls-iPhone`, `Reader-SliderScrub-iPhone`, `Reader-PageFailed-iPhone`, `Reader-Loading-iPhone`, `Reader-LiveText-iPhone`, `Reader-Settings-iPhone`, `Reader-Vertical-iPad`, `Reader-Horizontal-iPad`, `Reader-TwoPageSpread-iPad`, `Reader-Controls-iPad`, `Reader-SliderScrub-iPad`, `Reader-PageFailed-iPad`, `Reader-Loading-iPad`, `Reader-LiveText-iPad`, `Reader-Settings-iPad`, `Reader-Menus-States`
  - Section 19 (iOS): `Reading-iPhone`
  - macOS proposal: `Reader-Mac`, `Settings-Reading-Mac`
  - visionOS proposal: `Comments-Vision` (includes Reader), `SettingsPages-Vision` (includes Reading)

### Requirement-by-Requirement Status

| Requirement | Scope | Design Status | Notes |
|-------------|-------|---------------|-------|
| `READER-01` | Thumbnail tap records reading history | No UI change | Behavior-only fix (device trace first) |
| `READER-02` | Short animated page at top/bottom edge plays | No UI change | Playback rule only; current page unchanged |
| `READER-03` | Landscape vertical page width setting and centered canvas | Missing | Gap 1 and Gap 4 |
| `READER-04` | Hidden for horizontal directions; note explaining when active | Missing | Gap 1 |
| `READER-05` | Swipe down to close in horizontal paging modes | Missing | Gap 2 and Gap 4 |
| `READER-06` | Swipe in from left/right edge to close in vertical mode | Missing | Gap 2 and Gap 4 |
| `READER-07` | Blocked while zoomed; cancelled by second finger or pinch | Missing | Gap 2 |
| `READER-08` | Liquid bubble with `xmark`, origin, growth, threshold, pop | Missing | Gap 2 |
| `READER-09` | Drag back shrinks/cancels; repeatable in one touch; page stationary | Missing | Gap 2 |
| `READER-10` | Haptics for appear, reshape, threshold, pop, disappear | Missing | Gap 2 |
| `READER-11` | VoiceOver/Voice Control/Switch Control escape; Reduce Motion cue | Missing | Gap 2 and Gap 4 |
| `READER-12` | `"Turn pages with volume buttons"` toggle (default off) | Missing | Gap 3 and Gap 4 |
| `READER-13` | Volume restore, reader-only scope, silent failure, iOS-only module | Missing | Gap 3 (behavior and platform-visibility lines) |

---

## Existing Pointer, Keyboard, and Accessibility Contract (From `17-reader.md` at `1796711602-1b7f`)

What the cited behavior file currently defines (no new Phase 23 items are present yet):

- **VoiceOver (reader canvas):** Pages are exposed as one element (`ReaderPagesAccessibility`) with Next page and Previous page actions and page-scoped actions named with their page; the zoom rotor maps to double tap. Failed pages announce failure with page number.
- **VoiceOver (controls and settings):** Focus moves to the panel's Close button when the panel shows (or the slider when there is no Close). The slider is labelled "Page" with a "current of total" value. The Live Text button reports selected state. In `ReadingSettingView`, each zoom slider carries its row title as its label and a spoken factor value ("... times"), with end labels hidden. On `Reader-Mac` (proposal), the window title is the gallery title, each page reads its number, and toolbar buttons read their labels.
- **Voice Control:** Not specified in `17-reader.md`.
- **Dynamic Type:** The control panel and page indicator stay clamped between Large and xxLarge; the Close button scales with Title 2; pages never scale. `ReadingSettingView` scales with Dynamic Type, stacking zoom rows and placing picker values under labels at accessibility sizes.
- **Reduce Motion:** Control panel fades only instead of rising; the slider preview tray appears in place instead of growing from zero height.
- **Pointer:** Not specified for iOS/iPadOS or `ReadingSettingView`. On `Reader-Mac` (proposal), moving the pointer shows `ControlPanel` and reaching the top reveals the full-screen toolbar.
- **Keyboard:** Not specified for iOS/iPadOS or `ReadingSettingView`. On `Reader-Mac` (proposal), Left and Right arrows turn pages (reversed for right-to-left), Space goes forward, Command-W and Escape close the reader, and Control-Command-F toggles full screen.
- **Contrast:** Not specified in `17-reader.md`.

---

## Open Product and UX Questions for Owner Decision

1. **Landscape page width range, step, default, and control (`READER-03`):** What minimum percentage, step increment, default value (100 percent or narrower), and control type (stepped slider like zoom rows vs menu picker) should `ReadingSettingView` use?
2. **Landscape page width visibility rule (`READER-04`):** Should the row appear whenever `Direction` is Vertical (even while `Match Screen Orientation` is on, with the note explaining when it applies), stay hidden when `Match Screen Orientation` is on unless viewing a webtoon forced vertical, or appear whenever `Direction` is Vertical or `Always Read Webtoons Vertically` is enabled?
3. **Side-band tap behavior (`READER-03`):** `READER-03` states that taps in the side bands "still turn pages or toggle the panel", while vertical mode currently only toggles the panel on a single tap. Confirm that side-band taps simply keep the vertical reader's existing tap-to-toggle behavior (no new tap-to-turn zones in vertical mode).
4. **Volume-button step in vertical mode (`READER-12`):** In continuous vertical reading, should volume down/up move to the next/previous page index or scroll by one screen height?
5. **Volume-button edge and state interactions (`READER-12`):** Is pressing past the first/last page a silent no-op? Should a press stop Auto-Play or reset its timer? Should it leave the control panel visibility unchanged?
6. **Volume-button toggle copy (`READER-12`):** `REQUIREMENTS.md` uses sentence case (`"Turn pages with volume buttons"`), whereas existing `ReadingSettingView` toggles use Title Case (`"Match Screen Orientation"`, `"Always Read Webtoons Vertically"`). Confirm Title Case vs sentence case and whether to add a short footer note explaining the mapping.
7. **Swipe-to-close with pointer and overlays (`READER-05`, `READER-06`):** On iPad with a trackpad or mouse, should swipe-to-close respond only to direct touch or also to pointer drags? Should it remain active while the control panel is shown (outside its controls) or while Live Text is enabled?
8. **Swipe-to-close armed visual cue (`READER-08`, `READER-11`):** Beyond stopping growth and playing the threshold haptic, should reaching the threshold include a distinct visual shift (such as tint or icon emphasis) that is also shown under Reduce Motion?

*(Note: `REQUIREMENTS.md` still lists whether the marketplace build keeps the private-API volume hook under Open Decisions for Planning, but `ROADMAP.md` Phase 23 Notes already records the owner decision: every build ships the same features from the same code, and if a review rejects the hook it is removed from every build unless the owner later decides to split.)*

---

## Checker Sign-Off

- [ ] Design snapshot covers `READER-03` to `READER-13` (blocked: waiting on designer session and new snapshot after `1796711602-1b7f`)
- [ ] Pointer, keyboard, and accessibility lines complete in `app/behavior/17-reader.md` and `app/behavior/19-settings-pages.md`
- [ ] Owner decisions above resolved and reflected in the updated design snapshot
- [ ] Copywriting approved across all 6 shipped locales (`de`, `en`, `ja`, `ko`, `zh-Hans`, `zh-Hant`)

**Approval:** blocked
