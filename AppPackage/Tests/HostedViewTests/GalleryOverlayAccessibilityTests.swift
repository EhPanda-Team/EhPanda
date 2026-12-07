import AppLaunchAutomationClient
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import Resources
import SwiftUI
import Testing
import UIKit

/// The Detail screen's loading and error views leave the accessibility tree while the screen shows something else
/// (19-49).
///
/// `GalleryView` lays a `LoadingView` and an `ErrorView` over its content and fades them with `visible(_:)`, which also
/// writes `accessibilityHidden`. A hierarchy captured from a failed UI test listed the hidden "Unknown Error", "Retry"
/// and "Loading…" while the gallery was loaded, and the screen's one `gallery_view` identifier sits outside the
/// overlays, so each of them carries it. That raised whether VoiceOver can reach views nobody can see. It cannot: an
/// XCUITest element query enumerates what `accessibilityHidden` removed from the tree (16-SWEEP, P-VO2), while the tree
/// UIKit hands to assistive technologies, which these tests read from the real screen in each state, holds only the
/// view of the state. The identifier is therefore no defect for a VoiceOver user; it does mean a UI test cannot tell a
/// hidden overlay from a visible one by whether an element with that identifier exists.
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryOverlayAccessibilityTests {
    enum Phase: String, CaseIterable {
        case loading, loaded, failed
    }

    private static let englishLocale = Locale(identifier: "en_US")
    private static let size = CGSize(width: 393, height: 852)

    /// The labels of the accessibility elements of the real Detail screen in `phase`, and the labels of those that
    /// carry the screen's identifier.
    private struct Reading {
        let labels: [String]
        /// The label of each element that carries the identifier, `""` for a container with none.
        let identified: [String]

        func exposes(_ text: String) -> Bool {
            labels.contains(where: { $0.contains(text) })
        }

        /// The header's title, shown as the gallery's own title or its Japanese one by the setting.
        var exposesGalleryTitle: Bool {
            [GalleryDetail.preview.title, GalleryDetail.preview.jpnTitle].compactMap({ $0 }).contains(where: exposes)
        }
    }

    @Test
    func theLoadingStateExposesTheLoadingViewAndNeitherTheErrorNorTheContent() throws {
        let reading = try Self.read(.loading)
        #expect(reading.exposes(Self.loadingText))
        #expect(!reading.exposes(Self.errorText))
        #expect(!reading.exposes(Self.retryText))
        #expect(!reading.exposesGalleryTitle)
    }

    @Test
    func theLoadedStateExposesTheContentAndNeitherTheLoadingNorTheErrorView() throws {
        let reading = try Self.read(.loaded)
        #expect(reading.exposesGalleryTitle)
        #expect(!reading.exposes(Self.loadingText), "VoiceOver can reach the hidden loading view: \(reading.labels)")
        #expect(!reading.exposes(Self.errorText), "VoiceOver can reach the hidden error view: \(reading.labels)")
        #expect(!reading.exposes(Self.retryText), "VoiceOver can reach the hidden Retry button: \(reading.labels)")
    }

    @Test
    func theFailedStateExposesTheErrorViewAndNeitherTheLoadingViewNorTheContent() throws {
        let reading = try Self.read(.failed)
        #expect(reading.exposes(Self.errorText))
        #expect(reading.exposes(Self.retryText))
        #expect(!reading.exposes(Self.loadingText))
        #expect(!reading.exposesGalleryTitle)
    }

    /// Nothing carries the identifier in the loaded state but the screen's content, so a hidden overlay does not
    /// answer a query for it in the tree an assistive technology reads.
    @Test
    func inTheLoadedStateOnlyTheContentCarriesTheScreensIdentifier() throws {
        let reading = try Self.read(.loaded)
        #expect(!reading.identified.isEmpty, "Nothing carries the identifier.")
        #expect(reading.identified.allSatisfy({ !$0.contains(Self.loadingText) && !$0.contains(Self.errorText) }))
    }

    // MARK: Support

    /// The loading view's label is the system's "In progress" and the view's own "Loading…"; the screen is read in
    /// English, and the other tests of this target match the same word.
    private static let loadingText = "Loading"
    private static var errorText: String { AppError.unknown.localizedDescription }
    private static var retryText: String { english(.RLocalizable.retry) }

    private static func english(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = englishLocale
        return String(localized: resource)
    }

    private static func read(_ phase: Phase) throws -> Reading {
        var state = GalleryReducer.State(gallery: .preview)
        switch phase {
        case .loading:
            state.loadingState = .loading
        case .loaded:
            state.galleryDetail = .preview
            state.loadingState = .idle
        case .failed:
            state.loadingState = .failed(.unknown)
        }
        return try withDependencies {
            $0.cookieClient = .noop
            $0.appLaunchAutomationClient.current = { nil }
        } operation: {
            let store = Store(
                initialState: state, reducer: EmptyReducer<GalleryReducer.State, GalleryReducer.Action>.init
            )
            let screen = NavigationStack { GalleryView(store: store, gid: state.gid) }
                .environment(\.locale, englishLocale)
            return try AccessibilityElements.read(of: screen, size: size) { elements in
                Reading(
                    labels: elements.compactMap(\.accessibilityLabel).filter({ !$0.isEmpty }),
                    identified: elements
                        .filter({ AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.galleryView })
                        .map({ $0.accessibilityLabel ?? "" })
                )
            }
        }
    }
}
