import CatalogTextSupport
import Testing
import UIKit

@Suite
struct CatalogTextTests {
    static let categoryKey = "HomeFeature/Localizable/home_metadata_category"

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
