/// The outcome a notification haptic reports, named without any platform type.
public enum HapticNotification: Sendable, CaseIterable {
    case success
    case warning
    case error
}
