import AppModels
import Foundation
import Testing

struct LandscapePageWidthPersistenceTests {
    private static func jsonObject(_ value: some Encodable) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }

    @Test
    func legacyBlobWithoutLandscapePageWidthDefaultsToFullWidth() throws {
        let setting = Setting(galleryHost: .exhentai, readingDirection: .vertical, landscapePageWidth: 60)
        var object = try Self.jsonObject(setting)
        let removed = object.removeValue(forKey: "landscapePageWidthPreference") as? Int
        #expect(removed == 60)

        let decoded = try JSONDecoder().decode(Setting.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(decoded.galleryHost == .exhentai)
        #expect(decoded.readingDirection == .vertical)
        #expect(decoded.landscapePageWidth == 100)
        #expect(decoded.landscapePageWidthFraction == 1.0)
        #expect(decoded.schemaVersion == 2)
    }

    @Test(arguments: [40, 60, 85, 100])
    func validSteppedValuesSurvivePersistence(width: Int) throws {
        var setting = Setting()
        setting.landscapePageWidth = width

        let decoded = try JSONDecoder().decode(Setting.self, from: JSONEncoder().encode(setting))
        #expect(decoded.landscapePageWidth == width)
        #expect(decoded.landscapePageWidthFraction == Double(width) / 100)
        #expect(decoded.schemaVersion == 2)
        #expect(decoded == setting)
    }

    @Test(arguments: [
        (input: 0, expected: 40),
        (input: -10, expected: 40),
        (input: 35, expected: 40),
        (input: 62, expected: 60),
        (input: 63, expected: 65),
        (input: 120, expected: 100)
    ])
    func outOfRangeAndOffStepValuesClampAndSnap(input: Int, expected: Int) throws {
        var setting = Setting()
        setting.landscapePageWidth = input
        #expect(setting.landscapePageWidth == expected)

        var object = try Self.jsonObject(setting)
        object["landscapePageWidthPreference"] = input
        let decoded = try JSONDecoder().decode(Setting.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(decoded.landscapePageWidth == expected)
    }

    @Test
    func initializerUsesDefaultAndNormalizesProvidedValue() {
        #expect(Setting().landscapePageWidth == 100)
        #expect(Setting().landscapePageWidthFraction == 1.0)
        #expect(Setting(landscapePageWidth: 60).landscapePageWidth == 60)
        #expect(Setting(landscapePageWidth: 60).landscapePageWidthFraction == 0.6)
        #expect(Setting(landscapePageWidth: 20).landscapePageWidth == 40)
        #expect(Setting(landscapePageWidth: 150).landscapePageWidth == 100)
    }
}
