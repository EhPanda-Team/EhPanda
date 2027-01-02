import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import EhSettingClient
import FileClient
import Foundation
import GalleryFeature
import ImageLimitFeature
import LibraryClient
import MyTagsClient
import NetworkingFeature
import OSLogExt
import ReadingSettingFeature

private let logger = Logger(category: .init(describing: SettingReducer.self))

private enum CancelID {
    case siteProfileSync
}

extension SettingReducer {
    @ReducerBuilder<State, Action>
    var reducerBody: some Reducer<State, Action> {
        Scope(\.macAccount, action: \.macAccount, AccountSettingReducer.init)
        Scope(\.macGeneral, action: \.macGeneral, GeneralSettingReducer.init)
        Scope(\.macAppearance, action: \.macAppearance, AppearanceSettingReducer.init)
        Scope(\.macReading, action: \.macReading, ReadingSettingReducer.init)
        Scope(\.macLaboratory, action: \.macLaboratory, LaboratorySettingReducer.init)
        Scope(\.macAbout, action: \.macAbout, AboutReducer.init)

        // No `BindingReducer`: every Setting screen writes `setting` through its own `@Shared`, so the
        // parent never sees a `.binding` action. Per-edit side effects live in each screen's reducer,
        // and cross-field invariants live on the `Setting` model, so every write path stays consistent.
        Reduce { state, action in
            switch action {
            case .delegate:
                return .none

            case .settingRowTapped(let screen):
                return present(&state, screen.pathElement)

            case .selectMacScreen(let screen):
                state.selectedMacScreen = screen
                state.path.removeAll()
                return macScreenInitializationEffect(for: screen)

            case .selectSidebarScreen(let screen):
                guard let screen else {
                    return .none
                }
                state.selectedMacScreen = screen
                state.path.removeAll()
                return macScreenInitializationEffect(for: screen)

            case .prepareStandaloneLogin:
                if state.standaloneLogin == nil {
                    state.standaloneLogin = .init()
                }
                return .none

            case .pushLogin:
                return handlePushLogin(&state)

            case .path(.element(id: _, action: .account(.delegate(let delegate)))):
                return handleAccountDelegate(delegate, state: &state)

            case .macAccount(.delegate(let delegate)):
                return handleAccountDelegate(delegate, state: &state)

            case .path(.element(id: _, action: .myTags(.delegate(.pushLogin)))):
                return handlePushLogin(&state)

            // Show Galleries on My Tags pushes Detail Search for the tag on this stack, in the Settings sheet on iPad
            // (J-1 of quick 261126-wzj).
            case .path(.element(id: _, action: .myTags(.delegate(.showGalleries(let keyword))))):
                return present(&state, .gallery(.gallerySearch(.init(keyword: keyword))))

            case .path(.element(id: _, action: .general(.delegate(let delegate)))):
                return handleGeneralDelegate(delegate, state: &state)

            case .macGeneral(.delegate(let delegate)):
                return handleGeneralDelegate(delegate, state: &state)

            case .path(.element(id: _, action: .appearance(.delegate(.pushAppIcon)))):
                return present(&state, .appIcon(.init()))

            case .macAppearance(.delegate(.pushAppIcon)):
                return present(&state, .appIcon(.init()))

            // The gallery drill-down on this stack, as on Home's (quick 261126-wzj): a vote's answer goes to the
            // detail's own copy of the comment, a comment action reads the detail again, and every other push follows
            // `GalleryNavigation`.
            case let .path(.element(
                id: _, action: .gallery(.comments(.delegate(.commentVoted(gid, commentID, score, vote))))
            )):
                guard let id = state.path.galleryDetailID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.gallery(
                    .applyCommentVote(commentID: commentID, score: score, vote: vote)
                )))))

            case let .path(.element(id: _, action: .gallery(.comments(.delegate(.performedCommentAction(gid)))))):
                guard let id = state.path.galleryDetailID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.gallery(.fetchGalleryDetail)))))

            case let .path(.element(id: _, action: .gallery(galleryAction))):
                if let readingState = GalleryNavigation.macReaderState(for: galleryAction) {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                if GalleryNavigation.requestsLogin(for: galleryAction) {
                    return handlePushLogin(&state)
                }
                guard let next = GalleryNavigation.nextScreen(for: galleryAction) else { return .none }
                return present(&state, .gallery(next))

            // Dismissal interception, the teardown counterpart of `present`. `forEach` runs this
            // reducer *before* it pops the element, so the popped screen's final state is still
            // readable here — and the effect must run in the parent, since the child's own effects
            // are cancelled by the pop. Persisting the profile the user was last viewing is
            // EhSetting's only teardown work; every other screen needs none, because TCA's
            // pop-cancellation is the whole of it.
            case .path(.popFrom(let id)):
                guard case .ehSetting(let ehSettingState) = state.path[id: id],
                      let profileSet = ehSettingState.ehSetting?.ehpandaProfile?.value
                else { return .none }
                let hostURL = state.setting.galleryHost.url
                return .run { _ in
                    cookieClient.setOrEditCookie(
                        for: hostURL, key: Defaults.Cookie.selectedProfile, value: String(profileSet)
                    )
                }

            case .syncAppIconType:
                #if os(visionOS)
                return .none
                #else
                return .run { send in
                    await send(.syncAppIconTypeDone(await applicationClient.alternateIconName()))
                }
                #endif

            case .syncAppIconTypeDone(let iconName):
                state.$setting.withLock({ $0.appIconType = .matching(alternateIconName: iconName) })
                return .none

            case .syncUserInterfaceStyle:
                let style = state.setting.preferredColorScheme.userInterfaceStyle
                return .run(operation: { _ in await applicationClient.setUserInterfaceStyle(style) })

            case .loadUserSettings:
                // `setting`/`user`/`tagTranslator` are all @Shared (auto-loaded).
                return handleLoadUserSettings(&state)

            case .loadUserSettingsDone:
                state.hasLoadedInitialSetting = true
                if state.usesSplitViewSettings {
                    return macScreenInitializationEffect(for: state.selectedMacScreen)
                }
                return .none

            case .createDefaultEhProfile(let host, let memberID):
                guard cookieClient.didLogin else {
                    state.isSyncingEhProfile = false
                    return .none
                }
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await ehSettingClient.performProfileAction(host, .create, "EhPanda", nil)
                    }
                    await send(.createDefaultEhProfileDone(host: host, memberID: memberID, result: result))
                }
                .cancellable(id: CancelID.siteProfileSync, cancelInFlight: true)

            case let .createDefaultEhProfileDone(host, memberID, result):
                return handleCreateDefaultEhProfileDone(&state, host: host, memberID: memberID, result: result)

            case let .applyCopiedEhProfileSettings(host, memberID, targetProfile, fields):
                guard cookieClient.didLogin else {
                    state.isSyncingEhProfile = false
                    return .none
                }
                return .run { send in
                    let result: Result<Void, AppError>
                    do throws(AppError) {
                        cookieClient.setOrEditCookie(
                            for: host.url,
                            key: Defaults.Cookie.selectedProfile,
                            value: String(targetProfile.value)
                        )
                        if !targetProfile.isSelected {
                            let switched = try await ehSettingClient.performProfileAction(
                                host, nil, nil, targetProfile.value
                            )
                            guard switched.ehpandaProfile?.isSelected == true else {
                                throw AppError.parseFailed
                            }
                        }
                        let submitted = try await ehSettingClient.submitRawChanges(host, fields)
                        guard submitted.ehpandaProfile?.isSelected == true,
                              submitted.matchesCopiedSettings(from: fields)
                        else {
                            throw AppError.parseFailed
                        }
                        result = .success(())
                    } catch {
                        result = .failure(error)
                    }
                    await send(
                        .applyCopiedEhProfileSettingsDone(
                            host: host,
                            memberID: memberID,
                            result: result
                        )
                    )
                }
                .cancellable(id: CancelID.siteProfileSync, cancelInFlight: true)

            case let .applyCopiedEhProfileSettingsDone(host, memberID, result):
                return handleApplyCopiedEhProfileSettingsDone(
                    &state,
                    host: host,
                    memberID: memberID,
                    result: result
                )

            case .fetchIgneous:
                guard cookieClient.didLogin else { return .none }
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await IgneousRequest().response()
                    }
                    await send(.fetchIgneousDone(result))
                }

            case .fetchIgneousDone(let result):
                if case .success(let response) = result {
                    return .run { send in
                        logger.notice("Igneous token refreshed.")
                        cookieClient.setCredentials(response: response)
                        await send(.igneousRefreshed)
                    }
                }
                return .merge(
                    .run { _ in logger.notice("Igneous refresh failed.") },
                    .send(.igneousRefreshed)
                )

            case .fetchUserInfo:
                guard cookieClient.didLogin else { return .none }
                let uid = cookieClient
                    .getCookie(state.setting.galleryHost.url, Defaults.Cookie.ipbMemberId).rawValue
                if !uid.isEmpty {
                    return .run { send in
                        let result = await Result.Swift::init { () async throws(AppError) in
                            try await UserInfoRequest(uid: uid).response()
                        }
                        await send(.fetchUserInfoDone(result))
                    }
                }
                return .none

            case .fetchUserInfoDone(let result):
                if case .success(let user) = result {
                    state.updateUser(user)
                }
                return .none

            case .fetchGreeting:
                return handleFetchGreeting(&state)

            case .fetchGreetingDone(let result):
                switch result {
                case .success(let greeting):
                    state.setGreeting(greeting)
                case .failure(let error):
                    if case .parseFailed = error {
                        var greeting = Greeting()
                        greeting.updateTime = Date()
                        state.setGreeting(greeting)
                    }
                }
                return .none

            case .fetchTagTranslator:
                return handleFetchTagTranslator(&state)

            case .fetchTagTranslatorDone(let result):
                state.tagTranslatorLoadingState = .idle
                switch result {
                case .success(let tagTranslator):
                    state.$tagTranslator.withLock({ $0 = tagTranslator })
                    state.$tagTranslatorInfo.withLock {
                        $0 = TagTranslatorInfo(
                            language: tagTranslator.language,
                            digest: tagTranslator.digest,
                            hasCustomTranslations: tagTranslator.hasCustomTranslations
                        )
                    }
                case .failure(let error):
                    state.tagTranslatorLoadingState = .failed(error)
                }
                return .none

            // Offline rebuild of the in-memory table from the cached raw JSON described by the
            // persisted metadata (custom import → Application Support, remote → Caches), THEN the
            // remote update check. Sequenced in one effect so the (slower) network fetch can't land a
            // fresh table and metadata only to be overwritten by a rebuild that captured stale info.
            case .rebuildTagTranslator:
                let info = state.tagTranslatorInfo
                return .run { send in
                    do throws(AppError) {
                        let tagTranslator = try fileClient.loadCachedTagTranslator(info)
                        await send(.tagTranslatorRebuilt(tagTranslator))
                    } catch {
                        // A missing or invalid cache recovers through the remote fetch below.
                    }
                    await send(.fetchTagTranslator)
                }

            case .tagTranslatorRebuilt(let tagTranslator):
                state.$tagTranslator.withLock({ $0 = tagTranslator })
                return .none

            case .fetchEhProfileIndex:
                guard cookieClient.didLogin, !state.isSyncingEhProfile else { return .none }
                state.isSyncingEhProfile = true
                let host = state.setting.galleryHost
                let alternateHost: GalleryHost = host == .ehentai ? .exhentai : .ehentai
                let primaryID = cookieClient.apiuid(host: host)
                let memberID = primaryID.isEmpty ? cookieClient.apiuid(host: alternateHost) : primaryID
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await ehSettingClient.fetchProfileSnapshot(host)
                    }
                    await send(.fetchEhProfileIndexDone(host: host, memberID: memberID, result: result))
                }
                .cancellable(id: CancelID.siteProfileSync, cancelInFlight: true)

            case let .fetchEhProfileIndexDone(host, memberID, result):
                return handleFetchEhProfileIndexDone(&state, host: host, memberID: memberID, result: result)

            case .fetchFavoriteCategories:
                guard cookieClient.didLogin else { return .none }
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await FavoriteCategoriesRequest(host: host).response()
                    }
                    await send(.fetchFavoriteCategoriesDone(result))
                }

            case .fetchFavoriteCategoriesDone(let result):
                if case .success(let categories) = result {
                    state.$user.withLock({ $0.favoriteCategories = categories })
                }
                return .none

            case .fetchMyTags:
                guard cookieClient.didLogin else { return .none }
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.fetchMyTags(host)
                    }
                    await send(.fetchMyTagsDone(result))
                }

            // The cache keeps the tag sets and the set last chosen on My Tags; the edit API's credentials stay with
            // the My Tags page, which fetches its own. A failed fetch keeps the cache it had.
            case .fetchMyTagsDone(let result):
                if case .success(let response) = result {
                    state.$user.withLock({ $0.myTags = response.myTags.selecting($0.myTags?.selectedTagSetID) })
                }
                return .none

            // Login is a top-level stack element; it self-dismisses on success while Setting runs
            // the post-login setup. A My Tags page on the stack reads every set again too (W-5 of quick
            // 261126-wzf): a session the site ended leaves its cookies in place, so the page's own watch for a
            // sign-in, which waits for them to arrive, never fires.
            case .path(.element(id: _, action: .login(.loginDone))):
                return handleLoginDone(&state)

            case .standaloneLogin(.dismiss):
                return state.usesMacWindowRouting ? .send(.delegate(.dismissLoginWindow)) : .none

            case .path(.element(id: _, action: .account(.onLogoutConfirmButtonTapped))),
                 .macAccount(.onLogoutConfirmButtonTapped):
                return handleLogout(&state)

            case .path(.element(id: _, action: .general(.onTranslationsFilePicked(let url)))),
                 .macGeneral(.onTranslationsFilePicked(let url)):
                return handleTranslationsFilePicked(url)

            case .path(.element(id: _, action: .general(.onRemoveCustomTranslations))),
                 .macGeneral(.onRemoveCustomTranslations):
                return handleRemoveCustomTranslations(&state)

            case .igneousRefreshed:
                return .none

            case .path, .macAccount, .macGeneral, .macAppearance, .macReading,
                 .macLaboratory, .macAbout, .standaloneLogin:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
        .ifLet(\.$standaloneLogin, action: \.standaloneLogin, destination: LoginReducer.init)

        // Runs after `LoginReducer` has applied any credentials from `.loginDone` to the cookie jar.
        Reduce { state, action in
            switch action {
            case .standaloneLogin(.presented(.loginDone)):
                guard cookieClient.didLogin else { return .none }
                return .merge(
                    handleLoginDone(&state),
                    .send(.macAccount(.loadCookies))
                )

            case .standaloneLogin(.presented(.presentErrorInfo(let errorInfo)))
                where state.usesMacWindowRouting:
                state.standaloneLogin?.destination = nil
                return .send(.delegate(.openErrorInfoWindow(errorInfo)))

            default:
                return .none
            }
        }
    }

    // Push a screen and start it in one step, so a new Setting screen can't be added with its load
    // silently unpaired: the load action is declared once on `SettingPath.State.onPresentedAction`
    // and every push site here picks it up. A deduped push starts nothing.
    private func present(_ state: inout State, _ element: SettingPath.State) -> Effect<Action> {
        guard let id = state.path.appendGuardingDuplicate(element),
              let action = element.onPresentedAction
        else { return .none }
        return .send(.path(.element(id: id, action: action)))
    }

    private func handlePushLogin(_ state: inout State) -> Effect<Action> {
        if state.usesMacWindowRouting {
            state.standaloneLogin = .init()
            state.macLoginWindowRequestID += 1
            return .send(.delegate(.openLoginWindow))
        }
        if state.presentsLoginAsSheet {
            state.standaloneLogin = .init()
            return .none
        }
        return present(&state, .login(.init()))
    }

    private func handleAccountDelegate(
        _ delegate: AccountSettingReducer.Delegate,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case .pushLogin:
            return handlePushLogin(&state)
        case .pushEhSetting:
            return present(&state, .ehSetting(.init()))
        case .pushBlockedUsers:
            return present(&state, .blockedUsers(.init()))
        case .pushFilterRules:
            return present(&state, .filterRules(.init()))
        case .galleryHostChanged:
            state.isSyncingEhProfile = false
            return .merge(
                .cancel(id: CancelID.siteProfileSync),
                .send(.fetchMyTags),
                .send(.fetchEhProfileIndex)
            )
        case .pushMyTags:
            return present(&state, .myTags(.init()))
        }
    }

    private func handleGeneralDelegate(
        _ delegate: GeneralSettingReducer.Delegate,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case .pushAppActivityLogs:
            return present(&state, .appActivityLogs(.init()))
        case .enableTagsExtensionChanged:
            return state.setting.enableTagsExtension ? .send(.rebuildTagTranslator) : .none
        }
    }

    private func handleLoginDone(_ state: inout State) -> Effect<Action> {
        let myTagsReads = state.path.ids
            .filter({ state.path[id: $0]?.is(\.myTags) == true })
            .map({ Effect<Action>.send(.path(.element(id: $0, action: .myTags(.fetchMyTags)))) })
        return .merge(
            .run(operation: { _ in cookieClient.removeYay() }),
            .run(operation: { _ in cookieClient.syncExCookies() }),
            .run(operation: { _ in cookieClient.fulfillAnotherHostField() }),
            .send(.fetchIgneous),
            .send(.fetchUserInfo),
            .send(.fetchFavoriteCategories),
            .send(.fetchMyTags),
            .send(.fetchEhProfileIndex),
            .merge(myTagsReads)
        )
    }

    private func handleLogout(_ state: inout State) -> Effect<Action> {
        state.$user.withLock({ $0 = User() })
        state.$favoriteMarks.withLock({ $0.removeAll() })
        state.$siteProfileCopy.withLock({ $0 = SiteProfileCopyState() })
        state.isSyncingEhProfile = false
        let resetPushedAccounts = state.path.ids
            .filter({ state.path[id: $0]?.is(\.account) == true })
            .map({ Effect<Action>.send(.path(.element(id: $0, action: .account(.imageLimit(.resetForSignedOut))))) })
        return .merge(
            .cancel(id: CancelID.siteProfileSync),
            .send(.macAccount(.imageLimit(.resetForSignedOut))),
            .merge(resetPushedAccounts),
            .run(operation: { _ in cookieClient.clearAll() }),
            .run(operation: { _ in await libraryClient.removeAllCachedImages() }),
            .run { _ in logger.notice("Logged out.") }
        )
    }

    private func handleTranslationsFilePicked(_ url: URL) -> Effect<Action> {
        .run { send in
            let result = await fileClient.importTagTranslator(url)
            await send(.fetchTagTranslatorDone(result))
        }
    }

    private func handleRemoveCustomTranslations(_ state: inout State) -> Effect<Action> {
        // Drop the custom table from memory, metadata, and disk; the launch/remote flow refills
        // it. FileClient owns the path, so the file lifecycle stays behind one module.
        state.$tagTranslator.withLock({ $0 = TagTranslator() })
        state.$tagTranslatorInfo.withLock({ $0.hasCustomTranslations = false })
        return .run { send in
            do throws(AppError) {
                try fileClient.removeCustomTranslations()
            } catch {
                await send(.fetchTagTranslatorDone(.failure(error)))
            }
        }
    }

    private func macScreenInitializationEffect(for screen: RootScreen) -> Effect<Action> {
        switch screen {
        case .account:
            return .send(.macAccount(.onPresented))
        case .general:
            return .merge(
                .send(.macGeneral(.calculateWebImageDiskCache)),
                .send(.macGeneral(.refreshAutomaticUpdates))
            )
        case .about:
            return .send(.macAbout(.fetchCodeContributors))
        case .appearance, .download, .reading, .laboratory:
            return .none
        }
    }
}
