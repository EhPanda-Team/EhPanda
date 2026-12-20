public import Foundation

public enum SiteFilterRuleKind: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case titleKeyword
    case uploader
    case tag
    case namespace

    public var id: String { rawValue }
}

public struct SiteFilterRule: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public let kind: SiteFilterRuleKind
    public let value: String

    public init?(id: UUID = UUID(), kind: SiteFilterRuleKind, value: String) {
        guard let normalized = Self.normalizedValue(kind: kind, value: value) else { return nil }
        self.id = id
        self.kind = kind
        self.value = normalized
    }

    public var matchKey: String { value.lowercased() }

    public var displayValue: String {
        guard kind == .namespace, let namespace = TagNamespace(rawValue: value) else { return value }
        return String(localized: namespace.value)
    }

    public static func normalizedText(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func normalizedValue(kind: SiteFilterRuleKind, value: String) -> String? {
        let text = normalizedText(value)
        guard !text.isEmpty else { return nil }
        switch kind {
        case .titleKeyword, .uploader:
            return text
        case .tag:
            guard case .success(let key) = SiteFilterTagKey.parse(text) else { return nil }
            return key.rawValue
        case .namespace:
            return TagNamespace(rawValue: text.lowercased())?.rawValue
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, kind, value
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(UUID.self, forKey: .id)
        let kind = try container.decode(SiteFilterRuleKind.self, forKey: .kind)
        let value = try container.decode(String.self, forKey: .value)
        guard let rule = SiteFilterRule(id: id, kind: kind, value: value), rule.value == value else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: container.codingPath,
                debugDescription: "SiteFilterRule requires a normalized value for its kind"
            ))
        }
        self = rule
    }
}
