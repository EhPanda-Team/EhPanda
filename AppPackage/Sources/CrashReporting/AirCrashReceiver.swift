import AirFeedback
import AppModels
import OSLogExt

private let logger = Logger(category: .init(describing: AirCrashReceiver.self))

public enum AirCrashReceiver {
    @MainActor
    @discardableResult
    public static func start() -> Bool {
        start(
            appKey: AirFeedbackAccess.appKey,
            channel: DistributionChannel.current,
            startReceiver: AirCrashReporting.start
        )
    }

    @discardableResult
    static func start(
        appKey: String?,
        channel: DistributionChannel,
        startReceiver: (AirCrashReportSettings) -> Void
    ) -> Bool {
        guard let appKey else { return false }
        startReceiver(settings(appKey: appKey, channel: channel))
        return true
    }

    static func settings(appKey: String, channel: DistributionChannel) -> AirCrashReportSettings {
        AirCrashReportSettings(
            appKey: appKey,
            endpoint: AirFeedbackAccess.crashEndpoint,
            userAgent: AirFeedbackAccess.userAgent,
            bundleID: channel.bundleIdentifier,
            redactingText: { CrashReportScrubber.redact($0) },
            reportingRefusal: { refusal in
                logger.error(
                    """
                    The inbox refused a crash report, and it was dropped. \
                    status=\(refusal.status, privacy: .public) \
                    code=\(refusal.code ?? "none", privacy: .public)
                    """
                )
            }
        )
    }
}
