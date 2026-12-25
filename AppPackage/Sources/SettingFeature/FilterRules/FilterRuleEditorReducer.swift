public import AppModels
public import ComposableArchitecture
public import Foundation
public import Sharing

@Reducer
public struct FilterRuleEditorReducer: Sendable {
    public enum Mode: Equatable, Sendable {
        case new
        case edit(id: UUID)
    }

    public enum Field: Hashable, Sendable {
        case text
        case tag
    }

    public enum ValidationError: Equatable, Sendable {
        case invalidTag
        case unknownNamespace
        case duplicate
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Shared(.siteFilterRules) public var siteFilterRules: SiteFilterRules
        public let mode: Mode
        public var kind: SiteFilterRuleKind
        public var text: String
        public var namespace: TagNamespace
        public var focusedField: Field?
        public var error: ValidationError?
        public var chosenSuggestion: String?
        public var announcedError: ValidationError?
        public var announcementCount = 0

        public init() {
            mode = .new
            kind = .titleKeyword
            text = ""
            namespace = .reclass
            focusedField = .text
        }

        public init(rule: SiteFilterRule) {
            mode = .edit(id: rule.id)
            kind = rule.kind
            if rule.kind == .namespace {
                text = ""
                namespace = TagNamespace(rawValue: rule.value) ?? .reclass
            } else {
                text = rule.value
                namespace = .reclass
            }
        }

        public var isNew: Bool { mode == .new }

        public var editedID: UUID? {
            guard case .edit(let id) = mode else { return nil }
            return id
        }

        var valueField: Field? {
            switch kind {
            case .titleKeyword, .uploader: .text
            case .tag: .tag
            case .namespace: nil
            }
        }

        public var showsSuggestions: Bool {
            kind == .tag && text != chosenSuggestion
        }

        public var canConfirm: Bool {
            guard let rule = candidate else { return false }
            return !siteFilterRules.containsDuplicate(kind: rule.kind, value: rule.value, excluding: editedID)
        }

        var candidate: SiteFilterRule? {
            SiteFilterRule(id: editedID ?? UUID(), kind: kind, value: kind == .namespace ? namespace.rawValue : text)
        }

        var liveError: ValidationError? {
            if kind == .tag {
                switch SiteFilterTagKey.parse(text) {
                case .failure(.unknownNamespace):
                    return .unknownNamespace
                case .failure(.incomplete):
                    return nil
                case .success:
                    break
                }
            }
            guard let rule = candidate,
                  siteFilterRules.containsDuplicate(kind: rule.kind, value: rule.value, excluding: editedID)
            else { return nil }
            return .duplicate
        }

        var committedError: ValidationError? {
            guard kind == .tag,
                  !SiteFilterRule.normalizedText(text).isEmpty,
                  case .failure(.incomplete) = SiteFilterTagKey.parse(text)
            else { return liveError }
            return .invalidTag
        }

        var namespaceFromText: TagNamespace? {
            let prefix = text.replacingOccurrences(of: "：", with: ":")
                .split(separator: ":", omittingEmptySubsequences: false)
                .first
                .map({ SiteFilterRule.normalizedText(String($0)).lowercased() })
            return prefix.flatMap(SiteFilterTagKey.namespace(named:))
        }
    }

    public enum Action: BindableAction, Equatable, Sendable {
        case binding(BindingAction<State>)
        case kindChanged(SiteFilterRuleKind)
        case namespaceChanged(TagNamespace)
        case suggestionChosen(String)
        case submitted
        case liveCheckFinished
        case confirmTapped
        case closeTapped
        case deleteTapped
        case delegate(Delegate)
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case saved(UUID)
        case deleted(UUID)
    }

    private enum CancelID {
        case liveCheck
    }

    public static let validationPause: Duration = .milliseconds(500)

    @Dependency(\.continuousClock) private var clock
    @Dependency(\.dismiss) private var dismiss

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
            .onChange(of: \.text) { _, state in
                if state.text.contains(where: \.isNewline) {
                    state.text = state.text.filter({ !$0.isNewline })
                    return submit(&state)
                }
                if state.text != state.chosenSuggestion {
                    state.chosenSuggestion = nil
                }
                return scheduleLiveCheck(&state)
            }

        Reduce { state, action in
            switch action {
            case .binding(\.focusedField):
                guard state.focusedField == nil else { return .none }
                return .merge(.cancel(id: CancelID.liveCheck), show(state.committedError, in: &state))

            case .binding:
                return .none

            case .kindChanged(let kind):
                guard kind != state.kind else { return .none }
                if kind == .namespace, state.kind == .tag, let namespace = state.namespaceFromText {
                    state.namespace = namespace
                }
                state.kind = kind
                state.focusedField = state.valueField
                return .merge(.cancel(id: CancelID.liveCheck), show(state.liveError, in: &state))

            case .namespaceChanged(let namespace):
                state.namespace = namespace
                return show(state.liveError, in: &state)

            case .suggestionChosen(let tag):
                state.text = tag
                state.chosenSuggestion = tag
                state.focusedField = state.valueField
                return .merge(.cancel(id: CancelID.liveCheck), show(state.liveError, in: &state))

            case .submitted:
                return submit(&state)

            case .liveCheckFinished:
                return show(state.liveError, in: &state)

            case .confirmTapped:
                guard state.canConfirm, let rule = state.candidate else { return .none }
                let saved = state.$siteFilterRules.withLock { rules in
                    state.isNew ? rules.insert(rule) : rules.replace(rule)
                }
                guard saved else { return .none }
                return .merge(.cancel(id: CancelID.liveCheck), .send(.delegate(.saved(rule.id))))

            case .closeTapped:
                return .merge(.cancel(id: CancelID.liveCheck), .run { _ in await dismiss() })

            case .deleteTapped:
                guard let id = state.editedID else { return .none }
                state.$siteFilterRules.withLock({ $0.remove(id: id) })
                return .merge(.cancel(id: CancelID.liveCheck), .send(.delegate(.deleted(id))))

            case .delegate:
                return .none
            }
        }
    }

    private func submit(_ state: inout State) -> Effect<Action> {
        guard state.canConfirm else {
            return .merge(.cancel(id: CancelID.liveCheck), show(state.committedError, in: &state))
        }
        return .send(.confirmTapped)
    }

    private func scheduleLiveCheck(_ state: inout State) -> Effect<Action> {
        let error = state.liveError
        guard error != state.error else { return .cancel(id: CancelID.liveCheck) }
        state.error = nil
        guard error != nil else { return .cancel(id: CancelID.liveCheck) }
        return .run { [clock] send in
            try await clock.sleep(for: Self.validationPause)
            await send(.liveCheckFinished)
        }
        .cancellable(id: CancelID.liveCheck, cancelInFlight: true)
    }

    private func show(_ error: ValidationError?, in state: inout State) -> Effect<Action> {
        guard error != state.error else { return .none }
        state.error = error
        if let error {
            state.announcedError = error
            state.announcementCount += 1
        }
        return .none
    }
}
