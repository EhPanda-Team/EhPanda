#if canImport(UIKit)
public import SwiftUI
import UIKit

/// Reads local device capabilities without mistaking a wide ordinary phone for a foldable.
public struct WindowDeviceObservation: View {
    let changed: (WindowDevice) -> Void

    public init(changed: @escaping (WindowDevice) -> Void) {
        self.changed = changed
    }

    public var body: some View {
        WindowDeviceObservationRepresentable(changed: changed)
    }
}

private struct WindowDeviceObservationRepresentable: UIViewRepresentable {
    let changed: (WindowDevice) -> Void

    func makeUIView(context: Context) -> DeviceView {
        DeviceView(changed: changed)
    }

    func updateUIView(_ view: DeviceView, context: Context) {
        view.changed = changed
    }

    static func dismantleUIView(_ view: DeviceView, coordinator: ()) {
        view.changed = nil
    }
}

private final class DeviceView: UIView {
    var changed: ((WindowDevice) -> Void)?
    private var reading = WindowDeviceReading()
    private var reportedState: WindowDevice?

    init(changed: @escaping (WindowDevice) -> Void) {
        self.changed = changed
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        registerForTraitChanges([UITraitUserInterfaceIdiom.self]) { (view: DeviceView, _: UITraitCollection) in
            view.reportState()
        }
        // The hinge interaction needs iOS 27.1, and visionOS 27.0 has none of it.
        #if os(iOS)
        if #available(iOS 27.1, *) {
            addInteraction(UIHingeInteraction { [weak self] _, update in
                // A nil hinge also marks removal from the observing hierarchy, not a different device.
                guard let self, let hinge = update.hinge else { return }
                switch hinge.status {
                case .unknown: reading.receive(.unknown)
                case .closed: reading.receive(.closed)
                case .partiallyOpen: reading.receive(.partiallyOpen)
                case .fullyOpen: reading.receive(.fullyOpen)
                @unknown default: reading.receive(.unknown)
                }
                reportState()
            })
        }
        #endif
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is unavailable")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        reportState()
    }

    private func reportState() {
        guard window != nil else { return }
        let state = reading.device(isPad: traitCollection.userInterfaceIdiom == .pad)
        guard reportedState != state else { return }
        reportedState = state
        changed?(state)
    }
}
#else
public import SwiftUI

/// Emits `.other` immediately on macOS because the window has no foldable hinge to await,
/// letting `ReadingView` measure `pagerSeed` and mount its pager.
public struct WindowDeviceObservation: View {
    private let changed: (WindowDevice) -> Void

    public init(changed: @escaping (WindowDevice) -> Void) {
        self.changed = changed
    }

    public var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onChange(of: true, initial: true) { _, _ in
                changed(.other)
            }
    }
}
#endif
