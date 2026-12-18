import AppModels
import Foundation
import Testing

struct VolumeButtonPagingPersistenceTests {
    private static func jsonObject(_ value: some Encodable) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    @Test
    func defaultInitializerDisablesVolumeButtonPaging() {
        #expect(Setting().turnsPagesWithVolumeButtons == false)
        #expect(Setting().schemaVersion == 2)
        #expect(Setting(turnsPagesWithVolumeButtons: true).turnsPagesWithVolumeButtons == true)
    }

    @Test
    func legacyBlobWithoutVolumeButtonPreferenceDefaultsToFalse() throws {
        let setting = Setting(galleryHost: .exhentai, turnsPagesWithVolumeButtons: true)
        var object = try Self.jsonObject(setting)
        let removed = object.removeValue(forKey: "volumeButtonPagingPreference") as? Bool
        #expect(removed == true)

        let decoded = try JSONDecoder().decode(Setting.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(decoded.galleryHost == .exhentai)
        #expect(decoded.turnsPagesWithVolumeButtons == false)
        #expect(decoded.schemaVersion == 2)
    }

    @Test(arguments: [false, true])
    func volumeButtonPreferenceRoundTripsWithSchemaVersionTwo(enabled: Bool) throws {
        var setting = Setting()
        setting.turnsPagesWithVolumeButtons = enabled

        let decoded = try JSONDecoder().decode(Setting.self, from: JSONEncoder().encode(setting))
        #expect(decoded.turnsPagesWithVolumeButtons == enabled)
        #expect(decoded.schemaVersion == 2)
        #expect(decoded == setting)
    }
}
