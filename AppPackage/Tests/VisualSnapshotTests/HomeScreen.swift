import Foundation
@testable import HomeFeature

/// What the Home fixture screens share: the heading Home ends on, and which of the fixture galleries each section is
/// given, so the screens that show them and the artwork sizes exported for them read one answer.
enum HomeScreen {
    /// The heading Home ends on, taken from the string the view draws it with, so a copy change reaches the capture
    /// cases without an edit here.
    static func trailingHeading(locale: Locale) -> String {
        var resource: LocalizedStringResource = .more
        resource.locale = locale
        return String(localized: resource)
    }

    /// The card the slideshow centers on. Its carousel neighbors are not part of the census.
    static func slideshow<Element>(_ galleries: [Element]) -> ArraySlice<Element> { galleries.prefix(1) }

    static func frontPage<Element>(_ galleries: [Element]) -> ArraySlice<Element> {
        galleries.dropFirst().prefix(2)
    }

    static func toplist<Element>(_ galleries: [Element]) -> ArraySlice<Element> { galleries.dropFirst(3) }
}
