import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import FavoritesClient
import Foundation
@testable import GalleryFeature
import GalleryListComponents
import HapticsClient
import Resources
import Testing
import TestingSupport

/// The requests made for several galleries at once: a selection's Move and Remove, and adding several.
@Suite(.isolatedAppStorage)
struct GalleryFavoritesBatchTests {
    private static let gids = ["1", "2", "3", "4", "5"]

    private struct Calls: Equatable, Sendable {
        var added = [String]()
        var moved = [[String]]()
        var removed = [[String]]()
    }

    private func makeGallery(gid: String, favoriteTagIndex: Int? = 1) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok\(gid)",
            title: "Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 20,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagIndex.map({ "Favorites \($0)" })
        )
    }

    /// Records each request, and fails those for `failingGIDs`. With an `answer` stream, a move or a removal is
    /// answered only once that yields, so that a test can follow the request's start before its result.
    private func makeClient(
        calls: LockIsolated<Calls>,
        failingGIDs: Set<String> = [],
        answer: AsyncStream<Void>? = nil
    ) -> FavoritesClient {
        FavoritesClient(
            addFavorite: { _, gid, _, _ throws(AppError) in
                calls.withValue({ $0.added.append(gid) })
                if failingGIDs.contains(gid) { throw AppError.networkingFailed }
            },
            moveFavorites: { _, gids, _ throws(AppError) in
                calls.withValue({ $0.moved.append(gids) })
                if let answer {
                    for await _ in answer {
                        break
                    }
                }
                if !failingGIDs.isDisjoint(with: gids) { throw AppError.networkingFailed }
            },
            removeFavorites: { _, gids throws(AppError) in
                calls.withValue({ $0.removed.append(gids) })
                if let answer {
                    for await _ in answer {
                        break
                    }
                }
                if !failingGIDs.isDisjoint(with: gids) { throw AppError.networkingFailed }
            }
        )
    }

    @MainActor
    private func makeStore(
        cookieClient: CookieClient = .previewLoggedIn,
        favoritesClient: FavoritesClient,
        haptics: LockIsolated<[HapticNotification]> = LockIsolated([])
    ) -> TestStoreOf<GalleryFavoritesReducer> {
        TestStore(initialState: GalleryFavoritesReducer.State(), reducer: GalleryFavoritesReducer.init) {
            $0.cookieClient = cookieClient
            $0.favoritesClient = favoritesClient
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { feedback in
                    haptics.withValue({ $0.append(feedback) })
                }
            )
        }
    }

    @MainActor
    @Test
    func movingFiveGalleriesSendsOneRequest() async {
        let calls = LockIsolated(Calls())
        let (answer, continuation) = AsyncStream<Void>.makeStream()
        let store = makeStore(favoritesClient: makeClient(calls: calls, answer: answer))
        let galleries = Self.gids.map({ makeGallery(gid: $0) })

        await store.send(.openSelectionCategoryPicker(galleries)) {
            $0.destination = .categoryPicker(.init(selection: galleries, behavior: .changeDisablingCurrent(1)))
        }
        await store.send(.selectionCategoryPicked(gids: Self.gids, slot: 3)) {
            $0.destination = nil
            $0.selectionRequest = .init(kind: .move, gids: Self.gids)
        }
        await store.receive(\.move) {
            $0.inFlightGIDs = Set(Self.gids)
        }
        continuation.yield(())
        continuation.finish()
        await store.receive(\.moveDone) {
            $0.inFlightGIDs = []
            $0.selectionRequest = nil
            $0.$favoriteMarks.withLock { marks in
                for gid in Self.gids {
                    marks[gid] = .favorited(3)
                }
            }
        }
        await store.receive(\.delegate.didMove)
        await store.finish()

        #expect(calls.value == Calls(moved: [Self.gids]))
    }

    @MainActor
    @Test(arguments: [
        (slots: [2, 2, 2], checked: Int?.some(2)),
        (slots: [2, 4, 2], checked: Int?.none)
    ])
    func thePickerChecksOnlyACategoryEveryGalleryIsIn(slots: [Int], checked: Int?) async {
        let store = makeStore(favoritesClient: makeClient(calls: LockIsolated(Calls())))
        let galleries = zip(Self.gids, slots).map({ makeGallery(gid: $0, favoriteTagIndex: $1) })

        await store.send(.openSelectionCategoryPicker(galleries)) {
            $0.destination = .categoryPicker(
                .init(selection: galleries, behavior: .changeDisablingCurrent(checked))
            )
        }
    }

    @MainActor
    @Test
    func cancellingThePickerOrTheConfirmationSendsNothing() async {
        let calls = LockIsolated(Calls())
        let store = makeStore(favoritesClient: makeClient(calls: calls))
        let galleries = ["1", "2"].map({ makeGallery(gid: $0) })

        await store.send(.openSelectionCategoryPicker(galleries)) {
            $0.destination = .categoryPicker(.init(selection: galleries, behavior: .changeDisablingCurrent(1)))
        }
        await store.send(.destination(.dismiss)) {
            $0.destination = nil
        }
        await store.send(.openRemoveConfirmation(gids: ["1", "2"])) {
            $0.removeConfirmation = Self.confirmation(gids: ["1", "2"])
        }
        await store.send(.removeConfirmation(.dismiss)) {
            $0.removeConfirmation = nil
        }
        await store.finish()

        #expect(calls.value == Calls())
    }

    @MainActor
    @Test
    func removingFiveGalleriesAsksFirstAndSendsOneRequest() async {
        let calls = LockIsolated(Calls())
        let (answer, continuation) = AsyncStream<Void>.makeStream()
        let store = makeStore(favoritesClient: makeClient(calls: calls, answer: answer))

        await store.send(.openRemoveConfirmation(gids: Self.gids)) {
            $0.removeConfirmation = Self.confirmation(gids: Self.gids)
        }
        #expect(calls.value == Calls())

        await store.send(.removeConfirmation(.presented(.confirm(gids: Self.gids)))) {
            $0.removeConfirmation = nil
            $0.selectionRequest = .init(kind: .remove, gids: Self.gids)
        }
        await store.receive(\.remove) {
            $0.inFlightGIDs = Set(Self.gids)
        }
        continuation.yield(())
        continuation.finish()
        await store.receive(\.removeDone) {
            $0.inFlightGIDs = []
            $0.selectionRequest = nil
            $0.$favoriteMarks.withLock { marks in
                for gid in Self.gids {
                    marks[gid] = .notFavorited
                }
            }
        }
        await store.receive(\.delegate.didRemove)
        await store.finish()

        #expect(calls.value == Calls(removed: [Self.gids]))
    }

    @MainActor
    @Test
    func oneActionOnASelectionRunsAtATime() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let store = makeStore(favoritesClient: FavoritesClient(
            addFavorite: { _, _, _, _ in Issue.record("addFavorite must not be called") },
            moveFavorites: { _, _, _ in
                for await _ in stream {
                    break
                }
            },
            removeFavorites: { _, _ in Issue.record("removeFavorites must not be called") }
        ))

        await store.send(.selectionCategoryPicked(gids: ["1", "2"], slot: 3)) {
            $0.selectionRequest = .init(kind: .move, gids: ["1", "2"])
        }
        await store.receive(\.move) {
            $0.inFlightGIDs = ["1", "2"]
        }
        // Another selection, even of other galleries, waits for the first.
        await store.send(.openRemoveConfirmation(gids: ["3"]))
        await store.send(.openSelectionCategoryPicker([makeGallery(gid: "3")]))
        await store.send(.selectionCategoryPicked(gids: ["3"], slot: 4))

        continuation.yield(())
        continuation.finish()
        await store.receive(\.moveDone) {
            $0.inFlightGIDs = []
            $0.selectionRequest = nil
            $0.$favoriteMarks.withLock { marks in
                marks["1"] = .favorited(3)
                marks["2"] = .favorited(3)
            }
        }
        await store.receive(\.delegate.didMove)
        await store.finish()
    }

    @MainActor
    @Test
    func signedOutAsksForNothing() async {
        let store = makeStore(cookieClient: .noop, favoritesClient: .noop)

        await store.send(.openSelectionCategoryPicker([makeGallery(gid: "1")]))
        await store.send(.openRemoveConfirmation(gids: ["1"]))
    }

    @MainActor
    @Test(arguments: [["1"], ["1", "2", "3"]])
    func aFailedRemovalShowsOneToastAndIsNotSentAgain(gids: [String]) async {
        let calls = LockIsolated(Calls())
        let haptics = LockIsolated<[HapticNotification]>([])
        let store = makeStore(
            favoritesClient: makeClient(calls: calls, failingGIDs: Set(gids)),
            haptics: haptics
        )
        let title: LocalizedStringResource = gids.count > 1
            ? .RLocalizable.favoritesRemoveBatchFailed
            : .RLocalizable.favoritesRemoveFailed

        await store.send(.openRemoveConfirmation(gids: gids)) {
            $0.removeConfirmation = Self.confirmation(gids: gids)
        }
        await store.send(.removeConfirmation(.presented(.confirm(gids: gids)))) {
            $0.removeConfirmation = nil
            $0.selectionRequest = .init(kind: .remove, gids: gids)
        }
        await store.receive(\.remove) {
            $0.inFlightGIDs = Set(gids)
        }
        await store.receive(\.removeDone) {
            $0.inFlightGIDs = []
            $0.selectionRequest = nil
            $0.toast = .favoritesFailure(
                .remove, gid: gids.joined(separator: ","), error: .networkingFailed, galleryCount: gids.count
            )
        }
        await store.finish()

        #expect(store.state.toast?.title == TextState(localized: title))
        #expect(calls.value == Calls(removed: [gids]))
        #expect(haptics.value == [.error])
    }

    @MainActor
    @Test(arguments: [["1"], ["1", "2", "3"]])
    func aFailedMoveShowsOneToastAndIsNotSentAgain(gids: [String]) async {
        let calls = LockIsolated(Calls())
        let haptics = LockIsolated<[HapticNotification]>([])
        let store = makeStore(
            favoritesClient: makeClient(calls: calls, failingGIDs: Set(gids)),
            haptics: haptics
        )

        await store.send(.selectionCategoryPicked(gids: gids, slot: 3)) {
            $0.selectionRequest = .init(kind: .move, gids: gids)
        }
        await store.receive(\.move) {
            $0.inFlightGIDs = Set(gids)
        }
        await store.receive(\.moveDone) {
            $0.inFlightGIDs = []
            $0.selectionRequest = nil
            $0.toast = .favoritesFailure(
                .changeCategory, gid: gids.joined(separator: ","), error: .networkingFailed
            )
        }
        await store.finish()

        #expect(store.state.toast?.title == TextState(localized: .RLocalizable.favoritesChangeCategoryFailed))
        #expect(calls.value == Calls(moved: [gids]))
        #expect(haptics.value == [.error])
    }

    @MainActor
    @Test
    func addingThreeGalleriesOfWhichTwoFailShowsOneToast() async {
        let calls = LockIsolated(Calls())
        let haptics = LockIsolated<[HapticNotification]>([])
        let store = makeStore(
            favoritesClient: makeClient(calls: calls, failingGIDs: ["2", "3"]),
            haptics: haptics
        )
        let galleries = ["1", "2", "3"].map({ makeGallery(gid: $0, favoriteTagIndex: nil) })

        await store.send(.addBatch(galleries, slot: 4)) {
            $0.inFlightGIDs = ["1", "2", "3"]
        }
        await store.receive(\.addBatchDone) {
            $0.inFlightGIDs = []
            $0.$favoriteMarks.withLock({ $0["1"] = .favorited(4) })
            $0.toast = .favoritesFailure(.add, gid: "2,3", error: .networkingFailed, galleryCount: 2)
        }
        await store.receive(\.delegate.didAdd)
        await store.finish()

        #expect(store.state.toast?.title == TextState(localized: .RLocalizable.favoritesAddBatchFailed))
        #expect(calls.value.added.sorted() == ["1", "2", "3"])
        #expect(haptics.value == [.error])
    }

    @MainActor
    @Test
    func theConfirmationStatesTheNumberOfGalleries() async {
        let store = makeStore(favoritesClient: makeClient(calls: LockIsolated(Calls())))

        await store.send(.openRemoveConfirmation(gids: ["1", "2"])) {
            $0.removeConfirmation = Self.confirmation(gids: ["1", "2"])
        }
        let confirmation = store.state.removeConfirmation
        #expect(confirmation?.title == TextState(localized: .RLocalizable.favoritesRemoveConfirmationTitle(count: 2)))
        #expect(
            confirmation?.message
                == TextState(localized: .RLocalizable.favoritesRemoveConfirmationMessage(count: 2))
        )
        #expect(confirmation?.buttons.map(\.role) == [.destructive])
        #expect(
            confirmation?.buttons.map(\.label)
                == [TextState(localized: .RLocalizable.favoritesRemoveConfirmationAction(count: 2))]
        )
    }

    @Test(arguments: [
        (
            count: 1, title: "Remove Favorite?", message: "This gallery will be removed from Favorites.",
            action: "Remove Favorite"
        ),
        (
            count: 2, title: "Remove 2 Favorites?", message: "These 2 galleries will be removed from Favorites.",
            action: "Remove 2 Favorites"
        )
    ])
    func theConfirmationWordingFollowsTheCount(count: Int, title: String, message: String, action: String) {
        #expect(english(.RLocalizable.favoritesRemoveConfirmationTitle(count: count)) == title)
        #expect(english(.RLocalizable.favoritesRemoveConfirmationMessage(count: count)) == message)
        #expect(english(.RLocalizable.favoritesRemoveConfirmationAction(count: count)) == action)
    }

    @MainActor
    @Test
    func batchActionsFromStoreAskBeforeRemovingMultipleAndUseAddBatch() async throws {
        let calls = LockIsolated(Calls())
        let haptics = LockIsolated<[HapticNotification]>([])
        let store = withDependencies {
            $0.cookieClient = .previewLoggedIn
            $0.favoritesClient = makeClient(calls: calls, failingGIDs: ["3"])
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { feedback in
                    haptics.withValue({ $0.append(feedback) })
                }
            )
        } operation: {
            Store(initialState: GalleryFavoritesReducer.State(), reducer: GalleryFavoritesReducer.init)
        }
        let actions = GalleryListFavoriteActions.from(store, isSignedIn: true)
        let first = makeGallery(gid: "1", favoriteTagIndex: 1)
        let second = makeGallery(gid: "2", favoriteTagIndex: 1)
        let third = makeGallery(gid: "3", favoriteTagIndex: nil)

        // Removing two or more asks first and sends nothing until confirmed (G-09).
        actions.onRemoveBatch([first, second])
        #expect(store.removeConfirmation == Self.confirmation(gids: ["1", "2"]))
        #expect(calls.value == Calls())

        // Confirming sends one batch removal request.
        store.send(.removeConfirmation(.presented(.confirm(gids: ["1", "2"]))))
        for _ in 0..<100 where !store.inFlightGIDs.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(calls.value.removed == [["1", "2"]])

        // Removing a single favorite from a mixed selection stays immediate (G-09).
        actions.onRemoveBatch([first])
        #expect(store.removeConfirmation == nil)
        for _ in 0..<100 where !store.inFlightGIDs.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(calls.value.removed == [["1", "2"], ["1"]])

        // Batch add uses addBatch (not individual adds) and produces one batch toast on failure.
        actions.onAddBatch([second, third], 4)
        for _ in 0..<100 where !store.inFlightGIDs.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(calls.value.added.sorted() == ["2", "3"])
        #expect(store.toast?.title == TextState(localized: .RLocalizable.favoritesAddBatchFailed))
    }

    private func english(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = Locale(identifier: "en")
        return String(localized: resource)
    }

    private static func confirmation(
        gids: [String]
    ) -> ConfirmationDialogState<GalleryFavoritesReducer.RemoveConfirmation> {
        ConfirmationDialogState(titleVisibility: .visible) {
            TextState(localized: .RLocalizable.favoritesRemoveConfirmationTitle(count: gids.count))
        } actions: {
            ButtonState(role: .destructive, action: .confirm(gids: gids)) {
                TextState(localized: .RLocalizable.favoritesRemoveConfirmationAction(count: gids.count))
            }
        } message: {
            TextState(localized: .RLocalizable.favoritesRemoveConfirmationMessage(count: gids.count))
        }
    }
}
