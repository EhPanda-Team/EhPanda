import AirFeedback
import Darwin
import Foundation
import Testing

#if os(iOS)
import UIKit
#endif

enum SenderProbe {
    static let appKey = "probe-key"

    static func makeEndpoint(_ slug: String) throws -> URL {
        try #require(URL(string: "https://probe.invalid/sender/\(slug)"))
    }

    static func makeSender(to endpoint: URL) throws -> FeedbackSender {
        try #require(
            FeedbackSender(
                appKey: appKey,
                endpoint: endpoint,
                userAgent: "Example",
                session: CapturingURLProtocol.makeSession()
            )
        )
    }

    static func sent(
        _ report: FeedbackReport,
        slug: String
    ) async throws -> (request: CapturingURLProtocol.CapturedRequest, body: [String: Any]) {
        let endpoint = try makeEndpoint(slug)
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: 200, body: Data("{}".utf8))
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try makeSender(to: endpoint)
        try await sender.send(report)

        let captured = CapturingURLProtocol.capturedRequests(for: endpoint)
        #expect(captured.count == 1)
        let request = try #require(captured.first)
        let parsed = try JSONSerialization.jsonObject(with: request.body)
        let object = try #require(parsed as? [String: Any])
        return (request, object)
    }

    @MainActor
    static func expectMatch(
        _ input: Input,
        slug: String
    ) async throws {
        let endpoint = try makeEndpoint(slug)
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: 200, body: Data("{}".utf8))
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try makeSender(to: endpoint)
        try await sender.send(
            FeedbackReport(
                topics: [],
                message: input.message,
                details: DiagnosticDetails.current()
            )
        )

        let captured = CapturingURLProtocol.capturedRequests(for: endpoint)
        #expect(captured.count == 1, "input \(input.name): expected 1 request, got \(captured.count)")
        let request = try #require(captured.first)
        let problems = check(
            request,
            input: input,
            endpoint: endpoint,
            appKey: appKey
        )
        #expect(problems.isEmpty, "input \(input.name) problems: \(problems)")
    }

    struct Input: Sendable {
        let name: String
        let message: String
    }

    struct Reply: Sendable {
        let name: String
        let statusCode: Int
        let body: Data
        let expectsSuccess: Bool
    }

    static let expectedBodyKeys: Set<String> = [
        "message",
        "appVersion",
        "appBuild",
        "deviceModel",
        "osVersion",
        "locale",
        "images"
    ]

    static let allReplies: [Reply] = [
        Reply(name: "http200", statusCode: 200, body: Data("{}".utf8), expectsSuccess: true),
        Reply(name: "http202", statusCode: 202, body: Data("{}".utf8), expectsSuccess: true),
        Reply(
            name: "http400",
            statusCode: 400,
            body: Data("{\"reason\":\"too long\"}".utf8),
            expectsSuccess: false
        ),
        Reply(name: "http500", statusCode: 500, body: Data(), expectsSuccess: false)
    ]

    static func makeTextOnlyInput() -> Input {
        Input(
            name: "textOnly",
            message: "A note with ünïcödé and 日本語\nand a second line"
        )
    }

    static func expectedDeviceModel() -> String {
        #if os(iOS)
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { buffer in
            String(bytes: buffer.prefix(while: { $0 != 0 }), encoding: .utf8) ?? ""
        }
        #elseif os(macOS)
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        guard size > 0 else { return "" }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else { return "" }
        return String(bytes: buffer.prefix(while: { $0 != 0 }), encoding: .utf8) ?? ""
        #else
        return DiagnosticDetails.current().deviceModel
        #endif
    }

    @MainActor
    static func expectedOSVersion() -> String {
        #if os(iOS)
        return "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #elseif os(macOS)
        let version = ProcessInfo.processInfo.operatingSystemVersion
        if version.patchVersion == 0 {
            return "macOS \(version.majorVersion).\(version.minorVersion)"
        }
        return "macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        #else
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let patch = version.patchVersion == 0 ? "" : ".\(version.patchVersion)"
        return "visionOS \(version.majorVersion).\(version.minorVersion)\(patch)"
        #endif
    }

    @MainActor
    static func check(
        _ request: CapturingURLProtocol.CapturedRequest,
        input: Input,
        endpoint: URL,
        appKey: String
    ) -> [String] {
        var problems: [String] = []

        if request.method != "POST" {
            problems.append("method: expected POST, got \(request.method ?? "nil")")
        }
        if request.url != endpoint {
            problems.append("url: expected \(endpoint.absoluteString), got \(request.url?.absoluteString ?? "nil")")
        }

        let auth = CapturingURLProtocol.headerValue("Authorization", in: request.headers)
        if auth != "Bearer \(appKey)" {
            problems.append("Authorization: expected Bearer \(appKey), got \(auth ?? "nil")")
        }

        let contentType = CapturingURLProtocol.headerValue("Content-Type", in: request.headers)
        if contentType != "application/json" {
            problems.append("Content-Type: expected application/json, got \(contentType ?? "nil")")
        }

        for name in request.headers.keys where name.lowercased().hasPrefix("x-attest") {
            problems.append("unexpected attest header: \(name)")
        }

        if request.timeoutInterval != 60 {
            problems.append("timeout: expected 60, got \(request.timeoutInterval)")
        }

        let parsed: Any
        do {
            parsed = try JSONSerialization.jsonObject(with: request.body)
        } catch {
            problems.append("body is not valid JSON: \(error)")
            return problems
        }

        guard let object = parsed as? [String: Any] else {
            problems.append("body is not a JSON object")
            return problems
        }

        let actualKeys = Set(object.keys)
        if actualKeys != expectedBodyKeys {
            problems.append("body keys: expected \(expectedBodyKeys.sorted()), got \(actualKeys.sorted())")
        }

        checkScalarFields(in: object, input: input, problems: &problems)
        if (object["images"] as? [Any])?.isEmpty != true {
            problems.append("images: expected an empty list")
        }

        return problems
    }

    @MainActor
    private static func checkScalarFields(
        in object: [String: Any],
        input: Input,
        problems: inout [String]
    ) {
        let info = Bundle.main.infoDictionary ?? [:]
        let expectedVersion = info["CFBundleShortVersionString"] as? String ?? ""
        let expectedBuild = info["CFBundleVersion"] as? String ?? ""
        let expectedModel = expectedDeviceModel()
        let expectedOS = expectedOSVersion()
        let expectedLocale = Locale.current.identifier

        let expectedStrings: [(String, String)] = [
            ("message", input.message),
            ("appVersion", expectedVersion),
            ("appBuild", expectedBuild),
            ("deviceModel", expectedModel),
            ("osVersion", expectedOS),
            ("locale", expectedLocale)
        ]

        for (key, expected) in expectedStrings {
            let actual = object[key] as? String
            if actual != expected {
                problems.append("\(key): expected \(expected), got \(actual ?? "nil")")
            }
        }
    }
}
