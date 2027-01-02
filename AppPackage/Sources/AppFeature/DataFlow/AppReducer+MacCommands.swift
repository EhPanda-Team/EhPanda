import AppComponents
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesClient
import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import HomeFeature
import NetworkingFeature
import ReadingFeature
import SearchFeature
import SettingFeature

private enum ActiveMacDestination {
    case homeRoot
    case searchRoot
    case frontPage(FrontPageReducer.State)
    case popular(PopularReducer.State)
    case watched(WatchedReducer.State)
    case toplists(ToplistsReducer.State)
    case history(HistoryReducer.State)
    case favorites(FavoritesReducer.State)
    case downloads(DownloadsReducer.State)
    case searchResults(SearchReducer.State)
    case gallery(GalleryReducer.State, embed: (GalleryReducer.Action) -> AppReducer.Action)
    case gallerySearch(GallerySearchReducer.State)
    case otherGallerySubscreen
}

extension AppReducer.State {
    var activeMacGalleryState: GalleryReducer.State? {
        guard isUnlocked,
              firstLaunch.step == .complete,
              activeInWindowReaderID == nil,
              case .gallery(let detail, _) = activeMacDestination
        else { return nil }
        return detail
    }

    var canSelectMacSidebarTab: Bool {
        isUnlocked
            && firstLaunch.step == .complete
            && activeInWindowReaderID == nil
            && !hasBlockingMacModal
    }

    var canFocusMainWindowFind: Bool {
        guard isUnlocked,
              firstLaunch.step == .complete,
              activeInWindowReaderID == nil,
              !hasBlockingMacModal
        else { return false }

        switch activeMacDestination {
        case .homeRoot, .gallery, .otherGallerySubscreen:
            return false
        case .searchResults(let state):
            return !state.source.is(\.image)
        case .searchRoot, .frontPage, .popular, .watched, .toplists,
             .history, .favorites, .downloads, .gallerySearch:
            return true
        }
    }

    var canOpenMacImageSearch: Bool {
        isUnlocked
            && firstLaunch.step == .complete
            && activeInWindowReaderID == nil
            && !hasBlockingMacModal
    }

    var canSelectAllMacDownloads: Bool {
        guard isUnlocked,
              firstLaunch.step == .complete,
              activeInWindowReaderID == nil,
              !hasBlockingMacModal,
              case .downloads(let state) = activeMacDestination
        else { return false }
        return !state.filteredDownloads.isEmpty
    }

    var selectedMacDownloadsURLs: [URL] {
        guard isUnlocked,
              firstLaunch.step == .complete,
              activeInWindowReaderID == nil,
              !hasBlockingMacModal,
              case .downloads(let state) = activeMacDestination
        else { return [] }
        return state.filteredDownloads
            .filter({ state.selection.selectedIDs.contains($0.gid) })
            .compactMap(\.gallery.galleryURL)
    }

    var canSelectAllMacGalleryGrid: Bool {
        guard isUnlocked,
              firstLaunch.step == .complete,
              activeInWindowReaderID == nil,
              !hasBlockingMacModal
        else { return false }

        switch activeMacDestination {
        case .downloads(let state):
            return !state.filteredDownloads.isEmpty
        case .frontPage(let state):
            return !state.galleries.isEmpty
        case .popular(let state):
            return !state.galleries.isEmpty
        case .watched(let state):
            return !state.galleries.isEmpty
        case .toplists(let state):
            return !(state.rawGalleries[state.type]?.isEmpty ?? true)
        case .history(let state):
            return !state.galleries.isEmpty
        case .favorites(let state):
            return !(state.rawGalleries[state.favoritesIndex]?.isEmpty ?? true)
        case .searchResults(let state):
            return !state.visibleGalleries.isEmpty
        case .gallerySearch(let state):
            return !state.visibleGalleries.isEmpty
        case .homeRoot, .searchRoot, .gallery, .otherGallerySubscreen:
            return false
        }
    }

    func canReloadMainWindow(isSignedIn: Bool) -> Bool {
        guard isUnlocked,
              firstLaunch.step == .complete,
              !hasBlockingMacModal
        else { return false }

        if let activeReaderID = activeInWindowReaderID {
            return macReaderSessions[id: activeReaderID]?.reader.isCurrentPageLoading == false
        }

        switch activeMacDestination {
        case .homeRoot:
            return homeState.popularLoadingState != .loading
                && homeState.frontPageLoadingState != .loading
        case .searchRoot, .history, .otherGallerySubscreen:
            return false
        case .frontPage(let state):
            return state.loadingState != .loading
        case .popular(let state):
            return state.loadingState != .loading
        case .watched(let state):
            return isSignedIn && state.loadingState != .loading
        case .toplists(let state):
            return state.loadingState != .loading && state.alert == nil
        case .favorites(let state):
            return isSignedIn && state.loadingState != .loading
        case .downloads(let state):
            return state.loadingState != .loading
        case .searchResults(let state):
            return state.loadingState != .loading
        case .gallery(let state, _):
            return state.loadingState != .loading
        case .gallerySearch(let state):
            return state.loadingState != .loading
        }
    }

    /// Favorites or Downloads, where Edit > Select All reaches the grid wherever the focus is.
    var isOnMacSelectionPage: Bool {
        if case .favorites = activeMacDestination { return true }
        if case .downloads = activeMacDestination { return true }
        return false
    }

    var hasBlockingMacModal: Bool {
        if presentationState.destination != nil || presentationState.gallery != nil {
            return true
        }
        switch activeMacDestination {
        case .homeRoot:
            return homeState.sheet != nil
        case .searchRoot:
            return searchRootState.destination != nil
        case .frontPage(let state):
            return state.destination != nil
        case .popular(let state):
            return state.destination != nil
        case .watched(let state):
            return state.destination != nil
        case .toplists(let state):
            return state.alert != nil
        case .history(let state):
            return state.confirmationDialog != nil
        case .favorites(let state):
            return state.destination != nil || state.favorites.removeConfirmation != nil
        case .downloads(let state):
            return state.destination != nil
                || state.confirmationDialog != nil
                || state.favorites.removeConfirmation != nil
        case .searchResults(let state):
            return state.destination != nil
        case .gallery(let state, _):
            return state.destination != nil || state.alert != nil
        case .gallerySearch(let state):
            return state.destination != nil
        case .otherGallerySubscreen:
            return false
        }
    }

    func canDownloadMacReaderGallery(gid: String) -> Bool {
        guard let session = macReaderSessions[id: gid],
              !gid.isEmpty,
              session.reader.destination == nil
        else { return false }
        let status = downloadsState.downloads.first(where: { $0.gid == gid })?.badge.status
        return status != .completed
    }

    func isMacReaderGalleryFavorited(gid: String) -> Bool {
        switch settingState.favoriteMarks[gid] {
        case .favorited:
            return true
        case .notFavorited:
            return false
        case .none:
            return macReaderSessions[id: gid]?.reader.gallery.isFavorite == true
        }
    }

    fileprivate var activeMacDestination: ActiveMacDestination {
        switch tabBarState.macSidebarItem {
        case .home:
            guard let id = homeState.path.ids.last, let top = homeState.path[id: id] else {
                return .homeRoot
            }
            return switch top {
            case .frontPage(let state):
                .frontPage(state)
            case .popular(let state):
                .popular(state)
            case .watched(let state):
                .watched(state)
            case .toplists(let state):
                .toplists(state)
            case .history(let state):
                .history(state)
            case .gallery(let galleryPath):
                resolveGalleryPath(
                    galleryPath,
                    embed: { .home(.path(.element(id: id, action: .gallery($0)))) }
                )
            }

        case .search:
            guard let id = searchRootState.path.ids.last, let top = searchRootState.path[id: id] else {
                return .searchRoot
            }
            return switch top {
            case .search(let state):
                .searchResults(state)
            case .gallery(let galleryPath):
                resolveGalleryPath(
                    galleryPath,
                    embed: { .searchRoot(.path(.element(id: id, action: .gallery($0)))) }
                )
            }

        case .frontPage:
            return resolveStackOrRoot(
                path: macBrowseState.frontPagePath,
                root: .frontPage(macBrowseState.frontPage),
                embed: { id, action in .macBrowse(.frontPagePath(.element(id: id, action: action))) }
            )

        case .popular:
            return resolveStackOrRoot(
                path: macBrowseState.popularPath,
                root: .popular(macBrowseState.popular),
                embed: { id, action in .macBrowse(.popularPath(.element(id: id, action: action))) }
            )

        case .watched:
            return resolveStackOrRoot(
                path: macBrowseState.watchedPath,
                root: .watched(macBrowseState.watched),
                embed: { id, action in .macBrowse(.watchedPath(.element(id: id, action: action))) }
            )

        case .toplists:
            return resolveStackOrRoot(
                path: macBrowseState.toplistsPath,
                root: .toplists(macBrowseState.toplists),
                embed: { id, action in .macBrowse(.toplistsPath(.element(id: id, action: action))) }
            )

        case .history:
            return resolveStackOrRoot(
                path: macBrowseState.historyPath,
                root: .history(macBrowseState.history),
                embed: { id, action in .macBrowse(.historyPath(.element(id: id, action: action))) }
            )

        case .favorites:
            return resolveStackOrRoot(
                path: favoritesState.path,
                root: .favorites(favoritesState),
                embed: { id, action in .favorites(.path(.element(id: id, action: action))) }
            )

        case .downloads:
            return resolveStackOrRoot(
                path: downloadsState.path,
                root: .downloads(downloadsState),
                embed: { id, action in .downloads(.path(.element(id: id, action: action))) }
            )
        }
    }

    private func resolveStackOrRoot(
        path: StackState<GalleryPath.State>,
        root: ActiveMacDestination,
        embed: @escaping (StackElementID, GalleryPath.Action) -> AppReducer.Action
    ) -> ActiveMacDestination {
        guard let id = path.ids.last, let top = path[id: id] else {
            return root
        }
        return resolveGalleryPath(top, embed: { embed(id, $0) })
    }

    private func resolveGalleryPath(
        _ galleryPath: GalleryPath.State,
        embed: @escaping (GalleryPath.Action) -> AppReducer.Action
    ) -> ActiveMacDestination {
        switch galleryPath {
        case .gallery(let state):
            .gallery(state, embed: { embed(.gallery($0)) })
        case .gallerySearch(let state):
            .gallerySearch(state)
        case .previews, .comments, .galleryInfo:
            .otherGallerySubscreen
        }
    }
}

extension AppReducer {
    func handleMacCommandSelectTab(_ item: MacSidebarItem, state: inout State) -> Effect<Action> {
        guard state.canSelectMacSidebarTab else { return .none }
        return .send(.tabBar(.setMacSidebarItem(item)))
    }

    func handleMacCommandTriggerFind(state: inout State) -> Effect<Action> {
        guard state.canFocusMainWindowFind else { return .none }
        state.macFindTriggerID += 1
        return .none
    }

    func handleMacCommandImageSearch(state: inout State) -> Effect<Action> {
        guard state.canOpenMacImageSearch else { return .none }
        let openAction: AppReducer.Action
        if let id = state.searchRootState.path.ids.last,
           case .search = state.searchRootState.path[id: id] {
            openAction = .searchRoot(.path(.element(id: id, action: .search(.imageSearchButtonTapped))))
        } else {
            openAction = .searchRoot(.imageSearchButtonTapped)
        }
        if state.tabBarState.macSidebarItem != .search {
            return .merge(
                .send(.tabBar(.setMacSidebarItem(.search))),
                .send(openAction)
            )
        }
        return .send(openAction)
    }

    func handleMacCommandSelectAllDownloads(state: inout State) -> Effect<Action> {
        guard state.canSelectAllMacDownloads else { return .none }
        return .send(.downloads(.selectAllVisible))
    }

    func handleMacCommandOpenGalleryFromClipboard(state: inout State) -> Effect<Action> {
        guard state.isUnlocked, state.firstLaunch.step == .complete else { return .none }
        #if os(macOS)
        state.pendingMacWindowRequest = .mainWindow
        #endif
        return .merge(
            closeActiveInWindowReaderEffect(state: &state),
            .send(.presentation(.openGalleryFromClipboard))
        )
    }

    func handleMacCommandReloadMainWindow(state: inout State) -> Effect<Action> {
        let isSignedIn = cookieClient.didLogin
        guard state.canReloadMainWindow(isSignedIn: isSignedIn) else { return .none }

        if let activeReaderID = state.activeInWindowReaderID {
            return .send(.macReaderSession(.element(id: activeReaderID, action: .reader(.reloadCurrentPage))))
        }

        if let galleryReloadAction = activeMacGalleryReloadAction(state: state) {
            return .send(galleryReloadAction)
        }

        return switch state.tabBarState.macSidebarItem {
        case .home:
            homeColumnReloadEffect(state: state, isSignedIn: isSignedIn)
        case .search:
            searchColumnReloadEffect(state: state)
        case .frontPage:
            .send(.macBrowse(.frontPage(.fetchGalleries)))
        case .popular:
            .send(.macBrowse(.popular(.fetchGalleries)))
        case .watched:
            isSignedIn ? .send(.macBrowse(.watched(.fetchGalleries()))) : .none
        case .toplists:
            .send(.macBrowse(.toplists(.fetchGalleries())))
        case .history:
            .none
        case .favorites:
            isSignedIn ? .send(.favorites(.fetchGalleries())) : .none
        case .downloads:
            .send(.downloads(.refreshDownloads))
        }
    }

    func handleMacCommandGalleryRead(state: inout State) -> Effect<Action> {
        guard state.isUnlocked,
              state.firstLaunch.step == .complete,
              state.activeInWindowReaderID == nil,
              !state.hasBlockingMacModal,
              case .gallery(let detail, let embed) = state.activeMacDestination,
              detail.galleryDetail != nil
        else { return .none }
        return .send(embed(.openReading))
    }

    func handleMacCommandGalleryDownload(forReaderGID readerGID: String?, state: inout State) -> Effect<Action> {
        guard state.isUnlocked, state.firstLaunch.step == .complete else { return .none }

        if let gid = readerGID ?? state.activeInWindowReaderID {
            return handleMacReaderGalleryDownload(gid: gid, state: state)
        }

        guard !state.hasBlockingMacModal,
              case .gallery(let detail, let embed) = state.activeMacDestination,
              detail.galleryDetail != nil,
              !detail.isPreparingDownload,
              !detail.gallery.id.isEmpty,
              detail.setting.galleryHost == .ehentai || cookieClient.didLogin
        else { return .none }

        switch detail.downloadBadge?.status {
        case nil:
            if detail.downloadFolders.count > 1 {
                return .send(embed(.openMacDownloadMenu))
            }
            let folder = detail.downloadFolders.first ?? Defaults.FilePath.defaultDownloadFolder
            return .send(embed(.startDownload(folder)))
        case .queued, .active, .inactive:
            return .send(embed(.toggleDownloadPause))
        case .error:
            return .send(embed(.retryDownloadButtonTapped(detail.downloadNeedsRepair ? .repair : .redownload)))
        case .updateAvailable:
            return .send(embed(.retryDownloadButtonTapped(.update)))
        case .completed:
            return .none
        }
    }

    func handleMacCommandGalleryFavorite(forReaderGID readerGID: String?, state: inout State) -> Effect<Action> {
        guard state.isUnlocked,
              state.firstLaunch.step == .complete,
              cookieClient.didLogin
        else { return .none }

        if let gid = readerGID ?? state.activeInWindowReaderID {
            return handleMacReaderGalleryFavorite(gid: gid, state: state)
        }

        guard !state.hasBlockingMacModal,
              case .gallery(let detail, let embed) = state.activeMacDestination,
              detail.galleryDetail != nil,
              !detail.isFavoriteActionInFlight
        else { return .none }

        if detail.isCurrentlyFavorited {
            return .send(embed(.unfavorGallery))
        }
        return .send(embed(.openMacFavoriteMenu))
    }

    func handleMacCommandGalleryCopyLink(
        url: URL,
        readerGID: String?,
        state: inout State
    ) -> Effect<Action> {
        let targetReaderID = readerGID ?? state.activeInWindowReaderID
        if let targetReaderID, state.macReaderSessions[id: targetReaderID] != nil {
            state.macReaderSessions[id: targetReaderID]?.reader.toast = .copiedToClipboardSucceeded
        } else {
            state.presentationState.toast = .copiedToClipboardSucceeded
        }
        return .merge(
            .run(operation: { [clipboardClient] _ in
                clipboardClient.saveText(url.absoluteString)
            }),
            .run(operation: { [hapticsClient] _ in
                await hapticsClient.generateNotificationFeedback(.success)
            })
        )
    }

    func handleMacReaderFavoriteDone(
        gid: String,
        isAdd: Bool,
        result: Result<Void, AppError>,
        state: inout State
    ) -> Effect<Action> {
        switch result {
        case .success:
            state.settingState.$favoriteMarks.withLock { marks in
                marks[gid] = isAdd ? .favorited(0) : .notFavorited
            }
            let syncAction: FavoritesReducer.Action = isAdd
                ? .externalFavoriteAdded(slot: 0)
                : .externalFavoritesRemoved([gid])
            return .merge(
                .send(.favorites(syncAction)),
                .run(operation: { [hapticsClient] _ in
                    await hapticsClient.generateNotificationFeedback(.success)
                })
            )

        case .failure(let error):
            let toast: AppAlertState<Never> = .favoritesFailure(isAdd ? .add : .remove, gid: gid, error: error)
            if state.macReaderSessions[id: gid] != nil {
                state.macReaderSessions[id: gid]?.reader.toast = toast
            } else {
                state.presentationState.toast = toast
            }
            return .run(operation: { [hapticsClient] _ in
                await hapticsClient.generateNotificationFeedback(.error)
            })
        }
    }

    func handleMacReaderDownloadFailed(gid: String, error: AppError, state: inout State) -> Effect<Action> {
        let toast: AppAlertState<Never> = .error(caption: error.alertText)
        if state.macReaderSessions[id: gid] != nil {
            state.macReaderSessions[id: gid]?.reader.toast = toast
        } else {
            state.presentationState.toast = toast
        }
        return .run(operation: { [hapticsClient] _ in
            await hapticsClient.generateNotificationFeedback(.error)
        })
    }

    private func handleMacReaderGalleryDownload(gid: String, state: State) -> Effect<Action> {
        guard let session = state.macReaderSessions[id: gid],
              !gid.isEmpty,
              session.reader.destination == nil,
              session.reader.setting.galleryHost == .ehentai || cookieClient.didLogin
        else { return .none }

        let gallery = session.reader.gallery
        let host = session.reader.setting.galleryHost
        let cachedDetail = state.activeMacGalleryState?.gid == gid ? state.activeMacGalleryState : nil
        let knownDetail = cachedDetail?.galleryDetail
        let cachedPreviewURLs = cachedDetail?.galleryPreviewURLs ?? [:]
        let cachedPreviewConfig = cachedDetail?.previewConfig ?? session.reader.previewConfig
        let cachedVersionMetadata = cachedDetail?.galleryVersionMetadata
        let existingDownload = state.downloadsState.downloads.first(where: { $0.gid == gid })

        return .run { [downloadClient, galleryClient] send in
            let currentDownload: DownloadedGallery?
            if let existingDownload {
                currentDownload = existingDownload
            } else {
                currentDownload = await downloadClient.fetchDownload(gid)
            }

            if let currentDownload {
                switch currentDownload.badge.status {
                case .completed:
                    return
                case .queued, .active, .inactive:
                    do {
                        try await downloadClient.togglePause(gid)
                    } catch {
                        await send(.macCommandReaderDownloadFailed(gid: gid, error: AppError(error)))
                    }
                case .error:
                    let needsRepair = currentDownload.isIncomplete
                        && currentDownload.lastError?.code == .fileOperationFailed
                    do {
                        try await downloadClient.retry(gid, needsRepair ? .repair : .redownload)
                    } catch {
                        await send(.macCommandReaderDownloadFailed(gid: gid, error: AppError(error)))
                    }
                case .updateAvailable:
                    do {
                        try await downloadClient.retry(gid, .update)
                    } catch {
                        await send(.macCommandReaderDownloadFailed(gid: gid, error: AppError(error)))
                    }
                }
                return
            }

            do {
                let detail: GalleryDetail
                let previewURLs: [Int: URL]
                let previewConfig: PreviewConfig
                let versionMetadata: DownloadVersionMetadata?

                if let knownDetail {
                    detail = knownDetail
                    previewURLs = cachedPreviewURLs
                    previewConfig = cachedPreviewConfig
                    versionMetadata = cachedVersionMetadata
                } else {
                    guard let galleryURL = gallery.galleryURL else {
                        await send(.macCommandReaderDownloadFailed(gid: gid, error: .notFound))
                        return
                    }
                    let response = try await galleryClient.fetchGalleryDetail(gid, galleryURL)
                    detail = response.galleryDetail
                    previewURLs = response.galleryState.previewURLs
                    previewConfig = response.galleryState.previewConfig ?? cachedPreviewConfig
                    versionMetadata = nil
                }

                let folders = await downloadClient.fetchFolders()
                let folderName = folders.first ?? Defaults.FilePath.defaultDownloadFolder
                let payload = DownloadRequestPayload(
                    gallery: gallery,
                    galleryDetail: detail,
                    previewURLs: previewURLs,
                    previewConfig: previewConfig,
                    host: host,
                    folderName: folderName,
                    versionMetadata: versionMetadata,
                    mode: .initial
                )
                try await downloadClient.enqueue(payload)
            } catch {
                await send(.macCommandReaderDownloadFailed(gid: gid, error: AppError(error)))
            }
        }
    }

    private func handleMacReaderGalleryFavorite(gid: String, state: State) -> Effect<Action> {
        guard let session = state.macReaderSessions[id: gid],
              !gid.isEmpty,
              session.reader.destination == nil
        else { return .none }

        let host = session.reader.setting.galleryHost
        let token = session.reader.gallery.token
        let isFavorited = state.isMacReaderGalleryFavorited(gid: gid)

        return .run { [favoritesClient] send in
            let result = await Result.Swift::init { () async throws(AppError) in
                if isFavorited {
                    try await favoritesClient.removeFavorite(host: host, gid: gid)
                } else {
                    try await favoritesClient.addFavorite(host, gid, token, 0)
                }
            }
            await send(.macCommandReaderFavoriteDone(gid: gid, isAdd: !isFavorited, result: result))
        }
    }

    private func activeMacGalleryReloadAction(state: State) -> Action? {
        switch state.activeMacDestination {
        case .gallery(let detail, let embed):
            guard detail.loadingState != .loading else { return nil }
            return embed(.fetchGalleryDetail)
        case .gallerySearch:
            return gallerySearchReloadAction(state: state)
        default:
            return nil
        }
    }

    private func gallerySearchReloadAction(state: State) -> Action? {
        switch state.tabBarState.macSidebarItem {
        case .home:
            guard let id = state.homeState.path.ids.last,
                  case .gallery(.gallerySearch(let search)) = state.homeState.path[id: id],
                  search.loadingState != .loading
            else { return nil }
            return .home(.path(.element(id: id, action: .gallery(.gallerySearch(.fetchGalleries())))))
        case .search:
            guard let id = state.searchRootState.path.ids.last,
                  case .gallery(.gallerySearch(let search)) = state.searchRootState.path[id: id],
                  search.loadingState != .loading
            else { return nil }
            return .searchRoot(.path(.element(id: id, action: .gallery(.gallerySearch(.fetchGalleries())))))
        case .frontPage:
            return stackGallerySearchReload(
                path: state.macBrowseState.frontPagePath,
                embed: { .macBrowse(.frontPagePath(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .popular:
            return stackGallerySearchReload(
                path: state.macBrowseState.popularPath,
                embed: { .macBrowse(.popularPath(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .watched:
            return stackGallerySearchReload(
                path: state.macBrowseState.watchedPath,
                embed: { .macBrowse(.watchedPath(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .toplists:
            return stackGallerySearchReload(
                path: state.macBrowseState.toplistsPath,
                embed: { .macBrowse(.toplistsPath(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .history:
            return stackGallerySearchReload(
                path: state.macBrowseState.historyPath,
                embed: { .macBrowse(.historyPath(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .favorites:
            return stackGallerySearchReload(
                path: state.favoritesState.path,
                embed: { .favorites(.path(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        case .downloads:
            return stackGallerySearchReload(
                path: state.downloadsState.path,
                embed: { .downloads(.path(.element(id: $0, action: .gallerySearch(.fetchGalleries())))) }
            )
        }
    }

    private func stackGallerySearchReload(
        path: StackState<GalleryPath.State>,
        embed: (StackElementID) -> Action
    ) -> Action? {
        guard let id = path.ids.last,
              case .gallerySearch(let search) = path[id: id],
              search.loadingState != .loading
        else { return nil }
        return embed(id)
    }

    private func homeColumnReloadEffect(state: State, isSignedIn: Bool) -> Effect<Action> {
        guard let id = state.homeState.path.ids.last, let top = state.homeState.path[id: id] else {
            return .send(.home(.fetchAllGalleries))
        }
        return switch top {
        case .frontPage:
            .send(.home(.path(.element(id: id, action: .frontPage(.fetchGalleries)))))
        case .popular:
            .send(.home(.path(.element(id: id, action: .popular(.fetchGalleries)))))
        case .watched:
            isSignedIn ? .send(.home(.path(.element(id: id, action: .watched(.fetchGalleries()))))) : .none
        case .toplists:
            .send(.home(.path(.element(id: id, action: .toplists(.fetchGalleries())))))
        case .history, .gallery:
            .none
        }
    }

    private func searchColumnReloadEffect(state: State) -> Effect<Action> {
        guard let id = state.searchRootState.path.ids.last,
              case .search = state.searchRootState.path[id: id]
        else { return .none }
        return .send(.searchRoot(.path(.element(id: id, action: .search(.fetchGalleries())))))
    }
}
