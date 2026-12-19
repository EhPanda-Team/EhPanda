import AnalyticsClient
import AppComponents
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import NetworkingFeature
import Resources
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryDetailFavoritesTests {
    private struct AddCall: Equatable, Sendable {
        let host: GalleryHost
        let gid: String
        let token: String
        let favIndex: Int
    }

    private struct MoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
        let favIndex: Int
    }

    private struct RemoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
    }

    private func makeGallery(
        gid: String = "5001",
        token: String = "tok999",
        favoriteTagIndex: Int? = nil,
        favoriteTagName: String? = nil
    ) -> Gallery {
        Gallery(
            gid: gid,
            token: token,
            title: "Sample",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }

    private func makeDetail(
        isFavorited: Bool,
        favoriteTagIndex: Int? = nil,
        favoriteTagName: String? = nil
    ) -> GalleryDetail {
        var detail = GalleryDetail.preview
        detail.isFavorited = isFavorited
        detail.favoriteTagIndex = favoriteTagIndex
        detail.favoriteTagName = favoriteTagName
        return detail
    }

    @MainActor
    private func makeStore(
        gallery: Gallery,
        detail: GalleryDetail?,
        user: User = User(favoriteCategories: [1: "Read Later", 4: "Artbooks"]),
        cookieClient: CookieClient = .previewLoggedIn,
        favoritesClient: FavoritesClient = .noop,
        haptics: LockIsolated<[HapticNotification]> = LockIsolated([]),
        storage: InMemoryStorage = InMemoryStorage()
    ) -> TestStoreOf<GalleryReducer> {
        let state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            var state = GalleryReducer.State(gallery: gallery)
            state.galleryDetail = detail
            return state
        }
        return TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.appLaunchAutomationClient = .none
            $0.cookieClient = cookieClient
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.defaultInMemoryStorage = storage
            $0.downloadClient = .noop
            $0.favoritesClient = favoritesClient
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { style in
                    haptics.withValue({ $0.append(style) })
                }
            )
        }
    }

    @MainActor
    @Test
    func addFavoriteHoldsStateUntilConfirmedThenUpdatesGalleryDetailMarksAndHaptics() async {
        let addCalls = LockIsolated<[AddCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { host, gid, token, favIndex in
                addCalls.withValue({ $0.append(AddCall(host: host, gid: gid, token: token, favIndex: favIndex)) })
            },
            moveFavorites: { _, _, _ in Issue.record("moveFavorites should not be called for add") },
            removeFavorites: { _, _ in Issue.record("removeFavorites should not be called for add") }
        )

        let store = makeStore(
            gallery: makeGallery(),
            detail: makeDetail(isFavorited: false),
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.favorGallery(1)) {
            $0.isFavoriteActionInFlight = true
        }
        await store.receive({ action in
            if case .favorGalleryDone(.success, favIndex: 1) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = 1
            $0.gallery.favoriteTagName = "Read Later"
            $0.galleryDetail?.isFavorited = true
            $0.galleryDetail?.favoriteTagIndex = 1
            $0.galleryDetail?.favoriteTagName = "Read Later"
            $0.$favoriteMarks.withLock({ $0["5001"] = .favorited(1) })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(addCalls.value == [AddCall(host: .ehentai, gid: "5001", token: "tok999", favIndex: 1)])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func changeCategoryCallsMoveFavoritesNeverAddFavoriteAndUpdatesStateOnSuccess() async {
        let moveCalls = LockIsolated<[MoveCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite must never be called for category move") },
            moveFavorites: { host, gids, favIndex in
                moveCalls.withValue({ $0.append(MoveCall(host: host, gids: gids, favIndex: favIndex)) })
            },
            removeFavorites: { _, _ in Issue.record("removeFavorites should not be called when moving") }
        )

        let store = makeStore(
            gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.changeFavoriteCategory(4)) {
            $0.isFavoriteActionInFlight = true
        }
        await store.receive({ action in
            if case .changeFavoriteCategoryDone(.success, favIndex: 4) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = 4
            $0.gallery.favoriteTagName = "Artbooks"
            $0.galleryDetail?.isFavorited = true
            $0.galleryDetail?.favoriteTagIndex = 4
            $0.galleryDetail?.favoriteTagName = "Artbooks"
            $0.$favoriteMarks.withLock({ $0["5001"] = .favorited(4) })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(moveCalls.value == [MoveCall(host: .ehentai, gids: ["5001"], favIndex: 4)])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func selectingCurrentCheckedCategoryRoutesToRemoveFavorites() async {
        let (removeStream, removeContinuation) = AsyncStream<Void>.makeStream()
        let removeCalls = LockIsolated<[RemoveCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite should not be called") },
            moveFavorites: { _, _, _ in Issue.record("moveFavorites should not be called for current slot") },
            removeFavorites: { host, gids in
                removeCalls.withValue({ $0.append(RemoveCall(host: host, gids: gids)) })
                for await _ in removeStream {
                    break
                }
            }
        )

        let store = makeStore(
            gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.changeFavoriteCategory(1))
        await store.receive(\.unfavorGallery) {
            $0.isFavoriteActionInFlight = true
        }
        removeContinuation.yield(())
        removeContinuation.finish()
        await store.receive({ action in
            if case .unfavorGalleryDone(.success) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = nil
            $0.gallery.favoriteTagName = nil
            $0.galleryDetail?.isFavorited = false
            $0.galleryDetail?.favoriteTagIndex = nil
            $0.galleryDetail?.favoriteTagName = nil
            $0.$favoriteMarks.withLock({ $0["5001"] = .notFavorited })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(removeCalls.value == [RemoveCall(host: .ehentai, gids: ["5001"])])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func plainUnfavorCallsRemoveFavoritesAndSetsNotFavoritedMark() async {
        let removeCalls = LockIsolated<[RemoveCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite should not be called") },
            moveFavorites: { _, _, _ in Issue.record("moveFavorites should not be called") },
            removeFavorites: { host, gids in
                removeCalls.withValue({ $0.append(RemoveCall(host: host, gids: gids)) })
            }
        )

        let store = makeStore(
            gallery: makeGallery(favoriteTagIndex: 4, favoriteTagName: "Artbooks"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 4, favoriteTagName: "Artbooks"),
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.unfavorGallery) {
            $0.isFavoriteActionInFlight = true
        }
        await store.receive({ action in
            if case .unfavorGalleryDone(.success) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = nil
            $0.gallery.favoriteTagName = nil
            $0.galleryDetail?.isFavorited = false
            $0.galleryDetail?.favoriteTagIndex = nil
            $0.galleryDetail?.favoriteTagName = nil
            $0.$favoriteMarks.withLock({ $0["5001"] = .notFavorited })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(removeCalls.value == [RemoveCall(host: .ehentai, gids: ["5001"])])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func duplicateTriggersAreIgnoredWhileFavoriteMutationIsInFlight() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let callCount = LockIsolated(0)
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in
                callCount.withValue({ $0 += 1 })
                for await _ in stream {
                    break
                }
            },
            moveFavorites: { _, _, _ in callCount.withValue({ $0 += 1 }) },
            removeFavorites: { _, _ in callCount.withValue({ $0 += 1 }) }
        )

        let store = makeStore(
            gallery: makeGallery(),
            detail: makeDetail(isFavorited: false),
            favoritesClient: client
        )

        await store.send(.favorGallery(1)) {
            $0.isFavoriteActionInFlight = true
        }
        await store.send(.favorGallery(2))
        await store.send(.changeFavoriteCategory(4))
        await store.send(.unfavorGallery)

        continuation.yield(())
        continuation.finish()

        await store.receive({ action in
            if case .favorGalleryDone(.success, favIndex: 1) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = 1
            $0.gallery.favoriteTagName = "Read Later"
            $0.galleryDetail?.isFavorited = true
            $0.galleryDetail?.favoriteTagIndex = 1
            $0.galleryDetail?.favoriteTagName = "Read Later"
            $0.$favoriteMarks.withLock({ $0["5001"] = .favorited(1) })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(callCount.value == 1)
    }

    @MainActor
    @Test
    func failuresLeaveStateUnchangedShowActionTitledPersistentToastAndPresentErrorInfo() async throws {
        struct FailureScenario {
            let kind: FavoriteMutationKind
            let action: GalleryReducer.Action
            let gallery: Gallery
            let detail: GalleryDetail
        }

        let scenarios: [FailureScenario] = [
            FailureScenario(
                kind: .add,
                action: .favorGallery(1),
                gallery: makeGallery(),
                detail: makeDetail(isFavorited: false)
            ),
            FailureScenario(
                kind: .changeCategory,
                action: .changeFavoriteCategory(4),
                gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
                detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later")
            ),
            FailureScenario(
                kind: .remove,
                action: .unfavorGallery,
                gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
                detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later")
            )
        ]

        for scenario in scenarios {
            let kind = scenario.kind
            let action = scenario.action
            let gallery = scenario.gallery
            let detail = scenario.detail
            let haptics = LockIsolated<[HapticNotification]>([])
            let store = makeStore(
                gallery: gallery,
                detail: detail,
                favoritesClient: .failing(.networkingFailed),
                haptics: haptics
            )

            await store.send(action) {
                $0.isFavoriteActionInFlight = true
            }

            let expectedToast = AppAlertState<Never>.favoritesFailure(
                kind,
                gid: "5001",
                error: .networkingFailed
            )
            switch kind {
            case .add:
                await store.receive({ action in
                    if case .favorGalleryDone(.failure(.networkingFailed), favIndex: 1) = action { return true }
                    return false
                }) {
                    $0.isFavoriteActionInFlight = false
                    $0.toast = expectedToast
                }
            case .changeCategory:
                await store.receive({ action in
                    if case .changeFavoriteCategoryDone(.failure(.networkingFailed), favIndex: 4) = action {
                        return true
                    }
                    return false
                }) {
                    $0.isFavoriteActionInFlight = false
                    $0.toast = expectedToast
                }
            case .remove:
                await store.receive({ action in
                    if case .unfavorGalleryDone(.failure(.networkingFailed)) = action { return true }
                    return false
                }) {
                    $0.isFavoriteActionInFlight = false
                    $0.toast = expectedToast
                }
            }

            #expect(store.state.gallery == gallery)
            #expect(store.state.galleryDetail == detail)
            #expect(store.state.favoriteMarks.isEmpty)
            #expect(haptics.value == [.error])

            let errorInfo = try #require(store.state.toast?.errorInfo)
            await store.send(.presentErrorInfo(errorInfo)) {
                $0.destination = .errorInfo(errorInfo)
            }
        }
    }

    @MainActor
    @Test
    func openFavoriteCategoryPickerRequiresSignedInFavoritedStateAndSelectionRoutesProperly() async {
        let signedOutStore = makeStore(
            gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            cookieClient: .noop
        )
        await signedOutStore.send(.openFavoriteCategoryPicker)
        #expect(signedOutStore.state.destination == nil)

        let unfavoritedStore = makeStore(
            gallery: makeGallery(),
            detail: makeDetail(isFavorited: false),
            cookieClient: .previewLoggedIn
        )
        await unfavoritedStore.send(.openFavoriteCategoryPicker)
        #expect(unfavoritedStore.state.destination == nil)

        let (moveStream, moveContinuation) = AsyncStream<Void>.makeStream()
        let (removeStream, removeContinuation) = AsyncStream<Void>.makeStream()
        let moveCalls = LockIsolated<[MoveCall]>([])
        let removeCalls = LockIsolated<[RemoveCall]>([])
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite should not be called") },
            moveFavorites: { host, gids, favIndex in
                moveCalls.withValue({ $0.append(MoveCall(host: host, gids: gids, favIndex: favIndex)) })
                for await _ in moveStream {
                    break
                }
            },
            removeFavorites: { host, gids in
                removeCalls.withValue({ $0.append(RemoveCall(host: host, gids: gids)) })
                for await _ in removeStream {
                    break
                }
            }
        )
        let store = makeStore(
            gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            cookieClient: .previewLoggedIn,
            favoritesClient: client
        )

        await store.send(.openFavoriteCategoryPicker) {
            $0.destination = .favoriteCategoryPicker(.changeAllowingRemoval(1))
        }
        await store.send(.favoriteCategoryPickerSelected(4)) {
            $0.destination = nil
        }
        await store.receive(\.changeFavoriteCategory) {
            $0.isFavoriteActionInFlight = true
        }
        moveContinuation.yield(())
        moveContinuation.finish()
        await store.receive({ action in
            if case .changeFavoriteCategoryDone(.success, favIndex: 4) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = 4
            $0.gallery.favoriteTagName = "Artbooks"
            $0.galleryDetail?.isFavorited = true
            $0.galleryDetail?.favoriteTagIndex = 4
            $0.galleryDetail?.favoriteTagName = "Artbooks"
            $0.$favoriteMarks.withLock({ $0["5001"] = .favorited(4) })
        }
        await store.receive(\.fetchGalleryDetail)

        await store.send(.openFavoriteCategoryPicker) {
            $0.destination = .favoriteCategoryPicker(.changeAllowingRemoval(4))
        }
        await store.send(.favoriteCategoryPickerSelected(4)) {
            $0.destination = nil
        }
        await store.receive(\.unfavorGallery) {
            $0.isFavoriteActionInFlight = true
        }
        removeContinuation.yield(())
        removeContinuation.finish()
        await store.receive({ action in
            if case .unfavorGalleryDone(.success) = action { return true }
            return false
        }) {
            $0.isFavoriteActionInFlight = false
            $0.gallery.favoriteTagIndex = nil
            $0.gallery.favoriteTagName = nil
            $0.galleryDetail?.isFavorited = false
            $0.galleryDetail?.favoriteTagIndex = nil
            $0.galleryDetail?.favoriteTagName = nil
            $0.$favoriteMarks.withLock({ $0["5001"] = .notFavorited })
        }
        await store.receive(\.fetchGalleryDetail)

        #expect(moveCalls.value == [MoveCall(host: .ehentai, gids: ["5001"], favIndex: 4)])
        #expect(removeCalls.value == [RemoveCall(host: .ehentai, gids: ["5001"])])
    }

    /// FAV-08: the detail page follows the live favorite mark while it is open. A gallery removed from a list row
    /// (Detail Search, Front Page, Downloads) writes `.notFavorited`, and the detail page the person goes back to
    /// must show it unfavorited and act on that, even though its own last reading of the site still says favorited.
    @MainActor
    @Test
    func liveFavoriteMarkWrittenElsewhereOutranksTheDetailPagesOwnReading() async {
        let storage = InMemoryStorage()
        let store = makeStore(
            gallery: makeGallery(favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            detail: makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later"),
            cookieClient: .previewLoggedIn,
            storage: storage
        )
        store.exhaustivity = .off
        #expect(store.state.favoriteStatus.isFavorited)
        #expect(store.state.favoriteStatus.slot == 1)

        // Another screen removes the gallery while this page stays in the navigation stack.
        withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0["5001"] = .notFavorited })
        }
        #expect(!store.state.favoriteStatus.isFavorited)
        #expect(store.state.favoriteStatus.slot == nil)
        await store.send(.openFavoriteCategoryPicker)
        #expect(store.state.destination == nil)

        // And another adds it back in a different slot.
        withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0["5001"] = .favorited(4) })
        }
        #expect(store.state.favoriteStatus == GalleryFavoriteStatus(
            mark: .favorited(4), gallery: store.state.gallery, galleryDetail: nil
        ))
        await store.send(.openFavoriteCategoryPicker)
        #expect(store.state.destination == .favoriteCategoryPicker(.changeAllowingRemoval(4)))
        await store.send(.favoriteCategoryPickerSelected(4))
        await store.receive(\.unfavorGallery)
        await store.skipReceivedActions()
    }

    @Test
    func favoriteStatusPrefersTheLiveMarkAndFallsBackToTheDetailThenTheListItem() {
        let listItem = makeGallery(favoriteTagIndex: 3, favoriteTagName: "Favorites 3")
        let favoritedDetail = makeDetail(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Read Later")
        let unfavoritedDetail = makeDetail(isFavorited: false)

        let marked = GalleryFavoriteStatus(mark: .favorited(4), gallery: listItem, galleryDetail: unfavoritedDetail)
        #expect(marked.isFavorited)
        #expect(marked.slot == 4)

        let unmarked = GalleryFavoriteStatus(mark: .notFavorited, gallery: listItem, galleryDetail: favoritedDetail)
        #expect(!unmarked.isFavorited)
        #expect(unmarked.slot == nil)

        let fromDetail = GalleryFavoriteStatus(mark: nil, gallery: listItem, galleryDetail: favoritedDetail)
        #expect(fromDetail.isFavorited)
        #expect(fromDetail.slot == 1)
        #expect(fromDetail.siteCategoryName == "Read Later")

        let detailSaysNo = GalleryFavoriteStatus(mark: nil, gallery: listItem, galleryDetail: unfavoritedDetail)
        #expect(!detailSaysNo.isFavorited)

        for pending in [nil, GalleryDetail.empty] {
            let fromListItem = GalleryFavoriteStatus(mark: nil, gallery: listItem, galleryDetail: pending)
            #expect(fromListItem.isFavorited)
            #expect(fromListItem.slot == 3)
        }

        let outOfRange = GalleryFavoriteStatus(mark: .favorited(12), gallery: listItem, galleryDetail: favoritedDetail)
        #expect(outOfRange == fromDetail)
    }

    @MainActor
    @Test
    func stateInitOverlaysExistingSharedFavoriteMarks() {
        let storage = InMemoryStorage()
        withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var user
            $user.withLock({ $0 = User(favoriteCategories: [2: "Manga"]) })
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0["5001"] = .favorited(2) })

            let state = GalleryReducer.State(gallery: makeGallery())
            #expect(state.gallery.favoriteTagIndex == 2)
            #expect(state.gallery.favoriteTagName == "Manga")
            #expect(state.gallery.isFavorite)
        }
    }

    @MainActor
    @Test
    func fetchGalleryDetailSuccessSyncsResolvedFavoriteStateIntoFavoriteMarks() async {
        let store = makeStore(
            gallery: makeGallery(),
            detail: nil
        )
        store.exhaustivity = .off

        let favoritedDetail = makeDetail(isFavorited: true, favoriteTagIndex: 4, favoriteTagName: "Artbooks")
        await store.send(
            .fetchGalleryDetailDone(
                .success(
                    GalleryDetailResponse(
                        galleryDetail: favoritedDetail,
                        galleryState: GalleryState(gid: "5001"),
                        apiKey: "key"
                    )
                )
            )
        )
        await store.skipReceivedActions(strict: false)
        #expect(store.state.favoriteMarks["5001"] == .favorited(4))

        let unfavoritedDetail = makeDetail(isFavorited: false, favoriteTagIndex: nil, favoriteTagName: nil)
        await store.send(
            .fetchGalleryDetailDone(
                .success(
                    GalleryDetailResponse(
                        galleryDetail: unfavoritedDetail,
                        galleryState: GalleryState(gid: "5001"),
                        apiKey: "key"
                    )
                )
            )
        )
        await store.skipReceivedActions(strict: false)
        #expect(store.state.favoriteMarks["5001"] == .notFavorited)
    }
}
