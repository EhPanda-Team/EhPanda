import AppModels
import ComposableArchitecture
import Foundation
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FilterRuleEditorReducerTests {
    private static func rule(_ kind: SiteFilterRuleKind, _ value: String) throws -> SiteFilterRule {
        try #require(SiteFilterRule(kind: kind, value: value))
    }

    private static func storeRules(_ rules: [SiteFilterRule]) {
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    private static func storedRules() -> [SiteFilterRule] {
        @Shared(.siteFilterRules) var siteFilterRules
        return siteFilterRules.rules
    }

    @MainActor
    private static func editor(
        _ state: FilterRuleEditorReducer.State = .init(),
        clock: TestClock<Duration> = TestClock()
    ) -> TestStoreOf<FilterRuleEditorReducer> {
        TestStore(initialState: state, reducer: FilterRuleEditorReducer.init) {
            $0.continuousClock = clock
        }
    }

    @MainActor
    @Test
    func addRuleOpensNewRuleOnTitleKeywordWithTheFieldFocused() async {
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init)

        await store.send(.addTapped) {
            $0.editorOpener = .add
            $0.editor = FilterRuleEditorReducer.State()
        }

        let editor = FilterRuleEditorReducer.State()
        #expect(editor.isNew)
        #expect(editor.kind == .titleKeyword)
        #expect(editor.text.isEmpty)
        #expect(editor.focusedField == .text)
        #expect(!editor.canConfirm)
    }

    @MainActor
    @Test
    func aConfirmedKeywordIsSavedNormalizedAndTheEditorCloses() async throws {
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init) {
            $0.continuousClock = TestClock()
        }
        store.exhaustivity = .off

        await store.send(.emptyStateAddTapped)
        await store.send(.editor(.presented(.binding(.set(\.text, "Full  Color ")))))
        await store.send(.editor(.presented(.confirmTapped)))
        await store.receive(\.editor.presented.delegate.saved)

        let saved = try #require(Self.storedRules().first)
        #expect(saved.kind == .titleKeyword)
        #expect(saved.value == "Full Color")
        #expect(store.state.editor == nil)
        #expect(store.state.rules == [saved])
        #expect(store.state.focusRequest == .rule(saved.id))
    }

    @MainActor
    @Test
    func editRuleOpensWithTheRuleAndNothingFocusedAndSavingReplacesIt() async throws {
        let keyword = try Self.rule(.titleKeyword, "Alpha")
        Self.storeRules([keyword])
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init) {
            $0.continuousClock = TestClock()
        }
        store.exhaustivity = .off

        await store.send(.editTapped(id: keyword.id))
        let editor = try #require(store.state.editor)
        #expect(editor.mode == .edit(id: keyword.id))
        #expect(editor.kind == .titleKeyword)
        #expect(editor.text == "Alpha")
        #expect(editor.focusedField == nil)
        #expect(editor.canConfirm)

        await store.send(.editor(.presented(.binding(.set(\.text, "Beta")))))
        await store.send(.editor(.presented(.confirmTapped)))
        await store.receive(\.editor.presented.delegate.saved)

        #expect(Self.storedRules().map(\.value) == ["Beta"])
        #expect(Self.storedRules().map(\.id) == [keyword.id])
        #expect(store.state.editor == nil)
    }

    @MainActor
    @Test
    func deleteRuleRemovesTheRuleDismissesAndFocusesTheNextRule() async throws {
        let alpha = try Self.rule(.titleKeyword, "Alpha")
        let beta = try Self.rule(.titleKeyword, "Beta")
        Self.storeRules([alpha, beta])
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init) {
            $0.continuousClock = TestClock()
        }
        store.exhaustivity = .off

        await store.send(.editTapped(id: alpha.id))
        await store.send(.editor(.presented(.deleteTapped)))
        await store.receive(\.editor.presented.delegate.deleted)

        #expect(Self.storedRules() == [beta])
        #expect(store.state.editor == nil)
        #expect(store.state.focusRequest == .rule(beta.id))
    }

    @MainActor
    @Test
    func closeWritesNothingAndFocusReturnsToTheOpener() async throws {
        let keyword = try Self.rule(.titleKeyword, "Alpha")
        Self.storeRules([keyword])
        let store = TestStore(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init) {
            $0.continuousClock = TestClock()
        }
        store.exhaustivity = .off

        await store.send(.editTapped(id: keyword.id))
        await store.send(.editor(.presented(.binding(.set(\.text, "Changed")))))
        await store.send(.editor(.presented(.closeTapped)))
        await store.receive(\.editor.dismiss)

        #expect(Self.storedRules() == [keyword])
        #expect(store.state.editor == nil)
        #expect(store.state.focusRequest == .rule(keyword.id))

        await store.send(.focusRequestHandled)
        #expect(store.state.focusRequest == nil)
    }

    @MainActor
    @Test(arguments: ["female", "female:"])
    func anIncompleteTagShowsNoErrorUntilReturnOrLeavingTheField(text: String) async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, text)))
        #expect(store.state.error == nil)
        #expect(!store.state.canConfirm)

        await store.send(.submitted)
        #expect(store.state.error == .invalidTag)
        #expect(store.state.announcementCount == 1)
    }

    @MainActor
    @Test
    func leavingTheTagFieldShowsTheFormatError() async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "female:")))
        await store.send(.binding(.set(\.focusedField, nil)))

        #expect(store.state.error == .invalidTag)
    }

    @MainActor
    @Test
    func aFormatErrorStaysUntilTheTextChanges() async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "catgirl")))
        await store.send(.submitted)
        await store.send(.binding(.set(\.focusedField, .tag)))
        await store.send(.binding(.set(\.text, "catgirl")))
        #expect(store.state.error == .invalidTag)

        await store.send(.binding(.set(\.text, "catgir")))
        #expect(store.state.error == nil)
    }

    @MainActor
    @Test
    func anUnknownNamespaceShowsAfterThePauseAndNotBefore() async {
        let clock = TestClock()
        let store = Self.editor(clock: clock)
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "femal:cat")))
        await clock.advance(by: .milliseconds(499))
        #expect(store.state.error == nil)

        await clock.advance(by: .milliseconds(1))
        await store.receive(\.liveCheckFinished)
        #expect(store.state.error == .unknownNamespace)
        #expect(!store.state.canConfirm)
    }

    @MainActor
    @Test
    func aDuplicateTagTypedWithAnAbbreviationShowsAfterThePause() async throws {
        let catgirl = try Self.rule(.tag, "female:catgirl")
        Self.storeRules([catgirl])
        let clock = TestClock()
        let store = Self.editor(clock: clock)
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "F:Catgirl")))
        #expect(store.state.error == nil)
        #expect(!store.state.canConfirm)

        await clock.advance(by: .milliseconds(500))
        await store.receive(\.liveCheckFinished)
        #expect(store.state.error == .duplicate)
    }

    @MainActor
    @Test(arguments: [SiteFilterRuleKind.titleKeyword, .uploader])
    func titleKeywordAndUploaderOnlyEverShowDuplicate(kind: SiteFilterRuleKind) async throws {
        let sample = try Self.rule(kind, "Sample")
        Self.storeRules([sample])
        let clock = TestClock()
        let store = Self.editor(clock: clock)
        store.exhaustivity = .off

        await store.send(.kindChanged(kind))
        await store.send(.binding(.set(\.text, "femal:")))
        await store.send(.binding(.set(\.focusedField, nil)))
        await clock.advance(by: .milliseconds(500))
        #expect(store.state.error == nil)
        #expect(store.state.canConfirm)

        await store.send(.binding(.set(\.text, "sample")))
        await clock.advance(by: .milliseconds(500))
        await store.receive(\.liveCheckFinished)
        #expect(store.state.error == .duplicate)
        #expect(!store.state.canConfirm)
    }

    @MainActor
    @Test
    func anEditedRuleIsNotADuplicateOfItself() throws {
        let keyword = try Self.rule(.titleKeyword, "Alpha")
        Self.storeRules([keyword])

        var state = FilterRuleEditorReducer.State(rule: keyword)
        #expect(state.canConfirm)
        state.text = "alpha"
        #expect(state.canConfirm)
    }

    @MainActor
    @Test
    func confirmStaysDisabledWhileBlankMalformedUnknownOrDuplicate() throws {
        let catgirl = try Self.rule(.tag, "female:catgirl")
        Self.storeRules([catgirl])
        var state = FilterRuleEditorReducer.State()
        state.kind = .tag
        for text in ["", "   ", "catgirl", "female:", "femal:catgirl", "f:catgirl"] {
            state.text = text
            #expect(!state.canConfirm, "\(text) can be confirmed")
        }
        state.text = "female:cat ears"
        #expect(state.canConfirm)
    }

    @MainActor
    @Test
    func switchingKindsKeepsTheTextAndTheNamespaceStartsOnTheTypedOne() async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "f:catgirl")))
        await store.send(.kindChanged(.namespace))
        #expect(store.state.namespace == .female)
        #expect(store.state.focusedField == nil)
        #expect(store.state.text == "f:catgirl")
        #expect(store.state.canConfirm)

        await store.send(.kindChanged(.uploader))
        #expect(store.state.text == "f:catgirl")
        #expect(store.state.focusedField == .text)
    }

    @MainActor
    @Test
    func switchingToAndFromTagMovesTheFocusToTheNewField() async {
        let store = Self.editor()
        store.exhaustivity = .off
        #expect(store.state.focusedField == .text)

        await store.send(.kindChanged(.tag))
        #expect(store.state.focusedField == .tag)

        await store.send(.kindChanged(.titleKeyword))
        #expect(store.state.focusedField == .text)

        await store.send(.kindChanged(.namespace))
        #expect(store.state.focusedField == nil)

        await store.send(.kindChanged(.tag))
        #expect(store.state.focusedField == .tag)
    }

    @MainActor
    @Test
    func theNamespaceStartsOnReclassWithoutARecognizedTypedNamespace() async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "femal:catgirl")))
        await store.send(.kindChanged(.namespace))

        #expect(store.state.namespace == .reclass)
    }

    @MainActor
    @Test
    func aChosenSuggestionFillsTheKeyKeepsFocusAndHidesTheListUntilTheTextChanges() async {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "female:cat")))
        #expect(store.state.showsSuggestions)

        await store.send(.suggestionChosen("female:catgirl"))
        #expect(store.state.text == "female:catgirl")
        #expect(store.state.focusedField == .tag)
        #expect(!store.state.showsSuggestions)
        #expect(store.state.canConfirm)

        await store.send(.binding(.set(\.text, "female:catgir")))
        #expect(store.state.showsSuggestions)
    }

    @MainActor
    @Test
    func anErrorIsAnnouncedOnceAfterThePauseAndTypingWithinItAnnouncesNothing() async {
        let clock = TestClock()
        let store = Self.editor(clock: clock)
        store.exhaustivity = .off

        await store.send(.kindChanged(.tag))
        await store.send(.binding(.set(\.text, "femal:c")))
        await clock.advance(by: .milliseconds(400))
        await store.send(.binding(.set(\.text, "femal:ca")))
        await clock.advance(by: .milliseconds(400))
        #expect(store.state.announcementCount == 0)

        await clock.advance(by: .milliseconds(100))
        await store.receive(\.liveCheckFinished)
        #expect(store.state.announcedError == .unknownNamespace)
        #expect(store.state.announcementCount == 1)

        await store.send(.binding(.set(\.text, "femal:cat")))
        await clock.advance(by: .milliseconds(500))
        #expect(store.state.announcementCount == 1)
    }

    @MainActor
    @Test
    func aNamespaceRuleIsSavedByItsRawValue() async throws {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.kindChanged(.namespace))
        await store.send(.namespaceChanged(.parody))
        await store.send(.confirmTapped)
        await store.receive(\.delegate.saved)

        #expect(Self.storedRules().map(\.value) == ["parody"])
        #expect(Self.storedRules().map(\.kind) == [.namespace])
    }

    @MainActor
    @Test
    func returnInAVerticalFieldConfirmsInsteadOfAddingALine() async throws {
        let store = Self.editor()
        store.exhaustivity = .off

        await store.send(.binding(.set(\.text, "Sample\n")))
        await store.receive(\.confirmTapped)
        await store.receive(\.delegate.saved)

        #expect(Self.storedRules().map(\.value) == ["Sample"])
    }
}
