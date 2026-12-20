import Foundation

public enum SiteFilterTagKeyError: Error, Equatable, Sendable {
    case incomplete
    case unknownNamespace
}

public struct SiteFilterTagKey: Equatable, Hashable, Sendable {
    public let namespace: TagNamespace
    public let tag: String

    public var rawValue: String { "\(namespace.rawValue):\(tag)" }

    public static func parse(_ input: String) -> Result<SiteFilterTagKey, SiteFilterTagKeyError> {
        let text = input.replacingOccurrences(of: "：", with: ":")
        guard let colon = text.firstIndex(of: ":") else { return .failure(.incomplete) }
        let tag = SiteFilterRule.normalizedText(String(text[text.index(after: colon)...])).lowercased()
        guard !tag.isEmpty else { return .failure(.incomplete) }
        let rawNamespace = SiteFilterRule.normalizedText(String(text[..<colon])).lowercased()
        guard let namespace = namespace(named: rawNamespace) else { return .failure(.unknownNamespace) }
        return .success(SiteFilterTagKey(namespace: namespace, tag: tag))
    }

    public static func key(rawNamespace: String, text: String) -> String {
        let namespace = rawNamespace.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let canonicalNamespace = namespace.isEmpty || namespace == "misc" ? TagNamespace.temp.rawValue : namespace
        return "\(canonicalNamespace):\(text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
    }

    public static func key(myTagName: String) -> String {
        guard let colon = myTagName.firstIndex(of: ":") else {
            return key(rawNamespace: TagNamespace.temp.rawValue, text: myTagName)
        }
        return key(
            rawNamespace: String(myTagName[..<colon]),
            text: String(myTagName[myTagName.index(after: colon)...])
        )
    }

    public static func namespace(named name: String) -> TagNamespace? {
        if let namespace = TagNamespace(rawValue: name) {
            return namespace
        }
        if let namespace = TagNamespace.allCases.first(where: { $0.abbreviation == name }) {
            return namespace
        }
        return ["t", "mis", "misc"].contains(name) ? .temp : nil
    }
}
