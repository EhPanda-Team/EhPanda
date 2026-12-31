@testable import AppComponents
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import SwiftUI
import SystemNotification
import Testing
import UIKit

/// A toast shows its whole text: the capsule grows with the message and with the title, at the default text size and at
/// the largest one, and a longer text that does not make a taller one was cut. On a small screen it stays inside the
/// safe area, and what does not fit is reached by scrolling.
@MainActor
@Suite(.accessibilityRuntime, .sceneKeyboard)
struct ToastTextTests {
    /// Tall enough that the window never limits the toast, at the width of an iPhone: twice the message at the largest
    /// text size is about 3,300 pt tall.
    private static let windowSize = CGSize(width: 402, height: 5_000)

    /// The longest failure text the app writes itself, in German: the refusal of a banned address.
    private static let message = "Deine IP-Adresse wurde wegen zu vieler Seitenaufrufe vorübergehend gesperrt. "
        + "Das deutet auf automatisierte Download-Software hin. Verbleibende Sperrzeit: 2 Tag(e), 23 Stunde(n)."
    /// The longest title of a favorites failure, in German.
    private static let title = "Favoriten nicht gespeichert"

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aLongerMessageMakesATallerCapsule(size: DynamicTypeSize) throws {
        let once = try Self.capsuleFrame(title: Self.title, message: Self.message, size: size)
        let twice = try Self.capsuleFrame(title: Self.title, message: Self.message + " " + Self.message, size: size)

        #expect(twice.height > once.height * 1.5, "\(once.height) pt for the message, \(twice.height) for twice it.")
        #expect(twice.maxY <= Self.windowSize.height && twice.minY >= 0, "The capsule leaves the window: \(twice).")
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aLongerTitleMakesATallerCapsule(size: DynamicTypeSize) throws {
        let long = Array(repeating: Self.title, count: 3).joined(separator: " ")
        let once = try Self.capsuleFrame(title: long, message: nil, size: size)
        let twice = try Self.capsuleFrame(title: long + " " + long, message: nil, size: size)

        #expect(twice.height > once.height * 1.5, "\(once.height) pt for the title, \(twice.height) for twice it.")
    }

    /// A small iPhone screen.
    private static let smallScreen = CGSize(width: 375, height: 667)

    /// The longest German failure on a 375 by 667 screen: the toast stays inside the safe area, and all of its text is
    /// there, on screen or a scroll away.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theLongestFailureFitsASmallScreenWhole(size: DynamicTypeSize) throws {
        let once = try Self.smallScreenToast(message: Self.message, size: size)
        let twice = try Self.smallScreenToast(message: Self.message + " " + Self.message, size: size)

        #expect(once.safeArea.contains(once.visible), "\(once.visible) leaves the safe area \(once.safeArea).")
        #expect(twice.safeArea.contains(twice.visible), "\(twice.visible) leaves the safe area \(twice.safeArea).")
        #expect(
            twice.textHeight > once.textHeight * 1.5,
            "\(once.textHeight) pt for the message, \(twice.textHeight) for twice it."
        )
    }

    private struct SmallScreenToast {
        /// The part of the toast on screen: the scroll view once it scrolls, the whole toast before.
        var visible: CGRect
        /// The height of the toast with all of its text.
        var textHeight: CGFloat
        var safeArea: CGRect
    }

    private static func smallScreenToast(message: String, size: DynamicTypeSize) throws -> SmallScreenToast {
        let host = host(title: title, message: message, size: size)
        return try AccessibilityElements.read(of: host, size: smallScreen, withRoot: { elements, root in
            let toast = try #require(elements.first(where: {
                AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.toastMessage
            }))
            let frame = try #require(root.window?.screen.coordinateSpace.convert(toast.accessibilityFrame, to: root))
            let scrollView = scrollViews(in: root).first
            // Half a point of tolerance for the pixel grid.
            let safeArea = root.bounds.inset(by: root.safeAreaInsets).insetBy(dx: -0.5, dy: -0.5)
            guard let scrollView else {
                return SmallScreenToast(visible: frame, textHeight: frame.height, safeArea: safeArea)
            }
            return SmallScreenToast(
                visible: scrollView.convert(scrollView.bounds, to: root),
                textHeight: scrollView.contentSize.height,
                safeArea: safeArea
            )
        })
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map({ [$0] }) ?? []) + view.subviews.flatMap(scrollViews(in:))
    }

    private static func host(title: String, message: String?, size: DynamicTypeSize) -> some View {
        let store = Store<AppAlertState<Never>, Never>(
            initialState: AppAlertState(
                style: .toast(icon: .error, autoHide: false),
                title: TextState(title),
                message: message.map({ TextState($0) })
            ),
            reducer: EmptyReducer<AppAlertState<Never>, Never>.init
        )
        return Color.clear
            .toast(.constant(store))
            .environment(\.dynamicTypeSize, size)
    }

    private static func capsuleFrame(title: String, message: String?, size: DynamicTypeSize) throws -> CGRect {
        let host = host(title: title, message: message, size: size)
        return try AccessibilityElements.read(of: host, size: windowSize) { elements in
            let toast = try #require(elements.first(where: {
                AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.toastMessage
            }))
            return toast.accessibilityFrame
        }
    }
}
