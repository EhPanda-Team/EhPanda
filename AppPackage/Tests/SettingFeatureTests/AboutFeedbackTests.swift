import AppComponents
import ComposableArchitecture
import FeedbackFeature
import HapticsClient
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
    @Test
    func aSentReportClosesThePageConfirmsItOnceAndLeavesNoDraft() async {
        let haptics = LockIsolated<[HapticNotification]>([])
        var page = FeedbackReducer.State()
        page.topics = [.idea]
        var state = Self.state(isAvailable: true)
        state.feedback = page
        let store = TestStore(initialState: state, reducer: AboutReducer.init) {
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { kind in haptics.withValue({ $0.append(kind) }) }
            )
        }

        await store.send(.feedback(.presented(.delegate(.sent)))) {
            $0.feedback = nil
            $0.toast = .success(caption: FeedbackReducer.sentCaption)
        }
        await store.finish()
        #expect(haptics.value == [.success])

        await store.send(.feedbackTapped) {
            $0.feedback = FeedbackReducer.State()
        }
    }

    @MainActor
    @Test
    func aClosedPageLeavesNothingBehind() async {
        var state = Self.state(isAvailable: true)
        state.feedback = FeedbackReducer.State()
        let store = TestStore(initialState: state, reducer: AboutReducer.init)

        await store.send(.feedback(.presented(.closeTapped)))
        await store.receive(\.feedback.dismiss) {
            $0.feedback = nil
        }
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
