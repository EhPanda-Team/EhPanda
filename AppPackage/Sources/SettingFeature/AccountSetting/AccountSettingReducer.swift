public import AppComponents
public import AppModels
import AppTools
import ClipboardClient
public import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
public import ImageLimitFeature
import Resources

@Reducer
public struct AccountSettingReducer: Sendable {
    public enum Dialog: Equatable, Sendable {
        case confirmLogout
    }

    // Pushes handled by SettingReducer, which owns the Setting navigation stack.
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case pushLogin
        case pushEhSetting
        case pushBlockedUsers
        case pushFilterRules
        /// The Website picker chose the other host; Setting reads My Tags there.
        case galleryHostChanged
        case pushMyTags
    }

    private enum CancelID { case observeCookies }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var confirmationDialog: ConfirmationDialogState<Dialog>?
        @Presents public var toast: AppAlertState<Never>?
        public var ehCookiesState: CookiesState = .empty(.ehentai)
        public var exCookiesState: CookiesState = .empty(.exhentai)
        public var imageLimit = ImageLimitReducer.State()
        public var wasLoggedIn = false
        @Shared(.setting) public var setting: Setting
        @Shared(.user) public var user: User

        /// The host the Website picker shows; get-only, so the picker binds through `galleryHostChanged`.
        public var galleryHost: GalleryHost { setting.galleryHost }

        public init() {}
    }

    public enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case toast(PresentationAction<Never>)
        case confirmationDialog(PresentationAction<Dialog>)
        case imageLimit(ImageLimitReducer.Action)
        case delegate(Delegate)
        case onPresented
        case logoutButtonTapped
        case onLogoutConfirmButtonTapped
        case loadCookies
        case copyCookies(GalleryHost)
        case galleryHostChanged(GalleryHost)
    }

    @Dependency(\.clipboardClient) private var clipboardClient
    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        Scope(\.imageLimit, action: \.imageLimit, ImageLimitReducer.init)

        BindingReducer()
            .onChange(of: \.ehCookiesState) { _, state in
                .run(operation: { [value = state.ehCookiesState] _ in cookieClient.setCookies(state: value) })
            }
            .onChange(of: \.exCookiesState) { _, state in
                .run(operation: { [value = state.exCookiesState] _ in cookieClient.setCookies(state: value) })
            }

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .toast:
                return .none

            case .galleryHostChanged(let host):
                guard host != state.galleryHost else { return .none }
                state.$setting.withLock({ $0.galleryHost = host })
                if cookieClient.didLogin {
                    return .merge(
                        .send(.delegate(.galleryHostChanged)),
                        .send(.imageLimit(.refresh(host: host)))
                    )
                }
                return .send(.delegate(.galleryHostChanged))

            case .imageLimit(.delegate(.purchaseSucceeded(_, let updatedStatus))):
                state.toast = .success(caption: .ImageLimit.purchaseSucceeded)
                state.$user.withLock {
                    $0.galleryPoints = String(updatedStatus.balances.galleryPoints)
                    $0.credits = String(updatedStatus.balances.credits)
                }
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })

            case .imageLimit(.delegate(.purchaseFailed(let title, let message))):
                state.toast = .error(title: title, caption: message)
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })

            case .imageLimit:
                return .none

            case .delegate:
                return .none

            // Fires once, when SettingReducer pushes this screen. It does not need to re-fire on the
            // way back from the login/logout flows: the jar subscription below outlives those pushes
            // (the element stays on the stack, so its effects are not cancelled) and reloads the
            // cookie rows on every jar change, while the login/logout state on screen is read live
            // from `@SharedReader(.didLogin)`, which the same jar feeds.
            case .onPresented:
                let isLoggedIn = cookieClient.didLogin
                state.wasLoggedIn = isLoggedIn
                let observeEffect: Effect<Action> = .merge(
                    .send(.loadCookies),
                    .run { send in
                        for await _ in cookieClient.cookiesDidChange() {
                            await send(.loadCookies)
                        }
                    }
                    .cancellable(id: CancelID.observeCookies, cancelInFlight: true)
                )
                guard isLoggedIn else {
                    return observeEffect
                }
                return .merge(
                    observeEffect,
                    .send(.imageLimit(.refresh(host: state.galleryHost)))
                )

            case .logoutButtonTapped:
                state.confirmationDialog = ConfirmationDialogState(titleVisibility: .hidden) {
                    TextState(localized: .logout)
                } actions: {
                    ButtonState(role: .destructive, action: .confirmLogout) {
                        TextState(localized: .logout)
                    }
                    ButtonState(role: .cancel) {
                        TextState(localized: .RLocalizable.cancel)
                    }
                } message: {
                    TextState(localized: .logoutDescription)
                }
                return .none

            case .confirmationDialog(.presented(.confirmLogout)):
                return .send(.onLogoutConfirmButtonTapped)

            case .confirmationDialog:
                return .none

            // Kept as a no-op trigger: SettingReducer pattern-matches this case to clear the jar
            // and reset the shared user; the cookiesDidChange subscription above then reloads this
            // screen once the clear actually lands. (An eager `.send(.loadCookies)` here raced the
            // parent's `.run` clear effect and snapshotted the pre-logout cookies.)
            case .onLogoutConfirmButtonTapped:
                return .none

            case .loadCookies:
                state.ehCookiesState.applyJarSnapshot(cookieClient.loadCookiesState(host: .ehentai))
                state.exCookiesState.applyJarSnapshot(cookieClient.loadCookiesState(host: .exhentai))
                let isLoggedIn = cookieClient.didLogin
                let previous = state.wasLoggedIn
                state.wasLoggedIn = isLoggedIn
                if !previous, isLoggedIn {
                    return .send(.imageLimit(.refresh(host: state.galleryHost)))
                }
                if previous, !isLoggedIn {
                    return .send(.imageLimit(.resetForSignedOut))
                }
                return .none

            case .copyCookies(let host):
                state.toast = .copiedToClipboardSucceeded
                let cookiesDescription = cookieClient.getCookiesDescription(host: host)
                return .merge(
                    .run(operation: { _ in clipboardClient.saveText(cookiesDescription) }),
                    .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                )

            }
        }
        .ifLet(\.$confirmationDialog, action: \.confirmationDialog)
        .ifLet(\.$toast, action: \.toast)
    }
}

// Echo-guard. The jar notifies for this screen's own write-backs too: every keystroke commits
// through the `.onChange` → `setCookies` path, which trims whitespace before writing. Reloading on
// that echo would replace the focused TextField's text — dropping a just-typed trailing space and
// jumping the cursor. So each cookie buffer only accepts a jar snapshot its own pending write-back
// could NOT have produced. Guarding per cookie (not per host) keeps an external igneous refresh
// from clobbering a concurrently-edited sibling field; the key comparison forces the very first
// load over the keyless `.empty` placeholder state.
extension CookiesState {
    fileprivate mutating func applyJarSnapshot(_ fresh: CookiesState) {
        igneous.applyJarSnapshot(fresh.igneous)
        memberID.applyJarSnapshot(fresh.memberID)
        passHash.applyJarSnapshot(fresh.passHash)
    }
}

extension CookieState {
    fileprivate mutating func applyJarSnapshot(_ fresh: CookieState) {
        guard key != fresh.key
            || editingText.trimmingCharacters(in: .whitespaces) != fresh.value.rawValue
        else { return }
        self = fresh
    }
}
