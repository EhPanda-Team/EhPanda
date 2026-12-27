public import Foundation

public struct PendingSiteProfileCopy: Codable, Equatable, Sendable {
    public var memberID: String
    public var sourceProfileValue: Int
    public var fields: [SiteProfileFormField]

    public init(memberID: String, sourceProfileValue: Int, fields: [SiteProfileFormField]) {
        self.memberID = memberID
        self.sourceProfileValue = sourceProfileValue
        self.fields = fields
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedMemberID = try container.decode(String.self, forKey: .memberID)
        guard !decodedMemberID.isEmpty else {
            throw DecodingError.dataCorruptedError(
                forKey: .memberID,
                in: container,
                debugDescription: "PendingSiteProfileCopy memberID must not be empty"
            )
        }
        let decodedSourceProfileValue = try container.decode(Int.self, forKey: .sourceProfileValue)
        let decodedFields = try container.decode([SiteProfileFormField].self, forKey: .fields)
        guard !decodedFields.isEmpty else {
            throw DecodingError.dataCorruptedError(
                forKey: .fields,
                in: container,
                debugDescription: "PendingSiteProfileCopy fields must not be empty"
            )
        }
        memberID = decodedMemberID
        sourceProfileValue = decodedSourceProfileValue
        fields = decodedFields
    }
}

public struct SiteProfileCopyState: Codable, Equatable, Sendable, SchemaVersioned {
    public static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }

    enum SchemaV1: VersionedSchema {
        static let version = 1
        static func migrate(_ object: inout [String: JSONValue]) throws {}
    }

    public var schemaVersion: SchemaVersion<SiteProfileCopyState> = 1
    public var pendingByHost: [String: PendingSiteProfileCopy] = [:]

    public init(pendingByHost: [String: PendingSiteProfileCopy] = [:]) {
        self.pendingByHost = pendingByHost
    }

    public func pending(for host: GalleryHost) -> PendingSiteProfileCopy? {
        pendingByHost[host.rawValue]
    }

    public mutating func setPending(_ copy: PendingSiteProfileCopy, for host: GalleryHost) {
        pendingByHost[host.rawValue] = copy
    }

    public mutating func clearPending(for host: GalleryHost) {
        pendingByHost.removeValue(forKey: host.rawValue)
    }
}
