import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import GalleryFeature
import ReadingFeature
import Resources
import SettingFeature
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
public import SwiftUI
import SystemNotification

enum MacWindowRequest: Equatable, Sendable {
    case mainWindow
    case login
    case errorInfo(ErrorInfo)
    case newDawn(Greeting)
    case reader(gid: String)
}

struct MacWindowBridge: ViewModifier {
    #if os(macOS)
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openWindow) private var openWindow
    @State private var windowHandle = MacWindowHandle()
    #endif
    let store: StoreOf<AppReducer>
    var handlesReaderWindows = false

    func body(content: Content) -> some View {
        content
            .onChange(of: store.pendingMacWindowRequest, initial: true) { _, request in
                guard let request else { return }
                #if os(macOS)
                switch request {
                case .mainWindow:
                    openWindow(id: MacWindowSceneID.main)
                case .login:
                    openWindow(id: MacWindowSceneID.login)
                case .errorInfo:
                    openWindow(id: MacWindowSceneID.errorInfo)
                case .newDawn:
                    openWindow(id: MacWindowSceneID.newDawn)
                case .reader(let gid):
                    guard handlesReaderWindows else { return }
                    openWindow(id: MacWindowSceneID.reader, value: gid)
                }
                #endif
                store.send(.clearPendingMacWindowRequest)
            }
            .onChange(of: store.settingState.macLoginWindowRequestID) { _, _ in
                #if os(macOS)
                openWindow(id: MacWindowSceneID.login)
                #endif
            }
            .onChange(of: store.settingState.standaloneLogin == nil) { _, isNil in
                guard isNil else { return }
                #if os(macOS)
                dismissWindow(id: MacWindowSceneID.login)
                #endif
            }
    }
}

public struct MacMainWindowRootView: View {
    private enum RootScreen: Equatable {
        case pending
        case restricted
        case firstLaunch
        case app
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @SharedReader(.didLogin) private var didLogin: Bool
    #if os(macOS)
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openWindow) private var openWindow
    @State private var windowHandle = MacWindowHandle()
    #endif

    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        content
            .animation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3), value: rootScreen)
            .onChange(of: scenePhase, initial: true) { _, newValue in
                if newValue == .active {
                    store.send(.checkAgeAssurance)
                }
            }
            #if os(macOS)
            .background {
                MacWindowConfigurator(handle: windowHandle)
                MacSelectAllMonitor(
                    canSelectAll: rootScreen == .app && store.state.canSelectAllMacGalleryGrid,
                    onSelectAll: {
                        if store.state.canSelectAllMacDownloads {
                            store.send(.macCommandSelectAllDownloads)
                        } else {
                            _ = MacGridActiveActionDispatcher.performSelectAllInKeyWindow()
                        }
                    },
                    canCopySelection: {
                        guard rootScreen == .app, store.state.canSelectAllMacGalleryGrid else {
                            return false
                        }
                        if store.state.canSelectAllMacDownloads {
                            return !store.state.selectedMacDownloadsURLs.isEmpty
                        }
                        return MacGridActiveActionDispatcher.canCopySelectionInKeyWindow()
                    },
                    onCopySelection: {
                        if store.state.canSelectAllMacDownloads {
                            MacGridSelectionPlatform.copyLinksToPasteboard(store.state.selectedMacDownloadsURLs)
                        } else {
                            _ = MacGridActiveActionDispatcher.performCopySelectionInKeyWindow()
                        }
                    },
                    standsInForGrid: rootScreen == .app && store.state.isOnMacSelectionPage
                )
            }
            #endif
            .onChange(of: rootScreen, initial: true) { _, screen in
                #if os(macOS)
                switch screen {
                case .app:
                    dismissWindow(id: MacWindowSceneID.firstLaunch)
                case .firstLaunch, .restricted, .pending:
                    openWindow(id: MacWindowSceneID.firstLaunch)
                    dismissWindow()
                    dismissWindow(id: MacWindowSceneID.main)
                    Task { @MainActor in
                        await Task.yield()
                        guard rootScreen != .app else { return }
                        dismissWindow()
                        dismissWindow(id: MacWindowSceneID.main)
                        windowHandle.closeIfVisible()
                    }
                }
                #endif
            }
            .modifier(MacWindowBridge(store: store, handlesReaderWindows: true))
            #if os(macOS)
            .environment(\.presentMacErrorInfo, { store.send(.presentation(.presentErrorInfo($0))) })
            .focusedSceneValue(\.macMainWindowContext, rootScreen == .app ? mainWindowContext : nil)
            #endif
    }

    #if os(macOS)
    private var mainWindowContext: MacMainWindowContext {
        let activeReaderID = store.activeInWindowReaderID
        let activeReaderSession = activeReaderID.flatMap({ store.macReaderSessions[id: $0] })
        let activeGalleryContext: MacGalleryCommandContext?
        if let activeReaderID, let activeReaderSession {
            activeGalleryContext = MacGalleryCommandContext(
                galleryURL: activeReaderSession.reader.gallery.galleryURL,
                canRead: false,
                read: {},
                canDownload: store.state.canDownloadMacReaderGallery(gid: activeReaderID)
                    && (activeReaderSession.reader.setting.galleryHost == .ehentai || didLogin),
                download: { store.send(.macCommandGalleryDownload(forReaderGID: activeReaderID)) },
                isSignedIn: didLogin,
                isFavorited: store.state.isMacReaderGalleryFavorited(gid: activeReaderID),
                canFavorite: didLogin && activeReaderSession.reader.destination == nil,
                toggleFavorite: { store.send(.macCommandGalleryFavorite(forReaderGID: activeReaderID)) },
                copyLink: {
                    if let url = activeReaderSession.reader.gallery.galleryURL {
                        store.send(.macCommandGalleryCopyLink(url: url, readerGID: activeReaderID))
                    }
                }
            )
        } else if let galleryState = store.state.activeMacGalleryState,
                  !store.state.hasBlockingMacModal {
            let canDownload = galleryState.galleryDetail != nil
                && !galleryState.isPreparingDownload
                && !galleryState.gallery.id.isEmpty
                && (galleryState.setting.galleryHost == .ehentai || didLogin)
                && galleryState.downloadBadge?.status != .completed
            activeGalleryContext = MacGalleryCommandContext(
                galleryURL: galleryState.gallery.galleryURL,
                canRead: galleryState.galleryDetail != nil,
                read: { store.send(.macCommandGalleryRead) },
                canDownload: canDownload,
                download: { store.send(.macCommandGalleryDownload(forReaderGID: nil)) },
                isSignedIn: didLogin,
                isFavorited: galleryState.isCurrentlyFavorited,
                canFavorite: didLogin
                    && galleryState.galleryDetail != nil
                    && !galleryState.isFavoriteActionInFlight,
                toggleFavorite: { store.send(.macCommandGalleryFavorite(forReaderGID: nil)) },
                copyLink: {
                    if let url = galleryState.gallery.galleryURL {
                        store.send(.macCommandGalleryCopyLink(url: url, readerGID: nil))
                    }
                }
            )
        } else {
            activeGalleryContext = nil
        }

        return MacMainWindowContext(
            canSelectTab: store.state.canSelectMacSidebarTab,
            selectTab: { store.send(.macCommandSelectTab($0)) },
            canReload: store.state.canReloadMainWindow(isSignedIn: didLogin),
            reload: { store.send(.macCommandReloadMainWindow) },
            canFind: store.state.canFocusMainWindowFind,
            triggerFind: { store.send(.macCommandTriggerFind) },
            canImageSearch: store.state.canOpenMacImageSearch,
            openImageSearch: { store.send(.macCommandImageSearch) },
            hasActiveInWindowReader: activeReaderSession != nil,
            activeReaderGID: activeReaderID,
            closeInWindowReader: { store.send(.closeActiveInWindowReader) },
            activeReaderCanSave: activeReaderSession?.reader.canSaveCurrentPage == true
                && activeReaderSession?.reader.destination == nil,
            saveActiveReaderPage: {
                guard let activeReaderID else { return }
                store.send(.macReaderSession(.element(id: activeReaderID, action: .reader(.saveCurrentPage))))
            },
            activeGallery: activeGalleryContext
        )
    }
    #endif

    private var store: StoreOf<AppReducer> { launch.store }

    private var rootScreen: RootScreen {
        if store.isAgeRestricted {
            return .restricted
        } else if store.isAgeAssurancePending {
            return .pending
        } else if store.firstLaunch.step != .complete {
            return .firstLaunch
        } else {
            return .app
        }
    }

    @ViewBuilder private var content: some View {
        switch rootScreen {
        case .restricted:
            AgeRestrictedView()
                .transition(.opacity)
                .onOpenURL { store.send(.openURL($0)) }
                .onChange(of: scenePhase) { _, newValue in
                    store.send(.onScenePhaseChange(newValue))
                }
        case .pending:
            Color(system: .groupedBackground)
                .transition(.opacity)
                .onOpenURL { store.send(.openURL($0)) }
                .onChange(of: scenePhase) { _, newValue in
                    store.send(.onScenePhaseChange(newValue))
                }
        case .firstLaunch:
            FirstLaunchGateView(store: store.scope(\.firstLaunch, action: \.firstLaunch))
                .transition(.opacity)
                .onOpenURL { store.send(.openURL($0)) }
                .onChange(of: scenePhase) { _, newValue in
                    store.send(.onScenePhaseChange(newValue))
                }
        case .app:
            inWindowReaderHost
                .transition(.opacity)
        }
    }

    @ViewBuilder private var inWindowReaderHost: some View {
        let activeReaderID = store.activeInWindowReaderID
        let activeSessionStore = activeReaderID.flatMap({ readerID in
            store.scope(\.macReaderSessions, action: \.macReaderSession)
                .filter({ $0.state.id == readerID })
                .first
        })
        let hasInWindowReader = activeSessionStore != nil

        ZStack {
            TabBarView(store: store)
                .environment(\.macFindTriggerID, store.macFindTriggerID)
                .allowsHitTesting(!hasInWindowReader)
                .accessibilityHidden(hasInWindowReader)
                #if os(macOS)
                .toolbar(hasInWindowReader ? .hidden : .visible, for: .windowToolbar)
                #endif

            if let activeSessionStore {
                ReadingView(
                    store: activeSessionStore.scope(\.reader, action: \.reader),
                    macPresentationMode: .inWindow,
                    onErrorTap: { store.send(.presentation(.presentErrorInfo($0))) }
                )
                .ignoresSafeArea()
                .privacyMask()
                .ignoresSafeArea()
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .animation(.default, value: hasInWindowReader)
    }
}

public struct MacFirstLaunchWindowRootView: View {
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openWindow) private var openWindow
    @Environment(\.scenePhase) private var scenePhase
    #if os(macOS)
    @State private var windowHandle = MacWindowHandle()
    @State private var windowChromeHeight: CGFloat = 32
    #endif

    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        gateContent
            #if os(macOS)
            .frame(
                width: store.isAgeRestricted ? 640 : 680,
                height: store.isAgeRestricted ? max(660 - windowChromeHeight, 560) : max(440 - windowChromeHeight, 400)
            )
            .background {
                MacWindowConfigurator(
                    handle: windowHandle,
                    isSetupAssistantWindow: !store.isAgeRestricted,
                    onChromeHeightChange: { height in
                        if abs(windowChromeHeight - height) > 0.5 {
                            windowChromeHeight = height
                        }
                    }
                )
            }
            .background {
                MacWindowCloseObserver {
                    if !canOpenMainWindow {
                        MacWindowActions.terminateApplication()
                    }
                }
            }
            #else
            .frame(width: 680, height: 440)
            #endif
            .onOpenURL { store.send(.openURL($0)) }
            .onChange(of: scenePhase, initial: true) { _, newValue in
                store.send(.onScenePhaseChange(newValue))
                if newValue == .active {
                    store.send(.checkAgeAssurance)
                }
            }
            .onChange(of: canOpenMainWindow, initial: true) { _, canOpen in
                guard canOpen else { return }
                #if os(macOS)
                openWindow(id: MacWindowSceneID.main)
                dismissWindow()
                dismissWindow(id: MacWindowSceneID.firstLaunch)
                Task { @MainActor in
                    await Task.yield()
                    guard canOpenMainWindow else { return }
                    dismissWindow()
                    dismissWindow(id: MacWindowSceneID.firstLaunch)
                    windowHandle.closeIfVisible()
                }
                #endif
            }
    }

    @ViewBuilder private var gateContent: some View {
        if store.isAgeRestricted {
            AgeRestrictedView()
        } else if store.isAgeAssurancePending {
            Color(system: .groupedBackground)
        } else {
            FirstLaunchGateView(store: store.scope(\.firstLaunch, action: \.firstLaunch))
        }
    }

    private var canOpenMainWindow: Bool {
        store.firstLaunch.step == .complete && !store.isAgeAssuranceBlocked
    }

    private var store: StoreOf<AppReducer> { launch.store }
}

public struct MacSettingsWindowRootView: View {
    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        @Bindable var store = launch.store
        Group {
            if store.isAgeAssuranceBlocked {
                Color(system: .groupedBackground)
            } else {
                SettingView(store: store.scope(\.settingState, action: \.setting))
                    .frame(minWidth: 680, minHeight: 520)
                    .privacyMask()
                    .modifier(MacWindowBridge(store: store, handlesReaderWindows: true))
                    .toast(
                        $store.scope(\.presentationState.$toast, action: \.presentation.toast),
                        onErrorTap: { store.send(.presentation(.presentErrorInfo($0))) }
                    )
            }
        }
        #if os(macOS)
        .environment(\.presentMacErrorInfo, { launch.store.send(.presentation(.presentErrorInfo($0))) })
        .background {
            MacWindowConfigurator(toolbarKind: .unified)
        }
        #endif
    }
}

public struct MacLoginWindowRootView: View {
    @Environment(\.dismiss) private var dismiss
    #if os(macOS)
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var windowChromeHeight: CGFloat = 52
    #endif
    @SharedReader(.didLogin) private var didLogin: Bool
    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        @Bindable var store = launch.store
        Group {
            if let loginStore = store.scope(
                \.settingState.standaloneLogin,
                action: \.setting.standaloneLogin.presented
            ) {
                LoginWindowView(
                    store: loginStore,
                    onErrorTap: { store.send(.presentation(.presentErrorInfo($0))) }
                )
            } else {
                Color.clear
            }
        }
        #if os(macOS)
        .frame(width: 480, height: max(600 - windowChromeHeight, 480))
        .background {
            MacWindowConfigurator(
                toolbarKind: .unified,
                onChromeHeightChange: { height in
                    if abs(windowChromeHeight - height) > 0.5 {
                        windowChromeHeight = height
                    }
                }
            )
        }
        #else
        .frame(width: 480, height: 600)
        #endif
        .privacyMask()
        .modifier(MacWindowBridge(store: store))
        #if os(macOS)
        .environment(\.presentMacErrorInfo, { store.send(.presentation(.presentErrorInfo($0))) })
        #endif
        .onChange(of: store.settingState.standaloneLogin == nil, initial: true) { _, isNil in
            if isNil, !didLogin {
                store.send(.setting(.prepareStandaloneLogin))
            }
        }
        .onChange(of: didLogin) { _, loggedIn in
            if loggedIn {
                closeWindow()
            }
        }
        #if os(macOS)
        .onExitCommand(perform: closeWindow)
        #endif
    }

    private func closeWindow() {
        #if os(macOS)
        dismissWindow(id: MacWindowSceneID.login)
        #else
        dismiss()
        #endif
    }
}

public typealias MacLoginWindowHost = MacLoginWindowRootView

public struct MacErrorInfoWindowRootView: View {
    @Environment(\.dismiss) private var dismiss
    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        Group {
            if let errorInfo = launch.store.activeMacErrorInfo {
                ErrorInfoView(errorInfo: errorInfo)
                    .privacyMask()
            } else {
                ContentUnavailableView {
                    Label(.error, systemSymbol: .exclamationmarkTriangle)
                }
            }
        }
        .frame(minWidth: 460, minHeight: 380)
        #if os(macOS)
        .onExitCommand(perform: { dismiss() })
        #endif
    }
}

public struct MacNewDawnWindowRootView: View {
    @Environment(\.dismiss) private var dismiss
    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    public var body: some View {
        Group {
            if let greeting = launch.store.activeMacNewDawn {
                NewDawnView(greeting: greeting)
                    .privacyMask()
            } else {
                EmptyView()
            }
        }
        .frame(width: 480, height: 540)
        #if os(macOS)
        .onExitCommand(perform: { dismiss() })
        #endif
    }
}
