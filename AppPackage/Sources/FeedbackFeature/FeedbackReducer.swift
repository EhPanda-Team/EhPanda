public import ComposableArchitecture
import Foundation

@Reducer
public struct FeedbackReducer: Sendable {
    public enum Field: Hashable, Sendable {
        case note
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var topics: Set<FeedbackTopic> = []
        public var note = ""
        public var focus: Field?

        public init() {}

        public var canSend: Bool {
            !topics.isEmpty || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    public enum Action: BindableAction, Equatable, Sendable {
        case binding(BindingAction<State>)
        case topicTapped(FeedbackTopic)
        case sendTapped
        case closeTapped
    }

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .topicTapped(let topic):
                state.topics.formSymmetricDifference([topic])
                return .none

            case .binding, .sendTapped, .closeTapped:
                return .none
            }
        }
    }
}
