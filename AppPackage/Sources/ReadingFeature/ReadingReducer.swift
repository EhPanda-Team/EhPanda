public import AnalyticsClient
public import AppComponents
import AppLaunchAutomationClient
public import AppModels
public import AppTools
import ClipboardClient
public import ComposableArchitecture
import CookieClient
import DownloadClient
import HapticsClient
public import ImageClient
public import ImageLimitFeature
public import LiveTextTranslation
public import NetworkingFeature
public import ReadingSettingFeature
public import Sharing
public import SwiftUI
public import VolumeButtonClient

@Reducer
public struct ReadingReducer: Sendable {
    @Reducer
    public enum Destination {
        @ReducerCaseIgnored
        case share(IdentifiableBox<ShareItem>)
        @ReducerCaseIgnored
        case errorInfo(ErrorInfo)
        case readingSetting(ReadingSettingReducer)
    }

    public enum ShareItem: Equatable, Sendable {
        var associatedValue: Any {
            switch self {
            case .data(let data):
                return data
            case .image(let image):
                return image.native
            }
        }
        case data(Data)
        case image(PlatformImage)
    }

    public enum ImageAction: Equatable, Sendable {
        case copy
        case save(page: Int)
        case share
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var toast: AppAlertState<Never>?
        @Presents public var destination: Destination.State?
        public var contentSource: ReadingContentSource = .remote
        public var gallery: Gallery
        public var language: Language?

        // Orientation changes update direction and dual-page mode together. The controls and setting
        // editor share this same storage; model invariants apply to every write path.
        @Shared(.setting) public var setting: Setting
        public var layoutIsLandscape: Bool?
        public var supportsAutomaticLayout = false

        /// The reader's page and the one turn under way (D-18, DD-11). The title, the slider outside a drag, the saved
        /// progress and the pager's position all derive from it; no other copy of the page is stored.
        var position = ReaderPosition(page: 1)
        /// The slider's value while the reader drags it, shown by the title and the slider until the drag ends and
        /// turns to it (DD-01). `nil` outside a drag.
        var sliderScrub: Float?
        public var forceRefreshID: UUID = .init()

        // Transient per-session analytics tracking, reset with the reducer state on every present.
        // A *set* of visited pages rather than a counter: scrubbing the slider back and forth
        // revisits pages, and a counter would report fidgeting as reading. Neither property is
        // persisted, so no stored model or schema version is affected.
        public var visitedPages = Set<Int>()
        // Noun form, not `...At` — the repository's `date_property_at_suffix` rule is error severity.
        public var sessionStartDate: Date?
        /// The error kinds already sent in this presentation. One network or host failure can fail every page of a
        /// gallery, and the owner chose one signal per kind per reading session (2026-11-21).
        public var surfacedErrorKinds = Set<AppErrorKind>()

        public var webImageLoadSuccessIndices = Set<Int>()
        public var imageURLLoadingStates = [Int: LoadingState]()
        public var previewLoadingStates = [Int: LoadingState]()
        public var previewConfig: PreviewConfig = .normal(rows: 4)
        public var imageLimit = ImageLimitReducer.State()
        public var pendingLimitReloadPages = Set<Int>()
        public var pageReloadTokens = [Int: Int]()
        public var autoPlayInterruptCount = 0

        public var previewURLs = [Int: URL]()
        /// The single source of truth for downloaded page files. It is not copied into the
        /// other URL maps; both offline reads and the opportunistic "use the downloaded file
        /// if present" check in remote mode resolve a page through this map alone.
        public var localPageURLs = [Int: URL]()
        public var localPageRequestID = UUID()

        public var thumbnailURLs = [Int: URL]()
        public var imageURLs = [Int: URL]()
        public var originalImageURLs = [Int: URL]()
        /// Every page's size the reader has learned this session. Nothing clears it: reloading a page loads the same
        /// image, so the size the page had still sizes it while it reloads.
        var pageSizes = [Int: KnownPageSize]()
        /// The open gallery's webtoon verdict (D-07): seeded from the browsing history, decided from the known page
        /// sizes while the user reads webtoons vertically (`webtoonReducer`), and `nil` until then. `true` is final;
        /// `false` can still turn `true` as more pages become known (P-3 of quick 261126-trf).
        var isWebtoon: Bool?

        public var mpvKey: String?
        public var mpvImageKeys = [Int: String]()
        public var mpvSkipServerIdentifiers = [Int: String]()

        public var showsPanel = false
        public var showsSliderPreview = false
        public var suppressesNextDismissHaptic = false
        /// Set when opening from a specific preview/thumbnail page so an already-open macOS reader
        /// window can jump to that page instead of keeping its previous position.
        public var explicitStartPage: Int?
        var isReaderPresented = false
        var isSceneActive = true
        var manualTurnCount = 0

        public var hasActiveModalOrDialog: Bool {
            destination != nil || imageLimit.isConfirmationPresented
        }

        var shouldObserveVolumeButtons: Bool {
            isReaderPresented
                && setting.turnsPagesWithVolumeButtons
                && isSceneActive
                && !hasActiveModalOrDialog
                && sliderScrub == nil
        }

        // `gallery` is required (no `.empty` default) so every pushing context is forced to seed it:
        // a blank gallery has a `nil` galleryURL and a random-UUID gid, which bricks remote reading
        // and writes junk history entries. `previewConfig`/`language` are threaded from the detail
        // context so page math and Live Text language stay correct for remote sessions; offline
        // sources overwrite both from the manifest on appear (see `applyLocalSource`).
        public init(
            gallery: Gallery,
            contentSource: ReadingContentSource = .remote,
            previewConfig: PreviewConfig = .normal(rows: 4),
            language: Language? = nil
        ) {
            self.gallery = gallery
            self.contentSource = contentSource
            self.previewConfig = previewConfig
            self.language = language
            // Offline sources overwrite the gallery/language/page source from the manifest, so resolve
            // them before keying the resume lookup on the final gallery id.
            if case .local(let download, let manifest) = contentSource {
                ReadingReducer().applyLocalSource(state: &self, download: download, manifest: manifest)
            }
            // Seed the resume page and the webtoon verdict synchronously from the persisted browsing history, so the
            // pager is built at the right page and in the right direction from the start (no post-render jump or
            // switch), and a flush before the first page turn rewrites that position. No history opens on the first
            // page, in the user's own direction.
            @Shared(.galleryHistory) var galleryHistory
            position = ReaderPosition(page: galleryHistory.readingProgress(gid: self.gallery.id))
            isWebtoon = galleryHistory.isWebtoon(gid: self.gallery.id)
        }

        /// Whether the currently displayed page has a loaded image available to save.
        public var canSaveCurrentPage: Bool {
            webImageLoadSuccessIndices.contains(position.displayedPage)
                && displayImageURLs[position.displayedPage] != nil
        }

        /// Whether the currently displayed page has an image URL fetch in flight.
        public var isCurrentPageLoading: Bool {
            imageURLLoadingStates[position.displayedPage] == .loading
        }

        /// Builds the default `<gid>-<zero-padded-page>` base filename for saving a reader page.
        public static func suggestedPageFileName(gid: String, page: Int, pageCount: Int) -> String {
            let clampedPage = max(page, 0)
            let width = max(3, String(max(pageCount, clampedPage)).count)
            let rawPage = String(clampedPage)
            let paddedPage = rawPage.count < width
                ? String(repeating: "0", count: width - rawPage.count) + rawPage
                : rawPage
            let sanitizedGID = gid.trimmingCharacters(in: .whitespacesAndNewlines)
            let prefix = sanitizedGID.isEmpty ? "image" : sanitizedGID
            return "\(prefix)-\(paddedPage)"
        }

        /// The committed page, which is what the reader saves as its progress. Setting it commits a page without
        /// moving the pager, as the resume page and the saved progress do.
        public var readingProgress: Int {
            get { position.page }
            set { position.commit(page: newValue) }
        }

        /// The slider's value: the drag's while the reader drags it (DD-01), the page the reader names otherwise. A
        /// value set outside a drag, such as an accessibility adjustment, turns to it at once.
        public var sliderValue: Float {
            get { sliderScrub ?? Float(position.displayedPage) }
            set { sliderScrub = newValue }
        }

        /// The page a turn to `page` lands on in the layout last measured: the page that names the position it lies
        /// in, which is what the pager reports once it shows that position.
        func landingPage(of page: Int) -> Int {
            PageHandler().landingPage(
                of: page, pageCount: gallery.pageCount, setting: readingSetting,
                isLandscape: layoutIsLandscape ?? false
            )
        }

        /// Whether the open gallery is read vertically whatever the user's direction (D-02): the user reads webtoons
        /// vertically and the gallery is one.
        var forcesVerticalReading: Bool {
            setting.forcesVerticalReading(galleryIsWebtoon: isWebtoon == true)
        }

        /// The setting the reader lays its pages out and turns them with: the user's own, read vertically while
        /// `forcesVerticalReading` (D-02). Every read of the direction in the reader goes through it, so a webtoon
        /// never half-switches: the pager or the strip, the spreads, the page maps, tap-to-turn, auto-play, the slider
        /// and VoiceOver's stepping all follow it. Writes still go to `setting`, whose direction this never changes.
        var readingSetting: Setting {
            guard forcesVerticalReading else { return setting }
            var readingSetting = setting
            readingSetting.readingDirection = .vertical
            return readingSetting
        }

        /// Builds the pages anew, which starts a new pager generation placed on the page the reader names.
        mutating func refreshPages() {
            forceRefreshID = .init()
            _ = position.pagerRebuilt()
        }

        var isOffline: Bool { contentSource != .remote }

        // Display: a downloaded page's file stands in for its remote previews and images.
        var displayPreviewURLs: [Int: URL] {
            localPageURLs.merging(previewURLs, uniquingKeysWith: { local, _ in local })
        }
        var displayImageURLs: [Int: URL] {
            localPageURLs.merging(imageURLs, uniquingKeysWith: { local, _ in local })
        }
        var displayOriginalImageURLs: [Int: URL] {
            if contentSource == .remote {
                return originalImageURLs
            }
            return localPageURLs.merging(originalImageURLs, uniquingKeysWith: { local, _ in local })
        }

        // Update
        func update<T>(stored: inout [Int: T], new: [Int: T], replaceExisting: Bool = true) {
            guard !new.isEmpty else { return }
            stored = stored.merging(new, uniquingKeysWith: { stored, new in replaceExisting ? new : stored })
        }
        mutating func updatePreviewURLs(_ previewURLs: [Int: URL]) {
            update(stored: &self.previewURLs, new: previewURLs)
        }
        mutating func updateThumbnailURLs(_ thumbnailURLs: [Int: URL]) {
            update(stored: &self.thumbnailURLs, new: thumbnailURLs)
        }
        mutating func updateImageURLs(_ imageURLs: [Int: URL], originalImageURLs: [Int: URL]) {
            update(stored: &self.imageURLs, new: imageURLs)
            update(stored: &self.originalImageURLs, new: originalImageURLs)
            for (page, url) in imageURLs {
                if let pixelSize = PagePixelSize(fileIdentifierIn: url) {
                    recordSize(pixelSize, ofPage: page, from: .servedURL)
                }
            }
        }
        mutating func updateMPVImageList(_ imageList: MPVImageList) {
            mpvKey = imageList.key
            mpvImageKeys = imageList.imageKeys
            for (page, pixelSize) in imageList.originalSizes {
                recordSize(pixelSize, ofPage: page, from: .originalFile)
            }
        }

        // Image
        func containerDataSource(setting: Setting, isLandscape: Bool) -> [Int] {
            guard gallery.pageCount > 0 else { return [] }

            let defaultData = Array(1...gallery.pageCount)
            guard isLandscape && setting.enableDualPageMode
                    && setting.readingDirection != .vertical
            else { return defaultData }

            let data = setting.exceptCover
                ? [1] + Array(stride(from: 2, through: gallery.pageCount, by: 2))
                : Array(stride(from: 1, through: gallery.pageCount, by: 2))

            return data
        }
        func imageContainerConfigs(
            index: Int, setting: Setting, isLandscape: Bool
        ) -> ImageStackConfig {
            let direction = setting.readingDirection
            let isReversed = direction == .rightToLeft
            let isFirstSingle = setting.exceptCover
            let isFirstPageAndSingle = index == 1 && isFirstSingle
            let isDualPage = isLandscape && setting.enableDualPageMode && direction != .vertical
            let firstIndex = isDualPage && isReversed && !isFirstPageAndSingle ? index + 1 : index
            let secondIndex = firstIndex + (isReversed ? -1 : 1)
            let isValidFirstRange = firstIndex >= 1 && firstIndex <= gallery.pageCount
            let isValidSecondRange = isFirstSingle
                ? secondIndex >= 2 && secondIndex <= gallery.pageCount
                : secondIndex >= 1 && secondIndex <= gallery.pageCount
            return .init(
                firstIndex: firstIndex, secondIndex: secondIndex, isFirstAvailable: isValidFirstRange,
                isSecondAvailable: !isFirstPageAndSingle && isValidSecondRange && isDualPage
            )
        }

        /// The pages shown at `page` in page order: one, or two in a dual-page spread.
        func shownPages(at page: Int, isLandscape: Bool) -> [Int] {
            let setting = readingSetting
            let dataSource = containerDataSource(setting: setting, isLandscape: isLandscape)
            let pagerIndex = PageHandler().mapToPager(index: page, setting: setting, isLandscape: isLandscape)
            guard dataSource.indices.contains(pagerIndex) else { return [] }
            let config = imageContainerConfigs(
                index: dataSource[pagerIndex],
                setting: setting,
                isLandscape: isLandscape
            )
            return [
                config.isFirstAvailable ? config.firstIndex : nil,
                config.isSecondAvailable ? config.secondIndex : nil
            ]
            .compactMap(\.self)
            .sorted()
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case toast(PresentationAction<Never>)
        case destination(PresentationAction<Destination.Action>)
        case presentShare(IdentifiableBox<ShareItem>)
        case presentErrorInfo(ErrorInfo)
        case presentReadingSetting
        case layoutChanged(isLandscape: Bool, supportsAutomaticLayout: Bool)
        case readingOrientationPreferencesChanged
        /// The user turned "always read webtoons vertically" on or off. The reading settings write it straight to the
        /// shared setting, so the view reports it, and the reader decides on the open gallery at once if it can
        /// (`webtoonReducer`, D-06).
        case webtoonReadingPreferenceChanged

        case toggleShowsPanel
        case willDismissBySwipeClose
        case onPerformDismiss
        case onPresented
        case onScenePhaseChanged(Bool)
        case onVolumeButtonPressed(VolumeButtonEvent)
        case refreshVolumeButtonObservation

        case onWebImageRetry(Int)
        case onWebImageSucceeded(Int, pixelSize: PagePixelSize)
        case onWebImageFailed(Int, AppError)
        case imageLimit(ImageLimitReducer.Action)
        case imageLimitPurchaseTapped(page: Int, visiblePages: [Int])
        case reloadLimitBlockedPage(Int)
        case reloadAllWebImages
        case retryAllFailedWebImages

        case copyImage(URL)
        case copyLiveText(String)
        case saveImage(page: Int, url: URL)
        case saveImageDone(ImageSaveResult)
        case saveCurrentPage
        case reloadCurrentPage
        case shareImage(URL)
        case fetchImage(action: ImageAction, url: URL)
        case fetchImageDone(action: ImageAction, result: Result<ImageClient.ImageAsset, any Error>)

        case syncReadingProgress(Int)
        case flushReadingProgress

        /// Turns to a reading page: the slider, tap-to-turn, auto-play and the accessibility page actions.
        case turn(toPage: Int)
        /// The pager of `generation` changed how it moves.
        case pagerPhaseChanged(PagerMotion, generation: Int)
        /// The pager of `generation`, at rest, shows the page `shown`, or no single page.
        case pagerSettled(shown: Int?, generation: Int)
        /// The view built a new pager, for a change of direction or of the positions it lays out.
        case pagerRebuilt

        case observeDownloads(String)
        case observeDownloadsDone([DownloadedGallery])
        case loadLocalPageURLs(String)
        case loadLocalPageURLsDone(requestID: UUID, urls: [Int: URL])

        case fetchPreviewURLs(Int)
        case fetchPreviewURLsDone(index: Int, result: Result<[Int: URL], AppError>)

        case fetchImageURLs(Int)
        case refetchImageURLs(Int)
        case prefetchImages(fromIndex: Int, prefetchLimit: Int)

        case fetchThumbnailURLs(Int)
        case fetchThumbnailURLsDone(index: Int, result: Result<[Int: URL], AppError>)
        case fetchNormalImageURLs(index: Int, thumbnailURLs: [Int: URL])
        case fetchNormalImageURLsDone(
            index: Int, result: Result<(imageURLs: [Int: URL], originalImageURLs: [Int: URL]), AppError>
        )
        case refetchNormalImageURLs(Int)
        case refetchNormalImageURLsDone(
            index: Int, host: GalleryHost, result: Result<(imageURLs: [Int: URL], response: HTTPURLResponse?), AppError>
        )

        case fetchMPVKeys(index: Int, url: URL)
        case fetchMPVKeysDone(index: Int, result: Result<MPVImageList, AppError>)
        case fetchMPVImageURL(index: Int, isRefresh: Bool)
        case fetchMPVImageURLDone(index: Int, result: Result<GalleryMPVImageURLResponse, AppError>)
        case captureCachedPage(Int)

        case liveTextTranslationFailed(LiveTextTranslationFailure)
    }

    @Dependency(\.analyticsClient) var analyticsClient
    @Dependency(\.appLaunchAutomationClient) var appLaunchAutomationClient
    @Dependency(\.clipboardClient) var clipboardClient
    @Dependency(\.downloadClient) var downloadClient
    @Dependency(\.hapticsClient) var hapticsClient
    @Dependency(\.cookieClient) var cookieClient
    @Dependency(\.imageClient) var imageClient
    @Dependency(\.volumeButtonClient) var volumeButtonClient
    @Dependency(\.date) var date
    @Dependency(\.continuousClock) var clock

    public init() {}

    public var body: some Reducer<State, Action> { makeBody() }
}

extension ReadingReducer.Destination.State: Equatable, Sendable {}
extension ReadingReducer.Destination.Action: Equatable, Sendable {}
