public import AppModels
public import ComposableArchitecture
public import Foundation
public import Sharing

public enum FilterRulesFocusTarget: Hashable, Sendable {
    case rule(UUID)
    case empty
}

@Reducer
public struct FilterRulesReducer: Sendable {
    @ObservableState
    public struct State: Equatable, Sendable {
        @Shared(.siteFilterRules) public var siteFilterRules: SiteFilterRules

        public var rules: [SiteFilterRule] {
            siteFilterRules.sortedForDisplay()
        }

        public var isEmpty: Bool { siteFilterRules.rules.isEmpty }

        public init() {}
    }

    public enum Action: Equatable, Sendable {
        case addTapped
        case editTapped(id: UUID)
        case deleteTapped(id: UUID)
    }

    public init() {}

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .addTapped, .editTapped:
                return .none

            case .deleteTapped(let id):
                state.$siteFilterRules.withLock({ $0.remove(id: id) })
                return .none
            }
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
}
