#if DEBUG && os(iOS)
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import LibraryClient
import SwiftUI
import UIKit
#if canImport(Appshot) && canImport(AppshotProtocol)
import Appshot
import AppshotProtocol
#endif

extension CaptureRendering {
    /// The rendering `traits` describe, in the app's resolved localization and current locale.
    init(traits: UITraitCollection) {
        self.init(
            language: Bundle.main.preferredLocalizations.first ?? "none",
            locale: Locale.current.identifier,
            appearance: Appearance(traits.userInterfaceStyle),
            textSize: Self.textSize(traits.preferredContentSizeCategory),
            family: Family(traits.userInterfaceIdiom)
        )
    }

    private static func textSize(_ category: UIContentSizeCategory) -> String {
        switch category {
        case .extraSmall:
            "xSmall"
        case .small:
            "small"
        case .medium:
            "medium"
        case .large:
            "large"
        case .extraLarge:
            "xLarge"
        case .extraExtraLarge:
            "xxLarge"
        case .extraExtraExtraLarge:
            "xxxLarge"
        case .accessibilityMedium:
            "accessibility1"
        case .accessibilityLarge:
            "accessibility2"
        case .accessibilityExtraLarge:
            "accessibility3"
        case .accessibilityExtraExtraLarge:
            "accessibility4"
        case .accessibilityExtraExtraExtraLarge:
            "accessibility5"
        default:
            category.rawValue
        }
    }
}

extension CaptureRendering.Appearance {
    init(_ style: UIUserInterfaceStyle) {
        switch style {
        case .light:
            self = .light
        case .dark:
            self = .dark
        case .unspecified:
            self = .unspecified
        @unknown default:
            self = .unspecified
        }
    }
}

extension CaptureRendering.Family {
    init(_ idiom: UIUserInterfaceIdiom) {
        switch idiom {
        case .phone:
            self = .iphone
        case .pad:
            self = .ipad
        default:
            self = .other
        }
    }
}

// MARK: Anchor

/// The invisible element that carries ``CaptureDiagnostics`` to UI tests.
struct CaptureDiagnosticsAnchor: UIViewRepresentable {
    let store: StoreOf<AppReducer>
    let capture: InstalledCapture

    func makeUIView(context: Self.Context) -> CaptureDiagnosticsElement {
        let element = CaptureDiagnosticsElement(store: store, capture: capture)
        #if canImport(Appshot) && canImport(AppshotProtocol)
        if let scene = AppshotCapture.launchedScene {
            element.addAppshotState(scene: scene)
        }
        #endif
        return element
    }

    func updateUIView(_ uiView: CaptureDiagnosticsElement, context: Self.Context) {}
}

/// Computes its accessibility value each time a test reads it, from the store, the replay, the
/// image caches and its own traits, so the value is never stale and the app needs no observation or
/// timer for it.
final class CaptureDiagnosticsElement: UIView {
    private let store: StoreOf<AppReducer>
    private let capture: InstalledCapture
    @Dependency(\.libraryClient) private var libraryClient

    init(
        store: StoreOf<AppReducer>,
        capture: InstalledCapture
    ) {
        self.store = store
        self.capture = capture
        super.init(frame: .zero)
        isAccessibilityElement = true
        isUserInteractionEnabled = false
        accessibilityIdentifier = AccessibilityIdentifiers.captureDiagnostics
    }

    #if canImport(Appshot) && canImport(AppshotProtocol)
    func addAppshotState(scene: AppshotProtocol.CaptureScene) {
        isAccessibilityElement = false
        let element = AppshotStateView(scene: scene) { [weak self] in
            guard let self else {
                return ScreenState(screen: "unknown", failures: ["The app diagnostics element disappeared"])
            }
            return diagnostics.appshotState
        }
        element.frame = CGRect(x: 0, y: 0, width: 1, height: 1)
        addSubview(element)
    }
    #endif

    required init?(coder: NSCoder) {
        nil
    }

    private var diagnostics: CaptureDiagnostics {
        CaptureDiagnostics(
            scene: capture.scene,
            state: store.state,
            rendering: .init(traits: traitCollection),
            sheetPixels: topSheetPixels,
            answeredURLs: capture.replay.answeredURLs,
            unknownRequests: capture.replay.unknownRequestDescriptions,
            isCached: libraryClient.isCached
        )
    }

    override var accessibilityValue: String? {
        get {
            do {
                return try diagnostics.encodedJSON()
            } catch {
                // A test that cannot decode the value fails and reports this text.
                return "Capture diagnostics cannot be encoded: \(error)"
            }
        }
        // The value is derived on every read; there is nothing to store.
        set {}
    }

    /// Where the screen shows the top of the window's presentations, when that is a sheet. A cover
    /// over a sheet, such as the reader's over the detail, is no sheet, and hides the one beneath.
    private var topSheetPixels: CapturePixelRect? {
        guard var top = window?.rootViewController?.presentedViewController else {
            return nil
        }
        while let presented = top.presentedViewController {
            top = presented
        }
        guard top.presentationController is UISheetPresentationController,
              let sheet = top.viewIfLoaded,
              let screen = window?.windowScene?.screen
        else {
            return nil
        }
        return CapturePixelRect(
            points: sheet.convert(sheet.bounds, to: screen.coordinateSpace),
            scale: traitCollection.displayScale
        )
    }
}
#elseif DEBUG
import ComposableArchitecture
import SwiftUI

// MARK: Anchor

/// The invisible element that carries ``CaptureDiagnostics`` to UI tests. Capture runs only in the iOS UI tests; the
/// macOS test plans come with Phase 27, so off iOS the anchor shows nothing (D-24).
struct CaptureDiagnosticsAnchor: View {
    let store: StoreOf<AppReducer>
    let capture: InstalledCapture

    var body: some View {
        EmptyView()
    }
}
#endif
