import AppComponents
import AppTools
public import ComposableArchitecture
public import SwiftUI

public struct GallerySheetView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.galleryHeroNamespace) private var galleryHeroNamespace
    @Environment(\.heroMountedRegistry) private var heroMountedRegistry
    @Bindable private var store: StoreOf<GallerySheetReducer>
    private let showsCloseButton: Bool
    private let resizesForSearch: Bool
    private let allowsHeroTransition: Bool

    public init(
        store: StoreOf<GallerySheetReducer>,
        showsCloseButton: Bool = false,
        resizesForSearch: Bool = false,
        allowsHeroTransition: Bool = false
    ) {
        self.store = store
        self.showsCloseButton = showsCloseButton
        self.resizesForSearch = resizesForSearch
        self.allowsHeroTransition = allowsHeroTransition
    }

    public var body: some View {
        let resolvedSource = allowsHeroTransition
            ? heroMountedRegistry?.resolvedGallerySourceID(store.heroOrigin)
            : nil
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            GalleryView(
                store: store.scope(\.gallery, action: \.gallery),
                gid: store.gallery.gid,
                usesPushHeroTransition: false
            )
            .toolbar {
                if showsCloseButton { SheetCloseToolbar() }
            }
        } destination: { store in
            galleryDestination(store)
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .modifier(SheetHeroTransitionModifier(
            isEnabled: allowsHeroTransition,
            sourceID: resolvedSource,
            namespace: galleryHeroNamespace,
            isZoomEnabled: !reduceMotion && resolvedSource != nil
        ))
        .background {
            if resizesForSearch {
                GallerySheetSizingBridge(wantsLarge: store.containsSearch)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct SheetHeroTransitionModifier: ViewModifier {
    let isEnabled: Bool
    let sourceID: GalleryHeroID?
    let namespace: Namespace.ID?
    let isZoomEnabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isEnabled {
            content.platformHeroNavigationTransition(
                sourceID: sourceID,
                in: namespace,
                isZoomEnabled: isZoomEnabled
            )
        } else {
            content
        }
    }
}
