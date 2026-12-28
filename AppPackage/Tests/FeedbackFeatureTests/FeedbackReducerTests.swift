import AirFeedback
import AppComponents
import ComposableArchitecture
@testable import FeedbackFeature
import Foundation
import HapticsClient
import SFSafeSymbols
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FeedbackReducerTests {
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

    @Test
    func theNoteLimitLeavesRoomForAllSixTopics() {
        #expect(FeedbackReducer.noteLimit == 3881)
    }

    @Test
    func aNoteAtTheLimitStaysAndMoreIsCut() {
        var state = FeedbackReducer.State()
        state.note = String(repeating: "a", count: 3881)

        #expect(state.note.utf16.count == 3881)

        state.note += "b"

        #expect(state.note == String(repeating: "a", count: 3881))

        state.note = String(repeating: "c", count: 5000)

        #expect(state.note == String(repeating: "c", count: 3881))
    }

    @Test(arguments: ["😀", "👨‍👩‍👧‍👦", "🇯🇵", "e\u{301}"])
    func aCharacterThatDoesNotFitIsLeftOutWhole(character: String) {
        let full = String(repeating: "a", count: 3882 - character.utf16.count)
        var state = FeedbackReducer.State()
        state.note = full + character

        #expect(state.note == full)

        let fitting = String(repeating: "a", count: 3881 - character.utf16.count) + character
        state.note = fitting

        #expect(state.note == fitting)
    }

    @Test
    func anOverlongEditKeepsTheTextAroundIt() {
        let head = String(repeating: "a", count: 2000)
        let tail = String(repeating: "b", count: 1878)
        var state = FeedbackReducer.State()
        state.note = head + tail

        state.note = head + "12345" + tail

        #expect(state.note == head + "123" + tail)

        state.note = head + "123X" + tail

        #expect(state.note == head + "123" + tail)
    }

    @Test
    func theLargestReportFitsTheInbox() {
        var state = FeedbackReducer.State()
        state.note = String(repeating: "a", count: 4000)
        let report = FeedbackReport(topics: FeedbackTopic.allCases.map(\.sentName), message: state.note)

        #expect(report.composedMessage.utf16.count == FeedbackReport.messageLimit)
    }

    @Test(arguments: [(0, nil), (3680, nil), (3681, 200), (3880, 1), (3881, 0)] as [(Int, Int?)])
    func theCountdownStartsAtTwoHundredLeft(length: Int, remaining: Int?) {
        var state = FeedbackReducer.State()
        state.note = String(repeating: "a", count: length)

        #expect(state.remainingCharacters == remaining)
    }

    @MainActor
    @Test
    func typingPastTheLimitIsCut() async {
        let store = TestStore(initialState: FeedbackReducer.State(), reducer: FeedbackReducer.init)
        let long = String(repeating: "a", count: 4000)

        await store.send(.binding(.set(\.note, long))) {
            $0.note = String(repeating: "a", count: 3881)
        }
    }

    @MainActor
    @Test
    func sendPutsTheFocusAwayAndAsksAboutTheValuesReadAtThatTap() async {
        let recorder = Recorder()
        var state = FeedbackReducer.State()
        state.topics = [.idea]
        state.focus = .note
        let store = recorder.store(state)

        await store.send(.sendTapped) {
            $0.focus = nil
            $0.detailsDialog = Self.detailsDialog(Self.details(read: 1))
        }
        #expect(recorder.detailsReads.value == 1)
        #expect(recorder.drafts.value.isEmpty)

        await store.send(.detailsDialog(.dismiss)) {
            $0.detailsDialog = nil
        }
    }

    @MainActor
    @Test
    func sendOnAnEmptyPageDoesNothing() async {
        let store = TestStore(initialState: FeedbackReducer.State(), reducer: FeedbackReducer.init)

        await store.send(.sendTapped)
    }

    @MainActor
    @Test(arguments: [true, false])
    func theAnswerSendsAtOnceWithTheShownValuesOrNone(includesDetails: Bool) async {
        let recorder = Recorder()
        var state = FeedbackReducer.State()
        state.note = "A note "
        state.topics = [.other, .crash]
        let store = recorder.store(state)
        let answer: FeedbackReducer.DetailsAnswer = includesDetails
            ? .withDetails(Self.details(read: 1))
            : .withoutDetails

        await store.send(.sendTapped) {
            $0.detailsDialog = Self.detailsDialog(Self.details(read: 1))
        }
        await store.send(.detailsDialog(.presented(answer))) {
            $0.detailsDialog = nil
            $0.answer = answer
            $0.isSending = true
        }
        await store.receive(.sendFinished(nil))
        await store.receive(.delegate(.sent))

        expectNoDifference(
            recorder.drafts.value,
            [
                FeedbackDraft(
                    topics: [.crash, .other],
                    note: "A note ",
                    details: includesDetails ? Self.details(read: 1) : nil
                )
            ]
        )
        #expect(recorder.detailsReads.value == 1)
        #expect(recorder.haptics.value.isEmpty)
    }

    @MainActor
    @Test
    func nothingChangesWhileSending() async {
        let gate = AsyncStream.makeStream(of: Void.self)
        var state = FeedbackReducer.State()
        state.note = "A note"
        state.answer = .withoutDetails
        let store = TestStore(initialState: state, reducer: FeedbackReducer.init) {
            $0.feedbackClient.send = { (_: FeedbackDraft) async throws(FeedbackSendFailure) in
                for await _ in gate.stream {}
            }
        }

        await store.send(.sendTapped) {
            $0.isSending = true
        }
        #expect(!store.state.canSend)
        await store.send(.topicTapped(.crash))
        await store.send(.sendTapped)
        await store.send(.closeTapped)
        await store.send(.binding(.set(\.note, "Another note")))

        gate.continuation.finish()
        await store.receive(.sendFinished(nil))
        await store.receive(.delegate(.sent))
    }

    @MainActor
    @Test(arguments: [FeedbackSendFailure.offline, .notDelivered])
    func aFailureKeepsEverythingAndSendRepeatsItWithoutAsking(failure: FeedbackSendFailure) async {
        let recorder = Recorder(failure: failure)
        let answer = FeedbackReducer.DetailsAnswer.withDetails(Self.details(read: 1))
        var state = FeedbackReducer.State()
        state.note = "A note"
        state.topics = [.connection]
        let store = recorder.store(state)

        await store.send(.sendTapped) {
            $0.detailsDialog = Self.detailsDialog(Self.details(read: 1))
        }
        await store.send(.detailsDialog(.presented(answer))) {
            $0.detailsDialog = nil
            $0.answer = answer
            $0.isSending = true
        }
        await store.receive(.sendFinished(failure)) {
            $0.isSending = false
            $0.failure = failure
        }
        await store.finish()
        #expect(recorder.haptics.value == [.error])

        await store.send(.binding(.set(\.note, "A note")))
        await store.send(.sendTapped) {
            $0.failure = nil
            $0.isSending = true
        }
        await store.receive(.sendFinished(failure)) {
            $0.isSending = false
            $0.failure = failure
        }
        await store.finish()

        let draft = FeedbackDraft(topics: [.connection], note: "A note", details: Self.details(read: 1))
        expectNoDifference(recorder.drafts.value, [draft, draft])
        #expect(recorder.detailsReads.value == 1)
        #expect(recorder.haptics.value == [.error, .error])
    }

    enum Change: CaseIterable {
        case addsATopic
        case takesATopicBack
        case takesATopicBackAndChoosesItAgain
        case typesInTheNote
        case deletesFromTheNote
        case clearsTheNote
    }

    @MainActor
    @Test(arguments: Change.allCases)
    func afterAChangeSendAsksAgain(change: Change) async {
        let recorder = Recorder()
        var state = FeedbackReducer.State()
        state.note = "A note"
        state.topics = [.connection]
        state.answer = .withoutDetails
        state.failure = .offline
        let store = recorder.store(state)

        switch change {
        case .addsATopic:
            await store.send(.topicTapped(.idea)) {
                $0.topics = [.connection, .idea]
                $0.answer = nil
            }
        case .takesATopicBack:
            await store.send(.topicTapped(.connection)) {
                $0.topics = []
                $0.answer = nil
            }
        case .takesATopicBackAndChoosesItAgain:
            await store.send(.topicTapped(.connection)) {
                $0.topics = []
                $0.answer = nil
            }
            await store.send(.topicTapped(.connection)) {
                $0.topics = [.connection]
            }
        case .typesInTheNote:
            await store.send(.binding(.set(\.note, "A note!"))) {
                $0.note = "A note!"
            }
        case .deletesFromTheNote:
            await store.send(.binding(.set(\.note, "A not"))) {
                $0.note = "A not"
            }
        case .clearsTheNote:
            await store.send(.binding(.set(\.note, ""))) {
                $0.note = ""
            }
        }

        #expect(store.state.failure == .offline)
        await store.send(.sendTapped) {
            $0.detailsDialog = Self.detailsDialog(Self.details(read: 1))
        }
        await store.send(.detailsDialog(.presented(.withoutDetails))) {
            $0.detailsDialog = nil
            $0.answer = .withoutDetails
            $0.failure = nil
            $0.isSending = true
        }
        await store.receive(.sendFinished(nil))
        await store.receive(.delegate(.sent))
    }

    @MainActor
    @Test
    func closeWithNothingChosenOrTypedCloses() async {
        let recorder = Recorder()
        let store = recorder.store(FeedbackReducer.State())

        await store.send(.closeTapped)
        await store.finish()

        #expect(recorder.dismissals.value == 1)
    }

    enum Input: CaseIterable {
        case topic
        case note
        case spaces
    }

    @MainActor
    @Test(arguments: Input.allCases)
    func closeWithSomethingToLoseAsksFirst(input: Input) async {
        let recorder = Recorder()
        var state = FeedbackReducer.State()
        switch input {
        case .topic: state.topics = [.crash]
        case .note: state.note = "a"
        case .spaces: state.note = " \n"
        }
        #expect(state.hasInput)
        let store = recorder.store(state)

        await store.send(.closeTapped) {
            $0.discardDialog = Self.discardDialog
        }
        await store.send(.discardDialog(.dismiss)) {
            $0.discardDialog = nil
        }
        await store.finish()
        #expect(recorder.dismissals.value == 0)

        await store.send(.closeTapped) {
            $0.discardDialog = Self.discardDialog
        }
        await store.send(.discardDialog(.presented(.discardTapped))) {
            $0.discardDialog = nil
        }
        await store.finish()
        #expect(recorder.dismissals.value == 1)
    }

    @MainActor
    @Test(arguments: [FeedbackReducer.Field.note, nil])
    func theQuestionTakesTheKeyboardFromTheNoteAndKeepingGivesItBack(focus: FeedbackReducer.Field?) async {
        var state = FeedbackReducer.State()
        state.note = "a"
        state.focus = focus
        let store = Recorder().store(state)

        #if os(macOS)
        await store.send(.closeTapped) {
            $0.discardDialog = Self.discardDialog
        }
        await store.send(.closeTapped)
        await store.send(.discardDialog(.dismiss)) {
            $0.discardDialog = nil
        }
        #else
        await store.send(.closeTapped) {
            $0.focus = nil
            $0.focusUnderQuestion = focus
            $0.discardDialog = Self.discardDialog
        }
        await store.send(.closeTapped)
        await store.send(.discardDialog(.dismiss)) {
            $0.focus = focus
            $0.focusUnderQuestion = nil
            $0.discardDialog = nil
        }
        #endif
    }

    @MainActor
    @Test
    func aPageOpenedAfterADraftStartsEmpty() async {
        let recorder = Recorder(failure: .notDelivered)
        let store = recorder.store(FeedbackReducer.State())
        store.exhaustivity = .off

        await store.send(.topicTapped(.wrongInfo))
        await store.send(.binding(.set(\.note, "A note")))
        await store.send(.sendTapped)
        await store.send(.detailsDialog(.presented(.withoutDetails)))
        await store.receive(.sendFinished(.notDelivered))
        await store.finish()

        let fresh = FeedbackReducer.State()
        #expect(fresh.topics.isEmpty)
        #expect(fresh.note.isEmpty)
        #expect(fresh.answer == nil)
        #expect(fresh.failure == nil)
        #expect(!fresh.hasInput)
    }

    @Test
    func theClientNobodySuppliedIsNotAvailable() {
        #expect(!FeedbackClient.unimplemented.isAvailable())
    }

    private static func details(read: Int) -> DiagnosticDetails {
        DiagnosticDetails(
            appVersion: "3.0.0",
            appBuild: "\(151 + read)",
            deviceModel: "iPhone17,1",
            osVersion: "iOS 27.3",
            locale: "en_US"
        )
    }

    private static func detailsDialog(
        _ details: DiagnosticDetails
    ) -> ConfirmationDialogState<FeedbackReducer.DetailsAnswer> {
        ConfirmationDialogState(titleVisibility: .visible) {
            TextState(localized: .feedbackDetailsTitle)
        } actions: {
            ButtonState(action: .withDetails(details)) {
                TextState(localized: .feedbackDetailsInclude)
            }
            ButtonState(action: .withoutDetails) {
                TextState(localized: .feedbackDetailsWordsOnly)
            }
        } message: {
            TextState(
                verbatim: [
                    String(localized: .feedbackDetailsIntro),
                    String(localized: .feedbackDetailsApp("3.0.0 (\(details.appBuild))")),
                    String(localized: .feedbackDetailsDevice("iPhone17,1")),
                    String(localized: .feedbackDetailsSystem("iOS 27.3")),
                    String(localized: .feedbackDetailsLanguage("en_US"))
                ]
                .joined(separator: "\n")
            )
        }
    }

    private static var discardDialog: ConfirmationDialogState<FeedbackReducer.DiscardDialog> {
        ConfirmationDialogState(titleVisibility: .visible) {
            TextState(localized: .feedbackDiscardTitle)
        } actions: {
            ButtonState(role: .destructive, action: .discardTapped) {
                TextState(localized: .feedbackDiscardAction)
            }
            ButtonState(role: .cancel) {
                TextState(localized: .feedbackDiscardKeep)
            }
        }
    }
}

private struct Recorder: Sendable {
    var failure: FeedbackSendFailure?
    let detailsReads = LockIsolated(0)
    let drafts = LockIsolated<[FeedbackDraft]>([])
    let haptics = LockIsolated<[HapticNotification]>([])
    let dismissals = LockIsolated(0)

    @MainActor
    func store(_ state: FeedbackReducer.State) -> TestStoreOf<FeedbackReducer> {
        TestStore(initialState: state, reducer: FeedbackReducer.init) {
            $0.feedbackClient.details = { [detailsReads] in
                let read = detailsReads.withValue({
                    $0 += 1
                    return $0
                })
                return DiagnosticDetails(
                    appVersion: "3.0.0",
                    appBuild: "\(151 + read)",
                    deviceModel: "iPhone17,1",
                    osVersion: "iOS 27.3",
                    locale: "en_US"
                )
            }
            $0.feedbackClient.send = { [drafts, failure] (draft: FeedbackDraft) async throws(FeedbackSendFailure) in
                drafts.withValue({ $0.append(draft) })
                if let failure {
                    throw failure
                }
            }
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { [haptics] notification in
                    haptics.withValue({ $0.append(notification) })
                },
                generateImpactWithIntensity: { _, _ in },
                prepareImpact: { _ in }
            )
            $0.dismiss = DismissEffect { [dismissals] in
                dismissals.withValue({ $0 += 1 })
            }
        }
    }
}
