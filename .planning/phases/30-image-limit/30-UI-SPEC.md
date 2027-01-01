---
phase: "30"
slug: image-limit
title: "Image Limit"
status: approved
design_source: ../ehpanda-design/app/ehpanda-app.pen
status_source: ../ehpanda-design/app/STATUS.md
design_updated: "2027-01-01"
design_coverage: "complete across iOS, iPadOS, macOS, and visionOS for Account Settings and Reader Image Limit"
platforms: "iOS, iPadOS, macOS, visionOS"
created: "2027-01-01"
updated: "2027-01-01"
---

# Phase 30 - UI Design Contract

> Visual tokens, colors, typography, spacing, dimensions, materials, and timings live only in `../ehpanda-design/app/ehpanda-app.pen` (`Updated: 2027-01-01` in `../ehpanda-design/app/STATUS.md`) and its behavior docs. This file is strictly an index into the design: it cites the sections, boards, behavior files, and interaction/accessibility contracts and repeats zero token values. Open the cited boards via `pen-mcp` before building and again before closing verification.

## 1. Coverage Index

| Requirement | Section (`app/STATUS.md`) | Boards (`app/ehpanda-app.pen`) | Behavior Files (`../ehpanda-design/app/`) | Status |
|---|---|---|---|---|
| `LIMIT-01` Account quota row, clamped bar, un-clamped numbers, VoiceOver, non-color signal | `18. Settings` (Screens, macOS, visionOS) | `Account-iPhone`, `Account-iPad`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision` | `behavior/18-settings.md` (`Account-iPhone, Account-SignedOut-iPhone`, `Account-iPad`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision`) | Ready |
| `LIMIT-02` Gallery Points and Credits in same section | `18. Settings` (Screens, macOS, visionOS) | `Account-iPhone`, `Account-iPad`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision` | `behavior/18-settings.md` (`Account-iPhone, Account-SignedOut-iPhone`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision`) | Ready |
| `LIMIT-03` IP-based unrestricted/restricted modes without numbers; unlimited without bar | `18. Settings` (Screens, macOS, visionOS) | `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision` | `behavior/18-settings.md` (`Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision`) | Ready |
| `LIMIT-04` No regeneration rate or countdown anywhere | `18. Settings`, `17. Reader` | All Image Limit boards in both sections | `behavior/18-settings.md` (`Account-iPhone`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision`), `behavior/17-reader.md` (`Reader-ImageLimit-*`, `Comments-Vision`) | Ready |
| `LIMIT-05` Account-based Reset after live cost confirmation + Credits conversion notice | `18. Settings`, `17. Reader` | `Account-ImageLimit-Confirmation-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision`, `Reader-ImageLimit-iPhone`, `Reader-ImageLimit-iPad`, `Reader-ImageLimit-Mac`, `Comments-Vision` | `behavior/18-settings.md` (`Account-ImageLimit-Confirmation-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision`), `behavior/17-reader.md` (`Reader-ImageLimit-*`, `Comments-Vision`) | Ready |
| `LIMIT-06` IP-based 24-Hour Unlock after live cost confirmation + Credits conversion notice | `18. Settings`, `17. Reader` | `Account-ImageLimit-States`, `Account-ImageLimit-Confirmation-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision`, `Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision` | `behavior/18-settings.md` (`Account-ImageLimit-States`, `Account-ImageLimit-Confirmation-iPhone`), `behavior/17-reader.md` (`Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision`) | Ready |
| `LIMIT-07` Insufficient funds disabled with reason; failed purchase keeps balances unchanged + site reason | `18. Settings`, `17. Reader` | `Account-ImageLimit-States`, `Account-ImageLimit-Confirmation-iPhone`, `Reader-ImageLimit-States`, `Reader-ImageLimit-Mac` | `behavior/18-settings.md` (`Account-ImageLimit-States`, `Account-ImageLimit-Confirmation-iPhone`), `behavior/17-reader.md` (`Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision`), `behavior/22-empty-loading-error-states.md` (`NetworkError-iPhone, NetworkError-iPad`, `visionOS parity`) | Ready |
| `LIMIT-08` Refresh on appear and post-purchase; initial fetch error row with Retry, never zeros | `18. Settings` | `Account-iPhone`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision` | `behavior/18-settings.md` (`Account-iPhone`, `Account-ImageLimit-States`, `Settings-Account-Mac`, `Settings-Vision`), `behavior/22-empty-loading-error-states.md` (`NetworkError-iPhone, NetworkError-iPad`, `visionOS parity`) | Ready |
| `LIMIT-09` Reader blocked-page recovery UI and single automatic reload after purchase | `17. Reader` (Screens, macOS, visionOS) | `Reader-ImageLimit-iPhone`, `Reader-ImageLimit-Landscape-iPhone`, `Reader-ImageLimit-iPad`, `Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision` | `behavior/17-reader.md` (`Reader-ImageLimit-iPhone, Reader-ImageLimit-Landscape-iPhone, Reader-ImageLimit-iPad, Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision`), `behavior/22-empty-loading-error-states.md` (`Loading-Reader-iPhone`, `visionOS parity`) | Ready |
| `LIMIT-10` Unified `509.gif` and `509s.gif` detection surfacing `UnloadedPage/ImageLimit` | `17. Reader` | `Reader-ImageLimit-iPhone`, `Reader-ImageLimit-Landscape-iPhone`, `Reader-ImageLimit-iPad`, `Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision` | `behavior/17-reader.md` (`Reader-ImageLimit-iPhone, Reader-ImageLimit-Landscape-iPhone, Reader-ImageLimit-iPad, Reader-ImageLimit-States`, `Reader-ImageLimit-Mac`, `Comments-Vision`), `behavior/22-empty-loading-error-states.md` (`Loading-Reader-iPhone`) | Ready |
| `LIMIT-11` Signed-out absence (no header, no rows, no footer, zero fetches) | `18. Settings` | `Account-SignedOut-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision` | `behavior/18-settings.md` (`Account-iPhone, Account-SignedOut-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision`) | Ready |

Referenced design components: `AccountSettingView`, `UnloadedPage`, `UnloadedPage-Spec`, `ProgressView`, `LabeledContent`, `ConfirmationDialog`, `ToastMessageView`, `MacForm`, `MacFormRow`, `MacButton`, `VisionForm`, `VisionFormRow`, `VisionButton`.

Code homes:
- `AppPackage/Sources/ImageLimitFeature/`: shared `ImageLimitReducer`, `AccountImageLimitSection`, `ReaderImageLimitView`, and `Resources/Localizable.xcstrings`.
- `AppPackage/Sources/SettingFeature/AccountSetting/`: `AccountSettingView.swift`, `AccountSettingReducer.swift` (plus `SettingReducer+Body.swift` for macOS account lifecycle).
- `AppPackage/Sources/ReadingFeature/`: `ReadingViewComponents.swift` (`ImageContainer`, `ByteRoutedReaderImage`), `ReadingReducer.swift`, `ReadingReducer+Body.swift`, `ReadingReducer+ImageFetch.swift`, `ReadingView.swift`, `ReadingView+Mac.swift`.

## 2. Account Settings Section Contract (`18. Settings`)

- **Placement and visibility (`Account-iPhone`, `Account-iPad`, `Settings-Account-Mac`, `Settings-Vision`, `Account-SignedOut-iPhone`):**
  - Rendered as a dedicated `"Image Limit"` `Section` inside `AccountSettingView`'s `Form`, placed directly below the Website/Account section and above the local `Blocked Users` / `Filter Rules` section.
  - Completely absent when signed out (`didLogin == false`): zero header, zero rows, zero footer, and zero network fetches (`LIMIT-11`).
- **State matrix (`Account-ImageLimit-States`):**
  - **Account-based Normal:** `"Viewing Limit"` row with real locale-formatted `used / limit` monospaced digits and native linear `ProgressView` clamped to `0...1`.
  - **Account-based Near Limit:** progress bar uses warning styling paired with an explicit warning symbol and `"Near Limit"` status text (never color alone).
  - **Account-based Limit Reached (`used >= limit`):** progress bar clamps at full while numeric text displays the **real un-clamped numbers** (for example when `used > limit`), paired with a triangle symbol and `"Limit Reached"` status text (never color alone).
  - **IP-based Unrestricted / Restricted:** `"Viewing Limit"` displays symbol + mode label (`"Unrestricted"` or `"Restricted"`) with **no usage numbers and no progress bar**, paired with the section footnote explaining IP-based tracking. `"Unlock for 24 Hours"` appears when the site exposes the unlock offer.
  - **Unlimited (`"No Limit"`):** `"Viewing Limit"` displays infinity symbol + `"No Limit"` with **no progress bar, no numbers, and no purchase action**.
  - **Balances (`LIMIT-02`):** `"Gallery Points"` (`g.circle`) and `"Credits"` (`c.circle`) rows sit inside the same `"Image Limit"` section across all loaded modes, displaying typed integer counts with monospaced digits.
  - **Insufficient funds (`LIMIT-07`):** Reset / 24-Hour Unlock button remains visible and disabled (`.disabled(true)`), paired directly beneath with an explicit warning symbol and `"Not enough Gallery Points and Credits to cover the cost."`
  - **Initial load vs. refresh (`LIMIT-08`):** Initial load with no prior snapshot shows a single row with `ProgressView()` and `"Loading..."` (never placeholder zeros). Subsequent refreshes on appear, login return, or post-purchase keep loaded values on screen without flashing a skeleton or zeros, updating numbers in place with `.contentTransition(.numericText())`.
  - **Fetch failed (`LIMIT-08`):** Initial fetch failure never displays zeros; it renders an error row (`"Couldn’t load image limit details."`) and a full-row `"Retry"` button. Subsequent refresh failures preserve the last loaded snapshot and surface a retry/error affordance.
  - **Purchase failed (`LIMIT-07`):** Displayed balances and quota remain completely unchanged, and `"Couldn’t Update Image Limit"` surfaces the site's refusal reason (or fallback) confirming balances were not changed.
- **Strictly forbidden (`LIMIT-04`):** Zero countdown timers, zero regeneration rate labels, and zero background polling appear in any state.

## 3. Reader Blocked-Page Contract (`17. Reader`)

- **Trigger and frame preservation (`Reader-ImageLimit-iPhone`, `Reader-ImageLimit-Landscape-iPhone`, `Reader-ImageLimit-iPad`, `Reader-ImageLimit-Mac`, `Comments-Vision`):**
  - Renders `ReaderImageLimitView` inside `UnloadedPage` (`UnloadedPageFrame`) whenever a page fails with `.failed(.imageLimitReached)` (from `509.gif`, `509s.gif`, or page-detection HTML/MPV rejection).
  - Preserves exact page frame height in vertical strips (including narrowed `Landscape Page Width`) and exact single-page or half-spread slots in horizontal and dual-page spreads so adjacent pages never shift.
  - In compact vertical height (`Reader-ImageLimit-Landscape-iPhone`) when available width is at least `340 pt` and text size is below `AX3`, switches to the compact centered cluster with side-by-side prominent Reset/Unlock and neutral `"Reload"` capsules across Dark and Light modes, falling back to stacked vertical capsules below `340 pt` width or at `AX3` through `AX5`.
  - On macOS (`Reader-ImageLimit-Mac`), renders a restrained chrome-free centered cluster on the reader background inside the blocked page slot, switching the action row from horizontal to vertical when slot width is narrow.
  - On visionOS (`Comments-Vision`), renders centered `VisionButton` capsule platters on the reader background with zero haptics.
- **Reader state matrix (`Reader-ImageLimit-States`):**
  1. **Signed in, eligible and affordable:** page number, gauge symbol, `"Image Limit Reached"`, signed-in solution text, primary prominent `"Reset Image Limit"` or `"Unlock for 24 Hours"` button, and secondary `"Reload"` button.
  2. **Signed in, checking mode:** quiet inline progress indicator plus `"Reload"` while reading live status (never spends GP).
  3. **Signed in, insufficient GP + Credits:** `"Reset Image Limit"` or `"Unlock for 24 Hours"` stays visible and disabled with the explicit insufficient-funds warning symbol and reason text, plus enabled `"Reload"`.
  4. **Signed in, unlimited or unavailable:** unavailable note with `"Reload"` only (no Reset/Unlock button).
  5. **Signed out:** signed-out note with `"Reload"` only (no Reset/Unlock button).
- **Chrome coexistence and single automatic reload (`LIMIT-09`):**
  - Tapping action buttons inside `UnloadedPage` does not toggle reader controls; tapping empty reader background retains normal control-toggle or tap-zone behavior.
  - After a confirmed purchase succeeds, dismisses the dialog, shows the success toast, and triggers **one** automatic reload of only the affected page (or visible limit-failed pages in the active dual-page spread) with **zero automatic retry loop** and never calling `reloadAllWebImages`. Manual `"Reload"` on a limit-failed page also executes a single attempt.
  - Strictly zero countdown timer or regeneration rate.

## 4. Anchored Confirmation Dialog Stability Contract (`AGENTS.md` + `Account-ImageLimit-Confirmation-iPhone`)

- **Trigger and live re-read (`LIMIT-05`, `LIMIT-06`):**
  - Tapping `"Reset Image Limit"` or `"Unlock for 24 Hours"` in either Account Settings or Reader first runs a live read of cost and balances while disabling duplicate taps with an inline spinner.
  - If the live check finds insufficient GP + Credits (or site refusal/disabled), no confirmation dialog opens and the control transitions to the disabled insufficient-funds or unavailable state.
  - Otherwise presents the native `.confirmationDialog` stating the live `%#@cost@` GP cost and the automatic Credits conversion notice, with destructive `"Reset Limit"` or `"Unlock"` action and system `Cancel`.
  - GP spending is reachable **exclusively** from the dialog's destructive confirm button, executing a single-attempt POST (`attempts: 1`).
- **Stability and placement (`AGENTS.md` Confirmation dialog and alert placement):**
  - Attach `.confirmationDialog` directly to the triggering `"Reset Image Limit"` or `"Unlock for 24 Hours"` `Button` (both in `AccountImageLimitSection` and in `ReaderImageLimitView`).
  - NEVER hoist `.confirmationDialog` onto the enclosing `Form`, `List`, `ScrollView`, or a conditional/transient container.
  - While the dialog is presented, background refreshes or state updates MUST NOT unmount or swap out the trigger `Button` (`.disabled` is valid; `.opacity`-hiding or conditionally replacing the anchor view while presented is forbidden because iPad popovers tear down silently).
  - On macOS, the confirmation dialog never auto-focuses the destructive confirm action.

## 5. Pointer, Keyboard, and Accessibility Contract

### 5.1 Pointer & Hover (Live-Input Driven, Never Device-Gated)

| Surface | Control | Contract |
|---|---|---|
| Account Settings (`AccountImageLimitSection`) | Enabled `"Reset Image Limit"`, `"Unlock for 24 Hours"`, `"Retry"` rows | Apply `.cellRowHover()` **before** `.disabled(...)` in the modifier chain (`PointerHoverAuditTests` invariant). Never apply hover to read-only Viewing Limit, Gallery Points, or Credits rows, or to disabled buttons. No secondary click or drag. |
| Reader (`ReaderImageLimitView`) | Enabled Reset / Unlock and `"Reload"` capsules | Apply `.interactiveHover(.highlight, in: .capsule)` **before** `.disabled(...)` (automatic no-op on macOS where native button hover applies). |
| visionOS (`Settings-Vision`, `Comments-Vision`) | `VisionFormRow` action rows and `VisionButton` capsules | Native eye-gaze highlight and pinch activation; zero haptics. |

### 5.2 Keyboard & Reader Interruption Guards

| Platform & Surface | Contract |
|---|---|
| Account Settings (iPadOS / macOS / visionOS) | `Tab` visits enabled action buttons (`Reset Image Limit`, `Unlock for 24 Hours`, `Retry`); `Space` or `Return` activates; `Esc` dismisses any open confirmation dialog without leaving Account Settings. |
| Reader (iOS / iPadOS) | While the Image Limit confirmation dialog is presented: Auto-Play stops, volume-button paging suspends, and swipe-to-close suspends. `Tab` visits visible buttons; `Esc` dismisses only the dialog. |
| Reader (macOS `Reader-Mac` & `Reader-InWindow-Mac`) | Full Keyboard Access `Tab` moves between enabled buttons; `Space` or `Return` activates. Pressing `Esc` while the confirmation dialog is presented dismisses **only** the confirmation dialog and **never** closes the reader window or in-window overlay. Reader paging and close shortcuts (`Left`, `Right`, `Space`, `Cmd-W`) are suppressed while the dialog is presented. |
| Reader (visionOS `Comments-Vision`) | `Tab` and `Space`/`Return` activate enabled buttons; `Esc` dismisses an open confirmation alert without closing the reader window. |

### 5.3 VoiceOver, Voice Control, Dynamic Type, RTL, Contrast & Reduce Motion

- **VoiceOver (`LIMIT-01`, `LIMIT-02`, `LIMIT-03`, `LIMIT-09`):**
  - Hide decorative symbols (`g.circle`, `c.circle`, warning icons, infinity symbol, reader gauge icon) and the linear `ProgressView` from VoiceOver (`.accessibilityHidden(true)`).
  - Account `"Viewing Limit"` row reads as one combined accessibility element: label `"Viewing Limit"`, value `"<used> of <limit>"` (`image_limit.accessibility_progress`), appending `"Near Limit"` or `"Limit Reached"` when applicable; for IP-based or unlimited modes, value reads `"Unrestricted"`, `"Restricted"`, or `"No Limit"`.
  - Account `"Gallery Points"` and `"Credits"` rows read as combined balance rows (label + locale-formatted integer value).
  - Reader `ReaderPagesAccessibility` announces `"Page <N> of <count>, Image Limit Reached"` and exposes a custom VoiceOver action (`"Reset Image Limit"` or `"Unlock for 24 Hours"` when eligible) alongside `"Reload page <N>"`, while keeping direct buttons targetable for Voice Control and Switch Control.
- **Voice Control:** Every interactive button carries its unique visible localized name (`"Reset Image Limit"`, `"Unlock for 24 Hours"`, `"Retry"`, `"Reload"`).
- **Non-Color Signal (`LIMIT-01`, `LIMIT-07`):** Near Limit, Limit Reached, IP Restricted, and Insufficient Funds always pair color with both an explicit SF Symbol and localized status text; color is never the sole indicator.
- **RTL Layout (`ar`, `he`, `ur`):** SwiftUI's native linear `ProgressView(value:total:)` fills from the leading edge automatically under RTL layout direction; numeric formatting uses locale-aware integer formatting via `%#@used@ / %#@limit@` and `.formatted(.number)`.
- **Dynamic Type (`xSmall` through `AX5`):**
  - Never use `.minimumScaleFactor`, `.dynamicTypeSize(...)` caps, or fixed numeric `.system(size:)` fonts (enforced by SwiftLint).
  - At accessibility sizes (`dynamicTypeSize.isAccessibilitySize`, AX1 to AX5), Account `"Viewing Limit"`, `"Gallery Points"`, and `"Credits"` rows stack labels above full-width wrapping values/badges; all warnings, footnotes, and button titles wrap freely without truncation.
  - In `ReaderImageLimitView`, `ViewThatFits(in: .vertical)` drops the decorative gauge symbol first when vertical space is tight (compact landscape or AX3 to AX5) while keeping the title, guidance, and wrapping action buttons readable.
- **Contrast & Reduce Transparency:** Under Increase Contrast or Reduce Transparency, Reader glass capsules switch to opaque fills with hairline borders, and Account `"Near Limit"` status text preserves AA contrast in both Light and Dark modes as drawn on `Account-ImageLimit-States`.
- **Reduce Motion:**
  - `.contentTransition(.numericText())` digit rolls on refreshed balances and usage numbers stay **ungated** per Phase 16 D-29 (`ReduceMotionGatingSourceTests`).
  - State and progress bar transitions gate position/spring motion on `@Environment(\.accessibilityReduceMotion)` (instant snap or crisp crossfade without spring bounce), and `ReduceMotionGatingSourceTests` inventory counts are updated to match the exact executable sites added.

## 6. Approved Copy Index (`30-STRINGS.json`)

All 29 Phase 30 strings are approved across all 6 shipped locales (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) in `.planning/phases/30-image-limit/30-STRINGS.json` with named `%#@variable@` numeric substitutions and valid CLDR plural categories (`check_catalogs.py` verified: 0 problems). Plan `30-03` installs all 29 entries verbatim into `AppPackage/Sources/ImageLimitFeature/Resources/Localizable.xcstrings`; no other plan adds Phase 30 strings.

Reused shipped keys (never duplicated):
- `Resources`: `cancel`, `retry`, `reload`
- `AppComponents` / `Resources`: `.loading`
- `AppModels`: `app_error.image_limit_reached`

## 7. Verification Index

| Board (`app/ehpanda-app.pen`, `Updated: 2027-01-01`) | Built By | Verified By |
|---|---|---|
| `Account-iPhone` | `30-03`, `30-04` | `30-04`, `30-06`, `30-07` |
| `Account-SignedOut-iPhone` | `30-04` | `30-04`, `30-06`, `30-07` |
| `Account-iPad` | `30-03`, `30-04` | `30-04`, `30-06`, `30-07` |
| `Account-ImageLimit-States` | `30-03`, `30-04` | `30-04`, `30-06`, `30-07` |
| `Account-ImageLimit-Confirmation-iPhone` | `30-03`, `30-04` | `30-04`, `30-06`, `30-07` |
| `Settings-Account-Mac` | `30-03`, `30-04` | `30-04`, `30-06`, `30-07` |
| `Settings-Vision` | `30-03`, `30-04` | `30-04`, `30-07` |
| `Reader-ImageLimit-iPhone` | `30-01`, `30-03`, `30-05` | `30-05`, `30-06`, `30-07` |
| `Reader-ImageLimit-Landscape-iPhone` | `30-01`, `30-03`, `30-05` | `30-05`, `30-06`, `30-07` |
| `Reader-ImageLimit-iPad` | `30-01`, `30-03`, `30-05` | `30-05`, `30-06`, `30-07` |
| `Reader-ImageLimit-States` | `30-01`, `30-03`, `30-05` | `30-05`, `30-06`, `30-07` |
| `Reader-ImageLimit-Mac` | `30-01`, `30-03`, `30-05` | `30-05`, `30-06`, `30-07` |
| `Comments-Vision` (Reader Image Limit) | `30-01`, `30-03`, `30-05` | `30-05`, `30-07` |
