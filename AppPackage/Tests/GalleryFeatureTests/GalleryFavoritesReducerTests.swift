import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import FavoritesClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryFavoritesReducerTests {
    private struct AddCall: Equatable, Sendable {
        let host: GalleryHost
        let gid: String
        let token: String
        let slot: Int
    }

    private struct MoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
        let slot: Int
    }

    private struct RemoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
    }

    private func makeGallery(
        gid: String = "7001",
        token: String = "tok7001",
        favoriteTagIndex: Int? = nil,
        favoriteTagName: String? = nil
    ) -> Gallery {
        Gallery(
            gid: gid,
            token: token,
            title: "Sample Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 20,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }

    @MainActor
    private func makeStore(
        initialMarks: [String: FavoriteMark] = [:],
        user: User = User(favoriteCategories: [1: "Read Later", 3: "Artbooks"]),
        cookieClient: CookieClient = .previewLoggedIn,
        favoritesClient: FavoritesClient = .noop,
        haptics: LockIsolated<[HapticNotification]> = LockIsolated([]),
        storage: InMemoryStorage = InMemoryStorage()
    ) -> TestStoreOf<GalleryFavoritesReducer> {
        let state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            @Shared(.favoriteMarks) var sharedMarks
            $sharedMarks.withLock({ $0 = initialMarks })
            return GalleryFavoritesReducer.State()
        }
        return TestStore(initialState: state, reducer: GalleryFavoritesReducer.init) {
            $0.cookieClient = cookieClient
            $0.defaultInMemoryStorage = storage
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
    func addHoldsMarksUntilConfirmedThenUpdatesMarksDelegateAndHaptic() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let addCalls = LockIsolated<[AddCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { host, gid, token, slot in
                addCalls.withValue({ $0.append(AddCall(host: host, gid: gid, token: token, slot: slot)) })
                for await _ in stream {
                    break
                }
            },
            moveFavorites: { _, _, _ in Issue.record("moveFavorites should not be called for add") },
            removeFavorites: { _, _ in Issue.record("removeFavorites should not be called for add") }
        )

        let gallery = makeGallery(gid: "7001", token: "tokA")
        let store = makeStore(favoritesClient: client, haptics: haptics)

        await store.send(.add(gallery, slot: 1)) {
            $0.inFlightGIDs = ["7001"]
        }
        #expect(store.state.favoriteMarks.isEmpty)

        continuation.yield(())
        continuation.finish()

        await store.receive({ action in
            if case .addDone(gid: "7001", slot: 1, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["7001"] = .favorited(1) })
        }
        await store.receive(\.delegate.didAdd)
        await store.finish()

        #expect(addCalls.value == [AddCall(host: .ehentai, gid: "7001", token: "tokA", slot: 1)])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func moveSingleAndBatchCallsMoveFavoritesUpdatesAllMarksAndEmitsDelegate() async {
        let moveCalls = LockIsolated<[MoveCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite must never be called for move") },
            moveFavorites: { host, gids, slot in
                moveCalls.withValue({ $0.append(MoveCall(host: host, gids: gids, slot: slot)) })
            },
            removeFavorites: { _, _ in Issue.record("removeFavorites should not be called for move") }
        )

        let store = makeStore(
            initialMarks: ["7001": .favorited(1), "7002": .favorited(0)],
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.move(gids: ["7001"], slot: 3)) {
            $0.inFlightGIDs = ["7001"]
        }
        await store.receive({ action in
            if case .moveDone(gids: ["7001"], slot: 3, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["7001"] = .favorited(3) })
        }
        await store.receive(\.delegate.didMove)

        await store.send(.move(gids: ["7001", "7002"], slot: 5)) {
            $0.inFlightGIDs = ["7001", "7002"]
        }
        await store.receive({ action in
            if case .moveDone(gids: ["7001", "7002"], slot: 5, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock { marks in
                marks["7001"] = .favorited(5)
                marks["7002"] = .favorited(5)
            }
        }
        await store.receive(\.delegate.didMove)
        await store.finish()

        #expect(
            moveCalls.value == [
                MoveCall(host: .ehentai, gids: ["7001"], slot: 3),
                MoveCall(host: .ehentai, gids: ["7001", "7002"], slot: 5)
            ]
        )
        #expect(haptics.value == [.success, .success])
    }

    @MainActor
    @Test
    func removeSingleAndBatchWorksFromGIDsDirectlyWithoutDetailFetch() async {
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
            initialMarks: ["8001": .favorited(2), "8002": .favorited(4)],
            favoritesClient: client,
            haptics: haptics
        )

        await store.send(.remove(gids: ["8001", "8002"])) {
            $0.inFlightGIDs = ["8001", "8002"]
        }
        await store.receive({ action in
            if case .removeDone(gids: ["8001", "8002"], .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock { marks in
                marks["8001"] = .notFavorited
                marks["8002"] = .notFavorited
            }
        }
        await store.receive(\.delegate.didRemove)
        await store.finish()

        #expect(removeCalls.value == [RemoveCall(host: .ehentai, gids: ["8001", "8002"])])
        #expect(haptics.value == [.success])
    }

    @MainActor
    @Test
    func duplicateConcurrentMutationsForOverlappingGIDsAreIgnoredWhileInFlight() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let moveCount = LockIsolated(0)
        let removeCount = LockIsolated(0)
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite should not be called") },
            moveFavorites: { _, _, _ in
                moveCount.withValue({ $0 += 1 })
                for await _ in stream {
                    break
                }
            },
            removeFavorites: { _, _ in
                removeCount.withValue({ $0 += 1 })
            }
        )

        let gallery = makeGallery(gid: "7001")
        let store = makeStore(favoritesClient: client)

        await store.send(.move(gids: ["7001"], slot: 2)) {
            $0.inFlightGIDs = ["7001"]
        }
        await store.send(.add(gallery, slot: 3))
        await store.send(.move(gids: ["7001", "7002"], slot: 4))
        await store.send(.remove(gids: ["7001"]))

        continuation.yield(())
        continuation.finish()

        await store.receive({ action in
            if case .moveDone(gids: ["7001"], slot: 2, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["7001"] = .favorited(2) })
        }
        await store.receive(\.delegate.didMove)
        await store.finish()

        #expect(moveCount.value == 1)
        #expect(removeCount.value == 0)
    }

    @MainActor
    @Test(arguments: [FavoriteMutationKind.add, .changeCategory, .remove])
    func failuresClearInFlightLeaveMarksUnchangedPlayErrorHapticAndPresentErrorInfo(
        kind: FavoriteMutationKind
    ) async throws {
        let haptics = LockIsolated<[HapticNotification]>([])
        let initialMarks: [String: FavoriteMark] = kind == .add ? [:] : ["7001": .favorited(1)]
        let store = makeStore(
            initialMarks: initialMarks,
            favoritesClient: .failing(.networkingFailed),
            haptics: haptics
        )
        let gallery = makeGallery(gid: "7001", token: "tok7001")
        let expectedToast = AppAlertState<Never>.favoritesFailure(kind, gid: "7001", error: .networkingFailed)

        switch kind {
        case .add:
            await store.send(.add(gallery, slot: 1)) {
                $0.inFlightGIDs = ["7001"]
            }
            await store.receive({ action in
                if case .addDone(gid: "7001", slot: 1, .failure(.networkingFailed)) = action { return true }
                return false
            }) {
                $0.inFlightGIDs = []
                $0.toast = expectedToast
            }
        case .changeCategory:
            await store.send(.move(gids: ["7001"], slot: 3)) {
                $0.inFlightGIDs = ["7001"]
            }
            await store.receive({ action in
                if case .moveDone(gids: ["7001"], slot: 3, .failure(.networkingFailed)) = action { return true }
                return false
            }) {
                $0.inFlightGIDs = []
                $0.toast = expectedToast
            }
        case .remove:
            await store.send(.remove(gids: ["7001"])) {
                $0.inFlightGIDs = ["7001"]
            }
            await store.receive({ action in
                if case .removeDone(gids: ["7001"], .failure(.networkingFailed)) = action { return true }
                return false
            }) {
                $0.inFlightGIDs = []
                $0.toast = expectedToast
            }
        }

        await store.finish()
        #expect(store.state.favoriteMarks == initialMarks)
        #expect(haptics.value == [.error])

        let errorInfo = try #require(store.state.toast?.errorInfo)
        await store.send(.presentErrorInfo(errorInfo)) {
            $0.destination = .errorInfo(errorInfo)
        }
    }

    @MainActor
    @Test
    func openCategoryPickerRequiresLoginAndSelectionRoutesAddMoveAndNoOp() async {
        let unfavorited = makeGallery(gid: "7001", token: "tok1")
        let signedOutStore = makeStore(cookieClient: .noop)
        await signedOutStore.send(.openCategoryPicker(unfavorited))
        #expect(signedOutStore.state.destination == nil)

        let (addStream, addContinuation) = AsyncStream<Void>.makeStream()
        let (moveStream, moveContinuation) = AsyncStream<Void>.makeStream()
        let client = FavoritesClient(
            addFavorite: { _, _, _, _ in
                for await _ in addStream {
                    break
                }
            },
            moveFavorites: { _, _, _ in
                for await _ in moveStream {
                    break
                }
            },
            removeFavorites: { _, _ in Issue.record("removeFavorites should not be called") }
        )

        let store = makeStore(
            cookieClient: .previewLoggedIn,
            favoritesClient: client
        )

        // Unfavorited opens `.add` and selecting slot 1 routes to `.add`.
        await store.send(.openCategoryPicker(unfavorited)) {
            $0.destination = .categoryPicker(.init(gallery: unfavorited, behavior: .add))
        }
        await store.send(.categoryPickerSelected(unfavorited, slot: 1)) {
            $0.destination = nil
        }
        await store.receive(\.add) {
            $0.inFlightGIDs = ["7001"]
        }
        addContinuation.yield(())
        addContinuation.finish()
        await store.receive({ action in
            if case .addDone(gid: "7001", slot: 1, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["7001"] = .favorited(1) })
        }
        await store.receive(\.delegate.didAdd)

        // Now favorited in slot 1: picker uses `.changeDisablingCurrent(1)`.
        let effectiveFavorited = makeGallery(
            gid: "7001", token: "tok1", favoriteTagIndex: 1, favoriteTagName: "Read Later"
        )
        await store.send(.openCategoryPicker(unfavorited)) {
            $0.destination = .categoryPicker(
                .init(gallery: effectiveFavorited, behavior: .changeDisablingCurrent(1))
            )
        }

        // Selecting current slot 1 is a no-op.
        await store.send(.categoryPickerSelected(effectiveFavorited, slot: 1)) {
            $0.destination = nil
        }

        // Selecting slot 3 routes to `.move`.
        await store.send(.openCategoryPicker(effectiveFavorited)) {
            $0.destination = .categoryPicker(
                .init(gallery: effectiveFavorited, behavior: .changeDisablingCurrent(1))
            )
        }
        await store.send(.categoryPickerSelected(effectiveFavorited, slot: 3)) {
            $0.destination = nil
        }
        await store.receive(\.move) {
            $0.inFlightGIDs = ["7001"]
        }
        moveContinuation.yield(())
        moveContinuation.finish()
        await store.receive({ action in
            if case .moveDone(gids: ["7001"], slot: 3, .success) = action { return true }
            return false
        }) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["7001"] = .favorited(3) })
        }
        await store.receive(\.delegate.didMove)
        await store.finish()
    }

    @Test
    func reconcileFetchedGalleriesSkipsWhenSignedOutAndReconcilesWhenSignedIn() {
        let storage = InMemoryStorage()
        let favGallery = makeGallery(gid: "101", favoriteTagIndex: 4, favoriteTagName: "Favorites 4")
        let nonFavGallery = makeGallery(gid: "102")

        withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0 = ["102": .favorited(1)] })

            GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                [favGallery, nonFavGallery],
                didLogin: false,
                into: $marks
            )
            #expect(marks == ["102": .favorited(1)])

            GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                [favGallery, nonFavGallery],
                didLogin: true,
                into: $marks
            )
            #expect(marks == ["101": .favorited(4), "102": .notFavorited])
        }
    }
}
