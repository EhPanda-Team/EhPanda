import Foundation
@testable import HomeFeature

/// What the Home fixture screens share.
enum HomeScreen {
    /// The heading Home ends on, taken from the string the view draws it with, so a copy change reaches the capture
    /// cases without an edit here.
    static func trailingHeading(locale: Locale) -> String {
        var resource: LocalizedStringResource = .more
        resource.locale = locale
        return String(localized: resource)
    }
}
