public import SwiftUI

extension View {
    /// Marks this view as a matched hero transition source on iOS, iPadOS, and visionOS when both `id` and
    /// `namespace` are provided; no-op on macOS where zoom navigation transitions are unavailable.
    public func platformMatchedTransitionSource<ID: Hashable>(
        id: ID?,
        in namespace: Namespace.ID?,
        clipShape: RoundedRectangle? = nil
    ) -> some View {
        modifier(PlatformMatchedTransitionSourceModifier(id: id, namespace: namespace, clipShape: clipShape))
    }

    /// Marks this view as a gallery hero transition source and optionally tracks its viewport visibility in
    /// `HeroMountedSourceRegistry`.
    public func platformMatchedTransitionSource(
        id: GalleryHeroID?,
        in namespace: Namespace.ID?,
        clipShape: RoundedRectangle? = nil,
        tracksVisibility: Bool = true
    ) -> some View {
        modifier(
            TrackedHeroTransitionSourceModifier(
                id: id,
                namespace: namespace,
                clipShape: clipShape,
                tracksVisibility: tracksVisibility,
                setMounted: { registry, heroID, isMounted in
                    registry.setMounted(heroID, isMounted: isMounted)
                }
            )
        )
    }

    /// Marks this view as a reader hero transition source and optionally tracks its viewport visibility in
    /// `HeroMountedSourceRegistry`.
    public func platformMatchedTransitionSource(
        id: ReaderHeroID?,
        in namespace: Namespace.ID?,
        clipShape: RoundedRectangle? = nil,
        tracksVisibility: Bool = true
    ) -> some View {
        modifier(
            TrackedHeroTransitionSourceModifier(
                id: id,
                namespace: namespace,
                clipShape: clipShape,
                tracksVisibility: tracksVisibility,
                setMounted: { registry, heroID, isMounted in
                    registry.setMounted(heroID, isMounted: isMounted)
                }
            )
        )
    }

    /// Applies `.navigationTransition(.zoom(sourceID:in:))` on iOS, iPadOS, and visionOS when `isZoomEnabled` is
    /// `true` and both `sourceID` and `namespace` are present; otherwise falls back to `.crossFade` or `.automatic`.
    /// On macOS, where zoom navigation transitions are unavailable, this is a no-op.
    public func platformHeroNavigationTransition<ID: Hashable>(
        sourceID: ID?,
        in namespace: Namespace.ID?,
        isZoomEnabled: Bool,
        prefersCrossFadeWhenDisabled: Bool = false
    ) -> some View {
        modifier(
            PlatformHeroNavigationTransitionModifier(
                sourceID: sourceID,
                namespace: namespace,
                isZoomEnabled: isZoomEnabled,
                prefersCrossFadeWhenDisabled: prefersCrossFadeWhenDisabled
            )
        )
    }
}

private struct PlatformMatchedTransitionSourceModifier<ID: Hashable>: ViewModifier {
    let id: ID?
    let namespace: Namespace.ID?
    let clipShape: RoundedRectangle?

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(macOS)
        content
        #else
        if let id, let namespace {
            if let clipShape {
                content.matchedTransitionSource(id: id, in: namespace) { configuration in
                    configuration.clipShape(clipShape)
                }
            } else {
                content.matchedTransitionSource(id: id, in: namespace)
            }
        } else {
            content
        }
        #endif
    }
}

private struct HeroVisibilitySample<ID: Hashable & Sendable>: Equatable, Sendable {
    let id: ID?
    let isVisible: Bool
}

private struct TrackedHeroTransitionSourceModifier<ID: Hashable & Sendable>: ViewModifier {
    @Environment(\.heroMountedRegistry) private var registry
    @State private var isViewportVisible = false

    let id: ID?
    let namespace: Namespace.ID?
    let clipShape: RoundedRectangle?
    let tracksVisibility: Bool
    let setMounted: @MainActor (HeroMountedSourceRegistry, ID, Bool) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(macOS)
        content
        #else
        let base = content.platformMatchedTransitionSource(id: id, in: namespace, clipShape: clipShape)
        if tracksVisibility {
            base
                .onScrollVisibilityChange(threshold: 0.01) { isVisible in
                    isViewportVisible = isVisible
                    guard let registry, let id else { return }
                    setMounted(registry, id, isVisible)
                }
                .onGeometryChange(for: HeroVisibilitySample<ID>.self) { geometry in
                    let isVisible: Bool
                    if let viewport = geometry.bounds(of: .scrollView) {
                        isVisible = viewport.intersects(CGRect(origin: .zero, size: geometry.size))
                    } else {
                        isVisible = geometry.size.width > 0 && geometry.size.height > 0
                    }
                    return HeroVisibilitySample(id: id, isVisible: isVisible)
                } action: { oldSample, newSample in
                    isViewportVisible = newSample.isVisible
                    guard let registry else { return }
                    if let oldID = oldSample.id, oldID != newSample.id {
                        setMounted(registry, oldID, false)
                    }
                    if let newID = newSample.id {
                        setMounted(registry, newID, newSample.isVisible)
                    }
                }
                .onChange(of: id) { oldID, newID in
                    guard let registry else { return }
                    if let oldID, oldID != newID {
                        setMounted(registry, oldID, false)
                    }
                    if let newID, isViewportVisible {
                        setMounted(registry, newID, true)
                    }
                }
        } else {
            base
        }
        #endif
    }
}

private struct PlatformHeroNavigationTransitionModifier<ID: Hashable>: ViewModifier {
    let sourceID: ID?
    let namespace: Namespace.ID?
    let isZoomEnabled: Bool
    let prefersCrossFadeWhenDisabled: Bool

    func body(content: Content) -> some View {
        #if os(macOS)
        content
        #else
        content.navigationTransition(resolvedTransition)
        #endif
    }

    #if !os(macOS)
    private var resolvedTransition: AnyNavigationTransition {
        if isZoomEnabled, let sourceID, let namespace {
            AnyNavigationTransition(ZoomNavigationTransition.zoom(sourceID: sourceID, in: namespace))
        } else if prefersCrossFadeWhenDisabled {
            AnyNavigationTransition(CrossFadeNavigationTransition.crossFade)
        } else {
            AnyNavigationTransition(AutomaticNavigationTransition.automatic)
        }
    }
    #endif
}
