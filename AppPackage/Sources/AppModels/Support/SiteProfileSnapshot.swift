public import Foundation

public struct SiteProfileFormField: Codable, Equatable, Sendable {
    public var name: String
    public var value: String

    public init(name: String, value: String) {
        self.name = name
        self.value = value
    }

    public var queryItem: URLQueryItem {
        URLQueryItem(name: name, value: value)
    }
}

public struct SiteProfileSnapshot: Equatable, Sendable {
    public let ehSetting: EhSetting
    public let formFields: [SiteProfileFormField]

    public init(ehSetting: EhSetting, formFields: [SiteProfileFormField]) {
        self.ehSetting = ehSetting
        self.formFields = formFields
    }

    public var ehProfiles: [EhProfile] {
        ehSetting.ehProfiles
    }

    public var ehpandaProfile: EhProfile? {
        ehSetting.ehpandaProfile
    }

    public var isCapableOfCreatingNewProfile: Bool {
        ehSetting.isCapableOfCreatingNewProfile
    }

    public var selectedProfile: EhProfile? {
        ehProfiles.first(where: \.isSelected)
    }

    public func matchesCopiedSettings(from sourceFields: [SiteProfileFormField]) -> Bool {
        let expected = Self.groupedValues(sourceFields)
        guard !expected.isEmpty else { return false }
        return Self.groupedValues(formFields) == expected
    }

    private static func groupedValues(_ fields: [SiteProfileFormField]) -> [String: [String]] {
        var grouped = [String: [String]]()
        for field in fields where field.name != "apply" {
            grouped[field.name, default: []].append(field.value)
        }
        return grouped
    }
}
