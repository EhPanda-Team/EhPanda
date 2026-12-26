public import Foundation

public nonisolated struct AirCrashReportSettings: Sendable {
    public var appKey: String?
    public var endpoint: URL?
    public var userAgent: StaticString
    public var bundleID: String
    public var folder: URL?
    public var defaults: @Sendable () -> UserDefaults
    public var now: @Sendable () -> Date
    public var session: URLSession
    public var redactingText: @Sendable (String) -> String
    public var reportingRefusal: @Sendable (AirCrashReportRefusal) -> Void

    public init(
        appKey: String?,
        endpoint: URL?,
        userAgent: StaticString,
        bundleID: String,
        folder: URL? = Self.defaultFolder(),
        defaults: @escaping @Sendable () -> UserDefaults = { .standard },
        now: @escaping @Sendable () -> Date = { Date() },
        session: URLSession = Self.makeDefaultSession(),
        redactingText: @escaping @Sendable (String) -> String,
        reportingRefusal: @escaping @Sendable (AirCrashReportRefusal) -> Void
    ) {
        self.appKey = appKey
        self.endpoint = endpoint
        self.userAgent = userAgent
        self.bundleID = bundleID
        self.folder = folder
        self.defaults = defaults
        self.now = now
        self.session = session
        self.redactingText = redactingText
        self.reportingRefusal = reportingRefusal
    }

    public static func defaultFolder() -> URL? {
        guard var folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        #if os(macOS)
        folder = folder.appending(path: Bundle.main.bundleIdentifier ?? "AirCrash", directoryHint: .isDirectory)
        #endif
        return folder.appending(path: "AirCrashReports", directoryHint: .isDirectory)
    }

    public static func makeDefaultSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }

    var destination: AirCrashReportDestination? {
        guard let appKey, !appKey.isEmpty, let endpoint else { return nil }
        return AirCrashReportDestination(appKey: appKey, endpoint: endpoint)
    }
}

nonisolated struct AirCrashReportDestination: Sendable {
    let appKey: String
    let endpoint: URL
}
