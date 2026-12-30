import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DateSeekFeature
import Foundation
import GalleryClient
import HapticsClient
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct DateSeekTests {
    private static let minDate = DateSeekNavigation.dateFormatter.date(from: "2026-01-01")
        ?? Date(timeIntervalSince1970: 0)
    private static let maxDate = DateSeekNavigation.dateFormatter.date(from: "2026-12-30")
        ?? Date(timeIntervalSince1970: 0)
    private static let pickedDate = DateSeekNavigation.dateFormatter.date(from: "2026-12-15")
        ?? Date(timeIntervalSince1970: 0)

    private static var sampleNavigation: DateSeekNavigation {
        DateSeekNavigation(
            directions: .both(
                newer: URL(filePath: "/newer"),
                older: URL(filePath: "/older")
            ),
            minimumDate: minDate,
            maximumDate: maxDate
        )
    }

    @MainActor
    @Test
    func dateSeekReducerClampsDateAndEmitsOlderAndNewerURLs() async {
        let navigation = DateSeekNavigation(
            directions: .older(URL(filePath: "/older")),
            minimumDate: Self.minDate,
            maximumDate: Self.maxDate
        )
        let store = TestStore(
            initialState: DateSeekReducer.State(navigation: navigation),
            reducer: DateSeekReducer.init
        ) {
            $0.hapticsClient = .noop
        }

        #expect(navigation.dateRange.contains(store.state.date))

        await store.send(.binding(.set(\.date, Self.pickedDate))) {
            $0.date = Self.pickedDate
        }

        await store.send(.performSeek(.newer))

        await store.send(.performSeek(.older))
        await store.receive(\.delegate.performSeek)
        await store.finish()
    }

    @MainActor
    @Test
    func frontPagePresentsPopoverStateAndExecutesSeek() async {
        let navigation = Self.sampleNavigation
        let store = TestStore(initialState: FrontPageReducer.State(), reducer: FrontPageReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.dateSeekButtonTapped(navigation))
        #expect(store.state.destination?.is(\.dateSeek) == true)

        await store.send(.destination(.presented(.dateSeek(.binding(.set(\.date, Self.pickedDate))))))
        await store.send(.destination(.presented(.dateSeek(.performSeek(.older)))))
        await store.receive(\.destination.presented.dateSeek.delegate.performSeek)
        await store.receive(\.performDateSeekDone)
        await store.finish()
        #expect(store.state.destination == nil)
    }

    @MainActor
    @Test
    func watchedPresentsPopoverStateAndExecutesSeek() async {
        let navigation = Self.sampleNavigation
        let store = TestStore(initialState: WatchedReducer.State(), reducer: WatchedReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .previewLoggedIn
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.dateSeekButtonTapped(navigation))
        #expect(store.state.destination?.is(\.dateSeek) == true)

        await store.send(.destination(.presented(.dateSeek(.performSeek(.newer)))))
        await store.receive(\.destination.presented.dateSeek.delegate.performSeek)
        await store.receive(\.performDateSeekDone)
        await store.finish()
        #expect(store.state.destination == nil)
    }
}
