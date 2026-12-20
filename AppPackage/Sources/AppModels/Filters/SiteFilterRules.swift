public import Foundation

public struct SiteFilterRules: Codable, Equatable, Sendable, SchemaVersioned {
    public static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    enum SchemaV1: VersionedSchema {
        static let version = 1
        static func migrate(_ object: inout [String: JSONValue]) throws {}
    }

    public var schemaVersion: SchemaVersion<SiteFilterRules> = 1
    public var rules: [SiteFilterRule] = []

    public init(rules: [SiteFilterRule] = []) {
        self.rules = rules
    }

    public func containsDuplicate(kind: SiteFilterRuleKind, value: String, excluding id: UUID? = nil) -> Bool {
        let key = Self.matchKey(kind: kind, value: value)
        return rules.contains(where: { $0.id != id && $0.kind == kind && $0.matchKey == key })
    }

    @discardableResult
    public mutating func insert(_ rule: SiteFilterRule) -> Bool {
        guard !rules.contains(where: { $0.id == rule.id }),
              !containsDuplicate(kind: rule.kind, value: rule.value)
        else { return false }
        rules.append(rule)
        return true
    }

    @discardableResult
    public mutating func replace(_ rule: SiteFilterRule) -> Bool {
        guard rules.contains(where: { $0.id == rule.id }),
              !containsDuplicate(kind: rule.kind, value: rule.value, excluding: rule.id)
        else { return false }
        rules = rules.map({ $0.id == rule.id ? rule : $0 })
        return true
    }

    public mutating func remove(id: UUID) {
        rules.removeAll(where: { $0.id == id })
    }

    public func sortedForDisplay() -> [SiteFilterRule] {
        rules.sorted { lhs, rhs in
            switch lhs.displayValue.localizedStandardCompare(rhs.displayValue) {
            case .orderedAscending:
                return true
            case .orderedDescending:
                return false
            case .orderedSame:
                let lhsKind = SiteFilterRuleKind.allCases.firstIndex(of: lhs.kind) ?? 0
                let rhsKind = SiteFilterRuleKind.allCases.firstIndex(of: rhs.kind) ?? 0
                guard lhsKind == rhsKind else { return lhsKind < rhsKind }
                return lhs.id.uuidString < rhs.id.uuidString
            }
        }
    }

    static func matchKey(kind: SiteFilterRuleKind, value: String) -> String {
        SiteFilterRule.normalizedValue(kind: kind, value: value)?.lowercased()
            ?? SiteFilterRule.normalizedText(value).lowercased()
    }
}
