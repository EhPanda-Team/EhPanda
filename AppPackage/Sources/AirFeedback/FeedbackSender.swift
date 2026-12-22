public import Foundation

public nonisolated struct FeedbackSender: Sendable {
    public let endpoint: URL
    public let appKey: String
    public let userAgent: StaticString
    public let session: URLSession

    public init?(
        appKey: String?,
        endpoint: URL?,
        userAgent: StaticString,
        session: URLSession = Self.makeDefaultSession()
    ) {
        guard let appKey, !appKey.isEmpty, let endpoint else { return nil }
        self.endpoint = endpoint
        self.appKey = appKey
        self.userAgent = userAgent
        self.session = session
    }

    public static func makeDefaultSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.urlCredentialStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        return URLSession(configuration: configuration)
    }

    @concurrent
    public func send(_ report: FeedbackReport) async throws(FeedbackFailure) {
        let request = try request(for: report)
        let response: URLResponse
        do {
            (_, response) = try await session.data(for: request)
        } catch {
            throw .transport
        }
        guard let http = response as? HTTPURLResponse else {
            throw .noHTTPAnswer
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw .refused(status: http.statusCode)
        }
    }

    private func request(for report: FeedbackReport) throws(FeedbackFailure) -> URLRequest {
        let message = report.composedMessage
        guard message.utf16.count <= FeedbackReport.messageLimit else {
            throw .messageTooLong(length: message.utf16.count)
        }
        var fields: [String: Any] = [
            "message": message,
            "images": [String]()
        ]
        if let details = report.details {
            fields["appVersion"] = details.appVersion
            fields["appBuild"] = details.appBuild
            fields["deviceModel"] = details.deviceModel
            fields["osVersion"] = details.osVersion
            fields["locale"] = details.locale
        }
        let body: Data
        do {
            body = try JSONSerialization.data(withJSONObject: fields)
        } catch {
            throw .transport
        }
        var request = AirRequest.post(to: endpoint, appKey: appKey, userAgent: userAgent)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 60
        return request
    }
}
