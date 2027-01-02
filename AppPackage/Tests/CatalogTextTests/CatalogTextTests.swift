@testable import CatalogTextSupport
import Foundation
import Testing
import UIKit

@Suite
struct CatalogTextTests {
    static let categoryKey = "HomeFeature/Localizable/home_metadata_category"
    static let samples = CatalogTextRoles.Samples(number: 88, string: "Sample")
    static let expectedShippedLocales = [
        "en", "ar", "bg", "bn", "ca", "cs", "da", "de", "el", "es", "fi", "fr",
        "gu", "he", "hi", "hr", "hu", "id", "it", "ja", "kk", "kn", "ko", "lt",
        "ml", "mr", "ms", "nb", "nl", "or", "pa", "pl", "pt-BR", "ro", "ru", "sk",
        "sl", "sv", "ta", "te", "th", "tr", "uk", "ur", "vi", "zh-Hans", "zh-Hant"
    ]

    /// The tracer: one plain key is read from the source tree, measured in every shipped locale at Large, and the
    /// widest locale is one of the shipped 47.
    @Test
    func measuresOnePlainKeyInEveryShippedLocale() throws {
        let strings = try CatalogStrings.load()
        #expect(strings.locales.count == 47)
        #expect(strings.locales.first == "en")
        #expect(strings.locales == Self.expectedShippedLocales)

        let widths = try strings.locales.map({ locale -> Double in
            let value = try #require(strings.plainValue(of: Self.categoryKey, locale: locale))
            return CatalogTextMeasure.width(of: value, locale: locale, style: .caption1, size: .large)
        })
        #expect(widths.count == 47)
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
            spoken: ["GalleryFeature/Localizable/no_such_key"],
            samples: Self.roles.samples
        )
        #expect(manifest.problems(in: try CatalogStrings.load()) == [
            "spoken: GalleryFeature/Localizable/no_such_key is not a catalog key"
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
        let unshipped = strings.variants(
            of: CatalogTextTests.categoryKey,
            locale: "xx",
            samples: CatalogTextTests.samples
        )
        #expect(unshipped.isEmpty)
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
                for size in CatalogTextMeasure.Size.allCases {
                    let metrics = try #require(table.metrics(key: key, locale: locale, size: size))
                    #expect(metrics.width > 0, "\(key) in \(locale) at \(size)")
                    #expect(!metrics.usesLastResort, "\(key) in \(locale) at \(size)")
                }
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

// MARK: Picks

@Suite
struct CatalogTextPicksTests {
    typealias Ranking = CatalogText.Ranking

    /// Per locale, a width and a height; the same at every size.
    struct Row {
        let width: Double
        let height: Double
    }

    static let shipped = ["en", "de", "ja", "ko", "zh-Hans", "zh-Hant"]

    /// A synthetic measurement table: `rows` maps each key to its rows in `locales` order, at Large, and at AX5 too
    /// unless `accessibilityRows` gives different ones.
    static func ranking(
        locales: [String],
        rows: [String: [Row]],
        accessibilityRows: [String: [Row]]? = nil
    ) -> Ranking {
        var cells: [CatalogTextMeasure.Cell: CatalogTextMeasure.Metrics] = [:]
        for size in CatalogTextMeasure.Size.allCases {
            for (key, perLocale) in (size == .large ? rows : accessibilityRows ?? rows) {
                for (locale, row) in zip(locales, perLocale) {
                    cells[.init(key: key, locale: locale, size: size)] = .init(width: row.width, height: row.height)
                }
            }
        }
        return Ranking(table: .init(locales: locales, keys: rows.keys.sorted(), cells: cells))
    }

    static func rows(widths: [Double], heights: [Double]) -> [Row] {
        zip(widths, heights).map({ Row(width: $0, height: $1) })
    }

    @Test
    func theWidestAndTheTallestLocaleAreThePicks() throws {
        let ranking = Self.ranking(locales: Self.shipped, rows: [
            "k": Self.rows(widths: [40, 90, 30, 30, 20, 20], heights: [14, 14, 17, 18, 17, 17])
        ])
        let picks = try ranking.picks(for: "k", size: .large)
        #expect(picks == CatalogText.Picks(widest: "de", tallest: "ko", rtl: nil))
    }

    @Test
    func aTieGoesToTheEarlierLocaleInShippedOrder() throws {
        let flat = Self.rows(widths: [50, 50, 50, 50, 50, 50], heights: [14, 14, 14, 14, 14, 14])
        let ranking = Self.ranking(locales: Self.shipped, rows: ["flat": flat])
        let first = CatalogText.Picks(widest: "en", tallest: "en", rtl: nil)
        #expect(try ranking.picks(for: "flat", size: .large) == first)

        let partial = Self.rows(widths: [10, 50, 20, 50, 50, 10], heights: [14, 14, 18, 18, 18, 14])
        let tied = Self.ranking(locales: Self.shipped, rows: ["partial": partial])
        let earlier = CatalogText.Picks(widest: "de", tallest: "ja", rtl: nil)
        #expect(try tied.picks(for: "partial", size: .large) == earlier)
    }

    @Test
    func shippedRightToLeftLocalesAreArabicHebrewAndUrdu() throws {
        let strings = try CatalogStrings.load()
        let expectedRTL = ["ar", "he", "ur"]
        let actualRTL = strings.locales.filter({
            Locale.Language(identifier: $0).characterDirection == .rightToLeft
        })
        #expect(actualRTL == expectedRTL)
        let ranking = try Ranking.current()
        #expect(ranking.rightToLeft == expectedRTL)
        for key in ranking.table.keys {
            for size in CatalogTextMeasure.Size.allCases {
                let rtl = try #require(try ranking.picks(for: key, size: size).rtl, "\(key) at \(size)")
                #expect(expectedRTL.contains(rtl), "\(key) at \(size) picked \(rtl)")
            }
        }
    }

    @Test
    func aSyntheticRightToLeftLocaleIsPickedAndPinnedWithNoCodeChange() throws {
        #expect(Locale.Language(identifier: "ar").characterDirection == .rightToLeft)
        #expect(Locale.Language(identifier: "he").characterDirection == .rightToLeft)
        let locales = ["en", "ar", "de", "he"]
        let ranking = Self.ranking(locales: locales, rows: [
            "arWider": Self.rows(widths: [40, 60, 90, 50], heights: [14, 14, 14, 14]),
            "heWider": Self.rows(widths: [40, 60, 90, 70], heights: [14, 14, 14, 14])
        ])
        #expect(ranking.rightToLeft == ["ar", "he"])
        #expect(try ranking.picks(for: "arWider", size: .large).rtl == "ar")
        #expect(try ranking.picks(for: "heWider", size: .large).rtl == "he")
        #expect(try ranking.pinLocales(for: ["arWider"]) == ["en", "de", "ar"])
        #expect(try ranking.pinLocales(for: ["heWider"]) == ["en", "de", "he"])
    }

    @Test
    func pinLocalesAreEnThenThePicksInPickOrder() throws {
        let ranking = Self.ranking(locales: Self.shipped, rows: [
            "a": Self.rows(widths: [40, 20, 20, 20, 20, 90], heights: [14, 14, 17, 14, 14, 14])
        ])
        // Large and AX5 agree here: widest zh-Hant comes before tallest ja.
        #expect(try ranking.pinLocales(for: ["a"]) == ["en", "zh-Hant", "ja"])
        #expect(try ranking.pinLocales(for: []) == ["en"])
    }

    @Test
    func pinLocalesTakeLargeThenAX5PicksInThatOrderWithDuplicatesDropped() throws {
        let ranking = Self.ranking(
            locales: Self.shipped,
            rows: ["a": Self.rows(widths: [10, 90, 10, 10, 10, 10], heights: [14, 14, 14, 14, 14, 14])],
            accessibilityRows: ["a": Self.rows(widths: [10, 10, 10, 10, 90, 10], heights: [14, 14, 18, 14, 14, 14])]
        )
        #expect(try ranking.picks(for: "a", size: .large) == CatalogText.Picks(widest: "de", tallest: "en", rtl: nil))
        #expect(
            try ranking.picks(for: "a", size: .accessibility5)
                == CatalogText.Picks(widest: "zh-Hans", tallest: "ja", rtl: nil)
        )
        #expect(try ranking.pinLocales(for: ["a"]) == ["en", "de", "zh-Hans", "ja"])
    }

    @Test
    func moreThanFourLocalesKeepTheMostPickedAndTiesKeepShippedOrder() throws {
        let ranking = Self.ranking(locales: Self.shipped, rows: [
            "k1": Self.rows(widths: [10, 90, 10, 10, 10, 10], heights: [14, 14, 17, 14, 14, 14]),
            "k2": Self.rows(widths: [10, 90, 10, 10, 10, 10], heights: [14, 14, 14, 17, 14, 14]),
            "k3": Self.rows(widths: [10, 10, 10, 10, 90, 10], heights: [14, 14, 14, 14, 14, 17])
        ])
        // de is picked by two keys; ja, ko, zh-Hans and zh-Hant by one each, so the earlier two of those stay.
        #expect(try ranking.pinLocales(for: ["k1", "k2", "k3"]) == ["en", "de", "ja", "ko"])
    }

    @Test
    func theRealPinKeysPinAtMostFourLocalesStartingWithEn() throws {
        let keys = try CatalogTextRoles.load().keys.keys.sorted()
        let locales = try CatalogText.pinLocales(for: keys)
        #expect(locales.first == "en")
        #expect(locales.count <= CatalogText.pinLocaleLimit)
        #expect(Set(locales).count == locales.count)
    }

    /// Research A2 (ranking is size-insensitive) is false, so a pin covers the picks at both sizes. A pin key whose
    /// picks do not fit in `pinLocaleLimit` fails here, naming the key and its picks, rather than lose one silently.
    @Test
    func theRealPinKeysPinEveryPickAtLargeAndAX5() throws {
        for key in try CatalogTextRoles.load().keys.keys.sorted() {
            let large = try CatalogText.picks(for: key, size: .large)
            let accessibility5 = try CatalogText.picks(for: key, size: .accessibility5)
            let locales = try CatalogText.pinLocales(for: [key])
            let missing = (large.ordered + accessibility5.ordered).filter({ !locales.contains($0) })
            #expect(
                missing.isEmpty,
                "\(key): picks Large \(large), AX5 \(accessibility5) do not fit in \(locales)"
            )
            #expect(locales.first == "en")
        }
    }

    @Test
    func aKeyTheTableLacksThrows() throws {
        #expect(throws: CatalogText.Failure.unknownKey("Nope/Nope/nope")) {
            try CatalogText.picks(for: "Nope/Nope/nope")
        }
    }

    @Test
    func theSummaryCountsAreIntegersThatSumToTheKeyCount() throws {
        let summary = try CatalogText.summary()
        let root = try #require(try JSONSerialization.jsonObject(with: summary.json()) as? [String: Any])
        #expect(root["schema"] as? Int == 1)
        let locales = try #require(root["locales"] as? [String])
        #expect(locales.first == "en")
        #expect(locales.count == 47)
        let keys = try #require(root["keys"] as? [String: [String: [String: Any]]])
        #expect(keys.count == summary.keys.count)
        let counts = try #require(root["counts"] as? [String: [String: [String: Int]]])
        for size in CatalogTextMeasure.Size.allCases {
            let perKind = try #require(counts[size.rawValue])
            #expect(perKind["widest"]?.values.reduce(0, +) == keys.count)
            #expect(perKind["tallest"]?.values.reduce(0, +) == keys.count)
            #expect(perKind["rtl"]?.values.reduce(0, +) == keys.count)
        }
        let sample = try #require(keys.values.first?["large"])
        let rtlPick = try #require(sample["rtl"] as? String)
        #expect(["ar", "he", "ur"].contains(rtlPick))
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["EHPANDA_CATALOG_PICKS_OUTPUT"] != nil))
    func writesThePicksSummaryForTheAdvisoryDriver() throws {
        let path = try #require(ProcessInfo.processInfo.environment["EHPANDA_CATALOG_PICKS_OUTPUT"])
        try CatalogText.summary().json().write(to: URL(filePath: path))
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
