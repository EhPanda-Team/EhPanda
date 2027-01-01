#if os(macOS)
import AppModels
import Foundation
import Sparkle

@MainActor
private enum SparkleUpdaterHolder {
    static let controller: SPUStandardUpdaterController = {
        let hasFeedURL = nonEmptyInfoValue(forKey: "SUFeedURL") != nil
        let hasPublicKey = nonEmptyInfoValue(forKey: "SUPublicEDKey") != nil
        let shouldStart = !AppInfo.isTesting && hasFeedURL && hasPublicKey
        return SPUStandardUpdaterController(
            startingUpdater: shouldStart,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }()

    private static func nonEmptyInfoValue(forKey key: String) -> String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

extension UpdaterClient {
    static let live: Self = .init(
        checkForUpdates: {
            SparkleUpdaterHolder.controller.checkForUpdates(nil)
        },
        canCheckForUpdates: {
            SparkleUpdaterHolder.controller.updater.canCheckForUpdates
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
