# Phase 20 — UI Review

**Audited:** 2026-11-30
**Baseline:** Abstract 6-pillar standards (no UI-SPEC.md for this phase). Design cross-check against `../ehpanda-design` `app/STATUS.md` sections for the first-launch and Blocked Users screens (snapshot `1795935937-7c7a`).
**Screenshots:** not captured (code-only audit by constraint; no dev server, no simulator run).
**Interaction captures:** off (`interaction_capture: false`).

---

## Scope Determination

Phase 20 is distribution infrastructure: workflows, App Store Connect tooling (`actions-tool/`), PAL source, privacy manifest, website and listing records. It changed no user-visible layout, color, typography, spacing or interaction.

The UI-facing changes the phase's SUMMARY files and fix commits name are:

| Source | Change | User-visible UI effect |
|---|---|---|
| Fix commit `350675801` (WR-05) | Renamed `FirstLaunchReducer` to `FirstLaunchFeature`; `AgeWallView`, `AnalyticsChoiceView`, `FirstLaunchGateView` changed only the type identifier in `StoreOf<...>`, `AccessibilityFocusState<...>`, one doc comment | None. The 29-line diff is identifier-only. |
| Fix commit `6578f6d53` (WR-05) | Renamed `BlockedUsersReducer` to `BlockedUsersFeature`; `BlockedUsersView.swift` changed only the store type and the `.init(reducer:)` reference | None. The 20-line diff is identifier-only. |
| Plan 20-13 (`f71372dbe` and related) | Seven Basic analytics signals sent from approved actions in reducers (`AppReducer`, `GeneralSettingReducer`, `BlockedUsersReducer`, `ReportFormFeature`, `CommentModeration`); `App.distributionChannel` added as a default parameter; README Analytics section in six languages | No view file changed. Behavior is telemetry only. Copy surface is the README, which is not in the app. |
| Fix commit `aac1fdc3e` (IN-02) | README "Usage Analytics and Crash Reports" section, six locales | Public documentation copy only. |

The remaining SUMMARY files (20-01 through 20-12, 20-14) changed workflows, Python tooling, website records, signing scripts and the DownloadClient. None changed a SwiftUI view.

**Grading decision:** only the Copywriting pillar applies. Visuals, Color, Typography, Spacing and Experience Design are not graded for this phase, because no user-visible UI in them changed. Their scores are not set to 4 by default. They are recorded as "not graded" so the total is not inflated by unchanged screens.

The Phase 18 hover and layout commits that sit on this branch (for example `ce2b4fac1`, `fe327c0b2`, `459021794`) belong to Phase 18, not Phase 20, and are out of this audit.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Consent copy does not disclose crash reporting, which the README says is always on at every analytics level |
| 2. Visuals | not graded | No view layout or visual hierarchy changed in Phase 20 |
| 3. Color | not graded | No color token or style changed in Phase 20 |
| 4. Typography | not graded | No font size or weight changed in Phase 20 |
| 5. Spacing | not graded | No spacing or padding changed in Phase 20 |
| 6. Experience Design | not graded | Reducer behavior changed (telemetry sends) with no state, loading, error or empty-state change |

**Graded total: 3/4 on the one applicable pillar.** The other five pillars carry no Phase 20 score.

---

## Top Priority Fixes

1. **In-app consent copy omits crash reporting while the README states it is always on** — a user who picks Minimal on the first-launch screen sees "Anonymous analytics" and "Sends only a signal that EhPanda is installed" with no mention of Sentry crash reports, yet the README (section "Usage Analytics and Crash Reports") says those reports start on first launch at every level, with no switch — fix: owner decision on whether the consent screen names crash reporting. If yes, add one sentence to `consent.body` (or a footer string) in `AppPackage/Sources/Resources/Resources/Localizable.xcstrings`, written separately for each locale, and keep the README and in-app copy in step. If no, record the reason in `20-CONTEXT.md` so the gap is deliberate and not an oversight.
2. **Basic and Full descriptions do not name the channel parameter the code now sends at Basic** — no copy gap found: `consent.level.minimal.description` already says "where you got the app from", and `consent.level.basic.description` begins "Everything in Minimal", so the channel disclosure is inherited. No action needed. Listed here so the check is recorded as done.
3. **README Basic claim should be re-verified against the signal list** — the README says Basic events "also carry where you got the app from", which matches `AnalyticsDefaultParameters.swift` per the 20-13 SUMMARY. Re-check at release (20-14 scan) that no other Basic parameter has been added since. Not a defect today.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

**Checked and passing:**
- README Analytics and Crash Reports section, all six locales: `grep` for U+2014 (em dash) and U+00B7 (middle dot) across `README.md` and `READMEs/` since the 20-13 README commit returned 0 hits. The project rule forbids both in user-facing strings.
- Analytics level names and descriptions in `AppPackage/Sources/Resources/Resources/Localizable.xcstrings`: `consent.level.basic.description`, `consent.level.minimal.description` and `consent.level.full.description` are unchanged by Phase 20 and are consistent with the 20-13 vocabulary (no level description changed, per the SUMMARY).
- Renamed types appear in no user-facing string (the rename touched code identifiers and one doc comment only).

**Finding W-1 (WARNING): consent copy does not disclose crash reporting.**

*Resolved 2026-11-30 (`db70813e0`, owner decision):* the intro paragraph now ends, after `consent.footer`, with `consent.crash_reports` in all six locales, each written from the facts by its own writer and read by its own blind reviewer. A build from source, which has no crash reporting DSN, leaves the sentence out. No design change (owner: a simple copy change).

- `consent.body` reads "Anonymous analytics. Your searches and the galleries you view are never sent."
- `consent.footer` reads "You can change this anytime in Settings."
- Nothing in the first-launch consent copy (`AnalyticsChoiceView.swift`, `FirstLaunchGateView.swift`) mentions crash reports or Sentry.
- The README section added by fix `aac1fdc3e` says crash reporting is "on from the first launch at every analytics level, and there's no setting to turn it off."
- Result: the in-app screen that asks for the user's choice is silent on a data flow the README says is unconditional. The privacy manifest declares Crash Data (App Functionality) (20-06 decision), so the App Store label is accurate; the in-app consent screen is the gap.
- Classification: WARNING (copy is accurate about what it says; it omits a flow the user is not offered a choice about). Escalate to BLOCKER only if the owner decides the consent screen must disclose it before 3.0 ships.
- Owner decision required. Do not add copy without it. Any new locale text must be written per locale, as the project's copy rules require.

### Pillar 2: Visuals (not graded)

No Phase 20 change to view hierarchy, icons, focal points or accessibility labels. The identifier-only renames in `AgeWallView.swift`, `AnalyticsChoiceView.swift`, `FirstLaunchGateView.swift` and `BlockedUsersView.swift` do not affect rendering, labels or traits. Not scored.

### Pillar 3: Color (not graded)

No color, accent or style token changed in Phase 20. Not scored.

### Pillar 4: Typography (not graded)

No font size, weight or text style changed in Phase 20. Not scored.

### Pillar 5: Spacing (not graded)

No padding, spacing or layout container changed in Phase 20. Not scored.

### Pillar 6: Experience Design (not graded)

Plan 20-13 adds telemetry sends from existing flows: first-launch completion, level change, report outcome, poster block and unblock, blocked-comment shown, posting warning answered. These are side effects of actions that already exist; no loading, error, empty, disabled or confirmation state was added or removed, and the one new mechanism (`pendingFirstLaunchLevel` latch) is internal to reducer state. Not scored, because the UI states it could affect are unchanged. If the owner wants this pillar graded, it should be graded against the Phase 18 design audit, not this phase.

---

## Design Cross-Check (scope note)

`../ehpanda-design` `app/STATUS.md` maps `AnalyticsChoiceView`, `FirstLaunchGateView`, `AgeWallView` and `BlockedUsersView` to design components. Phase 20 did not change those views beyond identifiers, so no design-token or component drift is attributable to this phase. Any drift that exists predates Phase 20 and is out of scope here.

---

## Files Audited

- `.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-01-SUMMARY.md` through `20-14-SUMMARY.md` (key-files)
- `.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW-FIX.iter1.md`
- `AppPackage/Sources/AppFeature/FirstLaunch/AgeWallView.swift`
- `AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift`
- `AppPackage/Sources/AppFeature/FirstLaunch/FirstLaunchGateView.swift`
- `AppPackage/Sources/SettingFeature/BlockedUsers/BlockedUsersView.swift`
- `AppPackage/Sources/Resources/Resources/Localizable.xcstrings` (consent keys)
- `README.md` and `READMEs/README.{chs,cht,de,jpn,ko}.md` (Analytics and Crash Reports sections)
- Git history for fix commits `350675801`, `6578f6d53`, `aac1fdc3e` and plan 20-13 (diff inspection)
- `../ehpanda-design/app/STATUS.md` (sync table and section map)

Not audited: screenshots and interaction states (not captured by constraint), Swift reducer logic beyond the identifier and signal changes, and the `actions-tool/` and workflow files (no UI).
