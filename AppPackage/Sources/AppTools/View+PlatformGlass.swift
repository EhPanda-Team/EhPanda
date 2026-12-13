public import SwiftUI

/// A glass material, with the members the app builds it from: `.regular`, `.clear`, a tint and the interactive
/// response. On iOS and macOS it is SwiftUI's `Glass`, built in the order the call site chains the members. visionOS
/// has no glass value; it keeps the request and draws the regular material instead (D-16, Phase 33).
public struct PlatformGlass: Sendable {
    #if os(visionOS)
    let isClear: Bool
    let tint: Color?
    let isInteractive: Bool

    public static var regular: PlatformGlass { PlatformGlass(isClear: false, tint: nil, isInteractive: false) }

    public static var clear: PlatformGlass { PlatformGlass(isClear: true, tint: nil, isInteractive: false) }

    public func tint(_ color: Color) -> PlatformGlass {
        PlatformGlass(isClear: isClear, tint: color, isInteractive: isInteractive)
    }

    public func interactive(_ isEnabled: Bool = true) -> PlatformGlass {
        PlatformGlass(isClear: isClear, tint: tint, isInteractive: isEnabled)
    }
    #else
    let glass: Glass

    public static var regular: PlatformGlass { PlatformGlass(glass: .regular) }

    public static var clear: PlatformGlass { PlatformGlass(glass: .clear) }

    public func tint(_ color: Color) -> PlatformGlass { PlatformGlass(glass: glass.tint(color)) }

    public func interactive(_ isEnabled: Bool = true) -> PlatformGlass {
        PlatformGlass(glass: glass.interactive(isEnabled))
    }
    #endif
}

extension View {
    /// `.glassEffect(_:)` with the default shape on iOS and macOS. On visionOS the regular material in a capsule.
    public func platformGlassEffect(_ glass: PlatformGlass) -> some View {
        #if os(visionOS)
        background(.regularMaterial, in: .capsule)
        #else
        glassEffect(glass.glass)
        #endif
    }

    /// `.glassEffect(_:in:)` on iOS and macOS. On visionOS the regular material in the same shape.
    public func platformGlassEffect(_ glass: PlatformGlass, in shape: some Shape) -> some View {
        #if os(visionOS)
        background(.regularMaterial, in: shape)
        #else
        glassEffect(glass.glass, in: shape)
        #endif
    }

    /// `.glassEffect(in:)`, the default glass, on iOS and macOS. On visionOS the regular material in the shape.
    public func platformGlassEffect(in shape: some Shape) -> some View {
        #if os(visionOS)
        background(.regularMaterial, in: shape)
        #else
        glassEffect(in: shape)
        #endif
    }

    /// `.buttonStyle(.glass)` on iOS and macOS, the bordered style on visionOS.
    public func platformGlassButtonStyle() -> some View {
        #if os(visionOS)
        buttonStyle(.bordered)
        #else
        buttonStyle(.glass)
        #endif
    }

    /// `.buttonStyle(.glass(_:))` on iOS and macOS, the bordered style on visionOS (its tint is not carried over).
    public func platformGlassButtonStyle(_ glass: PlatformGlass) -> some View {
        #if os(visionOS)
        buttonStyle(.bordered)
        #else
        buttonStyle(.glass(glass.glass))
        #endif
    }

    /// `.buttonStyle(.glassProminent)` on iOS and macOS, the bordered prominent style on visionOS.
    public func platformGlassProminentButtonStyle() -> some View {
        #if os(visionOS)
        buttonStyle(.borderedProminent)
        #else
        buttonStyle(.glassProminent)
        #endif
    }
}

/// `GlassEffectContainer` on iOS and macOS; on visionOS, which has no glass to merge, only its content.
public struct PlatformGlassEffectContainer<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        #if os(visionOS)
        content
        #else
        GlassEffectContainer(spacing: spacing) { content }
        #endif
    }
}
