import AppComponents
@testable import AppFeature
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import Foundation
@testable import HomeFeature
import ImageLimitClient
import ImageLimitFeature
import OSLog
import ReadingSettingFeature
@testable import SettingFeature
import SwiftUI
import UIKit
import VisualSnapshotSupport
import XCTest

@MainActor
enum SettingsScenarios {
    // MARK: Settings stack

    /// The Settings tab: its root, with `pages` pushed on its stack as the root's rows and the pages' own links push
    /// them. Each `actions` entry is sent to the page at its index once the stack is built, as the page's own
    /// presentation or a user's tap on it would send it. `tap`, the user's tap that presents a dialog, is sent last,
    /// once its row is on screen (``RevealStep/tap(_:)``).
    static func settings(
        _ pages: [SettingPath.State], actions: [(Int, SettingPath.Action)] = [],
        tap: (page: Int, action: SettingPath.Action)? = nil,
        imageLimitClient: ImageLimitClient = .noop
    ) -> AnyView {
        var state = SettingReducer.State()
        state.path = StackState(pages)
        let store = Store(initialState: state, reducer: SettingReducer.init) {
            $0.imageLimitClient = imageLimitClient
        }
        let ids = Array(store.path.ids)
        for (index, action) in actions {
            guard let id = ids.dropFirst(index).first else { continue }
            store.send(.path(.element(id: id, action: action)))
        }
        if let tap, let id = ids.dropFirst(tap.page).first {
            RevealStep.tap { store.send(.path(.element(id: id, action: tap.action))) }
        }
        return AnyView(SettingView(store: store))
    }

    /// A signed-in member's jar, as Account shows it to a real member: the synthetic member ID, pass hash and
    /// igneous, each read as a valid cookie.
    nonisolated static var memberCookies: CookieClient {
        .testing(
            memberID: SettingsFixtures.cookieMemberID, passHash: SettingsFixtures.cookiePassHash,
            igneous: SettingsFixtures.cookieIgneous
        )
    }

    /// A jar the site no longer honours: each cookie holds the placeholder it sets in place of one it withholds, so
    /// Account shows every cookie marked invalid while the app still counts the member as signed in.
    nonisolated static var withheldCookies: CookieClient {
        .testing(
            memberID: Defaults.Cookie.mystery, passHash: Defaults.Cookie.mystery, igneous: Defaults.Cookie.mystery
        )
    }

    /// About with its five featured code contributors already loaded, so its picture is the list and not the
    /// spinner a fetch still in flight draws. The stack only fetches when an action says so, and none does here.
    static var aboutState: AboutReducer.State {
        var state = AboutReducer.State()
        state.codeContributors = ["aalberrty", "xioxin", "Jimmy-Prime", "vvbbnn00", "remlostime"]
            .enumerated()
            .compactMap({ offset, login in
                URL(string: "https://github.com/\(login)").map({ url in
                    GitHubContributor(id: offset + 1, login: login, htmlURL: url, accountType: "User")
                })
            })
        return state
    }

    /// Account, loaded as the Settings stack loads it when the row is tapped; signed in or out follows the
    /// scenario's cookie client. With `confirmingLogout`, the tap on Log Out is held for the state's step
    /// (``RevealStep/tap(_:)``), which performs it once the window has grown, so the page is built without its dialog
    /// open.
    static func account(confirmingLogout: Bool) -> AnyView {
        settings(
            [.account(.init())], actions: [(0, .account(.onPresented))],
            tap: confirmingLogout ? (page: 0, action: .account(.logoutButtonTapped)) : nil
        )
    }

    enum AccountImageLimitState {
        case normal
        case overLimit
        case ipRestricted
        case error
        case confirmation
    }

    /// Account signed in with deterministic Image Limit status or fetch failure for Phase 30 visual snapshots.
    static func accountImageLimit(_ kind: AccountImageLimitState) -> AnyView {
        var accountState = AccountSettingReducer.State()
        let client: ImageLimitClient
        switch kind {
        case .normal, .confirmation:
            let offer = ImageLimitPurchaseOffer(
                kind: .resetQuota,
                costGP: 1_240,
                formFieldName: "reset_imagelimit",
                formFieldValue: "Reset Quota",
                isDisabledBySite: false
            )
            let status = ImageLimitStatus(
                mode: .accountBased(used: 1_240, limit: 5_000, resetOffer: offer),
                balances: ImageLimitBalances(galleryPoints: 125_000, credits: 42_000)
            )
            accountState.imageLimit = ImageLimitReducer.State(loadState: .loaded(status))
            client = stubbedImageLimitClient(status: status, offer: offer)
        case .overLimit:
            let offer = ImageLimitPurchaseOffer(
                kind: .resetQuota,
                costGP: 5_120,
                formFieldName: "reset_imagelimit",
                formFieldValue: "Reset Quota",
                isDisabledBySite: false
            )
            let status = ImageLimitStatus(
                mode: .accountBased(used: 5_120, limit: 5_000, resetOffer: offer),
                balances: ImageLimitBalances(galleryPoints: 125_000, credits: 42_000)
            )
            accountState.imageLimit = ImageLimitReducer.State(loadState: .loaded(status))
            client = stubbedImageLimitClient(status: status, offer: offer)
        case .ipRestricted:
            let offer = ImageLimitPurchaseOffer(
                kind: .unlock24Hours,
                costGP: 2_000,
                formFieldName: "reset_imagelimit",
                formFieldValue: "24-Hour Unlock",
                isDisabledBySite: false
            )
            let status = ImageLimitStatus(
                mode: .ipBased(isRestricted: true, unlockOffer: offer),
                balances: ImageLimitBalances(galleryPoints: 125_000, credits: 42_000)
            )
            accountState.imageLimit = ImageLimitReducer.State(loadState: .loaded(status))
            client = stubbedImageLimitClient(status: status, offer: offer)
        case .error:
            accountState.imageLimit = ImageLimitReducer.State(loadState: .failed(.networkingFailed))
            client = .failing(statusError: .networkingFailed)
        }
        return settings(
            [.account(accountState)],
            actions: [(0, .account(.onPresented))],
            tap: kind == .confirmation ? (page: 0, action: .account(.imageLimit(.purchaseButtonTapped))) : nil,
            imageLimitClient: client
        )
    }

    private static func stubbedImageLimitClient(
        status: ImageLimitStatus,
        offer: ImageLimitPurchaseOffer
    ) -> ImageLimitClient {
        ImageLimitClient(
            fetchStatus: { _ in status },
            fetchPurchaseQuote: { _, _ in ImageLimitPurchaseQuote(status: status, offer: offer) },
            purchaseResetOrUnlock: { _, _ in status }
        )
    }

    /// Blocked Users over Account, with the synthetic members blocked or with none.
    static func blockedUsers(filled: Bool) -> AnyView {
        if filled {
            @Shared(.blockedCommentUsers) var blockedUsers
            $blockedUsers.withLock { users in
                for member in SettingsFixtures.blockedMembers {
                    users.block(memberID: member.memberID, name: member.name)
                }
            }
        }
        return settings([.account(.init()), .blockedUsers(.init())], actions: [(0, .account(.onPresented))])
    }

    static let filterRulesKeywordID = UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()

    static func seedFilterRules() {
        let rules = [
            SiteFilterRule(kind: .tag, value: "female:catgirl"),
            SiteFilterRule(kind: .uploader, value: "Kudo Eru"),
            SiteFilterRule(kind: .namespace, value: "reclass"),
            SiteFilterRule(id: filterRulesKeywordID, kind: .titleKeyword, value: "sample")
        ].compactMap({ $0 })
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    static func filterRules(filled: Bool) -> AnyView {
        if filled {
            seedFilterRules()
        }
        return settings([.account(.init()), .filterRules(.init())], actions: [(0, .account(.onPresented))])
    }

    enum FilterRuleEditorState {
        case newTag, editKeyword, namespace, uploader, invalidTag, unknownNamespace, duplicate
    }

    static func filterRuleEditor(_ editorState: FilterRuleEditorState) -> AnyView {
        seedFilterRules()
        if editorState == .newTag {
            @Shared(.tagTranslator) var tagTranslator
            $tagTranslator.withLock({ $0 = LibraryScenarios.translator })
        }
        let opening: FilterRulesReducer.Action = editorState == .editKeyword
            ? .editTapped(id: filterRulesKeywordID) : .addTapped
        let steps = filterRuleEditorSteps(editorState).map({ FilterRulesReducer.Action.editor(.presented($0)) })
        let pageActions = ([opening] + steps).map({ (1, SettingPath.Action.filterRules($0)) })
        return settings(
            [.account(.init()), .filterRules(.init())], actions: [(0, .account(.onPresented))] + pageActions
        )
    }

    private static func filterRuleEditorSteps(
        _ editorState: FilterRuleEditorState
    ) -> [FilterRuleEditorReducer.Action] {
        switch editorState {
        case .newTag:
            [.kindChanged(.tag)]
        case .editKeyword:
            []
        case .namespace:
            [.kindChanged(.namespace)]
        case .uploader:
            [.kindChanged(.uploader), .binding(.set(\.text, "NickyMacker"))]
        case .invalidTag:
            [.kindChanged(.tag), .binding(.set(\.text, "catgirl")), .submitted]
        case .unknownNamespace:
            [.kindChanged(.tag), .binding(.set(\.text, "femal:catgirl")), .submitted]
        case .duplicate:
            [.binding(.set(\.text, "sample")), .submitted]
        }
    }

    enum LoginState {
        case empty, filled, error
    }

    /// Login over Account, signed out. Filled: the synthetic name and password, with the name field focused. Error:
    /// the same form after the site refused it, as the reducer answers a refused sign-in (its error toast).
    ///
    /// The page's backdrop is two waves drawn in `TimelineView(.animation)` from the wall clock; the matrix runs with
    /// Reduce Motion on, under which `WaveForm` pauses its timeline at a fixed phase (19-10), so the page settles.
    static func login(_ kind: LoginState) -> AnyView {
        var login = LoginReducer.State()
        if kind != .empty {
            login.username = SettingsFixtures.loginUsername
            login.password = SettingsFixtures.loginPassword
        }
        if kind == .filled {
            login.focusedField = .username
        }
        var actions: [(Int, SettingPath.Action)] = [(0, .account(.onPresented))]
        if kind == .error {
            actions.append((1, .login(.loginDone(.failure(.loginRejected(nil))))))
        }
        return settings([.account(.init()), .login(login)], actions: actions)
    }

    // MARK: Settings pages

    /// General, with the analytics level chosen: Settings opens only after the first launch's choice, so a page
    /// without a level is never shown (the picker drew no value and no footer in candidate run 44025665174). The
    /// dialogs' pictures take Basic, the recommended level. `action`, if any, is the user's tap on the page that
    /// presents a dialog; its row can be below the fold, so it is tapped once the row is shown. The
    /// cache size is the one the preview library client reports; removing translations needs a custom table, which
    /// the synthetic translations stand in for.
    static func general(level: AnalyticsLevel, action: GeneralSettingReducer.Action? = nil) -> AnyView {
        @Shared(.setting) var setting
        $setting.withLock({ $0.analyticsLevel = level })
        if action == .removeCustomTranslationsButtonTapped {
            $setting.withLock({ $0.enableTagsExtension = true })
            @Shared(.tagTranslator) var tagTranslator
            $tagTranslator.withLock {
                $0 = TagTranslator(hasCustomTranslations: true, translations: LibraryScenarios.translator.translations)
            }
        }
        return settings(
            [.general(.init())], actions: [(0, .general(.calculateWebImageDiskCache))],
            tap: action.map({ (page: 0, action: .general($0)) })
        )
    }

    /// Brings the page's form to rest at its bottom, where General's analytics section and its footer are.
    ///
    /// The form sizes its rows as they are built, so its content grows as it scrolls. At accessibility5 one move to
    /// the bottom it reported first stopped short, above the analytics section, and the three levels' pictures were
    /// the same (run 43403534542); there the move is repeated until the bottom stays put. Other sizes reach it in one.
    ///
    /// The page then rests where a user's scroll would (``RevealStep/restWhereTitleSnaps(_:)``): with its title
    /// collapsed, a page only a little taller than the window fits, as the user sees it.
    static func scrollToBottom(_ window: UIWindow) async throws {
        _ = await HostedWindowCapture.settle(window)
        let root = try XCTUnwrap(window.rootViewController?.view)
        for move in 0..<(RevealStep.isLargestText ? 20 : 1) {
            if move > 0 {
                try await ContinuousClock().sleep(for: .milliseconds(100))
            }
            var moved = false
            for list in scrollViews(in: root) where restAtBottom(list, in: root) {
                moved = true
            }
            guard moved else { return }
        }
    }

    /// Moves `list` to its bottom and rests it there (``scrollToBottom(_:)``). Returns whether it moved.
    private static func restAtBottom(_ list: UIScrollView, in root: UIView) -> Bool {
        let bottom = list.contentSize.height - list.bounds.height + list.adjustedContentInset.bottom
        guard bottom > list.contentOffset.y else { return false }
        list.setContentOffset(CGPoint(x: list.contentOffset.x, y: bottom), animated: false)
        root.layoutIfNeeded()
        RevealStep.restWhereTitleSnaps(list)
        return true
    }

    /// The reader's controls are interactive glass. On the phone in landscape their shadow can still step after the
    /// window has looked still for the settle's 500 ms, so a first capture sometimes holds the earlier shadow. The
    /// page settles once, rests a second, and the capture's own settle then reads the final shadow.
    static func waitForGlassShadow(_ window: UIWindow) async throws {
        _ = await HostedWindowCapture.settle(window)
        try await Task.sleep(for: .seconds(1))
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        guard !view.isHidden else { return [] }
        return ((view as? UIScrollView).map({ [$0] }) ?? []) + view.subviews.flatMap(scrollViews(in:))
    }

    /// Activity Logs over General: the current run's synthetic entries and four earlier runs, or a run with nothing
    /// logged and no earlier runs. No log file is read.
    static func activityLogs(filled: Bool) -> AnyView {
        let now = PublicVisualFixtures.fixedDate
        @Shared(.inMemory("appActivityLogs.currentRun")) var currentRun: RunLogFile?
        $currentRun.withLock({ $0 = runFile(date: now, runCount: SettingsFixtures.currentRunCount) })
        var logs = AppActivityLogsReducer.State()
        if filled {
            @Shared(.inMemory("appActivityLogs.currentRunLogs")) var entries: [AppActivityLog] = []
            $entries.withLock {
                $0 = SettingsFixtures.logEntries.map { entry in
                    AppActivityLog(
                        date: now.addingTimeInterval(entry.offset), category: entry.category,
                        level: level(entry.level), message: entry.message
                    )
                }
            }
            logs.previousRuns = SettingsFixtures.previousRuns.map { run in
                runFile(date: now.addingTimeInterval(-3600 * Double(run.hoursBefore)), runCount: run.runCount)
            }
        }
        return settings([.general(.init()), .appActivityLogs(logs)])
    }

    private static func runFile(date: Date, runCount: Int) -> RunLogFile {
        RunLogFile(
            url: URL(filePath: "/visual-fixture/run-\(Int(date.timeIntervalSince1970))-\(runCount).jsonl"),
            date: date, runCount: runCount
        )
    }

    private static func level(_ level: LogEntryFixture.Level) -> OSLogEntryLog.Level {
        switch level {
        case .debug: .debug
        case .info: .info
        case .notice: .notice
        case .error: .error
        case .fault: .fault
        }
    }

    /// Opens the Runs menu in the bar once the page has settled, as VoiceOver's activation of it does, and holds the
    /// menu's scroll indicator hidden. A menu too tall for the screen (ja-accessibility5 in landscape) builds its
    /// lists over its opening animation and flashes the indicator of a later one, so every menu list is held hidden
    /// for a second after the first appears.
    static func openRunsMenu(_ window: UIWindow) async throws {
        _ = await HostedWindowCapture.settle(window)
        let root = try XCTUnwrap(window.rootViewController?.view)
        try await BrowsingScenarios.activate(String(localized: .appActivityLogsViewRuns), in: window)
        let clock = ContinuousClock()
        let budget = StepBudget(.seconds(3))
        var holdUntil: ContinuousClock.Instant?
        while true {
            let menuLists = scrollViews(in: window).filter({ !$0.isDescendant(of: root) })
            menuLists.forEach({ $0.showsVerticalScrollIndicator = false })
            if !menuLists.isEmpty, holdUntil == nil {
                holdUntil = clock.now.advanced(by: .seconds(1))
            }
            if let holdUntil, clock.now >= holdUntil {
                return
            }
            guard holdUntil != nil || !budget.isSpent else {
                throw AccessibilityActionDriver.Failure.notFound("menu")
            }
            try await clock.sleep(for: .milliseconds(100))
        }
    }

    enum SiteSettingsState {
        case loaded, deleteConfirmation, failed
    }

    /// The site settings over Account, as the site answered them: two profiles with the app's own selected, and
    /// synthetic favorite names. Failed is the page's answer to a request that failed. Nothing is fetched.
    static func siteSettings(_ kind: SiteSettingsState) -> AnyView {
        var site = EhSettingReducer.State()
        if kind == .failed {
            site.loadingState = .failed(.networkingFailed)
        } else {
            var ehSetting = EhSetting.empty(ehProfiles: SettingsFixtures.profiles.map { profile in
                EhProfile(
                    value: profile.value, name: profile.name,
                    isSelected: profile.value == SettingsFixtures.selectedProfile
                )
            })
            ehSetting.favoriteCategories = SettingsFixtures.favoriteCategories
            site.setEhSetting(ehSetting, resettingProfileName: true)
        }
        return settings(
            [.account(.init()), .ehSetting(site)],
            tap: kind == .deleteConfirmation ? (page: 1, action: .ehSetting(.deleteProfileButtonTapped)) : nil
        )
    }

    // MARK: App-wide

    /// Toplists, whose Jump Page tap is held for the state's step (``RevealStep/tap(_:)``): the alert opens after the
    /// window has grown, its page field focused. The keyboard is a separate window and is not drawn.
    static func jumpPageAlert() -> AnyView {
        let content = BrowsingScenarios.ListContent.loaded(.row)
        content.storeDisplayMode(.toplists)
        var state = ToplistsReducer.State()
        state.rawGalleries[state.type] = content.galleries(3)
        state.rawLoadingState[state.type] = content.loadingState
        state.rawPageNumber[state.type] = PageNumber(current: 0, maximum: SettingsFixtures.toplistsLastPage)
        let store = Store(initialState: state, reducer: ToplistsReducer.init)
        RevealStep.tap { store.send(.presentJumpPageAlert) }
        return AnyView(NavigationStack {
            ToplistsView(store: store)
        })
    }

    /// Lets the alert's page field take focus and the alert finish moving, then holds the field's caret still. The
    /// alert is presented over the hosted root, outside the root view, so the presented view's layers are held.
    ///
    /// The alert moves up for the keyboard, and on the hosted runner the keyboard did not always come within the
    /// fixed 1.5 s: run 43451019962 held the alert in other places than the run before it. The 1.5 s stays as the
    /// shortest wait, and the step then waits as Post Comment's does
    /// (``GalleryScenarios/holdStillOverKeyboard(_:)``) for the keyboard and two rests in a row; the caret is drawn
    /// solid.
    ///
    /// A step that fails says why, with how long it waited (``BrowsingScenarios/StepFailure``):
    /// `no-keyboard:<state>` (``GalleryScenarios/keyboardState(over:focused:since:)``) followed by `alert=opening`
    /// while the alert has not finished presenting, or `not-found:alert-field` when the field never took the focus.
    ///
    /// The wait is counted in time the main run loop turned (``StepBudget``): in run 43621303643 an attempt looked
    /// once in 172 s (`never-announced waited=171.9s polls=1`).
    ///
    /// The scenario's state is the field focused, and the step only waits for the keyboard once the field has taken
    /// the focus; a field that gives it up again is focused again, as the user's field holds it. In run 43621303643
    /// two attempts ended `field-unfocused`
    /// while looking at their normal pace, and the field never came back. A field that keeps its focus, as it does
    /// in every local run, is never touched. A failure says how often it was focused again (`refocused=<n>`) and
    /// what the fields did meanwhile (``KeyboardWatch/editing(since:in:)``).
    static func holdAlertCaret(_ window: UIWindow) async throws {
        let clock = ContinuousClock()
        var budget = StepBudget(GalleryScenarios.keyboardDeadline)
        let mark = KeyboardWatch.mark
        var presented = window.rootViewController
        while true {
            while let next = presented?.presentedViewController {
                presented = next
            }
            if let alert = presented, let view = alert.view, view !== window.rootViewController?.view,
               let field = textFields(in: view).first(where: \.isFirstResponder) {
                try await clock.sleep(for: .milliseconds(1500))
                var held = 0
                var refocused = 0
                while held < 2 {
                    guard !budget.isSpent else {
                        let state = GalleryScenarios.keyboardState(
                            over: window, focused: field.isFirstResponder, since: mark.announcements
                        )
                        let opening = alert.isBeingPresented || alert.transitionCoordinator != nil
                        throw budget.failure(
                            "no-keyboard:\(state)" + (opening ? " alert=opening" : "") + " refocused=\(refocused)"
                                + KeyboardWatch.editing(since: mark, in: window)
                        )
                    }
                    budget.look()
                    if !field.isFirstResponder, field.window != nil {
                        refocused += 1
                        _ = field.becomeFirstResponder()
                    }
                    held = field.isFirstResponder && GalleryScenarios.keyboardIsUp(over: window) ? held + 1 : 0
                    try await clock.sleep(for: .milliseconds(300))
                    try await BrowsingScenarios.waitForRest(window)
                    // Given up during the last rest: not held after all.
                    if !field.isFirstResponder {
                        held = 0
                    }
                }
                try await BrowsingScenarios.stopCaretBlink(in: window)
                view.layer.speed = 0
                view.layer.timeOffset = 0
                return
            }
            guard !budget.isSpent else { throw budget.failure("not-found:alert-field") }
            budget.look()
            try await clock.sleep(for: .milliseconds(100))
        }
    }

    private static func textFields(in view: UIView) -> [UITextField] {
        ((view as? UITextField).map({ [$0] }) ?? []) + view.subviews.flatMap(textFields(in:))
    }

    enum AppPresentation {
        case errorInfo, successToast, failureToast
    }

    /// The app's own presentations over the Search tab: the Error Info sheet for a failed request, or a toast. The
    /// success toast is the app's Copied toast held by its state (no hide timer); the failure toast carries its
    /// error, so it stays until tapped.
    static func app(_ presentation: AppPresentation) -> AnyView {
        var app = AppReducer.State()
        app.tabBarState.tabBarItemType = .search
        let error = ErrorInfo(error: .networkingFailed)
        switch presentation {
        case .errorInfo:
            app.presentationState.destination = .errorInfo(error)
        case .successToast:
            var toast = AppAlertState<Never>.copiedToClipboardSucceeded
            toast.style = .toast(icon: .success, autoHide: false)
            app.presentationState.toast = toast
        case .failureToast:
            app.presentationState.toast = .error(error)
        }
        return AnyView(TabBarView(store: Store(initialState: app, reducer: AppReducer.init)))
    }
}
