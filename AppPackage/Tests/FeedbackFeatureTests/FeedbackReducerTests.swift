import ComposableArchitecture
@testable import FeedbackFeature
import Foundation
import SFSafeSymbols
import Testing

// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite
struct FeedbackReducerTests {
    // MARK: Topics

    @Test
    func topicsKeepTheDesignedOrderSymbolsAndSentNames() {
        expectNoDifference(
            FeedbackTopic.allCases,
            [.crash, .actionFailed, .connection, .wrongInfo, .idea, .other]
        )
        expectNoDifference(
            FeedbackTopic.allCases.map(\.symbol.rawValue),
            [
                "xmark.app",
                "exclamationmark.arrow.trianglehead.2.clockwise.rotate.90",
                "wifi.exclamationmark",
                "eye.trianglebadge.exclamationmark",
                "lightbulb",
                "ellipsis.bubble"
            ]
        )
        expectNoDifference(
            FeedbackTopic.allCases.map(\.sentName),
            [
                "App Crashed",
                "Something Didn’t Work",
                "Connection or Loading Issue",
                "Wrong Information",
                "Idea or Suggestion",
                "Other"
            ]
        )
    }

    @Test(arguments: FeedbackTopic.allCases)
    func theSentNameIsTheEnglishTitle(topic: FeedbackTopic) {
        #expect(Self.title(of: topic, in: "en") == topic.sentName)
    }

    @Test(arguments: ["de", "ja"])
    func theTitlesAreTranslatedAndTheSentNamesAreNot(language: String) {
        for topic in FeedbackTopic.allCases {
            #expect(Self.title(of: topic, in: language) != topic.sentName)
        }
    }

    private static func title(of topic: FeedbackTopic, in language: String) -> String {
        var title = topic.title
        title.locale = Locale(identifier: language)
        return String(localized: title)
    }

    // MARK: Choosing

    @MainActor
    @Test
    func aNewPageHasNothingChosen() {
        let state = FeedbackReducer.State()

        #expect(state.topics.isEmpty)
        #expect(state.note.isEmpty)
        #expect(state.focus == nil)
        #expect(!state.canSend)
    }

    @MainActor
    @Test
    func aTapChoosesATopicAndASecondTapTakesItBackWithoutMovingTheFocus() async {
        var state = FeedbackReducer.State()
        state.focus = .note
        let store = TestStore(initialState: state, reducer: FeedbackReducer.init)

        await store.send(.topicTapped(.idea)) {
            $0.topics = [.idea]
        }
        await store.send(.topicTapped(.crash)) {
            $0.topics = [.crash, .idea]
        }
        await store.send(.topicTapped(.idea)) {
            $0.topics = [.crash]
        }
        await store.send(.topicTapped(.crash)) {
            $0.topics = []
        }
    }

    // MARK: Enabling Send

    @Test(arguments: ["", " ", "  \n\n\t "])
    func aNoteOfSpacesAndLineBreaksDoesNotEnableSend(note: String) {
        var state = FeedbackReducer.State()
        state.note = note

        #expect(!state.canSend)
    }

    @Test
    func oneLetterEnablesSend() {
        var state = FeedbackReducer.State()
        state.note = "a"

        #expect(state.canSend)
    }

    @Test(arguments: FeedbackTopic.allCases)
    func oneTopicEnablesSend(topic: FeedbackTopic) {
        var state = FeedbackReducer.State()
        state.topics = [topic]

        #expect(state.canSend)
    }
}
