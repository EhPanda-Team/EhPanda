public import SwiftUI

/// The style of a scroll-edge effect, the same three values as SwiftUI's `ScrollEdgeEffectStyle`, which visionOS
/// does not have.
public enum PlatformScrollEdgeStyle: Sendable {
    case automatic, soft, hard

    #if !os(visionOS)
    var swiftUIStyle: ScrollEdgeEffectStyle {
        switch self {
        case .automatic: .automatic
        case .soft: .soft
        case .hard: .hard
        }
    }
    #endif
}

extension View {
    /// The scroll-edge policy's modifier: `.scrollEdgeEffectStyle(_:for:)` on iOS and macOS, with the same style and
    /// edges, and the view unchanged on visionOS, which has no scroll-edge effect. A visionOS look is designed with
    /// the visionOS app (D-16, Phase 33).
    public func platformScrollEdgeEffect(_ style: PlatformScrollEdgeStyle, for edges: Edge.Set) -> some View {
        #if os(visionOS)
        self
        #else
        scrollEdgeEffectStyle(style.swiftUIStyle, for: edges)
        #endif
    }

    /// `.scrollEdgeEffectHidden(_:for:)` on iOS and macOS, and the view unchanged on visionOS (D-16, Phase 33).
    public func platformScrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View {
        #if os(visionOS)
        self
        #else
        scrollEdgeEffectHidden(hidden, for: edges)
        #endif
    }
}
