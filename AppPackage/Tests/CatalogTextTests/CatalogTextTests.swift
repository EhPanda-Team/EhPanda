import CatalogTextSupport
import Foundation
import Testing
import UIKit

@Suite
struct CatalogTextTests {
    static let categoryKey = "HomeFeature/Localizable/home_metadata_category"
    static let samples = CatalogTextRoles.Samples(number: 88, string: "Sample")

    /// The tracer: one plain key is read from the source tree, measured in every shipped locale at Large, and the
    /// widest locale is one of the shipped six.
    @Test
    func measuresOnePlainKeyInEveryShippedLocale() throws {
        let strings = try CatalogStrings.load()
        #expect(strings.locales == ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"])

        let widths = try strings.locales.map({ locale -> Double in
            let value = try #require(strings.plainValue(of: Self.categoryKey, locale: locale))
            return CatalogTextMeasure.width(of: value, locale: locale, style: .caption1, size: .large)
        })
        #expect(widths.count == 6)
        #expect(widths.allSatisfy({ $0 > 0 }))

        let widest = try #require(widths.max())
        let widestLocale = try #require(zip(strings.locales, widths).first(where: { $0.1 == widest })?.0)
        #expect(strings.locales.contains(widestLocale))
    }
}

// MARK: Manifest

@Suite
struct CatalogTextManifestTests {
    static let roles = CatalogTextRoles(
        defaultRole: "body",
        roles: ["body": .init(style: "body"), "caption": .init(style: "caption1")],
        keys: [CatalogTextTests.categoryKey: "caption"],
        spoken: [],
        samples: CatalogTextTests.samples
    )

    @Test
    func theRepositoryManifestMatchesTheCatalogs() throws {
        let manifest = try CatalogTextRoles.load()
        #expect(manifest.schema == 1)
        #expect(manifest.defaultRole == "body")
        #expect(manifest.samples == CatalogTextTests.samples)
        #expect(manifest.keys.count >= 4)
        #expect(manifest.problems(in: try CatalogStrings.load()).isEmpty)
    }

    @Test
    func aSoundManifestHasNoProblems() throws {
        #expect(Self.roles.problems(in: try CatalogStrings.load()).isEmpty)
    }

    @Test
    func aKeyThatDoesNotExistIsAProblem() throws {
        var keys = Self.roles.keys
        keys["HomeFeature/Localizable/no_such_key"] = "caption"
        let manifest = CatalogTextRoles(
            defaultRole: "body", roles: Self.roles.roles, keys: keys, spoken: [], samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "keys: HomeFeature/Localizable/no_such_key is not a catalog key"
        ])
    }

    @Test
    func aSpokenKeyThatDoesNotExistIsAProblem() throws {
        let manifest = CatalogTextRoles(
            defaultRole: "body",
            roles: Self.roles.roles,
            keys: [:],
            spoken: ["DetailFeature/Localizable/no_such_key"],
            samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "spoken: DetailFeature/Localizable/no_such_key is not a catalog key"
        ])
    }

    @Test
    func aRoleThatDoesNotExistIsAProblem() throws {
        let manifest = CatalogTextRoles(
            defaultRole: "body",
            roles: Self.roles.roles,
            keys: [CatalogTextTests.categoryKey: "title9"],
            spoken: [],
            samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "keys: \(CatalogTextTests.categoryKey) names role title9, which is not a role"
        ])
    }

    @Test
    func aStyleThatIsNotATextStyleIsAProblem() throws {
        let manifest = CatalogTextRoles(
            defaultRole: "body",
            roles: ["body": .init(style: "caption")],
            keys: [:],
            spoken: [],
            samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "role body: style caption is not a UIFont.TextStyle name"
        ])
    }

    @Test
    func aWeightThatIsNotAWeightIsAProblem() throws {
        let manifest = CatalogTextRoles(
            defaultRole: "body",
            roles: ["body": .init(style: "body", weight: "extra")],
            keys: [:],
            spoken: [],
            samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "role body: weight extra is not a UIFont.Weight name"
        ])
    }

    @Test
    func aMissingDefaultRoleIsAProblem() throws {
        let manifest = CatalogTextRoles(
            defaultRole: "base", roles: Self.roles.roles, keys: [:], spoken: [], samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == ["defaultRole base is not a role"])
    }
}

// MARK: Resolution

@Suite
struct CatalogTextResolutionTests {
    @Test
    func aSubstitutionIsResolvedWithTheSampleNumber() throws {
        let strings = try CatalogStrings.load()
        let key = "SettingFeature/Localizable/app_activity_logs_view.run"
        #expect(strings.variants(of: key, locale: "en", samples: CatalogTextTests.samples) == ["Run 88"])
        #expect(strings.variants(of: key, locale: "de", samples: CatalogTextTests.samples) == ["Sitzung 88"])
        #expect(strings.variants(of: key, locale: "ja", samples: CatalogTextTests.samples) == ["88回目の起動"])
    }

    @Test
    func everyPluralCategoryOfTheOuterValueIsAVariant() throws {
        let strings = try CatalogStrings.load()
        let key = "Resources/Localizable/pages"
        #expect(strings.variants(of: key, locale: "en", samples: CatalogTextTests.samples) == ["88 page", "88 pages"])
        #expect(strings.variants(of: key, locale: "de", samples: CatalogTextTests.samples) == ["88 Seite", "88 Seiten"])
        #expect(strings.variants(of: key, locale: "ja", samples: CatalogTextTests.samples) == ["88ページ"])
    }

    @Test
    func aKeyOrLocaleTheCatalogsLackHasNoVariants() throws {
        let strings = try CatalogStrings.load()
        #expect(strings.variants(of: "Nope/Nope/nope", locale: "en", samples: CatalogTextTests.samples).isEmpty)
        let french = strings.variants(of: CatalogTextTests.categoryKey, locale: "fr", samples: CatalogTextTests.samples)
        #expect(french.isEmpty)
    }
}

// MARK: Measurement

@Suite
struct CatalogTextMeasurementTests {
    @Test
    func everyNonSpokenKeyMeasuresInEveryLocaleWithNoLastResortGlyph() throws {
        let strings = try CatalogStrings.load()
        let roles = try CatalogTextRoles.load()
        let table = try CatalogTextMeasure.Table.measure(strings: strings, roles: roles)
        #expect(table.keys.count + roles.spoken.count == strings.keys.count)
        #expect(table.unmeasurable.isEmpty)
        for key in table.keys {
            for locale in table.locales {
                let metrics = try #require(table.metrics(key: key, locale: locale, size: .large))
                #expect(metrics.width > 0, "\(key) in \(locale)")
            }
        }
    }

    @Test
    func measuringTwiceGivesIdenticalHundredthPointValues() throws {
        let strings = try CatalogStrings.load()
        let roles = try CatalogTextRoles.load()
        let first = try CatalogTextMeasure.Table.measure(strings: strings, roles: roles)
        let second = try CatalogTextMeasure.Table.measure(strings: strings, roles: roles)
        #expect(first == second)
        for key in first.keys {
            for locale in first.locales {
                for size in CatalogTextMeasure.Size.allCases {
                    let metrics = try #require(first.metrics(key: key, locale: locale, size: size))
                    for value in [metrics.width, metrics.height] {
                        #expect(abs(value * 100 - (value * 100).rounded()) < 1e-6, "\(key) in \(locale)")
                    }
                }
            }
        }
    }

    /// The measurement environment is the pinned one: Large body is 17 pt with the pinned line height.
    @Test
    func bodyAtLargeMatchesThePinnedEnvironment() throws {
        let url = CatalogStrings.repositoryRoot.appending(path: "Scripts/visual/regression-environment.json")
        let pin = try JSONDecoder().decode(PinnedEnvironment.self, from: Data(contentsOf: url))
        let body = try #require(pin.devices["iphone"]?.orientations["portrait"]?.fonts.body)

        let font = CatalogTextMeasure.font(style: .body, size: .large)
        let pointSize = Double(font.pointSize)
        let lineHeight = Double(font.lineHeight)
        #expect(pointSize == 17)
        #expect(pointSize == body.pointSize)
        #expect(lineHeight == body.lineHeight)
    }
}

// MARK: Pinned environment

/// The part of `Scripts/visual/regression-environment.json` the calibration reads.
private struct PinnedEnvironment: Decodable {
    let devices: [String: Device]

    struct Device: Decodable {
        let orientations: [String: Orientation]
    }

    struct Orientation: Decodable {
        let fonts: Fonts
    }

    struct Fonts: Decodable {
        let body: Font
    }

    struct Font: Decodable {
        let lineHeight: Double
        let pointSize: Double
    }
}
