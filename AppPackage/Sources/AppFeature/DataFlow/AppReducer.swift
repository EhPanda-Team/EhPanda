import AgeAssuranceClient
import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesClient
import FavoritesFeature
import GalleryClient
import GalleryFeature
import HapticsClient
import HomeFeature
import OSLogExt
import ReadingFeature
import SearchFeature
import SettingFeature
import SwiftUI

private let logger = Logger(category: .init(describing: AppReducer.self))

@Reducer
struct AppReducer {
    @ObservableState
    struct State: Equatable {
        var appDelegateState = AppDelegateReducer.State()
        var presentationState = PresentationReducer.State()
        var tabBarState = TabBarReducer.State()
        var macBrowseState = MacBrowseReducer.State()
        var homeState = HomeReducer.State()
        var libraryState = LibraryReducer.State()
        var favoritesState = FavoritesReducer.State()
        var searchRootState = SearchRootReducer.State()
        var downloadsState = DownloadsReducer.State()
        var settingState = SettingReducer.State()
        var macReaderSessions = IdentifiedArrayOf<MacReaderSession>()
        var activeInWindowReaderID: String?
        var macReaderHostMode: MacReaderHostMode = .standaloneWindow
        var pendingMacWindowRequest: MacWindowRequest?
        var activeMacErrorInfo: ErrorInfo?
        var activeMacNewDawn: Greeting?
        var macFindTriggerID = 0
        @Shared(.privacyMaskBlur) var privacyMaskBlur: Double
        var appLogsPumpState = AppActivityLogsPumpReducer.State()
        var scenePhase = ScenePhase.active
        /// `nil` until the root view first reports the window, which happens on its first render.
        var windowSizeClasses: WindowSizeClasses?
        /// Whether the download client currently holds a continued-processing session — the fact
        /// that decides whether backgrounding may pause the activity-log pump.
        var isContinuedSessionLive = false
        var hasEnteredBackground = false
        var didRunLaunchAutomation = false
        var isAwaitingIgneousForLaunchAutomation = false

        // The first-launch gate (D-03, D-04, DD-06). Until the current age declaration is confirmed,
        // only local work runs: nothing touches the download client, loads settings (which starts the
        // network) or routes a link.
        var firstLaunch = FirstLaunchReducer.State()
        /// Whether Declared Age Range verification is still pending on launch before app or first-launch UI opens.
        var isAgeAssurancePending = false
        /// Whether Apple Declared Age Range returned under 18 or declined sharing in a regulated region.
        var isAgeRestricted = false
        var isAgeAssuranceBlocked: Bool {
            isAgeAssurancePending || isAgeRestricted
        }
        /// Whether the current age declaration and regional age assurance are confirmed, which opens the network.
        var isUnlocked: Bool {
            AgeDeclaration.isConfirmed(settingState.setting.ageDeclarationVersion) && !isAgeAssuranceBlocked
        }
        /// Whether the launch's cookie maintenance finished while locked, so unlocking may load settings.
        var didFinishLaunchPreparation = false
        /// The one-shot latch on the deferred launch work: it runs once per process.
        var didRunDeferredLaunch = false
        /// The level chosen on the first-launch screens before the deferred launch has run. The deferred launch
        /// applies the stored level instead, and reports the first launch as completed right after it (20-12).
        var pendingFirstLaunchLevel: AnalyticsLevel?
        /// The download-client phase report withheld while locked, replayed by the deferred launch.
        var recordedScenePhase: ScenePhase?
        /// A link opened while locked: one slot, the latest wins, routed once settings have loaded.
        var pendingDeepLink: URL?
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onScenePhaseChange(ScenePhase)
        case windowSizeClassesChanged(WindowSizeClasses)
        case continuedSessionLivenessChanged(Bool)
        case runLaunchAutomation
        /// A URL the app was asked to open. Routed now when unlocked, queued while locked (DD-07).
        case openURL(URL)
        case launchPreparationFinished
        case clearPendingMacWindowRequest
        case openMacReader(ReadingReducer.State)
        case macReaderSession(IdentifiedActionOf<MacReaderSessionReducer>)
        case closeMacReader(id: String)
        case closeActiveInWindowReader
        case flushMacReaderSessions
        case macCommandSelectTab(MacSidebarItem)
        case macCommandReloadMainWindow
        case macCommandTriggerFind
        case macCommandOpenGalleryFromClipboard
        case macCommandGalleryRead
        case macCommandGalleryDownload(forReaderGID: String?)
        case macCommandGalleryFavorite(forReaderGID: String?)
        case macCommandGalleryCopyLink(url: URL, readerGID: String?)
        case macCommandReaderDownloadFailed(gid: String, error: AppError)
        case macCommandReaderFavoriteDone(gid: String, isAdd: Bool, result: Result<Void, AppError>)
        case checkAgeAssurance
        case ageAssuranceCompleted(AgeAssuranceStatus)

        case appDelegate(AppDelegateReducer.Action)
        case presentation(PresentationReducer.Action)

        case tabBar(TabBarReducer.Action)
        case macBrowse(MacBrowseReducer.Action)

        case home(HomeReducer.Action)
        case library(LibraryReducer.Action)
        case favorites(FavoritesReducer.Action)
        case searchRoot(SearchRootReducer.Action)
        case downloads(DownloadsReducer.Action)
        case setting(SettingReducer.Action)
        case appLogsPump(AppActivityLogsPumpReducer.Action)
        case firstLaunch(FirstLaunchReducer.Action)
    }

    @Dependency(\.ageAssuranceClient) private var ageAssuranceClient
    @Dependency(\.hapticsClient) var hapticsClient
    @Dependency(\.analyticsClient) var analyticsClient
    @Dependency(\.clipboardClient) var clipboardClient
    @Dependency(\.cookieClient) var cookieClient
    @Dependency(\.downloadClient) var downloadClient
    @Dependency(\.favoritesClient) var favoritesClient
    @Dependency(\.galleryClient) var galleryClient
    @Dependency(\.appLaunchAutomationClient) private var appLaunchAutomationClient

    var body: some Reducer<State, Action> {
        BindingReducer()
            .onChange(of: \.presentationState.destination) { oldValue, state in
                // A window regular in both dimensions presents Setting as a sheet; when it's
                // dismissed, reset its navigation stack so reopening starts at the root.
                if oldValue?.setting != nil, state.presentationState.destination == nil {
                    state.settingState.path.removeAll()
                }
                return .none
            }

        // Logs the stages of a link's route; it changes nothing.
        ColdRouteTimingReducer()

        // Child macOS reader sessions run before `Reduce` so `.onPerformDismiss` flushes reading progress
        // before `finishClosingMacReader` removes the element from `macReaderSessions`.
        EmptyReducer()
            .forEach(\.macReaderSessions, action: \.macReaderSession, element: MacReaderSessionReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .onScenePhaseChange(let scenePhase):
                state.scenePhase = scenePhase

                // Collected before the settings guard, because reporting the scene phase to the
                // download client is not a setting-dependent behavior: a transfer created while
                // backgrounded must be stamped as such however far the launch has got. The age wall
                // still comes first: the first access builds the live client, which resumes queued
                // transfers, so a locked launch records the phase for the deferred launch instead.
                var effects = [Effect<Action>]()
                switch scenePhase {
                case .active:
                    state.$privacyMaskBlur.withLock({ $0 = 0 })
                    effects.append(contentsOf: downloadPhaseEffects(scenePhase, state: &state))
                    effects.append(checkAgeAssuranceEffect(state: state))

                case .inactive:
                    let intensity = state.settingState.setting.privacyMaskIntensity
                    state.$privacyMaskBlur.withLock({ $0 = intensity })

                case .background:
                    state.hasEnteredBackground = true
                    effects.append(contentsOf: downloadPhaseEffects(scenePhase, state: &state))

                default:
                    break
                }

                guard state.settingState.hasLoadedInitialSetting, !state.isAgeAssuranceBlocked else {
                    return effects.isEmpty ? .none : .merge(effects)
                }

                switch scenePhase {
                case .active:
                    effects.append(contentsOf: [
                        .send(.setting(.fetchGreeting)),
                        .send(.appLogsPump(.startPump)),
                        .run { _ in logger.notice("App entered foreground.") }
                    ])
                    if state.settingState.setting.detectLinksFromClipboard
                        || UITestAutomation.shouldDetectClipboardURL {
                        effects.append(.send(.presentation(.detectClipboardURL)))
                    }
                    // iOS interposes .inactive on a foreground return
                    // (.background -> .inactive -> .active), so the previous
                    // phase is never .background here. Latch the background
                    // entry instead: reconcile once per cycle, never on a
                    // transient .inactive blip (Control Center, notifications).
                    if state.hasEnteredBackground {
                        state.hasEnteredBackground = false
                        effects.append(
                            .run { _ in
                                await downloadClient.reconcileDownloads()
                            }
                        )
                    }
                    return .merge(effects)

                case .inactive:
                    return effects.isEmpty ? .none : .merge(effects)

                case .background:
                    // Backgrounding no longer requests any background window: a
                    // continued-processing session, if one exists, was started earlier by the
                    // user action that mobilized the download queue.
                    // Pause the activity-log pump on background only when NO continued-processing
                    // session is live. A live session keeps the process alive and the pump's 5 s
                    // OSLogStore read is cheap, so keeping it ticking is what makes background-side
                    // lines — an expiry, its pause sweep — reach disk. The pause is sequenced behind
                    // the log line inside one `.run`, so the background line is emitted before the
                    // final drain runs; best effort only, since OSLog visibility is not synchronous.
                    effects.append(
                        state.isContinuedSessionLive
                            ? .run { _ in logger.notice("App entered background.") }
                            : .run { send in
                                logger.notice("App entered background.")
                                await send(.appLogsPump(.pausePump))
                            }
                    )
                    // Backgrounding fires no reader `onDisappear`/dismiss, so flush the active reading
                    // session's last debounced page here — otherwise a force-quit from the background
                    // drops it. The reader is located from navigation state (see `readingFlushEffects`).
                    effects.append(contentsOf: readingFlushEffects(state))
                    return .merge(effects)

                default:
                    return effects.isEmpty ? .none : .merge(effects)
                }

            case .windowSizeClassesChanged(let sizeClasses):
                let isFirstReport = state.windowSizeClasses == nil
                state.windowSizeClasses = sizeClasses
                return isFirstReport ? .send(.runLaunchAutomation) : .none

            case .continuedSessionLivenessChanged(let isLive):
                guard state.isContinuedSessionLive != isLive else { return .none }
                state.isContinuedSessionLive = isLive
                // The live session ended while the app is backgrounded: nothing keeps the process
                // alive any more, so drain the pump now — the expiry and its pause sweep were just
                // logged, and this is the last chance to get them onto disk.
                guard !isLive, state.scenePhase == .background else { return .none }
                return .send(.appLogsPump(.pausePump))

            case .runLaunchAutomation:
                // Sent by each event a launch automation waits on: the settings loading, the
                // igneous cookie an ExHentai route needs, and the root view's first report of the
                // window, whose size classes route the screens the automation opens. It runs once,
                // on whichever of them completes the set.
                //
                // A link queued while locked waits only for the settings, not for the automation's
                // other preconditions: the settings pick the gallery host the link resolves against.
                var pendingDeepLinkEffect = Effect<Action>.none
                if state.isUnlocked, state.settingState.hasLoadedInitialSetting,
                   let url = state.pendingDeepLink {
                    state.pendingDeepLink = nil
                    pendingDeepLinkEffect = .send(.presentation(.handleDeepLink(url)))
                }
                guard !state.didRunLaunchAutomation,
                      state.settingState.hasLoadedInitialSetting,
                      !state.isAwaitingIgneousForLaunchAutomation,
                      state.windowSizeClasses != nil,
                      let automation = appLaunchAutomationClient.current()
                else { return pendingDeepLinkEffect }

                state.didRunLaunchAutomation = true
                if let captureRoute = automation.captureRoute {
                    return .merge(pendingDeepLinkEffect, captureRouteEffect(captureRoute))
                }
                return .merge(pendingDeepLinkEffect, .run { send in
                    if let galleryURL = automation.galleryURL,
                       GalleryURLParser.parse(galleryURL) != nil {
                        await send(.presentation(.handleDeepLink(galleryURL)))
                    } else if let initialTab = automation.initialTab {
                        await send(.tabBar(.setTabBarItemType(initialTab)))
                        if let group = automation.initialLibraryGroup {
                            await send(.library(.select(group)))
                        }
                    }
                })

            case .openURL(let url):
                guard state.isUnlocked else {
                    state.pendingDeepLink = url
                    return .none
                }
                // Unlocked links route at once, as `TabBarView.onOpenURL` does; one still queued from
                // before the unlock is older, so the newer link replaces it.
                state.pendingDeepLink = nil
                return .send(.presentation(.handleDeepLink(url)))

            case .launchPreparationFinished:
                state.didFinishLaunchPreparation = true
                return deferredLaunchEffect(state: &state)

            case .clearPendingMacWindowRequest:
                state.pendingMacWindowRequest = nil
                return .none

            case .openMacReader(let readingState):
                return openMacReader(readingState, state: &state)

            case .macReaderSession(.element(id: let gid, action: .reader(.onPerformDismiss))):
                return finishClosingMacReader(id: gid, state: &state)

            case .macReaderSession:
                return .none

            case .closeMacReader(let id):
                return handleCloseMacReader(id: id, state: &state)

            case .closeActiveInWindowReader:
                return closeActiveInWindowReaderEffect(state: &state)

            case .flushMacReaderSessions:
                let effects = macReaderFlushEffects(state)
                return effects.isEmpty ? .none : .merge(effects)

            case .macCommandSelectTab(let item):
                return handleMacCommandSelectTab(item, state: &state)

            case .macCommandReloadMainWindow:
                return handleMacCommandReloadMainWindow(state: &state)

            case .macCommandTriggerFind:
                return handleMacCommandTriggerFind(state: &state)

            case .macCommandOpenGalleryFromClipboard:
                return handleMacCommandOpenGalleryFromClipboard(state: &state)

            case .macCommandGalleryRead:
                return handleMacCommandGalleryRead(state: &state)

            case .macCommandGalleryDownload(let readerGID):
                return handleMacCommandGalleryDownload(forReaderGID: readerGID, state: &state)

            case .macCommandGalleryFavorite(let readerGID):
                return handleMacCommandGalleryFavorite(forReaderGID: readerGID, state: &state)

            case let .macCommandGalleryCopyLink(url, readerGID):
                return handleMacCommandGalleryCopyLink(url: url, readerGID: readerGID, state: &state)

            case let .macCommandReaderDownloadFailed(gid, error):
                return handleMacReaderDownloadFailed(gid: gid, error: error, state: &state)

            case let .macCommandReaderFavoriteDone(gid, isAdd, result):
                return handleMacReaderFavoriteDone(gid: gid, isAdd: isAdd, result: result, state: &state)

            case .checkAgeAssurance:
                return checkAgeAssuranceEffect(state: state)

            case .ageAssuranceCompleted(let status):
                switch status {
                case .notRequired, .allowed:
                    state.isAgeAssurancePending = false
                    state.isAgeRestricted = false
                    guard state.didFinishLaunchPreparation, state.isUnlocked, !state.didRunDeferredLaunch else {
                        return .none
                    }
                    return deferredLaunchEffect(state: &state)

                case .restricted:
                    state.isAgeAssurancePending = false
                    state.isAgeRestricted = true
                    return .none

                case .pending:
                    state.isAgeAssurancePending = true
                    return .none
                }

            case .appDelegate(.didBecomeActive):
                return checkAgeAssuranceEffect(state: state)

            case .appDelegate(.onLaunchFinish):
                // The local half always runs: the log pump and cookie maintenance touch no network.
                // The deferred half (liveness observation, settings load, the withheld phase report,
                // the stored analytics level) runs here only when the age is already confirmed;
                // otherwise the age wall's confirmation runs it once this preparation has finished.
                let loginCookies = appLaunchAutomationClient.current()?.loginCookies
                let runsDeferredLaunch = state.isUnlocked && !state.didRunDeferredLaunch
                if runsDeferredLaunch {
                    state.didRunDeferredLaunch = true
                }
                var effects: [Effect<Action>] = [.send(.appLogsPump(.startPump))]
                if runsDeferredLaunch {
                    effects.append(continuedSessionLivenessEffect())
                    effects.append(contentsOf: recordedPhaseEffects(state: &state))
                    effects.append(contentsOf: storedAnalyticsLevelEffects(state: &state))
                }
                // Finish cookie maintenance before importing automation credentials or loading settings.
                effects.append(
                    .run { send in
                        await cookieClient.prepareForLaunch()
                        if let loginCookies {
                            cookieClient.importAutomationCookies(
                                memberID: loginCookies.memberID,
                                passHash: loginCookies.passHash,
                                igneous: loginCookies.igneous
                            )
                        }
                        await send(runsDeferredLaunch ? .setting(.loadUserSettings) : .launchPreparationFinished)
                    }
                )
                return .merge(effects)

            case .appDelegate:
                return .none

            case .presentation(.delegate(let delegate)):
                return handlePresentationDelegate(delegate, state: &state)

            case .presentation(let presentationAction):
                return favoritesSyncEffect(forPresentation: presentationAction, state: state)

            case .tabBar(.delegate(.openSetting)):
                #if os(macOS)
                return .none
                #else
                return .send(
                    opensSettingAsSheet(state) ? .presentation(.presentSetting) : .tabBar(.selectSettingInline)
                )
                #endif

            case .tabBar(.setMacSidebarItem(let item)):
                let previousItem = state.tabBarState.macSidebarItem
                return macSidebarSelectionEffect(item: item, previousItem: previousItem, state: &state)

            case .tabBar(.setTabBarItemType(let type)):
                guard type != .setting else { return .none }
                return tabSelectionEffect(type: type, state: &state)

            case .tabBar(.selectSettingInline):
                return tabSelectionEffect(type: .setting, state: &state)

            case .tabBar:
                return .none

            case .macBrowse(.watched(.onNotLoginViewButtonTapped)):
                #if os(macOS)
                if !cookieClient.didLogin {
                    state.pendingMacWindowRequest = .login
                }
                #endif
                return .none

            case .macBrowse(.delegate(.openMacReader(let readingState))),
                 .home(.delegate(.openMacReader(let readingState))),
                 .searchRoot(.delegate(.openMacReader(let readingState))),
                 .favorites(.delegate(.openMacReader(let readingState))),
                 .downloads(.delegate(.openMacReader(let readingState))),
                 .setting(.delegate(.openMacReader(let readingState))):
                return openMacReader(readingState, state: &state)

            case .macBrowse(let browseAction):
                return favoritesSyncEffect(forMacBrowse: browseAction, state: state)

            case .home(.path(.element(id: _, action: .watched(.onNotLoginViewButtonTapped)))),
                 .home(.delegate(.openAccount)),
                 .favorites(.onNotLoginViewButtonTapped):
                #if os(macOS)
                if !cookieClient.didLogin {
                    state.pendingMacWindowRequest = .login
                }
                return .none
                #else
                var effects: [Effect<Action>] = [
                    .run(operation: { _ in await hapticsClient.generateFeedback(.soft) }),
                    .send(.tabBar(.setTabBarItemType(.setting)))
                ]
                effects.append(.send(.setting(.settingRowTapped(.account))))
                if !cookieClient.didLogin {
                    // A Setting sheet has to finish presenting before it can push Login.
                    let delay = opensSettingAsSheet(state) ? 1200 : 200
                    effects.append(
                        .run { send in
                            try await Task.sleep(for: .milliseconds(delay))
                            await send(.setting(.pushLogin))
                        }
                    )
                }
                return .merge(effects)
                #endif

            case .favorites(.setFavoritesIndex(let index)):
                guard case .favorites = state.libraryState.selection else { return .none }
                state.libraryState.selection = .favorites(index)
                return .none

            case .downloads(.binding(\.folderFilter)), .downloads(.fetchFoldersDone),
                 .downloads(.createDefaultFolderDone):
                return .send(.library(.syncFromSources))

            case let .home(.delegate(.openGalleryDetail(gallery))):
                return openGalleryDetail(gallery, push: .home(.pushGalleryDetail(gallery)), state: state)

            case let .searchRoot(.delegate(.openGalleryDetail(gallery))):
                return openGalleryDetail(gallery, push: .searchRoot(.pushGalleryDetail(gallery)), state: state)

            case let .favorites(.delegate(.openGalleryDetail(gallery))):
                return openGalleryDetail(gallery, push: .favorites(.pushGalleryDetail(gallery)), state: state)

            case let .downloads(.delegate(.openGalleryDetail(download))):
                return openGalleryDetail(
                    download.gallery,
                    downloaded: download,
                    push: .downloads(.pushGalleryDetail(download)),
                    state: state
                )

            case .home(let homeAction):
                return favoritesSyncEffect(forHome: homeAction, state: state)

            case .favorites:
                return .none

            case .downloads(let downloadsAction):
                return favoritesSyncEffect(forDownloads: downloadsAction, state: state)

            case .library(.select(let selection)):
                let changed = state.libraryState.selection != selection
                state.libraryState.selection = selection
                return changed ? librarySelectionEffect(selection, state: &state) : .none

            case .library(.manageFolders):
                let selection: LibraryGroup = if case .downloads = state.libraryState.selection {
                    state.libraryState.selection ?? .downloads(.all)
                } else {
                    .downloads(.all)
                }
                return .run { send in
                    await send(.library(.select(selection)))
                    await send(.downloads(.folderManagerButtonTapped))
                }

            case .library(.createDefaultFolder):
                return .run { send in
                    await send(.library(.select(.downloads(.all))))
                    await send(.downloads(.createDefaultFolder))
                }

            case .library(.syncFromSources):
                switch state.libraryState.selection {
                case .favorites:
                    state.libraryState.selection = .favorites(state.favoritesState.favoritesIndex)
                case .downloads:
                    state.libraryState.selection = .downloads(state.downloadsState.folderFilter)
                case .none:
                    break
                }
                return .none

            // The compact layout's first resolution of an empty selection is where a restore belongs, because the
            // layout is still unknown when State is built (A-2). The push seeds the sources exactly like a picker
            // select does. Seeding them directly would bypass `setFavoritesIndex`'s reading-request reset and
            // category fetch. A pull that lands before the push (a `syncFromSources` after an in-flight folder
            // fetch) converges, because the push carries the group captured here.
            case .library(.showInitialSelection):
                guard state.libraryState.selection == nil else { return .none }
                let selection = state.libraryState.pickerChoice?.group
                    ?? .favorites(state.favoritesState.favoritesIndex)
                state.libraryState.selection = selection
                return librarySelectionEffect(selection, state: &state)

            case .library(.binding), .library(.deviceChanged), .library(.viewportChanged):
                return .none

            case .searchRoot(let searchRootAction):
                return favoritesSyncEffect(forSearchRoot: searchRootAction, state: state)
            case .setting(.loadUserSettingsDone):
                var effects = [Effect<Action>]()
                // This is the single cold-launch clipboard owner: the initial `.active` is ignored
                // until settings load, while the `.active` branch handles later foreground entries.
                if state.settingState.setting.detectLinksFromClipboard
                    || UITestAutomation.shouldDetectClipboardURL {
                    effects.append(.send(.presentation(.detectClipboardURL)))
                }
                state.isAwaitingIgneousForLaunchAutomation = shouldDelayLaunchAutomationUntilIgneous(
                    state: state
                )
                effects.append(.send(.runLaunchAutomation))
                // Cold-launch counterpart of the tab-activation hook below: the tab shown at launch
                // never gets a "became active" transition, so its presentation action fires here.
                // Settings are loaded by now, which is what the fetches need to pick a gallery host.
                #if os(macOS)
                effects.append(macSidebarPresentationEffect(for: state.tabBarState.macSidebarItem, state: &state))
                #else
                effects.append(tabPresentationEffect(for: state.tabBarState.tabBarItemType, state: &state))
                #endif
                return effects.isEmpty ? .none : .merge(effects)

            case .setting(.igneousRefreshed):
                guard state.isAwaitingIgneousForLaunchAutomation,
                      !shouldDelayLaunchAutomationUntilIgneous(state: state)
                else { return .none }
                state.isAwaitingIgneousForLaunchAutomation = false
                return .send(.runLaunchAutomation)

            case .setting(.fetchGreetingDone(let result)):
                return .send(.presentation(.fetchGreetingDone(result)))

            case .setting(.pushLogin),
                 .setting(.path(.element(id: _, action: .account(.delegate(.pushLogin))))):
                #if os(macOS)
                state.pendingMacWindowRequest = .login
                #endif
                return .none

            case .setting(let settingAction):
                return favoritesSyncEffect(forSetting: settingAction, state: state)

            case .appLogsPump:
                return .none

            case .firstLaunch(.delegate(.ageConfirmed)):
                // Before the launch preparation finishes, `launchPreparationFinished` runs it instead,
                // so settings never load ahead of the cookie maintenance.
                guard state.didFinishLaunchPreparation else { return .none }
                return deferredLaunchEffect(state: &state)

            case .firstLaunch(.delegate(.levelChosen(let level))):
                // Before the deferred launch has run, it applies the stored level itself, so the
                // client hears the choice once; the choice is kept for it to report as completed.
                guard state.didRunDeferredLaunch else {
                    state.pendingFirstLaunchLevel = level
                    return .none
                }
                return analyticsLevelEffect(level, completesFirstLaunch: true)

            case .firstLaunch:
                return .none
            }
        }
        // Only the compact layout's picker choice is remembered (A-2). One hook covers every route, because
        // every selection change runs through this `Reduce` (the picker select, a category change inside
        // Favorites, a folder-filter change or the missing-folder fallback inside Downloads, and the initial
        // selection), where per-case writes could miss one; LibraryReducer's own `.select` only repeats the
        // value set here. So a sidebar change never writes and cannot overwrite the remembered choice, an
        // unknown layout reads as sidebar and writes nothing, a layout flip is not a selection change so a
        // carried-over selection is not written by it, `nil` is not a choice and is never written, and the
        // initial selection is written because it is what the picker then shows.
        .onChange(of: \.libraryState.selection) { _, state in
            guard !state.libraryState.usesSidebar, let selection = state.libraryState.selection else { return .none }
            state.libraryState.$pickerChoice.withLock({ $0 = LibraryPickerChoice(group: selection) })
            return .none
        }

        Scope(\.presentationState, action: \.presentation, PresentationReducer.init)
        Scope(\.appDelegateState, action: \.appDelegate, AppDelegateReducer.init)
        Scope(\.tabBarState, action: \.tabBar, TabBarReducer.init)
        Scope(\.macBrowseState, action: \.macBrowse, MacBrowseReducer.init)
        Scope(\.homeState, action: \.home, HomeReducer.init)
        Scope(\.libraryState, action: \.library, LibraryReducer.init)
        Scope(\.favoritesState, action: \.favorites, FavoritesReducer.init)
        Scope(\.searchRootState, action: \.searchRoot, SearchRootReducer.init)
        Scope(\.downloadsState, action: \.downloads, DownloadsReducer.init)
        Scope(\.settingState, action: \.setting, SettingReducer.init)
        Scope(\.appLogsPumpState, action: \.appLogsPump, AppActivityLogsPumpReducer.init)
        Scope(\.firstLaunch, action: \.firstLaunch, FirstLaunchReducer.init)
    }
}

// MARK: First-launch gate
private extension AppReducer {
    /// The launch work held behind the age wall, run once per process after both the unlock and the
    /// launch preparation: the liveness observation and the first download-client access, the
    /// settings load that starts the network, the phase report withheld while locked, and the stored
    /// analytics level, if one was chosen, applied to the analytics client.
    func deferredLaunchEffect(state: inout State) -> Effect<Action> {
        guard state.isUnlocked, !state.didRunDeferredLaunch else { return .none }
        state.didRunDeferredLaunch = true
        var effects = [continuedSessionLivenessEffect(), .send(.setting(.loadUserSettings))]
        effects.append(contentsOf: recordedPhaseEffects(state: &state))
        effects.append(contentsOf: storedAnalyticsLevelEffects(state: &state))
        return .merge(effects)
    }

    func checkAgeAssuranceEffect(state: State) -> Effect<Action> {
        let wasRestricted = state.isAgeRestricted
        let wasPending = state.isAgeAssurancePending
        return .run { send in
            let status = await ageAssuranceClient.check()
            let isRestricted = status == .restricted
            if isRestricted != wasRestricted || wasPending || status == .pending {
                await send(.ageAssuranceCompleted(status))
            }
        }
    }

    /// Applies the stored analytics level, as part of the deferred launch. No level yet applies
    /// nothing; the choice applies it then (D-04, D-06a). A choice made on the first-launch screens
    /// before this ran is reported as the first launch completed, once, right after the apply.
    func storedAnalyticsLevelEffects(state: inout State) -> [Effect<Action>] {
        let completesFirstLaunch = state.pendingFirstLaunchLevel != nil
        state.pendingFirstLaunchLevel = nil
        guard let level = state.settingState.setting.analyticsLevel else { return [] }
        return [analyticsLevelEffect(level, completesFirstLaunch: completesFirstLaunch)]
    }

    /// Makes the analytics client match the chosen level. This and the Settings reducer (18-10) are
    /// the only callers of `apply` (D-08).
    ///
    /// `completesFirstLaunch` is true on the path that applies the level the user has just chosen on
    /// the first-launch screens, whichever of the choice and the deferred launch came second. The
    /// signal follows the apply in the same effect, so it is sent only once the level is in force, and
    /// only for a level that sends it: Minimal sends no app signal, so none is offered (20-12).
    func analyticsLevelEffect(_ level: AnalyticsLevel, completesFirstLaunch: Bool = false) -> Effect<Action> {
        .run { _ in
            analyticsClient.apply(level)
            if completesFirstLaunch, level != .minimal {
                analyticsClient.send(.firstLaunchCompleted(level: level))
            }
        }
    }

    /// Long-lived: the coordinator yields the current liveness on subscribe and every transition
    /// after it, for as long as the app runs.
    func continuedSessionLivenessEffect() -> Effect<Action> {
        .run { send in
            for await isLive in downloadClient.observeContinuedSessionLiveness() {
                await send(.continuedSessionLivenessChanged(isLive))
            }
        }
    }

    /// Reports a scene phase to the download client when unlocked; while locked, records it instead.
    func downloadPhaseEffects(_ phase: ScenePhase, state: inout State) -> [Effect<Action>] {
        guard state.isUnlocked else {
            state.recordedScenePhase = phase
            return []
        }
        // A live report supersedes a recorded one, which is older.
        state.recordedScenePhase = nil
        return [setIsInBackgroundEffect(phase == .background)]
    }

    /// The phase report withheld while locked, if any, now that the download client may be reached.
    func recordedPhaseEffects(state: inout State) -> [Effect<Action>] {
        guard let phase = state.recordedScenePhase else { return [] }
        state.recordedScenePhase = nil
        return [setIsInBackgroundEffect(phase == .background)]
    }

    func setIsInBackgroundEffect(_ isInBackground: Bool) -> Effect<Action> {
        .run(operation: { _ in await downloadClient.setIsInBackground(isInBackground) })
    }
}

private extension AppReducer {
    func tabSelectionEffect(type: TabBarItemType, state: inout State) -> Effect<Action> {
        var effects = [Effect<Action>]()
        let hapticEffect: Effect<Action> = .run { _ in
            await hapticsClient.generateFeedback(.soft)
        }
        if type == state.tabBarState.tabBarItemType {
            switch type {
            case .home:
                if !state.homeState.path.isEmpty {
                    state.homeState.path.removeAll()
                } else {
                    effects.append(.send(.home(.fetchAllGalleries)))
                }
            case .library:
                guard let selection = state.libraryState.selection else { break }
                switch selection {
                case .favorites:
                    if !state.favoritesState.path.isEmpty {
                        state.favoritesState.path.removeAll()
                        effects.append(hapticEffect)
                    } else if cookieClient.didLogin {
                        effects.append(.send(.favorites(.fetchGalleries())))
                        effects.append(hapticEffect)
                    }
                case .downloads:
                    if !state.downloadsState.path.isEmpty {
                        state.downloadsState.path.removeAll()
                        effects.append(hapticEffect)
                    } else {
                        effects.append(.send(.downloads(.fetchDownloads)))
                        effects.append(hapticEffect)
                    }
                }
            case .search:
                if !state.searchRootState.path.isEmpty {
                    state.searchRootState.path.removeAll()
                } else {
                    // Keywords/quick-search words are live via @Shared now; re-tapping the
                    // Search tab at its root refreshes the recently-viewed galleries instead.
                    effects.append(.send(.searchRoot(.fetchHistoryGalleries)))
                }
            case .setting:
                if !state.settingState.path.isEmpty {
                    state.settingState.path.removeAll()
                    effects.append(hapticEffect)
                }
            }
            if [.home, .search].contains(type) {
                effects.append(hapticEffect)
            }
        } else {
            // A genuine tab switch is the only thing that counts as a tab open. The equal-`type`
            // branch above is refresh / pop-to-root, so emitting there would inflate the metric
            // with scroll-to-top gestures that never changed which tab is showing (D-14, T-14-13).
            effects.append(.run(operation: { _ in analyticsClient.send(.tabOpened(AppTab(type))) }))
            // Presentation-driven lifecycle: tab roots are built once and live for the whole
            // session, so "this tab became the visible one" is what replaces their former
            // view `onAppear`. Their presentation actions are guarded, so re-activating a
            // populated tab refetches nothing.
            effects.append(tabPresentationEffect(for: type, state: &state))
        }
        return effects.isEmpty ? .none : .merge(effects)
    }

    /// The tab root's presentation action — the reducer-side replacement for the view `onAppear` it
    /// used to run. Setting takes no action here: its root menu is a static list, and each Setting
    /// screen starts itself when `SettingReducer` pushes it.
    func tabPresentationEffect(for type: TabBarItemType, state: inout State) -> Effect<Action> {
        switch type {
        case .home:
            return .send(.home(.onPresented))
        case .library:
            let selectionEffect = librarySelectionEffect(state.libraryState.selection, state: &state)
            if case .downloads = state.libraryState.selection { return selectionEffect }
            return .merge(selectionEffect, .send(.downloads(.fetchFolders)))
        case .search:
            return .send(.searchRoot(.onPresented))
        case .setting:
            return .none
        }
    }

    func librarySelectionEffect(_ selection: LibraryGroup?, state: inout State) -> Effect<Action> {
        switch selection {
        case .favorites(let index):
            let startsPresentation = state.favoritesState.path.isEmpty
            return .run { send in
                await send(.favorites(.setFavoritesIndex(index)))
                if startsPresentation { await send(.favorites(.onPresented)) }
            }
        case .downloads(let filter):
            let startsPresentation = state.downloadsState.path.isEmpty
            return .run { send in
                await send(.downloads(.binding(.set(\.folderFilter, filter))))
                if startsPresentation { await send(.downloads(.onPresented)) }
            }
        case .none:
            return .none
        }
    }

    /// Whether choosing the Setting tab presents Setting as a sheet over the current tab instead of
    /// selecting it. Only a window regular in both dimensions presents it, and never over the
    /// Setting tab itself: a narrower window may have left that tab selected, where a second
    /// choice pops it to its root rather than showing the same screens twice.
    func opensSettingAsSheet(_ state: State) -> Bool {
        #if os(macOS)
        false
        #else
        state.windowSizeClasses?.presentsModally == true && state.tabBarState.tabBarItemType != .setting
        #endif
    }

    /// Opens the gallery detail a tab host asked for: in a window regular in both dimensions as a
    /// sheet rooting its own gallery stack, seeded from the download when there is one, otherwise
    /// with the host's own `push`.
    func openGalleryDetail(
        _ gallery: Gallery,
        downloaded: DownloadedGallery? = nil,
        push: Action,
        state: State
    ) -> Effect<Action> {
        #if os(macOS)
        return .send(push)
        #else
        guard state.windowSizeClasses?.presentsModally == true else { return .send(push) }
        return .send(.presentation(.presentGalleryDetail(gallery: gallery, downloaded: downloaded)))
        #endif
    }

    /// Flush actions for every reading session currently on top of a navigation host, so a background
    /// force-quit persists each reader's last debounced page. A reader is presented as a `.reading`
    /// destination of `.gallery`/`.previews` (elements of the gallery stacks), by a list screen's
    /// `GalleryReadingReducer`, or, for the Downloads tab and the modal detail, directly as a host
    /// destination. Any new host that can present a reader must be registered here.
    func readingFlushEffects(_ state: State) -> [Effect<Action>] {
        var effects: [Effect<Action>] = []

        // GalleryPath stacks whose top element presents a reader.
        if let action = state.presentationState.gallery?.readingFlushAction {
            effects.append(.send(.presentation(.gallery(.presented(action)))))
        }
        if let action = state.homeState.sheet?.readingFlushAction {
            effects.append(.send(.home(.sheet(.presented(action)))))
        }
        if let (id, action) = state.favoritesState.path.topReadingFlush {
            effects.append(.send(.favorites(.path(.element(id: id, action: action)))))
        }
        if let (id, action) = state.downloadsState.path.topReadingFlush {
            effects.append(.send(.downloads(.path(.element(id: id, action: action)))))
        }

        // Home / SearchRoot stack their list screens, each with its own list reader, and nest the
        // gallery stack under a `.gallery` element.
        if let id = state.homeState.path.ids.last,
           let action = state.homeState.path[id: id]?.readingFlushAction {
            effects.append(.send(.home(.path(.element(id: id, action: action)))))
        }
        if let id = state.searchRootState.path.ids.last,
           let action = state.searchRootState.path[id: id]?.readingFlushAction {
            effects.append(.send(.searchRoot(.path(.element(id: id, action: action)))))
        }

        // Settings nests the gallery stack under a `.gallery` element too: Detail Search opened from My Tags, and the
        // galleries it opens (quick 261126-wzj).
        if let id = state.settingState.path.ids.last,
           let action = state.settingState.path[id: id]?.readingFlushAction {
            effects.append(.send(.setting(.path(.element(id: id, action: action)))))
        }

        // Favorites' list reader and the Downloads tab present a reader directly.
        if let action = state.favoritesState.reading.flushAction {
            effects.append(.send(.favorites(.reading(action))))
        }
        if state.downloadsState.destination?.reading != nil {
            effects.append(.send(.downloads(.destination(.presented(.reading(.flushReadingProgress))))))
        }
        effects.append(contentsOf: state.macBrowseState.readingFlushActions.map({ .send(.macBrowse($0)) }))
        effects.append(contentsOf: macReaderFlushEffects(state))

        return effects
    }

    /// Opens a capture route's screen the way a person does: the tab first, then the control that
    /// presents the screen, through the same actions those taps send, so each device presents it
    /// as it presents a tap. A screen inside a gallery starts with a tap on that gallery's card.
    func captureRouteEffect(_ route: AppLaunchAutomation.CaptureRoute) -> Effect<Action> {
        switch route {
        case .home:
            return .none
        case .detail(let gallery), .comments(let gallery),
             .reading(let gallery, _), .readingLiveText(let gallery, _):
            return .send(.home(.galleryTapped(gallery)))
        case .filters:
            return .run { send in
                await send(.tabBar(.setTabBarItemType(.search)))
                await send(.searchRoot(.filtersButtonTapped))
            }
        case .downloads:
            return .run { send in
                await send(.tabBar(.setTabBarItemType(.library)))
                await send(.library(.select(.downloads(.all))))
            }
        case .laboratory:
            return .run { send in
                await send(.tabBar(.setTabBarItemType(.setting)))
                await send(.setting(.settingRowTapped(.laboratory)))
            }
        }
    }

    func shouldDelayLaunchAutomationUntilIgneous(state: State) -> Bool {
        guard !state.didRunLaunchAutomation,
              cookieClient.shouldFetchIgneous,
              let automation = appLaunchAutomationClient.current()
        else { return false }

        if let galleryURL = automation.galleryURL,
           galleryURL.host(percentEncoded: false)?.contains("exhentai.org") == true {
            return true
        }

        return automation.autoDownloadGID != nil
            && state.settingState.setting.galleryHost == .exhentai
    }
}
