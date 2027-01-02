/// The accessibility identifiers that the app's views carry and the UI tests find them by.
///
/// Both sides read them from here, so the app and `EhPandaUITests` cannot drift apart: renaming one is a single edit
/// that both compile against, and a misspelling fails the build instead of a test run. That is why this is a module
/// of its own with no dependencies: the UI-test target links it without linking any of the app's code.
///
/// An identifier is locale-independent and never changes what VoiceOver reads; it exists only to be found. One that
/// names an element per item is a function of the item's ID; its `…Prefix` is there for a test that finds every such
/// element at once.
public enum AccessibilityIdentifiers {
    public static let feedbackForm = "feedback_form"
    public static let feedbackNote = "feedback_note"
    public static let feedbackSend = "feedback_send"
    public static let feedbackFailure = "feedback_failure"
    public static let aboutFeedbackRow = "about_feedback_row"

    public static func feedbackTopic(_ topic: String) -> String {
        "feedback_topic_" + topic
    }

    // MARK: Gallery detail and comments

    /// The gallery detail page's scroll view.
    public static let galleryView = "gallery_view"
    /// The comments page's list.
    public static let commentsView = "comments_view"

    /// The comments page row of the comment with the site's comment ID `id`.
    public static func commentCell(id: String) -> String {
        "comment_cell_" + id
    }

    public static let commentCardPrefix = "comment_card_"
    /// The detail page's card of the comment with the site's comment ID `id`.
    public static func commentCard(id: String) -> String {
        commentCardPrefix + id
    }

    /// The collapsed row that stands in for a blocked member's comment on the comments page.
    public static func blockedComment(id: String) -> String {
        "blocked_comment_" + id
    }

    /// The collapsed card that stands in for a blocked member's comment on the detail page.
    public static func blockedCommentCard(id: String) -> String {
        "blocked_comment_card_" + id
    }

    // MARK: Report form

    /// The Report form's list.
    public static let reportForm = "report_form"
    /// The spinner shown while the site's report form loads.
    public static let reportLoading = "report_loading"
    /// The notice shown when the site offers no report form.
    public static let reportUnavailable = "report_unavailable"
    /// The warning the illegal-content reason shows.
    public static let reportIllegalWarning = "report_illegal_warning"
    /// The contact email field.
    public static let reportEmail = "report_email"
    /// The note under the email field when the address is not valid.
    public static let reportEmailInvalid = "report_email_invalid"
    /// The details field.
    public static let reportDetails = "report_details"
    /// The confirmation shown once the site took the report.
    public static let reportSent = "report_sent"
    /// The form's Send or Done button.
    public static let reportPrimaryButton = "report_primary_button"

    /// The row of the report reason the site names `type`, such as `child` or `other`.
    public static func reportReason(type: String) -> String {
        "report_reason_" + type
    }

    // MARK: Reader

    /// The reader's root view.
    public static let readingView = "reading_view"
    /// The reader's pages, as the one adjustable element VoiceOver turns them with.
    public static let readingPages = "reading_pages"
    /// The reader toolbar's page number, which tells the page shown.
    public static let readingPageIndicator = "reading_page_indicator"
    /// The reader's lower control panel.
    public static let readingLowerPanel = "reading_lower_panel"
    /// The row that holds the page slider.
    public static let readingSliderRow = "reading_slider_row"
    /// The page previews shown above the slider while it is dragged.
    public static let readingSliderPreview = "reading_slider_preview"
    /// The reader's control that moves the reader's controls to the other side.
    public static let readingMoveControls = "reading_move_controls"
    /// The reader's image-limit recovery view.
    public static let readerImageLimitView = "reader_image_limit_view"
    /// The Reset / 24-Hour Unlock trigger button inside the reader's image-limit recovery view.
    public static let readerImageLimitPurchaseButton = "reader_image_limit_purchase_button"
    /// The Reload button inside the reader's image-limit recovery view.
    public static let readerImageLimitReloadButton = "reader_image_limit_reload_button"

    // MARK: Home

    /// Home's sections when Home fills the screen.
    public static let homeSections = "home_sections"
    /// Home's left pane when Home is split in two.
    public static let homeLeftPane = "home_left_pane"
    /// Home's right pane when Home is split in two.
    public static let homeRightPane = "home_right_pane"
    /// The Popular carousel.
    public static let homeCarousel = "home_carousel"

    public static let homeSlideshowCoverPrefix = "home_slideshow_cover_"
    /// The cover of the gallery `id` in the Popular carousel.
    public static func homeSlideshowCover(id: String) -> String {
        homeSlideshowCoverPrefix + id
    }

    public static let homeSlideshowTitlePrefix = "home_slideshow_title_"
    /// The title of the gallery `id` in the Popular carousel.
    public static func homeSlideshowTitle(id: String) -> String {
        homeSlideshowTitlePrefix + id
    }

    public static let homeFrontPageTitlePrefix = "home_front_page_title_"
    /// The title of the gallery `id` in Home's Front Page section.
    public static func homeFrontPageTitle(id: String) -> String {
        homeFrontPageTitlePrefix + id
    }

    public static let homeRankingCoverPrefix = "home_ranking_cover_"
    /// The cover of the gallery `id` in Home's Toplists section.
    public static func homeRankingCover(id: String) -> String {
        homeRankingCoverPrefix + id
    }

    public static let homeRankingTitlePrefix = "home_ranking_title_"
    /// The title of the gallery `id` in Home's Toplists section.
    public static func homeRankingTitle(id: String) -> String {
        homeRankingTitlePrefix + id
    }

    // MARK: Gallery lists

    /// The layout picker of the list `scope` names, such as `favorites`, `downloads` or `frontpage`.
    public static func galleryLayout(scope: String) -> String {
        "gallery-layout-" + scope
    }

    public static let galleryListItemPrefix = "gallery-list-item-"
    /// The row of the gallery `id` in a list.
    public static func galleryListItem(id: String) -> String {
        galleryListItemPrefix + id
    }

    public static let galleryGridCoverPrefix = "gallery-grid-cover-"
    /// The cover of the gallery `id` in a grid.
    public static func galleryGridCover(id: String) -> String {
        galleryGridCoverPrefix + id
    }

    /// The title of the gallery `id` in a grid.
    public static func galleryGridTitle(id: String) -> String {
        "gallery-grid-title-" + id
    }

    public static let galleryGridRatingPrefix = "gallery-grid-rating-"
    /// The rating of the gallery `id` in a grid.
    public static func galleryGridRating(id: String) -> String {
        galleryGridRatingPrefix + id
    }

    // MARK: Gallery selection

    /// `Select` in a list page's overflow menu.
    public static let gallerySelectionStart = "gallery-selection-start"
    /// The confirm button that leaves select mode.
    public static let gallerySelectionConfirm = "gallery-selection-confirm"
    /// `Select All`, or `Deselect All`, at the leading edge of the bar in select mode.
    public static let gallerySelectionSelectAll = "gallery-selection-select-all"
    /// The one-tap layout switch of the bar in select mode.
    public static let gallerySelectionLayoutSwitch = "gallery-selection-layout-switch"
    /// The actions of the row at the bottom in select mode: Move and Remove on Favorites, Pause, Resume and Delete on
    /// Downloads.
    public static let gallerySelectionMove = "gallery-selection-move"
    public static let gallerySelectionRemove = "gallery-selection-remove"
    public static let gallerySelectionPause = "gallery-selection-pause"
    public static let gallerySelectionResume = "gallery-selection-resume"
    public static let gallerySelectionDelete = "gallery-selection-delete"
    /// The mark on a cover. It is hidden from accessibility, so only the view tree carries it.
    public static let gallerySelectionBadge = "gallery-selection-badge"

    // MARK: Library

    /// The Library title menu that switches between Favorites and Downloads.
    public static let libraryTitleMenu = "library-title-menu"
    /// The sidebar's list of download folders and Favorites categories.
    public static let libraryCategories = "library-categories"

    public static let libraryFavoritesPrefix = "library-favorites-"
    /// The sidebar row of the Favorites category `index`, where `-1` is all of them.
    public static func libraryFavorites(index: Int) -> String {
        libraryFavoritesPrefix + String(index)
    }

    /// The sidebar row of the download folder named `folder`.
    public static func libraryDownloads(folder: String) -> String {
        "library-downloads-" + folder
    }

    /// The Favorites gallery list.
    public static let favoritesGalleryList = "favorites-gallery-list"
    /// The Downloads gallery list.
    public static let downloadsGalleryList = "downloads-gallery-list"

    /// The Downloads card of the gallery `gid`.
    public static func downloadGallery(gid: String) -> String {
        "download-gallery-" + gid
    }

    // MARK: Search

    /// The button that clears every recent keyword.
    public static let searchRemoveAllKeywords = "search-remove-all-keywords"
    /// The button that clears every recently searched gallery.
    public static let searchRemoveAllGalleries = "search-remove-all-galleries"

    // MARK: Image Search

    /// The Search toolbar/overflow action that opens Image Search.
    public static let searchImageSearchButton = "search_image_search_button"
    /// The Image Search sheet/popover container.
    public static let imageSearchSheet = "image_search_sheet"
    /// The button that opens the photo picker when no photo is chosen.
    public static let imageSearchChoosePhotoButton = "image_search_choose_photo_button"
    /// The button that opens the photo picker to replace the chosen photo.
    public static let imageSearchChangePhotoButton = "image_search_change_photo_button"
    /// The selected photo thumbnail preview.
    public static let imageSearchPreviewImage = "image_search_preview_image"
    /// The Match Similar Images toggle.
    public static let imageSearchSimilarityToggle = "image_search_similarity_toggle"
    /// The Search Covers Only toggle.
    public static let imageSearchCoversOnlyToggle = "image_search_covers_only_toggle"
    /// The primary Search button that starts uploading.
    public static let imageSearchStartButton = "image_search_start_button"
    /// The Cancel button shown while uploading.
    public static let imageSearchCancelUploadButton = "image_search_cancel_upload_button"
    /// The inline error banner in the Image Search sheet.
    public static let imageSearchErrorBanner = "image_search_error_banner"
    /// The inline recovery button that re-enables Match Similar Images after an exact-file refusal.
    public static let imageSearchEnableSimilarityButton = "image_search_enable_similarity_button"
    /// The neutral results navigation header for Image Search results.
    public static let imageSearchResultsHeader = "image_search_results_header"
    /// The results toolbar/overflow action to edit or run another image search.
    public static let imageSearchEditButton = "image_search_edit_button"
    /// The dedicated empty state view when an image search returns no matching galleries.
    public static let imageSearchNoHitsView = "image_search_no_hits_view"

    // MARK: First launch

    /// The declared age range restricted screen.
    public static let ageRestrictedView = "age_restricted_view"
    /// The declared age range restricted screen's title.
    public static let ageRestrictedTitle = "age_restricted_title"
    /// The declared age range restricted screen's body.
    public static let ageRestrictedBody = "age_restricted_body"
    /// The declared age range restricted screen's footnote.
    public static let ageRestrictedFootnote = "age_restricted_footnote"

    /// The age wall page.
    public static let firstLaunchAgeWall = "first_launch_age_wall"
    /// The age wall's title.
    public static let firstLaunchAgeWallTitle = "first_launch_age_wall_title"
    /// The age wall's declaration the user confirms.
    public static let firstLaunchDeclaration = "first_launch_declaration"
    /// The analytics choice page.
    public static let firstLaunchAnalyticsChoice = "first_launch_analytics_choice"
    /// The analytics choice page's title.
    public static let firstLaunchAnalyticsTitle = "first_launch_analytics_title"
    /// The analytics choice page's introduction.
    public static let firstLaunchAnalyticsIntro = "first_launch_analytics_intro"
    /// The analytics choice page's privacy policy link.
    public static let firstLaunchPrivacyLink = "first_launch_privacy_link"
    /// Either page's Continue button.
    public static let firstLaunchContinue = "first_launch_continue"

    /// The analytics choice page's option for the level `level` names, such as `minimal`, `basic` or `full`.
    public static func firstLaunchLevel(_ level: String) -> String {
        "first_launch_level_" + level
    }

    // MARK: Settings

    /// The analytics level picker.
    public static let settingAnalyticsLevel = "setting_analytics_level"
    /// The privacy policy row.
    public static let settingPrivacyPolicy = "setting_privacy_policy"
    /// The Blocked Users row.
    public static let settingBlockedUsers = "setting_blocked_users"
    public static let settingFilterRules = "setting_filter_rules"
    /// The Account Image Limit section and its controls.
    public static let imageLimitSection = "image_limit_section"
    public static let imageLimitUsageRow = "image_limit_usage_row"
    public static let imageLimitGalleryPointsRow = "image_limit_gallery_points_row"
    public static let imageLimitCreditsRow = "image_limit_credits_row"
    public static let imageLimitPurchaseButton = "image_limit_purchase_button"
    public static let imageLimitRetryButton = "image_limit_retry_button"
    public static let imageLimitInsufficientFundsReason = "image_limit_insufficient_funds_reason"
    /// The macOS automatic updates toggle.
    public static let settingAutomaticUpdates = "setting_automatic_updates"

    // MARK: Shared surfaces

    /// The toast that reports a result, such as an unsupported link.
    public static let toastMessage = "toast_message"
    /// The full-page error view.
    public static let errorInfoView = "error_info_view"
    /// The web view that opens a site page in the signed-in session, such as the site's own report page.
    public static let sessionWebView = "session_web_view"
    #if DEBUG
    /// The capture builds' diagnostics element, whose value is the capture record as JSON.
    ///
    /// DEBUG only, like the element and the capture code that read it: this module ships in Release, and a capture
    /// identifier in a Release binary is a finding of the Release isolation scan (`Scripts/visual/verify-release.py`).
    public static let captureDiagnostics = "capture_diagnostics"
    #endif
}
