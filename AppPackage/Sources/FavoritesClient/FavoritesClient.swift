public import AppModels
public import ComposableArchitecture
public import Foundation
import NetworkingFeature

/// Favorites mutations against E-Hentai / ExHentai (`gallerypopups.php?act=addfav` and `favorites.php`).
///
/// Batch-ready (`gids: [String]`) for single-row actions and future multi-select batch operations,
/// behind one dependency so reducer tests control outcomes deterministically.
public struct FavoritesClient: Sendable {
    public var addFavorite: @Sendable (
        _ host: GalleryHost,
        _ gid: String,
        _ token: String,
        _ favIndex: Int
    ) async throws(AppError) -> Void

    public var moveFavorites: @Sendable (
        _ host: GalleryHost,
        _ gids: [String],
        _ favIndex: Int
    ) async throws(AppError) -> Void

    public var removeFavorites: @Sendable (
        _ host: GalleryHost,
        _ gids: [String]
    ) async throws(AppError) -> Void

    public init(
        addFavorite: @escaping @Sendable (
            _ host: GalleryHost,
            _ gid: String,
            _ token: String,
            _ favIndex: Int
        ) async throws(AppError) -> Void,
        moveFavorites: @escaping @Sendable (
            _ host: GalleryHost,
            _ gids: [String],
            _ favIndex: Int
        ) async throws(AppError) -> Void,
        removeFavorites: @escaping @Sendable (
            _ host: GalleryHost,
            _ gids: [String]
        ) async throws(AppError) -> Void
    ) {
        self.addFavorite = addFavorite
        self.moveFavorites = moveFavorites
        self.removeFavorites = removeFavorites
    }
}

// MARK: Single-Item Helpers
extension FavoritesClient {
    public func moveFavorite(
        host: GalleryHost,
        gid: String,
        to favIndex: Int
    ) async throws(AppError) {
        try await moveFavorites(host, [gid], favIndex)
    }

    public func removeFavorite(
        host: GalleryHost,
        gid: String
    ) async throws(AppError) {
        try await removeFavorites(host, [gid])
    }
}

// MARK: Live
extension FavoritesClient {
    public static let live = live(urlSession: .shared)

    public static func live(urlSession: URLSession) -> Self {
        Self(
            addFavorite: { (host, gid, token, favIndex) async throws(AppError) in
                try await FavorGalleryRequest(
                    host: host,
                    gid: gid,
                    token: token,
                    favIndex: favIndex,
                    urlSession: urlSession
                )
                .response()
            },
            moveFavorites: { (host, gids, favIndex) async throws(AppError) in
                try await ModifyFavoritesRequest(
                    host: host,
                    gids: gids,
                    action: .move(favIndex),
                    urlSession: urlSession
                )
                .response()
            },
            removeFavorites: { (host, gids) async throws(AppError) in
                try await ModifyFavoritesRequest(
                    host: host,
                    gids: gids,
                    action: .delete,
                    urlSession: urlSession
                )
                .response()
            }
        )
    }
}

// MARK: API
public enum FavoritesClientKey: DependencyKey {
    public static let liveValue = FavoritesClient.live
    public static let previewValue = FavoritesClient.noop
    public static let testValue = FavoritesClient.unimplemented
}

extension DependencyValues {
    public var favoritesClient: FavoritesClient {
        get { self[FavoritesClientKey.self] }
        set { self[FavoritesClientKey.self] = newValue }
    }
}

// MARK: Test
extension FavoritesClient {
    public static let noop = Self(
        addFavorite: { (_: GalleryHost, _: String, _: String, _: Int) async throws(AppError) in },
        moveFavorites: { (_: GalleryHost, _: [String], _: Int) async throws(AppError) in },
        removeFavorites: { (_: GalleryHost, _: [String]) async throws(AppError) in }
    )

    public static let unimplemented = Self(
        addFavorite: IssueReporting.unimplemented(
            "FavoritesClient.addFavorite", throwing: AppError.unknown
        ),
        moveFavorites: IssueReporting.unimplemented(
            "FavoritesClient.moveFavorites", throwing: AppError.unknown
        ),
        removeFavorites: IssueReporting.unimplemented(
            "FavoritesClient.removeFavorites", throwing: AppError.unknown
        )
    )

    public static func failing(_ error: AppError) -> Self {
        Self(
            addFavorite: { (_: GalleryHost, _: String, _: String, _: Int) async throws(AppError) in
                throw error
            },
            moveFavorites: { (_: GalleryHost, _: [String], _: Int) async throws(AppError) in
                throw error
            },
            removeFavorites: { (_: GalleryHost, _: [String]) async throws(AppError) in
                throw error
            }
        )
    }
}
