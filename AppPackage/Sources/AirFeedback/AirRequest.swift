import Foundation

nonisolated enum AirRequest {
    static let acceptLanguage = "en"

    static func post(to url: URL, appKey: String, userAgent: StaticString) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpShouldHandleCookies = false
        request.setValue("Bearer \(appKey)", forHTTPHeaderField: "Authorization")
        request.setValue(userAgent.description, forHTTPHeaderField: "User-Agent")
        request.setValue(acceptLanguage, forHTTPHeaderField: "Accept-Language")
        return request
    }
}
