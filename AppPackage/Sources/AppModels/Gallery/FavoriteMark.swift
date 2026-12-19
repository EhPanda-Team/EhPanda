/// Session-scoped favorite state observed from the site or confirmed by a favorites write.
///
/// Stored in memory only (`@Shared(.favoriteMarks)`), reset on launch and cleared on logout:
/// - Key absent: no session override; keep the gallery's own parsed favorite fields.
/// - `.favorited(slot)`: overrides `favoriteTagIndex` and `favoriteTagName` across mounted surfaces.
/// - `.notFavorited`: explicitly clears a stale favorite mark after removal.
public enum FavoriteMark: Equatable, Hashable, Sendable {
    case favorited(Int)
    case notFavorited
}
