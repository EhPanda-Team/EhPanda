import ApplicationClient
public import AppModels
public import ComposableArchitecture
import CookieClient
import DFClient
import EhSettingClient
import FileClient
public import Foundation
import HapticsClient
import LibraryClient
import MyTagsClient
public import ReadingFeature
public import ReadingSettingFeature
public import Sharing

@Reducer
public struct SettingReducer: Sendable {
    // The top-level Setting screens listed in the root menu. Each maps 1:1 to a `SettingPath`
    // element that `settingRowTapped` appends when its row is tapped.
    public enum RootScreen: Int, Equatable, Hashable, Identifiable, CaseIterable, Sendable {
        public var id: Int { rawValue }

        case account
        case general
        case appearance
        case download
        case reading
        case laboratory
        case about

        var pathElement: SettingPath.State {
            switch self {
            case .account:
                return .account(.init())
            case .general:
                return .general(.init())
            case .appearance:
                return .appearance(.init())
            case .download:
                return .download(.init())
            case .reading:
                return .reading(.init())
            case .laboratory:
                return .laboratory(.init())
            case .about:
                return .about(.init())
            }
        }
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case openLoginWindow
        case dismissLoginWindow
        case openErrorInfoWindow(ErrorInfo)
        case openMacReader(ReadingReducer.State)
    }

    @ObservableState
    public struct State: Equatable {
        // `setting` is stored directly in `@Shared(.setting)`. The parent only reads it for launch
        // reconciliation and its non-binding syncs (e.g. `syncAppIconTypeDone`); each Setting screen
        // reads and writes it through its own `@Shared`/`@SharedReader`, so there is no working copy and
        // no `.binding` cascade here. `user` is likewise shared. `tagTranslator` is derived,
        // re-downloadable data: it lives in memory only and is rebuilt at launch from the cached raw
        // JSON; only its thin `tagTranslatorInfo` metadata persists (see `AppSharedKeys`). Not `Sendable`: its stack
        // holds the gallery drill-down, whose states are not (P-3 of quick 261126-wzj).
        @Shared(.setting) public var setting: Setting
        @Shared(.tagTranslator) public var tagTranslator: TagTranslator
        @Shared(.tagTranslatorInfo) public var tagTranslatorInfo: TagTranslatorInfo
        @Shared(.user) public var user: User
        @Shared(.greeting) public var greeting: Greeting?
        @Shared(.favoriteMarks) public var favoriteMarks: [String: FavoriteMark]
        @Shared(.siteProfileCopy) public var siteProfileCopy: SiteProfileCopyState

        public var hasLoadedInitialSetting = false
        public var isSyncingEhProfile = false

        public var path = StackState<SettingPath.State>()
        /// Selected screen in the split-view Settings sidebar on macOS and visionOS.
        public var selectedMacScreen: RootScreen = .account
        /// Optional projection for platforms whose `List(selection:)` requires an optional binding.
        public var selectedSidebarScreen: RootScreen? {
            selectedMacScreen
        }
        public var macAccount = AccountSettingReducer.State()
        public var macGeneral = GeneralSettingReducer.State()
        public var macAppearance = AppearanceSettingReducer.State()
        public var macReading = ReadingSettingReducer.State()
        public var macLaboratory = LaboratorySettingReducer.State()
        public var macAbout = AboutReducer.State()
        @Presents public var standaloneLogin: LoginReducer.State?
        public var macLoginWindowRequestID = 0
        public var usesMacWindowRouting: Bool
        public var usesSplitViewSettings: Bool
        public var presentsLoginAsSheet: Bool
        public var tagTranslatorLoadingState: LoadingState = .idle

        public init(
            usesMacWindowRouting: Bool? = nil,
            usesSplitViewSettings: Bool? = nil,
            presentsLoginAsSheet: Bool? = nil
        ) {
            let resolvedMacWindowRouting: Bool
            if let usesMacWindowRouting {
                resolvedMacWindowRouting = usesMacWindowRouting
            } else {
                #if os(macOS)
                resolvedMacWindowRouting = true
                #else
                resolvedMacWindowRouting = false
                #endif
            }
            self.usesMacWindowRouting = resolvedMacWindowRouting

            if let usesSplitViewSettings {
                self.usesSplitViewSettings = usesSplitViewSettings
            } else if let usesMacWindowRouting {
                self.usesSplitViewSettings = usesMacWindowRouting
            } else {
                #if os(macOS) || os(visionOS)
                self.usesSplitViewSettings = true
                #else
                self.usesSplitViewSettings = false
                #endif
            }

            if let presentsLoginAsSheet {
                self.presentsLoginAsSheet = presentsLoginAsSheet
            } else if usesMacWindowRouting != nil {
                self.presentsLoginAsSheet = false
            } else {
                #if os(visionOS)
                self.presentsLoginAsSheet = true
                #else
                self.presentsLoginAsSheet = false
                #endif
            }
        }

        mutating func setGreeting(_ newGreeting: Greeting) {
            $greeting.withLock({ $0.mergeNewer(newGreeting) })
        }

        mutating func updateUser(_ user: User) {
            $user.withLock { current in
                if let displayName = user.displayName {
                    current.displayName = displayName
                }
                if let avatarURL = user.avatarURL {
                    current.avatarURL = avatarURL
                }
                if let galleryPoints = user.galleryPoints,
                   let credits = user.credits {
                    current.galleryPoints = galleryPoints
                    current.credits = credits
                }
            }
        }
    }

    public enum Action {
        case delegate(Delegate)
        case path(StackActionOf<SettingPath>)
        case settingRowTapped(RootScreen)
        case selectMacScreen(RootScreen)
        case selectSidebarScreen(RootScreen?)
        case prepareStandaloneLogin
        case pushLogin
        case macAccount(AccountSettingReducer.Action)
        case macGeneral(GeneralSettingReducer.Action)
        case macAppearance(AppearanceSettingReducer.Action)
        case macReading(ReadingSettingReducer.Action)
        case macLaboratory(LaboratorySettingReducer.Action)
        case macAbout(AboutReducer.Action)
        case standaloneLogin(PresentationAction<LoginReducer.Action>)

        case syncAppIconType
        case syncAppIconTypeDone(String?)
        case syncUserInterfaceStyle

        case loadUserSettings
        case loadUserSettingsDone
        case fetchIgneous
        case fetchIgneousDone(Result<HTTPURLResponse, AppError>)
        case fetchUserInfo
        case fetchUserInfoDone(Result<User, AppError>)
        case fetchGreeting
        case fetchGreetingDone(Result<Greeting, AppError>)
        case fetchTagTranslator
        case fetchTagTranslatorDone(Result<TagTranslator, AppError>)
        case rebuildTagTranslator
        case tagTranslatorRebuilt(TagTranslator)
        case fetchEhProfileIndex
        case fetchEhProfileIndexDone(
            host: GalleryHost,
            memberID: String,
            result: Result<SiteProfileSnapshot, AppError>
        )
        case createDefaultEhProfile(host: GalleryHost, memberID: String)
        case createDefaultEhProfileDone(host: GalleryHost, memberID: String, result: Result<EhSetting, AppError>)
        case applyCopiedEhProfileSettings(
            host: GalleryHost,
            memberID: String,
            targetProfile: EhProfile,
            fields: [SiteProfileFormField]
        )
        case applyCopiedEhProfileSettingsDone(host: GalleryHost, memberID: String, result: Result<Void, AppError>)
        case fetchFavoriteCategories
        case fetchFavoriteCategoriesDone(Result<[Int: String], AppError>)
        case fetchMyTags
        case fetchMyTagsDone(Result<MyTagsResponse, AppError>)
        case igneousRefreshed
    }

    @Dependency(\.applicationClient) var applicationClient
    @Dependency(\.libraryClient) var libraryClient
    @Dependency(\.cookieClient) var cookieClient
    @Dependency(\.fileClient) var fileClient
    @Dependency(\.dfClient) var dfClient
    @Dependency(\.ehSettingClient) var ehSettingClient
    @Dependency(\.myTagsClient) var myTagsClient

    public init() {}

    public var body: some Reducer<State, Action> { reducerBody }
}
