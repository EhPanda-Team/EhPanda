import AppComponents
import AppTools
public import ComposableArchitecture
public import SwiftUI

public struct GallerySheetView: View {
    @Bindable private var store: StoreOf<GallerySheetReducer>
    private let showsCloseButton: Bool

    public init(store: StoreOf<GallerySheetReducer>, showsCloseButton: Bool = false) {
        self.store = store
        self.showsCloseButton = showsCloseButton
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
    }
}
