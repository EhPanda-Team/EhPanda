public import ComposableArchitecture
import Foundation

/// Pure-Swift validation helper for Sparkle updater bundle configuration.
public enum UpdaterConfiguration: Sendable {
    /// Returns `true` only when not running under a test host, `SUFeedURL` is a valid HTTPS URL with a host,
    /// and `SUPublicEDKey` is a non-empty, non-placeholder key string.
    public static func isValid(feedURL: String?, publicEDKey: String?, isTesting: Bool) -> Bool {
        guard !isTesting,
              let rawFeed = feedURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawFeed.isEmpty,
              let parsedFeed = URL(string: rawFeed),
              parsedFeed.scheme?.lowercased() == "https",
              let host = parsedFeed.host(),
              !host.isEmpty,
              let rawKey = publicEDKey?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawKey.isEmpty,
              !(rawKey.hasPrefix("$(") && rawKey.hasSuffix(")"))
        else {
            return false
        }
        return true
    }
}

/// Platform-neutral interface for macOS software updates; no-op off macOS.
@DependencyClient
public struct UpdaterClient: Sendable {
    public var isConfigured: @MainActor @Sendable () -> Bool = { false }
    public var checkForUpdates: @MainActor @Sendable () -> Void = {}
    public var canCheckForUpdates: @MainActor @Sendable () -> Bool = { false }
    public var canCheckForUpdatesStream: @MainActor @Sendable () -> AsyncStream<Bool> = {
        AsyncStream { $0.finish() }
    }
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
    public static let noop = Self(
        isConfigured: { false },
        checkForUpdates: {},
        canCheckForUpdates: { false },
        canCheckForUpdatesStream: { AsyncStream { $0.finish() } },
        automaticallyChecksForUpdates: { false },
        setAutomaticallyChecksForUpdates: { _ in }
    )
}
