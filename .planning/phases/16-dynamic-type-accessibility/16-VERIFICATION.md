---
phase: 16-dynamic-type-accessibility
verified: 2026-12-08T20:05:05+08:00
verified_head: d29ccc437
tested_source: "3db67e285 (hosted Test run 48033268618); d29ccc437 changes planning documents only"
status: passed
score: 26/26 must-haves verified
behavior_unverified: 0
overrides_applied: 8
verification_scope: approved best-effort contract; historical and unmeasured limits retained
human_verification: []
decision_coverage:
  honored: 34
  total: 34
  not_honored: []
overrides:
  - must_have: "Every user-facing screen remains readable and operable throughout the complete Dynamic Type range, including accessibility sizes (AX1–AX5), without clipped essential text, overlapping content, or unreachable controls."
    reason: "The owner signed the sampled round-1 matrix with six accepted findings and bounded title budgets, then accepted D-25 finding #39 and the explicitly unreached scope. This verifies the approved sampled outcome, not universal absence of clipping. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "Layouts adapt via reflow (wrap / ViewThatFits / stacking), never by capping Dynamic Type (dynamicTypeSize cap) or clipping."
    reason: "Reflow is retained, with the owner-approved lower reader-control range large...xxLarge; the dedicated error-level rule confines this exception to ControlPanel.swift. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "Default-size (.large) appearance parity is preserved — no visible change at the default size."
    reason: "Owner-approved exceptions include the five-line thumbnail budget and comment score/date parity finding #35; the signed baseline and later native iOS 27 policy supersede literal universal pixel parity. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "Every interactive element is reachable and correctly announced under VoiceOver — icon-only controls carry labels, decorative images are hidden, state is expressed as traits rather than label text, and reading order and post-navigation focus are correct."
    reason: "Best-effort main-flow walkthrough and stable audits replace a universal claim. Fifteen unreached sites, accepted focus behavior, native double-tap limits, W-21/W-24, and other explicitly carried findings remain recorded. W-38 is bounded owner-approved evidence. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "Every interactive element is actuatable by Voice Control — it appears under Show numbers and Show names, and its input label matches its visible text."
    reason: "Owner-approved English native-label proxy verifies names and structure; spoken Voice Control commands remain unmeasured. No speech-activation guarantee is inferred. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "All text meets WCAG 4.5:1 and non-text elements 3:1, in light and dark and under Increase Contrast. Gallery category background colors stay byte-identical; badge text becomes adaptive black/white."
    reason: "Owner reversal 6c3dff853f removed adaptive contrast code and color fixes. White text and retained Increase Contrast backgrounds are intentional. Tests pin 44 standard and 40 high-contrast variants; they do not prove text contrast. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "No information is conveyed by color alone — every color-coded state also carries a shape, glyph, or text."
    reason: "Owner reversal 6c3dff853f withdrew the added Activity Logs/Laboratory glyphs. Retained names, native toggle/selection semantics and bounded grayscale observations satisfy the approved best-effort scope, not a universal visual DWC guarantee. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
  - must_have: "A Nutrition Label recommendation is produced, stating which categories are claimable and why."
    reason: "The owner replaced this deliverable with the main-flow walkthrough, D-25 re-sweep, closing gates and owner sign-off. No Nutrition Label recommendation or App Store guarantee is required or produced. Ratified by whole-phase approval recorded in 76ed6c3846; accepted_at records its observed time (Z offset), not a claimed message timestamp."
    accepted_by: owner
    accepted_at: 2026-09-23T06:35:48Z
covered_files:
  - ".github/workflows/deploy.yml"
  - ".github/workflows/test.yml"
  - ".gitignore"
  - ".planning/PROJECT.md"
  - ".planning/REQUIREMENTS.md"
  - ".planning/ROADMAP.md"
  - ".planning/STATE.md"
  - ".planning/debug/phase16-search-menu.md"
  - ".planning/phases/15-continued-background-downloads/15-77-SUMMARY.md"
  - ".planning/phases/15-continued-background-downloads/15-UAT.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-01-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-01-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-02-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-02-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-03-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-03-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-04-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-04-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-05-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-05-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-06-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-06-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-07-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-07-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-08-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-08-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-09-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-09-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-10-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-10-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-11-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-11-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-12-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-12-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-13-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-13-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-14-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-14-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-15-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-15-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-16-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-16-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-17-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-17-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-18-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-18-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-19-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-19-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-20-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-20-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-21-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-21-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-22-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-22-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-23-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-23-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-24-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-24-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-25-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-25-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-26-PLAN.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-26-SUMMARY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-AGENT-WALKTHROUGH-RESEARCH.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-AX-POLICY-REVIEW.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-CLOSEOUT-NOTES.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-CONTEXT.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-CONTRAST-AUDIT.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-DISCUSSION-LOG.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-FOCUS-INVESTIGATION.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-LOGIN-COVER-RECHECK.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-PATTERNS.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-RECONCILIATION.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-REFLOW-PATTERNS.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-RESEARCH.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-REVIEW.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-SECURITY.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-SETTING-TAB-ROOT-CAUSE.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-SWEEP.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-TARGETED-RECHECK.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-UI-REVIEW.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-VALIDATION.md"
  - ".planning/phases/16-dynamic-type-accessibility/16-W38-ROOT-CAUSE.md"
  - ".planning/phases/16-dynamic-type-accessibility/deferred-items.md"
  - ".planning/quick/20260908-slideshow-viewport-cap/PLAN.md"
  - ".planning/quick/20260908-slideshow-viewport-cap/REVISION.md"
  - ".planning/quick/20260908-slideshow-viewport-cap/SUMMARY.md"
  - ".planning/quick/260907-n39-unify-cover-sizing-with-bounded-dynamic-/260907-n39-PLAN.md"
  - ".planning/quick/260907-n39-unify-cover-sizing-with-bounded-dynamic-/260907-n39-SUMMARY.md"
  - ".planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/260921-f5u-PLAN.md"
  - ".planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/260921-f5u-SUMMARY.md"
  - ".planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/COVERAGE.md"
  - ".planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md"
  - ".planning/state.json"
  - ".swiftlint.yml"
  - "AGENTS.md"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Asian Porn.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Cosplay.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Doujinshi.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Game CG.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Image Set.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/E-Hentai/Misc.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Asian Porn.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Cosplay.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Doujinshi.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Image Set.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Manga.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Misc.colorset/Contents.json"
  - "App/Assets.xcassets/Category/Colors/ExHentai/Non-H.colorset/Contents.json"
  - "AppPackage/Package.swift"
  - "AppPackage/Sources/AppComponents/AdaptiveStack.swift"
  - "AppPackage/Sources/AppComponents/AppToggle.swift"
  - "AppPackage/Sources/AppComponents/CategoryView.swift"
  - "AppPackage/Sources/AppComponents/ErrorInfoView.swift"
  - "AppPackage/Sources/AppComponents/FlowLayout.swift"
  - "AppPackage/Sources/AppComponents/GalleryCover.swift"
  - "AppPackage/Sources/AppComponents/GalleryCoverMetrics.swift"
  - "AppPackage/Sources/AppComponents/GalleryCoverStyle.swift"
  - "AppPackage/Sources/AppComponents/GalleryViewport.swift"
  - "AppPackage/Sources/AppComponents/NewDawnView.swift"
  - "AppPackage/Sources/AppComponents/PreviewImageView.swift"
  - "AppPackage/Sources/AppComponents/RatingView.swift"
  - "AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/AppComponents/StateViews.swift"
  - "AppPackage/Sources/AppComponents/SubSection.swift"
  - "AppPackage/Sources/AppComponents/TagCloudView.swift"
  - "AppPackage/Sources/AppComponents/TagSuggestionView.swift"
  - "AppPackage/Sources/AppComponents/ToolbarItems.swift"
  - "AppPackage/Sources/AppComponents/UnhighlightedButtonStyle.swift"
  - "AppPackage/Sources/AppComponents/ViewModifiers.swift"
  - "AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift"
  - "AppPackage/Sources/AppFeature/View/TabBar/TabBarReducer.swift"
  - "AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift"
  - "AppPackage/Sources/AppModels/Download/DownloadFolderFilter.swift"
  - "AppPackage/Sources/BackgroundProcessingClient/ContinuedProcessingSession.swift"
  - "AppPackage/Sources/BackgroundProcessingClient/ContinuedTaskScheduling.swift"
  - "AppPackage/Sources/DateSeekFeature/DateSeekPickerView.swift"
  - "AppPackage/Sources/DownloadClient/DownloadClient+Networking.swift"
  - "AppPackage/Sources/DownloadsFeature/DownloadsView+Subviews.swift"
  - "AppPackage/Sources/DownloadsFeature/DownloadsView.swift"
  - "AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift"
  - "AppPackage/Sources/FavoritesFeature/FavoritesView.swift"
  - "AppPackage/Sources/FavoritesFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/FiltersFeature/FiltersView.swift"
  - "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift"
  - "AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift"
  - "AppPackage/Sources/GalleryFeature/Components/LinkedText.swift"
  - "AppPackage/Sources/GalleryFeature/Components/PostCommentView.swift"
  - "AppPackage/Sources/GalleryFeature/Components/TagDetailView.swift"
  - "AppPackage/Sources/GalleryFeature/FolderManager/FolderManagerView.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryComment+Accessibility.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryDestination.swift"
  - "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryView+CommentCells.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryView+Navigation.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift"
  - "AppPackage/Sources/GalleryFeature/GalleryView.swift"
  - "AppPackage/Sources/GalleryFeature/HeaderActionsLayout.swift"
  - "AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift"
  - "AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift"
  - "AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift"
  - "AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift"
  - "AppPackage/Sources/GalleryListComponents/GalleryList.swift"
  - "AppPackage/Sources/GalleryListComponents/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/HomeFeature/Frontpage/FrontpageView.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardCell.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardHeightLayout.swift"
  - "AppPackage/Sources/HomeFeature/GalleryCardLayout.swift"
  - "AppPackage/Sources/HomeFeature/GalleryRankingCell.swift"
  - "AppPackage/Sources/HomeFeature/History/HistoryView.swift"
  - "AppPackage/Sources/HomeFeature/HomeView+Sections.swift"
  - "AppPackage/Sources/HomeFeature/HomeView.swift"
  - "AppPackage/Sources/HomeFeature/Popular/PopularView.swift"
  - "AppPackage/Sources/HomeFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/HomeFeature/Toplists/ToplistsReducer.swift"
  - "AppPackage/Sources/HomeFeature/Toplists/ToplistsView.swift"
  - "AppPackage/Sources/HomeFeature/Watched/WatchedReducer.swift"
  - "AppPackage/Sources/HomeFeature/Watched/WatchedView.swift"
  - "AppPackage/Sources/NetworkingFeature/Request+Account.swift"
  - "AppPackage/Sources/QuickSearchFeature/QuickSearchView.swift"
  - "AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift"
  - "AppPackage/Sources/ReadingFeature/ReadingView.swift"
  - "AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift"
  - "AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift"
  - "AppPackage/Sources/ReadingFeature/Support/AutoPlayHandler.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift"
  - "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift"
  - "AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift"
  - "AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/SearchFeature/GalleryHistoryCell.swift"
  - "AppPackage/Sources/SearchFeature/SearchRootView+Keywords.swift"
  - "AppPackage/Sources/SearchFeature/SearchRootView.swift"
  - "AppPackage/Sources/SearchFeature/SearchView.swift"
  - "AppPackage/Sources/SettingFeature/AccountSetting/AccountSettingView.swift"
  - "AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift"
  - "AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift"
  - "AppPackage/Sources/SettingFeature/Components/AboutView.swift"
  - "AppPackage/Sources/SettingFeature/Components/ChallengeWebView.swift"
  - "AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift"
  - "AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift"
  - "AppPackage/Sources/SettingFeature/Components/WebView.swift"
  - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections1.swift"
  - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections2.swift"
  - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView+Sections3.swift"
  - "AppPackage/Sources/SettingFeature/EhSetting/EhSettingView.swift"
  - "AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift"
  - "AppPackage/Sources/SettingFeature/Login/LoginView.swift"
  - "AppPackage/Sources/SettingFeature/Resources/Localizable.xcstrings"
  - "AppPackage/Sources/SettingFeature/SettingView.swift"
  - "AppPackage/Sources/SystemNotification/ToastMessageView.swift"
  - "AppPackage/Sources/SystemNotification/View+Toast.swift"
  - "AppPackage/Tests/AppFeatureTests/AnalyticsEmissionTests.swift"
  - "AppPackage/Tests/AppFeatureTests/TabBarSettingPresentationTests.swift"
  - "AppPackage/Tests/AppToolsTests/CategoryColorsetInvariantTests.swift"
  - "AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift"
  - "AppPackage/Tests/AppToolsTests/RepositoryWalk.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/ContinuedProcessingSessionSubmissionTests.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/ContinuedProcessingSessionTests.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/ContinuedSubmissionCoordinatorTests.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/DownloadContinuedSessionHeartbeatTests.swift"
  - "AppPackage/Tests/DownloadsFeatureTests/DownloadSourceInventoryTests.swift"
  - "AppPackage/Tests/FavoritesFeatureTests/LoginReturnObservationTests.swift"
  - "AppPackage/Tests/FavoritesFeatureTests/SortSelectionTests.swift"
  - "AppPackage/Tests/FeatureTests.xctestplan"
  - "AppPackage/Tests/GalleryFeatureTests/HeaderActionsLayoutTests.swift"
  - "AppPackage/Tests/HomeFeatureTests/GalleryCoverLayoutTests.swift"
  - "AppPackage/Tests/HomeFeatureTests/LoginReturnObservationTests.swift"
  - "AppPackage/Tests/NetworkingFeatureTests/AccountRequestBaselineTests.swift"
  - "AppPackage/Tests/NetworkingFeatureTests/LoginRejectionSurfacingTests.swift"
  - "AppPackage/Tests/ReadingFeatureTests/AutoPlayHandlerTests.swift"
  - "AppPackage/Tests/SettingFeatureTests/SettingReducerNavigationTests.swift"
  - "EhPanda.xcodeproj/project.pbxproj"
  - "EhPandaUITests/AccessibilityAuditUITests.swift"
  - "EhPandaUITests/DeepLinkSchemeUITests.swift"
  - "EhPandaUITests/GalleryNavigationTitleUITests.swift"
  - "EhPandaUITests/ReaderPageSyncUITests.swift"
  - "EhPandaUITests/ShareSheetUITests.swift"
  - "EhPandaUITests/Support/AccessibilityAuditReport.swift"
  - "EhPandaUITests/Support/DeepLinkLauncher.swift"
  - "EhPandaUITests/Support/ReaderPageProbe.swift"
  - "README.md"
  - "READMEs/README.chs.md"
  - "READMEs/README.cht.md"
  - "READMEs/README.de.md"
  - "READMEs/README.jpn.md"
  - "READMEs/README.ko.md"
  - "UITests.xctestplan"
covered_digest: "v4:sha256:dc2efb9809283041af9d1365df784f99c3eff1b36705199603b8ec72e95f2382"
re_verification:
  previous_status: passed
  previous_score: 26/26
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 16: Dynamic Type & Accessibility Verification Report

**Phase Goal:** Every screen reads and operates across the full Dynamic Type range and under VoiceOver, Voice Control, Reduce Motion and Increase Contrast, within the owner-approved best-effort contract.
**Verified:** 2026-12-08 (re-verification of the 2026-09-23 report)
**Status:** passed
**Re-verification:** Yes. The previous report passed 26/26 with 8 owner overrides, kept unchanged above. `verification.status` read it as stale because 154 covered files changed after it, mostly through Phases 17 to 20, quick tasks and the 2026-12-07 rename of `DetailFeature` to `GalleryFeature` (69fcc8600). The covered-file list was carried over with renamed paths mapped; files deleted since (`MasonryLayout.swift`, `IOS27MigrationUITests.swift`, `deploy-pre-release.yml`, `GalleryDetail+Accessibility.swift`, `GalleryInfosView.swift` and their tests) were dropped. Checked against develop `d29ccc437` (code identical to `3db67e285`).

## What was re-checked on the current tree

| Truth | Check run in this pass | Result |
| --- | --- | --- |
| 2, 6 | Production scan for `minimumScaleFactor`, `GeometryReader`, `.system(size: <literal>` | 0, 0, 0 |
| 2 | Source `.dynamicTypeSize(` uses | exactly one: `ReadingFeature/Support/ControlPanel.swift:118`, `large...xxLarge` (the approved reader range) |
| 6, 13 | `.swiftlint.yml` rules `no_dynamic_type_size_modifier`, `no_fixed_system_font_size`, `no_geometry_reader`, `no_minimum_scale_factor`, `reading_controls_dynamic_type_range` | all `severity: error`; the SwiftLint build-tool plugin ran on every module in the local Release and Debug simulator builds of this pass, both `** BUILD SUCCEEDED **` |
| 16 | `accessibility.*` keys in every `AppPackage/Sources` catalog | 50 keys, all filled for de, en, ja, ko, zh-Hans, zh-Hant |
| 20 | `ViewModifiers.swift` hidden-descendant modifier | `.accessibilityHidden(true, isEnabled: ...)` at lines 89 and 113 |
| 9, 21 | Motion and autoplay suites | `ReduceMotionGatingSourceTests`, `WaveFormReduceMotionTests`, `AutoPlayHandlerTests` passed in Test run 48033268618 (develop `3db67e285`) |
| 7, 17, 19 | Accessibility unit suites | `AccessibilityRuntimeTests`, `CommentAccessibilityActionsTests`, `DownloadBadgeAccessibilityTests`, `GalleryOverlayAccessibilityTests`, `ReaderPagesAccessibilityTests` passed in run 48033268618 |
| 22 | Stable accessibility audits | `AccessibilityAuditUITests` passed on iPhone and iPad in UI test run 47952060622 (develop `237b57267`; the 25 app files changed between it and `3db67e285` touch analytics, networking, Live Text and Laboratory only); 0 test failures on either device |

Truths 1, 3, 4, 5, 8, 10, 11, 12, 14, 15, 18, 23, 25 and 26 rest on owner-signed records (the round-1 matrix, D-13, D-25, the contrast reversal `6c3dff853f`) that later commits did not alter. Truth 24's archived gate trees are superseded as current evidence by the two hosted runs above.

**Score:** 26/26 truths verified (8 by owner override, unchanged).

### Anti-Patterns Found

None new.

### Human Verification Required

None new. The Phase 05 freeform-window checks reopened in 05-VERIFICATION.md overlap this phase's reader toolbar and Home card work; they are tracked there.

### Gaps Summary

No gaps.

---

_Verified: 2026-12-08_
_Verifier: gsd-verifier role, run inline by the orchestrator (no separate agent was dispatched)_
