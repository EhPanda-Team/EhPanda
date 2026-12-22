import ComposableArchitecture
import FeedbackFeature
@testable import SettingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct AboutFeedbackTests {
    @MainActor
    @Test(arguments: [true, false])
    func aNewPageStateReadsWhetherTheBuildCanSend(isAvailable: Bool) {
        #expect(Self.state(isAvailable: isAvailable).isFeedbackAvailable == isAvailable)
    }

    @MainActor
    @Test
    func theRowOpensAnEmptyFeedbackPage() async {
        let store = TestStore(initialState: Self.state(isAvailable: true), reducer: AboutReducer.init)

        await store.send(.feedbackTapped) {
            $0.feedback = FeedbackReducer.State()
        }
    }

    @MainActor
    @Test
    func aBuildThatCannotSendOpensNothing() async {
        let store = TestStore(initialState: Self.state(isAvailable: false), reducer: AboutReducer.init)

        await store.send(.feedbackTapped)
    }

    @MainActor
    private static func state(isAvailable: Bool) -> AboutReducer.State {
        withDependencies {
            $0.feedbackClient.isAvailable = { isAvailable }
        } operation: {
            AboutReducer.State()
        }
    }
}
