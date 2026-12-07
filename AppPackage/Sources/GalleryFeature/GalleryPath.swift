public import ComposableArchitecture

// The shared set of gallery drill-down screens. Every gallery host drives a flat `StackState` of these
// elements: tapping a gallery pushes `.gallery`, which in turn asks the host (via its `Delegate` actions)
// to push `.previews`/`.comments`/`.gallerySearch`/`.galleryInfo`, and `.comments`/`.gallerySearch` can
// push another `.gallery`. Hosts that also stack their own list screens (Home, SearchRoot) nest this enum
// as a `.gallery(GalleryPath)` case so the gallery routing stays defined in one place.
@Reducer
public enum GalleryPath {
    case gallery(GalleryReducer)
    case previews(PreviewsReducer)
    case comments(CommentsReducer)
    case gallerySearch(GallerySearchReducer)
    case galleryInfo(GalleryInfoReducer)
}

extension GalleryPath.State: Equatable {}
