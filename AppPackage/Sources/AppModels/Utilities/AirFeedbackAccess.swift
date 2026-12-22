public import Foundation

public enum AirFeedbackAccess {
    public static let feedbackEndpoint: URL? = URL(string: "https://apps.air.build/v1/ingest/feedback")
    public static let crashEndpoint: URL? = URL(string: "https://apps.air.build/v1/ingest/crashes")
    public static let userAgent: StaticString = "EhPanda"

    public static var appKey: String? {
        appKey(
            infoValue: AppInfo.airFeedbackAppKey,
            isDebugBuild: isDebugBuild,
            processEnvironment: ProcessInfo.processInfo.environment
        )
    }

    private static let isDebugBuild: Bool = {
        #if DEBUG
        true
        #else
        false
        #endif
    }()

    static func appKey(infoValue: String?, isDebugBuild: Bool, processEnvironment: [String: String]) -> String? {
        guard !isDebugBuild,
              processEnvironment["XCTestConfigurationFilePath"] == nil,
              let infoValue, !infoValue.isEmpty
        else { return nil }
        return infoValue
    }
}
