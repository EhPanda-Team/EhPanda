import AppComponents
import AppTools
public import ComposableArchitecture
import ReadingFeature
public import SwiftUI
import SystemNotification

extension View {
    /// Presents the reader a gallery list opened directly, and the toast for an open that failed.
    public func galleryReading(_ store: StoreOf<GalleryReadingReducer>) -> some View {
        modifier(GalleryReadingPresentation(store: store))
    }
}

private struct GalleryReadingPresentation: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.heroMountedRegistry) private var heroMountedRegistry
    @Namespace private var readerHeroNamespace
    @State private var fallbackMountedRegistry = HeroMountedSourceRegistry()
    @State private var activeHeroOrigin: ReaderHeroID?
    @State private var isReaderPresented = false
    @Bindable var store: StoreOf<GalleryReadingReducer>

    private var effectiveMountedRegistry: HeroMountedSourceRegistry {
        heroMountedRegistry ?? fallbackMountedRegistry
    }

    func body(content: Content) -> some View {
        let resolvedReaderID = effectiveMountedRegistry.resolvedReaderSourceID(
            origin: activeHeroOrigin ?? store.heroOrigin,
            currentPage: nil
        )
        return content
            .environment(\.readerHeroNamespace, readerHeroNamespace)
            .environment(\.heroMountedRegistry, effectiveMountedRegistry)
            .onChange(of: store.reader != nil, initial: true) { _, isPresented in
                if isPresented {
                    isReaderPresented = true
                }
            }
            .onChange(of: store.heroOrigin, initial: true) { _, newValue in
                if let newValue {
                    activeHeroOrigin = newValue
                } else if !isReaderPresented {
                    activeHeroOrigin = nil
                }
            }
            .platformFullScreenCover(
                item: $store.scope(\.$reader, action: \.reader),
                onDismiss: {
                    isReaderPresented = false
                    activeHeroOrigin = nil
                }
            ) { store in
                ReadingView(store: store)
                    .privacyMask()
                    .platformHeroNavigationTransition(
                        sourceID: resolvedReaderID,
                        in: readerHeroNamespace,
                        isZoomEnabled: !reduceMotion && resolvedReaderID != nil
                    )
            }
            .toast($store.scope(\.$toast, action: \.toast))
    }
}
