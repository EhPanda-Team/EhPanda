#if os(iOS)
import SwiftUI
import UIKit

/// Holds a weak handle to the active `FocusedRuleObserver` view so `Command-Delete` resolves the live
/// `UIFocusSystem.focusedItem` synchronously at keypress time instead of acting on a cached row.
@MainActor
final class FocusedRuleTracker {
    fileprivate weak var view: FocusedRuleObserver.ObserverView?

    func currentRuleID() -> UUID? {
        view?.currentFocusedRuleID()
    }
}

/// Observes `UIFocusSystem` focus updates while enabled and reports whether Full Keyboard Access currently focuses a
/// rule row identified by its accessibility identifier.
///
/// On iPadOS, SwiftUI `Button` rows inside a `List` are exposed as `SwiftUI.AccessibilityNode` items (not
/// `UIResponder` views), so `@FocusState` does not track Full Keyboard Access focus movement across rows and
/// `.onKeyPress` never receives `⌘⌫`. Reading `UIFocusSystem.focusedItem` keeps Full Keyboard Access navigation,
/// VoiceOver, and editor text editing intact while a SwiftUI `.keyboardShortcut` handles `⌘⌫`.
struct FocusedRuleObserver: UIViewRepresentable {
    let tracker: FocusedRuleTracker
    let isEnabled: Bool
    let resolveID: (String?) -> UUID?
    let onFocusPresenceChange: (Bool) -> Void

    func makeUIView(context: Context) -> ObserverView {
        let view = ObserverView()
        tracker.view = view
        return view
    }

    func updateUIView(_ view: ObserverView, context: Context) {
        tracker.view = view
        view.configure(isEnabled: isEnabled, resolveID: resolveID, onFocusPresenceChange: onFocusPresenceChange)
    }

    static func dismantleUIView(_ view: ObserverView, coordinator: ()) {
        view.tearDown()
    }

    final class ObserverView: UIView {
        private var observingEnabled = false
        private var resolveItemID: (String?) -> UUID? = { _ in nil }
        private var focusPresenceHandler: (Bool) -> Void = { _ in }
        private var lastReportedPresence = false
        private var isRegistered = false

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            accessibilityElementsHidden = true
        }

        required init?(coder: NSCoder) {
            nil
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil && observingEnabled {
                startObserving()
                report(currentFocusedRuleID() != nil)
            } else {
                stopObserving()
                report(false)
            }
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func configure(
            isEnabled: Bool,
            resolveID: @escaping (String?) -> UUID?,
            onFocusPresenceChange: @escaping (Bool) -> Void
        ) {
            observingEnabled = isEnabled
            resolveItemID = resolveID
            focusPresenceHandler = onFocusPresenceChange
            if isEnabled && window != nil {
                startObserving()
                report(currentFocusedRuleID() != nil)
            } else {
                stopObserving()
                report(false)
            }
        }

        func tearDown() {
            stopObserving()
            report(false)
        }

        func currentFocusedRuleID() -> UUID? {
            guard observingEnabled, let item = window?.windowScene?.focusSystem?.focusedItem else {
                return nil
            }
            return ruleID(for: item)
        }

        private func startObserving() {
            guard !isRegistered else { return }
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(focusDidUpdate(_:)),
                name: UIFocusSystem.didUpdateNotification,
                object: nil
            )
            isRegistered = true
        }

        private func stopObserving() {
            guard isRegistered else { return }
            NotificationCenter.default.removeObserver(
                self, name: UIFocusSystem.didUpdateNotification, object: nil
            )
            isRegistered = false
        }

        @objc private func focusDidUpdate(_ notification: Notification) {
            if let source = notification.object as? UIFocusSystem,
               let ownSystem = window?.windowScene?.focusSystem,
               source !== ownSystem {
                return
            }
            guard observingEnabled else {
                report(false)
                return
            }
            let context = notification.userInfo?[UIFocusSystem.focusUpdateContextUserInfoKey] as? UIFocusUpdateContext
            let item = context?.nextFocusedItem ?? window?.windowScene?.focusSystem?.focusedItem
            report(item.flatMap(ruleID(for:)) != nil)
        }

        private func ruleID(for item: any UIFocusItem) -> UUID? {
            let identifier: String?
            if let identified = item as? any UIAccessibilityIdentification {
                identifier = identified.accessibilityIdentifier
            } else if let object = item as? NSObject,
                      object.responds(to: NSSelectorFromString("accessibilityIdentifier")) {
                identifier = object.value(forKey: "accessibilityIdentifier") as? String
            } else {
                identifier = nil
            }
            return resolveItemID(identifier)
        }

        private func report(_ hasFocusedRule: Bool) {
            guard hasFocusedRule != lastReportedPresence else { return }
            lastReportedPresence = hasFocusedRule
            DispatchQueue.main.async { [weak self] in
                guard let self, self.lastReportedPresence == hasFocusedRule else { return }
                self.focusPresenceHandler(hasFocusedRule)
            }
        }
    }
}
#else
import SwiftUI

@MainActor
final class FocusedRuleTracker {
    func currentRuleID() -> UUID? { nil }
}

struct FocusedRuleObserver: View {
    let tracker: FocusedRuleTracker
    let isEnabled: Bool
    let resolveID: (String?) -> UUID?
    let onFocusPresenceChange: (Bool) -> Void

    var body: some View {
        EmptyView()
    }
}
#endif
