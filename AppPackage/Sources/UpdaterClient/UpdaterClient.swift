public import ComposableArchitecture

/// Platform-neutral interface for macOS software updates; no-op off macOS.
@DependencyClient
public struct UpdaterClient: Sendable {
    public var checkForUpdates: @MainActor @Sendable () -> Void = {}
    public var canCheckForUpdates: @MainActor @Sendable () -> Bool = { false }
    public var automaticallyChecksForUpdates: @MainActor @Sendable () -> Bool = { false }
    public var setAutomaticallyChecksForUpdates: @MainActor @Sendable (Bool) -> Void = { _ in }
}

extension UpdaterClient: DependencyKey {
    public static let liveValue = Self.live
    public static let previewValue = Self.noop
    public static let testValue = Self.noop
}

extension DependencyValues {
    public var updaterClient: UpdaterClient {
        get { self[UpdaterClient.self] }
        set { self[UpdaterClient.self] = newValue }
    }
}

extension UpdaterClient {
    public static let noop = Self()
}
