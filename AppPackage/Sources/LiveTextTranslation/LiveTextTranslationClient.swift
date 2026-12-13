public import ComposableArchitecture
public import Foundation
#if !os(visionOS)
public import Translation
#endif

#if os(visionOS)
/// What the device can do for one language pair. visionOS has no Translation session API, so this mirrors the three
/// cases of the framework's status that the module reads, and the live client only ever reports `unsupported`;
/// Phase 33 decides the visionOS reader (D-22).
public enum LiveTextTranslationAvailability: Sendable {
    case installed
    case supported
    case unsupported
}
#else
/// What the device can do for one language pair: the framework's own status type, under a name that also exists on
/// visionOS, where the framework has no such type.
public typealias LiveTextTranslationAvailability = LanguageAvailability.Status
#endif

/// Language preferences and system support used to select each page's translation pair.
/// Translation itself runs in the reader's SwiftUI-owned session, which can request model downloads.
@DependencyClient
public struct LiveTextTranslationClient: Sendable {
    /// The reader's languages, most preferred first, following a per-app language.
    public var preferredLanguages: @Sendable () -> [Locale.Language] = { [] }
    /// Whether the device can translate `source` into `target`, and whether it has the models to.
    public var availability: @Sendable (
        _ source: Locale.Language,
        _ target: Locale.Language
    ) async -> LiveTextTranslationAvailability = { _, _ in .unsupported }
}

extension LiveTextTranslationClient: DependencyKey {
    public static let liveValue = Self(
        preferredLanguages: {
            Locale.preferredLanguages.map(Locale.Language.init(identifier:))
        },
        availability: { source, target in
            #if os(visionOS)
            // visionOS lacks the Translation session API, so translation stays off behind this client and the
            // reader shows its existing unavailable state. Phase 33 decides the visionOS reader (D-22).
            .unsupported
            #else
            await LanguageAvailability().status(from: source, to: target)
            #endif
        }
    )
    public static let testValue = Self()
}

extension DependencyValues {
    public var liveTextTranslationClient: LiveTextTranslationClient {
        get { self[LiveTextTranslationClient.self] }
        set { self[LiveTextTranslationClient.self] = newValue }
    }
}
