import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FilterRulesReducerTests {
    private static func rule(_ kind: SiteFilterRuleKind, _ value: String) throws -> SiteFilterRule {
        try #require(SiteFilterRule(kind: kind, value: value))
    }

    private static func storeRules(_ rules: [SiteFilterRule]) {
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    @MainActor
    @Test
    func theAccountDelegatePushesFilterRulesOnce() async throws {
        let store = TestStore(initialState: SettingReducer.State(), reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.settingRowTapped(.account))
        let id = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: id, action: .account(.delegate(.pushFilterRules)))))

        #expect(store.state.path.count == 2)
        guard case .filterRules = store.state.path.last else {
            Issue.record("Expected .filterRules on top of the Setting stack")
            return
        }

        let pageID = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: id, action: .account(.delegate(.pushFilterRules)))))
        #expect(store.state.path.ids.last == pageID)
        #expect(store.state.path.count == 2)
        await store.finish()
    }

    @MainActor
    @Test
    func rulesAreListedByDisplayedValueThenKind() throws {
        let zed = try Self.rule(.uploader, "zed")
        let alpha = try Self.rule(.titleKeyword, "Alpha")
        let tag = try Self.rule(.tag, "female:catgirl")
        Self.storeRules([zed, alpha, tag])

        let state = FilterRulesReducer.State()

        #expect(state.rules == [alpha, tag, zed])
        #expect(!state.isEmpty)
    }

    @MainActor
    @Test
    func deletingARuleRemovesOnlyThatRule() async throws {
        let keyword = try Self.rule(.titleKeyword, "Alpha")
        let uploader = try Self.rule(.uploader, "zed")
        Self.storeRules([keyword, uploader])
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init)

        await store.send(.deleteTapped(id: keyword.id)) {
            $0.$siteFilterRules.withLock({ $0 = SiteFilterRules(rules: [uploader]) })
        }
        await store.send(.deleteTapped(id: UUID()))

        @Shared(.siteFilterRules) var siteFilterRules
        #expect(siteFilterRules.rules == [uploader])
    }

    @MainActor
    @Test
    func addAndEditChangeNoStoredRule() async throws {
        let keyword = try Self.rule(.titleKeyword, "Alpha")
        Self.storeRules([keyword])
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init)

        await store.send(.addTapped) {
            $0.editorOpener = .add
            $0.editor = FilterRuleEditorReducer.State()
        }
        await store.send(.editor(.dismiss)) {
            $0.editor = nil
            $0.editorOpener = nil
            $0.focusRequest = .add
        }
        await store.send(.editTapped(id: keyword.id)) {
            $0.editorOpener = .rule(keyword.id)
            $0.editor = FilterRuleEditorReducer.State(rule: keyword)
        }

        #expect(store.state.rules == [keyword])
    }

    @MainActor
    @Test
    func focusMovesToTheNextRuleThenThePreviousThenTheEmptyState() throws {
        let first = try Self.rule(.titleKeyword, "Alpha")
        let second = try Self.rule(.titleKeyword, "Beta")
        let third = try Self.rule(.titleKeyword, "Gamma")
        let rules = [first, second, third]

        #expect(FilterRulesReducer.focusTarget(afterDeleting: second.id, in: rules) == .rule(third.id))
        #expect(FilterRulesReducer.focusTarget(afterDeleting: third.id, in: rules) == .rule(second.id))
        #expect(FilterRulesReducer.focusTarget(afterDeleting: first.id, in: [first]) == .empty)
        #expect(FilterRulesReducer.focusTarget(afterDeleting: UUID(), in: rules) == nil)
    }

    @Test
    func focusedRuleResolvesOnlyWhenARuleIsFocusedAndTheEditorIsClosed() throws {
        let first = try Self.rule(.titleKeyword, "Alpha")
        let second = try Self.rule(.tag, "female:catgirl")
        let rules = [first, second]

        #expect(FilterRulesReducer.focusedRule(for: .rule(second.id), in: rules, editorPresented: false) == second)
        #expect(FilterRulesReducer.focusedRule(for: .rule(second.id), in: rules, editorPresented: true) == nil)
        #expect(FilterRulesReducer.focusedRule(for: .add, in: rules, editorPresented: false) == nil)
        #expect(FilterRulesReducer.focusedRule(for: .empty, in: rules, editorPresented: false) == nil)
        #expect(FilterRulesReducer.focusedRule(for: .emptyAdd, in: rules, editorPresented: false) == nil)
        #expect(FilterRulesReducer.focusedRule(for: nil, in: rules, editorPresented: false) == nil)
        #expect(FilterRulesReducer.focusedRule(for: .rule(UUID()), in: rules, editorPresented: false) == nil)
    }

    @Test
    func ruleRowFocusIdentifierRoundTripsValidUUIDsOnly() {
        let id = UUID()
        let identifier = FilterRulesReducer.ruleRowIdentifier(for: id)

        #expect(FilterRulesReducer.ruleID(forFocusIdentifier: identifier) == id)
        #expect(FilterRulesReducer.ruleID(forFocusIdentifier: nil) == nil)
        #expect(FilterRulesReducer.ruleID(forFocusIdentifier: "other-\(id.uuidString)") == nil)
        let invalid = "\(FilterRulesReducer.ruleRowIdentifierPrefix)bad"
        #expect(FilterRulesReducer.ruleID(forFocusIdentifier: invalid) == nil)
    }
}
