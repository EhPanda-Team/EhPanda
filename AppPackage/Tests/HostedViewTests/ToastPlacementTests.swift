import AppComponents
@testable import AppFeature
import AppModels
import ComposableArchitecture
import Foundation
import Sharing
import SwiftUI
import SystemNotification
import Testing
import UIKit

/// Where a toast stands: the standard spacing above its host's bottom safe area, clear of the tab bar exactly once.
///
/// The toast capsule once kept a fixed 88 pt above the bottom safe area on every screen, to stay clear of the tab bar
/// on the app root, so a screen without a tab bar (the sign-in page, a pushed page) showed the toast floating far above
/// the home indicator (the owner's C3 item, 19-13). The capsule now stands on its host's bottom safe-area edge with a
/// small gap and no fixed constant, and the app-wide toast is hosted on each tab's own content (T-1 of quick
/// 261126-iq9): a tab's safe area ends at its tab bar, so a page inside a tab clears the bar once. A host whose bottom
/// chrome lies outside that safe area (the reader's control panel overlay, a bar applied inside the host's own
/// content) passes the chrome's height as `bottomInset`, and the toast stands that much higher. All of this is layout,
/// so it is read from a hosted window (``HostedView``).
@MainActor
@Suite(.accessibilityRuntime, .sceneKeyboard)
struct ToastPlacementTests {
    private static let windowSize = CGSize(width: 420, height: 912)

    @Test
    func theToastStandsOnTheSafeAreaEdgeWithASmallGap() throws {
        let safeAreaEdge = Self.windowSize.height - (try Self.bottomSafeAreaInset())
        let gap = safeAreaEdge - (try Self.toastBottomEdge(bottomInset: 0))

        #expect((8...24).contains(gap), "The toast stands \(gap) points above the safe-area edge.")
    }

    @Test
    func aHostsBottomInsetLiftsTheToastByThatMuch() throws {
        let plain = try Self.toastBottomEdge(bottomInset: 0)
        let lifted = try Self.toastBottomEdge(bottomInset: 100)

        #expect(abs((plain - lifted) - 100) <= 0.5, "The toast moved \(plain - lifted) points.")
    }

    /// The bottom safe-area inset of a window of ``windowSize``.
    private static func bottomSafeAreaInset() throws -> CGFloat {
        try HostedView.withRoot(of: Color.clear, size: windowSize) { root in
            root.safeAreaInsets.bottom
        }
    }

    /// Where the presented toast's bottom edge stands in a window of ``windowSize``, hosted on a clear view, with
    /// `bottomInset` given by the host.
    private static func toastBottomEdge(bottomInset: CGFloat) throws -> CGFloat {
        let store = Store<AppAlertState<Never>, Never>(
            initialState: .success(caption: "Placement probe"), reducer: EmptyReducer<AppAlertState<Never>, Never>.init
        )
        let host = Color.clear
            .toast(.constant(store), bottomInset: bottomInset)
            .environment(\.locale, Locale(identifier: "en_US"))
        return try AccessibilityElements.read(of: host, size: windowSize) { elements in
            let toast = try #require(elements.first(where: {
                $0.accessibilityLabel?.contains("Placement probe") == true
            }))
            return toast.accessibilityFrame.maxY
        }
    }

    /// The standard spacing is 16 pt; this is the most a toast may float above the safe area of a screen that has no
    /// tab bar at the bottom.
    private static let largestGapAboveSafeArea: CGFloat = 20
    /// The room the capsule keeps above a tab bar: the standard spacing, with a little tolerance either way.
    private static let gapAboveTabBar: ClosedRange<CGFloat> = 8...24

    /// On a plain screen, at the scene's size so the window has the device's bottom safe area, the capsule's bottom is
    /// no more than 20 pt above the safe area's bottom edge.
    @Test
    func aToastOnAScreenWithoutATabBarSitsJustAboveTheSafeArea() throws {
        try AccessibilityElements.read(of: Self.plainScreen(), size: HostedView.sceneSize()) { elements in
            let root = try #require(elements.first as? UIView, "The first element is not the hosted root view.")
            #expect(root.safeAreaInsets.bottom > 0, "The window has no bottom safe area, so the test shows nothing.")
            let capsule = try Self.toastFrame(among: elements, in: root)
            let gap = root.safeAreaLayoutGuide.layoutFrame.maxY - capsule.maxY
            #expect(
                gap <= Self.largestGapAboveSafeArea,
                "The capsule is \(gap) pt above the safe area's edge; it may be \(Self.largestGapAboveSafeArea)."
            )
        }
    }

    /// On the app root, the toast clears the tab bar where the tab bar is at the bottom, and only there (owner decision
    /// C3: the toast avoids a tab bar only where there is one).
    ///
    /// The window's horizontal size class says where the tab bar is. At compact width (the iPhone) it floats over the
    /// bottom of the screen, and the capsule's bottom is the standard spacing above its top. At regular width (the
    /// iPad) it is the top tab bar, nothing lies over the bottom of the screen and the capsule sits as on a plain
    /// screen. The branch is not keyed on whether a `UITabBar` is found: the iPhone case requires one, so
    /// a tab bar that goes missing there fails the test instead of passing it.
    @Test
    func aToastOnTheTabRootClearsTheTabBarOnlyWhereItLiesOverTheBottom() throws {
        try AccessibilityElements.read(of: Self.appRoot(), size: HostedView.sceneSize()) { elements in
            let root = try #require(elements.first as? UIView, "The first element is not the hosted root view.")
            let capsule = try Self.toastFrame(among: elements, in: root)
            if root.traitCollection.horizontalSizeClass == .compact {
                let tabBar = try #require(Self.tabBars(in: root).first, "The app root has no tab bar.")
                let tabBarTop = tabBar.convert(tabBar.bounds, to: root).minY
                let gap = tabBarTop - capsule.maxY
                #expect(
                    Self.gapAboveTabBar.contains(gap),
                    "The capsule is \(gap) pt above the tab bar's top \(tabBarTop); it may be \(Self.gapAboveTabBar)."
                )
            } else {
                let gap = root.safeAreaLayoutGuide.layoutFrame.maxY - capsule.maxY
                #expect(
                    gap <= Self.largestGapAboveSafeArea,
                    "With the tab bar on top, the capsule is \(gap) pt above the edge (at most 20)."
                )
            }
        }
    }

    // MARK: Hosts

    /// A plain screen with a success toast on show. The toast stays (no hide timer), as in the app's own captures.
    private static func plainScreen() -> some View {
        var state = ToastScreenReducer.State()
        state.toast = successToast
        let store = withDependencies {
            $0.context = .preview
            $0.defaultInMemoryStorage = InMemoryStorage()
        } operation: {
            Store(initialState: state, reducer: ToastScreenReducer.init)
        }
        return ToastScreen(store: store)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.locale, Locale(identifier: "en_US"))
    }

    /// The app root over the Search tab with the same toast, built as the visual matrix builds it.
    private static func appRoot() -> some View {
        var state = AppReducer.State()
        state.tabBarState.tabBarItemType = .search
        state.presentationState.toast = successToast
        let store = withDependencies {
            $0.context = .preview
            $0.defaultInMemoryStorage = InMemoryStorage()
        } operation: {
            Store(initialState: state, reducer: AppReducer.init)
        }
        return TabBarView(store: store)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.locale, Locale(identifier: "en_US"))
    }

    private static var successToast: AppAlertState<Never> {
        var toast = AppAlertState<Never>.copiedToClipboardSucceeded
        toast.style = .toast(icon: .success, autoHide: false)
        return toast
    }

    // MARK: Measuring

    /// The toast capsule's frame in the root view's coordinates.
    private static func toastFrame(among elements: [NSObject], in root: UIView) throws -> CGRect {
        let toast = try #require(
            elements.first(where: { AccessibilityElements.identifier(of: $0) == "toast_message" }),
            "The screen has no element identified toast_message."
        )
        return try #require(root.window?.screen.coordinateSpace.convert(toast.accessibilityFrame, to: root))
    }

    private static func tabBars(in view: UIView) -> [UITabBar] {
        ((view as? UITabBar).map({ [$0] }) ?? []) + view.subviews.flatMap(tabBars(in:))
    }
}

/// A reducer that holds only a toast: a screen that has no tab bar.
@Reducer
private struct ToastScreenReducer {
    @ObservableState
    struct State {
        @Presents var toast: AppAlertState<Never>?
    }

    enum Action {
        case toast(PresentationAction<Never>)
    }

    var body: some ReducerOf<Self> {
        Reduce { _, _ in .none }
            .ifLet(\.$toast, action: \.toast)
    }
}

private struct ToastScreen: View {
    @Bindable var store: StoreOf<ToastScreenReducer>

    var body: some View {
        Color.clear
            .toast($store.scope(\.$toast, action: \.toast))
    }
}
