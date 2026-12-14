import AppTools
#if canImport(UIKit)
import UIKit
#endif

extension DeviceClient {
    public static let live: Self = .init(
        deviceType: {
            #if os(macOS)
            .mac
            #elseif os(tvOS)
            .tv
            #elseif os(watchOS)
            .watch
            #elseif os(visionOS)
            .vision
            #elseif canImport(UIKit)
            .init(idiom: UIDevice.current.userInterfaceIdiom)
            #endif
        },
        interfaceOrientation: {
            #if os(iOS)
            UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive })
                .flatMap({ InterfaceOrientation($0.effectiveGeometry.interfaceOrientation) })
            #else
            // A macOS window and a visionOS window have no interface orientation to report. Phase 26 (macOS) or
            // Phase 33 (visionOS) decides whether analytics needs a substitute value (D-13).
            nil
            #endif
        }
    )
}

#if os(iOS)
extension InterfaceOrientation {
    /// `nil` for `.unknown` and for any orientation a future SDK adds.
    ///
    /// Failable rather than defaulting to `.portrait`: an absent answer has to stay absent. Folding
    /// it into a real orientation would mean a caller that cannot tell "the interface is upright"
    /// from "nobody knows", and for analytics that is a fabricated data point rather than a missing
    /// one.
    init?(_ orientation: UIInterfaceOrientation) {
        switch orientation {
        case .portrait, .portraitUpsideDown:
            self = .portrait
        case .landscapeLeft, .landscapeRight:
            self = .landscape
        case .unknown:
            return nil
        @unknown default:
            return nil
        }
    }
}
#endif

#if canImport(UIKit)
private extension DeviceType {
    init(idiom: UIUserInterfaceIdiom) {
        switch idiom {
        case .unspecified: self = .unspecified
        case .phone: self = .phone
        case .pad: self = .pad
        case .tv: self = .tv
        case .carPlay: self = .carPlay
        case .mac: self = .mac
        case .vision: self = .vision
        @unknown default: self = .unspecified
        }
    }
}
#endif
