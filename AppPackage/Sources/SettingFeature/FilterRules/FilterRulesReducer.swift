public import AppModels
public import ComposableArchitecture
public import Foundation
public import Sharing

public enum FilterRulesFocusTarget: Hashable, Sendable {
    case rule(UUID)
    case empty
    case add
    case emptyAdd
}

@Reducer
public struct FilterRulesReducer: Sendable {
    @ObservableState
    public struct State: Equatable, Sendable {
        @Shared(.siteFilterRules) public var siteFilterRules: SiteFilterRules
        @Presents public var editor: FilterRuleEditorReducer.State?
        public var editorOpener: FilterRulesFocusTarget?
        public var focusRequest: FilterRulesFocusTarget?

        public var rules: [SiteFilterRule] {
            siteFilterRules.sortedForDisplay()
        }

        public var isEmpty: Bool { siteFilterRules.rules.isEmpty }

        public init() {}
    }

    public enum Action: Equatable, Sendable {
        case addTapped
        case emptyStateAddTapped
        case editTapped(id: UUID)
        case deleteTapped(id: UUID)
        case editor(PresentationAction<FilterRuleEditorReducer.Action>)
        case focusRequestHandled
    }

    public init() {}

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            guard case .editor(.presented(.deleteTapped)) = action, let id = state.editor?.editedID else {
                return .none
            }
            state.focusRequest = Self.focusTarget(afterDeleting: id, in: state.rules)
            return .none
        }
        Reduce { state, action in
            switch action {
            case .addTapped:
                state.editorOpener = .add
                state.editor = FilterRuleEditorReducer.State()
                return .none

            case .emptyStateAddTapped:
                state.editorOpener = .emptyAdd
                state.editor = FilterRuleEditorReducer.State()
                return .none

            case .editTapped(let id):
                guard let rule = state.siteFilterRules.rules.first(where: { $0.id == id }) else { return .none }
                state.editorOpener = .rule(id)
                state.editor = FilterRuleEditorReducer.State(rule: rule)
                return .none

            case .deleteTapped(let id):
                state.$siteFilterRules.withLock({ $0.remove(id: id) })
                return .none

            case .editor(.presented(.delegate(.saved(let id)))):
                state.editor = nil
                state.editorOpener = nil
                state.focusRequest = .rule(id)
                return .none

            case .editor(.presented(.delegate(.deleted))):
                state.editor = nil
                state.editorOpener = nil
                return .none

            case .editor(.dismiss):
                state.focusRequest = state.editorOpener
                state.editorOpener = nil
                return .none

            case .editor:
                return .none

            case .focusRequestHandled:
                state.focusRequest = nil
                return .none
            }
        }
        .ifLet(\.$editor, action: \.editor) {
            FilterRuleEditorReducer()
        }
    }

    public static func focusTarget(afterDeleting id: UUID, in rules: [SiteFilterRule]) -> FilterRulesFocusTarget? {
        guard let index = rules.firstIndex(where: { $0.id == id }) else { return nil }
        let remaining = rules.filter({ $0.id != id })
        if let next = remaining.dropFirst(index).first {
            return .rule(next.id)
        }
        return remaining.last.map({ .rule($0.id) }) ?? .empty
    }

    public static let ruleRowIdentifierPrefix = "filter-rule-row-"

    public static func ruleRowIdentifier(for id: UUID) -> String {
        "\(ruleRowIdentifierPrefix)\(id.uuidString)"
    }

    public static func ruleID(forFocusIdentifier identifier: String?) -> UUID? {
        guard let identifier, identifier.hasPrefix(ruleRowIdentifierPrefix) else { return nil }
        return UUID(uuidString: String(identifier.dropFirst(ruleRowIdentifierPrefix.count)))
    }

    public static func focusedRule(
        for target: FilterRulesFocusTarget?, in rules: [SiteFilterRule], editorPresented: Bool
    ) -> SiteFilterRule? {
        guard !editorPresented, case .rule(let id) = target else { return nil }
        return rules.first(where: { $0.id == id })
    }
}
