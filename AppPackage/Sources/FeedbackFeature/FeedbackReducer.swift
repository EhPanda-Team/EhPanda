public import AirFeedback
import AppComponents
public import ComposableArchitecture
public import Foundation
import HapticsClient

@Reducer
public struct FeedbackReducer: Sendable {
    public enum Field: Hashable, Sendable {
        case note
    }

    @CasePathable
    public enum DetailsAnswer: Equatable, Sendable {
        case withDetails(DiagnosticDetails)
        case withoutDetails

        var details: DiagnosticDetails? {
            switch self {
            case .withDetails(let details): details
            case .withoutDetails: nil
            }
        }
    }

    @CasePathable
    public enum DiscardDialog: Equatable, Sendable {
        case discardTapped
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case sent
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var topics: Set<FeedbackTopic> = []
        public var focus: Field?
        public var isSending = false
        public var failure: FeedbackSendFailure?
        var answer: DetailsAnswer?
        var focusUnderQuestion: Field?
        var storedNote = ""
        @Presents public var detailsDialog: ConfirmationDialogState<DetailsAnswer>?
        @Presents public var discardDialog: ConfirmationDialogState<DiscardDialog>?

        public init() {}

        public var note: String {
            get { storedNote }
            set {
                guard !isSending else { return }
                let limited = FeedbackReducer.limited(newValue, replacing: storedNote)
                guard limited != storedNote else { return }
                storedNote = limited
                answer = nil
            }
        }

        public var canSend: Bool {
            !isSending && (!topics.isEmpty || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }

        public var hasInput: Bool {
            !topics.isEmpty || !note.isEmpty
        }

        public var remainingCharacters: Int? {
            let remaining = FeedbackReducer.noteLimit - note.utf16.count
            return remaining <= FeedbackReducer.countdownStart ? remaining : nil
        }
    }

    public enum Action: BindableAction, Equatable, Sendable {
        case binding(BindingAction<State>)
        case topicTapped(FeedbackTopic)
        case sendTapped
        case closeTapped
        case detailsDialog(PresentationAction<DetailsAnswer>)
        case discardDialog(PresentationAction<DiscardDialog>)
        case sendFinished(FeedbackSendFailure?)
        case delegate(Delegate)
    }

    public static var sentCaption: LocalizedStringResource { .feedbackSent }

    static let noteLimit = FeedbackReport.messageLimit + 1 - FeedbackReport(
        topics: FeedbackTopic.allCases.map(\.sentName),
        message: "x"
    )
    .composedMessage
    .utf16
    .count

    static let countdownStart = 200

    @Dependency(\.feedbackClient) private var feedbackClient
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.dismiss) private var dismiss

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .topicTapped(let topic):
                guard !state.isSending else { return .none }
                state.topics.formSymmetricDifference([topic])
                state.answer = nil
                return .none

            case .sendTapped:
                guard state.canSend else { return .none }
                state.focus = nil
                if let answer = state.answer {
                    return send(&state, answer: answer)
                }
                state.detailsDialog = Self.detailsDialog(feedbackClient.details())
                return .none

            case .detailsDialog(.presented(let answer)):
                state.answer = answer
                return send(&state, answer: answer)

            case .closeTapped:
                guard !state.isSending else { return .none }
                guard state.hasInput else { return close() }
                #if !os(macOS)
                // The question hears Escape only while the note has let go of the keyboard: the key starts from the
                // first responder, and the note lies outside the dialog. The Mac's alert takes the keys itself.
                state.focusUnderQuestion = state.focus ?? state.focusUnderQuestion
                state.focus = nil
                #endif
                state.discardDialog = Self.discardDialog()
                return .none

            case .discardDialog(.presented(.discardTapped)):
                return close()

            case .discardDialog(.dismiss):
                state.focus = state.focusUnderQuestion ?? state.focus
                state.focusUnderQuestion = nil
                return .none

            case .sendFinished(let failure):
                guard let failure else { return .send(.delegate(.sent)) }
                state.isSending = false
                state.failure = failure
                return .run { _ in await hapticsClient.generateNotificationFeedback(.error) }

            case .binding, .detailsDialog, .delegate:
                return .none
            }
        }
        .ifLet(\.$detailsDialog, action: \.detailsDialog)
        .ifLet(\.$discardDialog, action: \.discardDialog)
    }

    private func send(_ state: inout State, answer: DetailsAnswer) -> Effect<Action> {
        state.isSending = true
        state.failure = nil
        let draft = FeedbackDraft(
            topics: FeedbackTopic.allCases.filter(state.topics.contains),
            note: state.note,
            details: answer.details
        )
        return .run { send in
            do throws(FeedbackSendFailure) {
                try await feedbackClient.send(draft)
                await send(.sendFinished(nil))
            } catch {
                await send(.sendFinished(error))
            }
        }
    }

    private func close() -> Effect<Action> {
        .run { _ in await dismiss() }
    }

    private static func limited(_ edited: String, replacing old: String) -> String {
        guard edited.utf16.count > noteLimit else { return edited }
        let before = Array(old)
        let after = Array(edited)
        let head = zip(before, after)
            .prefix(while: { $0 == $1 })
            .count
        let tail = zip(before.dropFirst(head).reversed(), after.dropFirst(head).reversed())
            .prefix(while: { $0 == $1 })
            .count
        let start = String(after.prefix(head))
        let end = String(after.suffix(tail))
        var room = noteLimit - start.utf16.count - end.utf16.count
        var added = ""
        for character in after.dropFirst(head).dropLast(tail) {
            room -= character.utf16.count
            guard room >= 0 else { break }
            added.append(character)
        }
        return start + added + end
    }

    private static func detailsDialog(_ details: DiagnosticDetails) -> ConfirmationDialogState<DetailsAnswer> {
        let lines = [
            String(localized: .feedbackDetailsIntro),
            String(localized: .feedbackDetailsApp("\(details.appVersion) (\(details.appBuild))")),
            String(localized: .feedbackDetailsDevice(details.deviceModel)),
            String(localized: .feedbackDetailsSystem(details.osVersion)),
            String(localized: .feedbackDetailsLanguage(details.locale))
        ]
        return ConfirmationDialogState(titleVisibility: .visible) {
            TextState(localized: .feedbackDetailsTitle)
        } actions: {
            ButtonState(action: .withDetails(details)) {
                TextState(localized: .feedbackDetailsInclude)
            }
            ButtonState(action: .withoutDetails) {
                TextState(localized: .feedbackDetailsWordsOnly)
            }
        } message: {
            TextState(verbatim: lines.joined(separator: "\n"))
        }
    }

    private static func discardDialog() -> ConfirmationDialogState<DiscardDialog> {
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
