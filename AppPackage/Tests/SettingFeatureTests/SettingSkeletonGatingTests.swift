import AppModels
@testable import SettingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SettingSkeletonGatingTests {
    @Test
    func myTagsShowsSkeletonOnlyOnInitialSignedInLoad() {
        #expect(
            MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: false,
                hasSelectedTagSet: false,
                loadingState: .loading
            )
        )

        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: false,
                isSessionExpired: false,
                hasSelectedTagSet: false,
                loadingState: .loading
            )
        )
        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: true,
                hasSelectedTagSet: false,
                loadingState: .loading
            )
        )
        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: false,
                hasSelectedTagSet: false,
                loadingState: .idle
            )
        )
        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: false,
                hasSelectedTagSet: false,
                loadingState: .failed(.unknown)
            )
        )
        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: false,
                hasSelectedTagSet: true,
                loadingState: .loading
            )
        )
        #expect(
            !MyTagsView.showsSkeleton(
                didLogin: true,
                isSessionExpired: false,
                hasSelectedTagSet: true,
                loadingState: .idle
            )
        )
    }

    @Test
    func ehSettingShowsSkeletonOnlyOnInitialEmptyLoad() {
        #expect(EhSettingView.showsSkeleton(hasEhSetting: false, loadingState: .loading))

        #expect(!EhSettingView.showsSkeleton(hasEhSetting: true, loadingState: .loading))
        #expect(!EhSettingView.showsSkeleton(hasEhSetting: false, loadingState: .idle))
        #expect(!EhSettingView.showsSkeleton(hasEhSetting: false, loadingState: .failed(.unknown)))
        #expect(!EhSettingView.showsSkeleton(hasEhSetting: true, loadingState: .idle))
    }

    @Test
    func appActivityLogsShowsSkeletonOnlyWhenDisplayedLogsAreEmptyAndLoading() {
        #expect(AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty: true, loadingState: .loading))

        #expect(!AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty: false, loadingState: .loading))
        #expect(!AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty: true, loadingState: .idle))
        #expect(!AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty: true, loadingState: .failed(.unknown)))
        #expect(!AppActivityLogsView.showsSkeleton(displayedLogsIsEmpty: false, loadingState: .idle))
    }
}
