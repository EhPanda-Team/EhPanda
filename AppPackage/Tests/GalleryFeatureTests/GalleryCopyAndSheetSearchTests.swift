import AppComponents
import AppModels
import ClipboardClient
import ComposableArchitecture
import Foundation
import GalleryFeature
@testable import HapticsClient
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryCopyAndSheetSearchTests {
    @MainActor
    @Test
    func copyTextSavesToClipboardShowsToastAndTriggersSuccessHaptic() async {
        let copiedTexts = LockIsolated<[String]>([])
        let notifications = LockIsolated<[HapticNotification]>([])

        let store = TestStore(
            initialState: GalleryReducer.State(gallery: .preview),
            reducer: GalleryReducer.init
        ) {
            $0.clipboardClient = ClipboardClient(
                url: { nil },
                changeCount: { 0 },
                saveText: { text in copiedTexts.withValue({ $0.append(text) }) },
                saveImage: { _, _ in },
                saveImageData: { _ in false }
            )
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { style in notifications.withValue({ $0.append(style) }) }
            )
        }

        await store.send(.copyText("female:big breasts")) {
            $0.toast = .copiedToClipboardSucceeded
        }

        #expect(copiedTexts.value == ["female:big breasts"])
        #expect(notifications.value == [.success])
    }

    @MainActor
    @Test
    func sheetContainsSearchTracksAnyGallerySearchInPath() {
        var state = GallerySheetReducer.State(gallery: GalleryReducer.State(gallery: .preview))
        #expect(!state.containsSearch)

        state.path.append(.comments(CommentsReducer.State(galleryURL: .mock)))
        #expect(!state.containsSearch)

        state.path.append(.previews(PreviewsReducer.State(gallery: .preview)))
        #expect(!state.containsSearch)

        state.path.append(.galleryInfo(GalleryInfoReducer.State(gallery: .preview, galleryDetail: .preview)))
        #expect(!state.containsSearch)

        state.path.append(.gallery(GalleryReducer.State(gallery: .preview)))
        #expect(!state.containsSearch)

        state.path.append(.gallerySearch(GallerySearchReducer.State(keyword: "f:solo$")))
        #expect(state.containsSearch)

        state.path.append(.gallery(GalleryReducer.State(gallery: .preview)))
        #expect(state.containsSearch)

        state.path.append(.gallerySearch(GallerySearchReducer.State(keyword: "a:sample$")))
        #expect(state.containsSearch)

        _ = state.path.popLast()
        #expect(state.containsSearch)

        _ = state.path.popLast()
        #expect(state.containsSearch)

        _ = state.path.popLast()
        #expect(!state.containsSearch)
    }
}
