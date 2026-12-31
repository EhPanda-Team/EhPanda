#if os(iOS)
import UIKit
#endif

extension GalleryGridLayout {
    /// Whether this is an iPhone, the one device whose grids keep two columns. An iPhone Duo is one.
    @MainActor static var isOnPhone: Bool {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        false
        #endif
    }
}
