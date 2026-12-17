import AppComponents
import AppTools
public import ComposableArchitecture
public import SwiftUI

public struct GallerySheetView: View {
    @Bindable private var store: StoreOf<GallerySheetReducer>
    private let showsCloseButton: Bool
    private let resizesForSearch: Bool

    public init(
        store: StoreOf<GallerySheetReducer>,
        showsCloseButton: Bool = false,
        resizesForSearch: Bool = false
    ) {
        self.store = store
        self.showsCloseButton = showsCloseButton
        self.resizesForSearch = resizesForSearch
    }

    public var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            GalleryView(store: store.scope(\.gallery, action: \.gallery), gid: store.gallery.gid)
                .toolbar {
                    if showsCloseButton { SheetCloseToolbar() }
                }
        } destination: { store in
            galleryDestination(store)
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .background {
            if resizesForSearch {
                GallerySheetSizingBridge(wantsLarge: store.containsSearch)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
    }
}
