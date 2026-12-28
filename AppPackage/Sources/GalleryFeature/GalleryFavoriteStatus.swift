import AppModels

/// Whether Gallery Detail shows its gallery as a favorite, and in which slot.
///
/// The session's live favorite mark for the gallery comes first: a gallery favorited, moved or removed anywhere else
/// in the app (a list row, Downloads, Favorites) writes that mark, so the detail page's heart changes with it while
/// the page is open. Only a gallery with no mark falls back to what the page itself last read from the site, and
/// before the page has loaded, to the list item it was opened from. The header draws this and the reducer acts on it,
/// so the heart, its menu and the category picker never disagree.
struct GalleryFavoriteStatus: Equatable {
    let isFavorited: Bool
    /// The slot (0...9) the gallery is in, `nil` when it is not a favorite or the slot is unknown.
    let slot: Int?
    /// The slot's name as the site showed it, for a favorite whose slot number is unknown.
    let siteCategoryName: String?

    init(mark: FavoriteMark?, gallery: Gallery, galleryDetail: GalleryDetail?) {
        switch mark {
        case .favorited(let slot) where (0...9).contains(slot):
            isFavorited = true
            self.slot = slot
            siteCategoryName = nil
        case .notFavorited:
            isFavorited = false
            slot = nil
            siteCategoryName = nil
        case .favorited, .none:
            if let galleryDetail, galleryDetail != .empty {
                isFavorited = galleryDetail.isFavorited
                slot = galleryDetail.favoriteTagIndex ?? gallery.favoriteTagIndex
                siteCategoryName = galleryDetail.favoriteTagName ?? gallery.favoriteTagName
            } else {
                isFavorited = gallery.isFavorite
                slot = gallery.favoriteTagIndex
                siteCategoryName = gallery.favoriteTagName
            }
        }
    }
}

extension GalleryReducer.State {
    /// The favorite state the header shows and the favorite actions start from (``GalleryFavoriteStatus``).
    var favoriteStatus: GalleryFavoriteStatus {
        GalleryFavoriteStatus(mark: favoriteMarks[gid], gallery: gallery, galleryDetail: galleryDetail)
    }

    /// Whether this gallery currently resolves as favorited across session marks, detail, and list state.
    public var isCurrentlyFavorited: Bool {
        favoriteStatus.isFavorited
    }
}
