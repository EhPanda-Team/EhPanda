public import CoreGraphics

/// Device capabilities are separate from the current window's available space.
public enum WindowDevice: Equatable, Sendable {
    case other
    case pad
    case duo(HingeState)

    public enum HingeState: Equatable, Sendable {
        case closed
        case partiallyOpen
        case fullyOpen
    }

    public var supportsAutomaticLayout: Bool { self != .other }

    public func supportsLandscapePanes(in size: CGSize) -> Bool {
        guard size.width.isFinite, size.height.isFinite, size.height > 0, size.width > size.height else {
            return false
        }
        switch self {
        case .pad, .duo(.partiallyOpen), .duo(.fullyOpen): return true
        case .other, .duo(.closed): return false
        }
    }
}

/// What one window has been told about its device, and the only place that decides what that makes the device.
struct WindowDeviceReading: Sendable {
    /// A hinge status as the system reports it, without the availability of `UIHinge.Status`.
    enum HingeReport: Sendable {
        case unknown
        case closed
        case partiallyOpen
        case fullyOpen
    }

    /// The last fold a hinge spoke of, or nil while none has.
    private var fold: WindowDevice.HingeState?

    mutating func receive(_ report: HingeReport) {
        switch report {
        // Says nothing about a fold, so it neither makes a device a Duo nor moves one.
        case .unknown: break
        case .closed: fold = .closed
        case .partiallyOpen: fold = .partiallyOpen
        case .fullyOpen: fold = .fullyOpen
        }
    }

    /// The idiom decides first: an iPad is never a foldable, although UIKit reports a hinge to it too.
    func device(isPad: Bool) -> WindowDevice {
        if isPad { return .pad }
        return fold.map(WindowDevice.duo) ?? .other
    }
}
