import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DateSeekFeature
import Foundation
import GalleryClient
import HapticsClient
@testable import SearchFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SearchDateSeekTests {
    private static let minDate = DateSeekNavigation.dateFormatter.date(from: "2026-01-01")
        ?? Date(timeIntervalSince1970: 0)
    private static let maxDate = DateSeekNavigation.dateFormatter.date(from: "2026-12-30")
        ?? Date(timeIntervalSince1970: 0)

    @MainActor
    @Test
    func searchPresentsDateSeekAndExecutesSeek() async {
        let navigation = DateSeekNavigation(
            directions: .both(
                newer: URL(filePath: "/newer"),
                older: URL(filePath: "/older")
            ),
            minimumDate: Self.minDate,
            maximumDate: Self.maxDate
        )
        let store = TestStore(
            initialState: SearchReducer.State(keyword: "artbook"),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.dateSeekButtonTapped(navigation))
        #expect(store.state.destination?.is(\.dateSeek) == true)

        await store.send(.destination(.presented(.dateSeek(.performSeek(.older)))))
        await store.receive(\.destination.presented.dateSeek.delegate.performSeek)
        await store.receive(\.performDateSeekDone)
        await store.finish()
        #expect(store.state.destination == nil)
    }
}
