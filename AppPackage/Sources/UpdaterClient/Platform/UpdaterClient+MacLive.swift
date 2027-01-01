#if os(macOS)
import AppModels
import Foundation
import Sparkle

@MainActor
private enum SparkleObserverRegistry {
    private static var observations: [UUID: NSKeyValueObservation] = [:]

    static func add(_ observation: NSKeyValueObservation) -> UUID {
        let id = UUID()
        observations[id] = observation
        return id
    }

    static func remove(_ id: UUID) {
        observations.removeValue(forKey: id)?.invalidate()
    }
}

@MainActor
private enum SparkleUpdaterHolder {
    static let isConfigured: Bool = UpdaterConfiguration.isValid(
        feedURL: infoValue(forKey: "SUFeedURL"),
        publicEDKey: infoValue(forKey: "SUPublicEDKey"),
        isTesting: AppInfo.isTesting
    )

    static let controller: SPUStandardUpdaterController = .init(
        startingUpdater: isConfigured,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    private static func infoValue(forKey key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}

extension UpdaterClient {
    static let live: Self = .init(
        isConfigured: {
            SparkleUpdaterHolder.isConfigured
        },
        checkForUpdates: {
            guard SparkleUpdaterHolder.isConfigured else { return }
            SparkleUpdaterHolder.controller.checkForUpdates(nil)
        },
        canCheckForUpdates: {
            SparkleUpdaterHolder.isConfigured && SparkleUpdaterHolder.controller.updater.canCheckForUpdates
        },
        canCheckForUpdatesStream: {
            AsyncStream { continuation in
                guard SparkleUpdaterHolder.isConfigured else {
                    continuation.yield(false)
                    continuation.finish()
                    return
                }
                let updater = SparkleUpdaterHolder.controller.updater
                let observation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { _, change in
                    if let value = change.newValue {
                        continuation.yield(value)
                    }
                }
                let token = SparkleObserverRegistry.add(observation)
                continuation.onTermination = { _ in
                    Task { @MainActor in
                        SparkleObserverRegistry.remove(token)
                    }
                }
            }
        },
        automaticallyChecksForUpdates: {
            SparkleUpdaterHolder.controller.updater.automaticallyChecksForUpdates
        },
        setAutomaticallyChecksForUpdates: { enabled in
            SparkleUpdaterHolder.controller.updater.automaticallyChecksForUpdates = enabled
        }
    )
}
#else
extension UpdaterClient {
    static let live: Self = .noop
}
#endif
