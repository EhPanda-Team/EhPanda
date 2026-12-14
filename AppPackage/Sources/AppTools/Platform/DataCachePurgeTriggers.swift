import Foundation
#if canImport(UIKit)
import UIKit

/// The system events that make a ``DataCache`` give up its memory, by notification name.
enum DataCachePurgeTriggers {
    /// The system asks apps to free memory. Nil where the platform never asks.
    static var memoryWarning: Notification.Name? { UIApplication.didReceiveMemoryWarningNotification }

    /// The app leaves the foreground: the memory goes and the disk is swept.
    static var leaving: Notification.Name { UIApplication.didEnterBackgroundNotification }
}
#elseif canImport(AppKit)
import AppKit

/// macOS sends no memory warning and has no background state like iOS's, so the app resigning active stands for
/// leaving. Phase 26 decides the macOS cache policy (D-13); until then this is the closest documented trigger.
enum DataCachePurgeTriggers {
    static var memoryWarning: Notification.Name? { nil }

    static var leaving: Notification.Name { NSApplication.didResignActiveNotification }
}
#endif
