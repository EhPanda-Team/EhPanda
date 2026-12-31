import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
import Resources
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FavoritesComponentsTests {
    private struct FailureTitle {
        let kind: FavoriteMutationKind
        let galleryCount: Int
        let title: LocalizedStringResource

        init(_ kind: FavoriteMutationKind, _ galleryCount: Int, _ title: LocalizedStringResource) {
            self.kind = kind
            self.galleryCount = galleryCount
            self.title = title
        }
    }

    @Test
    func favoritesFailureContextRetainsNumericGidOnly() {
        let numeric = Context.favoritesFailure(
            gid: "123456",
            action: "Add to Favorites",
            reason: "Network failed"
        )
        #expect(numeric[.gid] == AnyHashableBox(123456))
        #expect(numeric[.action] == AnyHashableBox("Add to Favorites"))
        #expect(numeric[.reason] == AnyHashableBox("Network failed"))
        #expect(numeric[.link] == nil)

        let nonNumeric = Context.favoritesFailure(
            gid: "123/abc?t=secret",
            action: "Remove from Favorites",
            reason: "Request failed"
        )
        #expect(nonNumeric[.gid] == nil)
        #expect(nonNumeric[.action] == AnyHashableBox("Remove from Favorites"))
        #expect(nonNumeric[.reason] == AnyHashableBox("Request failed"))
        #expect(nonNumeric[.link] == nil)

        let emptyGid = Context.favoritesFailure(
            gid: "",
            action: "Change Category",
            reason: "Timed out"
        )
        #expect(emptyGid[.gid] == nil)
    }

    @Test
    func favoritesFailureToastUsesPersistentErrorStyleAndActionTitle() {
        // The title of a failed add or removal says whether it was for one gallery or for several.
        let cases = [
            FailureTitle(.add, 1, .RLocalizable.favoritesAddFailed),
            FailureTitle(.add, 2, .RLocalizable.favoritesAddBatchFailed),
            FailureTitle(.changeCategory, 1, .RLocalizable.favoritesChangeCategoryFailed),
            FailureTitle(.changeCategory, 3, .RLocalizable.favoritesChangeCategoryFailed),
            FailureTitle(.remove, 1, .RLocalizable.favoritesRemoveFailed),
            FailureTitle(.remove, 2, .RLocalizable.favoritesRemoveBatchFailed)
        ]

        for expected in cases {
            let kind = expected.kind
            let toast = AppAlertState<Never>.favoritesFailure(
                kind,
                gid: "424242",
                error: .networkingFailed,
                galleryCount: expected.galleryCount
            )
            #expect(toast.style == .toast(icon: .error, autoHide: false))
            #expect(toast.title == TextState(localized: expected.title))
            let expectedReason = AppError.networkingFailed.alertText
            #expect(toast.message == TextState(expectedReason))
            #expect(toast.errorInfo?.error == .networkingFailed)
            #expect(toast.errorInfo?.context?[.gid] == AnyHashableBox(424242))
            #expect(toast.errorInfo?.context?[.action] == AnyHashableBox(String(localized: kind.contextActionTitle)))
            #expect(toast.errorInfo?.context?[.reason] == AnyHashableBox(expectedReason))
        }
    }

    @Test
    func favoritesFailureToastFallsBackToLocalizedDescriptionWhenAlertTextIsEmpty() {
        for error in [AppError.noUpdates, AppError.webImageFailed] {
            #expect(error.alertText.isEmpty)
            let toast = AppAlertState<Never>.favoritesFailure(.add, gid: "99", error: error)
            #expect(toast.style == .toast(icon: .error, autoHide: false))
            #expect(toast.message == TextState(error.localizedDescription))
            #expect(toast.errorInfo?.context?[.reason] == AnyHashableBox(error.localizedDescription))
            #expect(!error.localizedDescription.isEmpty)
        }
    }

    @Test
    func pickerSelectionBehaviorPredicates() {
        let add = FavoriteCategoryPickerSheet.SelectionBehavior.add
        for slot in 0..<10 {
            #expect(!add.isSelected(slot: slot))
            #expect(!add.isDisabled(slot: slot))
        }

        let disablingKnown = FavoriteCategoryPickerSheet.SelectionBehavior.changeDisablingCurrent(3)
        for slot in 0..<10 {
            #expect(disablingKnown.isSelected(slot: slot) == (slot == 3))
            #expect(disablingKnown.isDisabled(slot: slot) == (slot == 3))
        }

        let disablingNil = FavoriteCategoryPickerSheet.SelectionBehavior.changeDisablingCurrent(nil)
        for slot in 0..<10 {
            #expect(!disablingNil.isSelected(slot: slot))
            #expect(!disablingNil.isDisabled(slot: slot))
        }

        let disablingOutOfRange = FavoriteCategoryPickerSheet.SelectionBehavior.changeDisablingCurrent(99)
        for slot in 0..<10 {
            #expect(!disablingOutOfRange.isSelected(slot: slot))
            #expect(!disablingOutOfRange.isDisabled(slot: slot))
        }
        #expect(!disablingOutOfRange.isSelected(slot: 99))
        #expect(!disablingOutOfRange.isDisabled(slot: 99))

        let allowingKnown = FavoriteCategoryPickerSheet.SelectionBehavior.changeAllowingRemoval(3)
        for slot in 0..<10 {
            #expect(allowingKnown.isSelected(slot: slot) == (slot == 3))
            #expect(!allowingKnown.isDisabled(slot: slot))
        }

        let allowingNil = FavoriteCategoryPickerSheet.SelectionBehavior.changeAllowingRemoval(nil)
        for slot in 0..<10 {
            #expect(!allowingNil.isSelected(slot: slot))
            #expect(!allowingNil.isDisabled(slot: slot))
        }
    }
}
