import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import Testing

extension AccountRequestBaselineTests {
    @Test(arguments: ehProfileEncodingCases)
    func ehProfileRequestEncodesOrderedPartialFieldsAndSpecialCharacters(
        testCase: EhProfileEncodingCase
    ) async throws {
        let host = GalleryHost.exhentai
        let url = Defaults.URL.uConfig(host: host)
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: makeEhSettingFixture())]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let setting = try await capture { () async throws(AppError) -> EhSetting in
            try await EhProfileRequest(
                host: host,
                action: testCase.action,
                name: testCase.name,
                set: testCase.set,
                urlSession: session
            )
            .response()
        }
        .get()
        let request = try #require(handle.receivedRequests.first)

        #expect(setting.ehProfiles.first?.name == "EhPanda")
        #expect(handle.attempts(for: url) == 1)
        expectOrderedFormRequest(request, url: url, expectedBody: testCase.expectedBody)
    }

    @Test
    func siteProfileSnapshotRequestLocksGETAssemblyAndParsing() async throws {
        let host = GalleryHost.ehentai
        let url = Defaults.URL.uConfig(host: host)
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: makeEhSettingFixture(vpValue: ""))]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let snapshot = try await capture { () async throws(AppError) -> SiteProfileSnapshot in
            try await SiteProfileSnapshotRequest(host: host, urlSession: session).response()
        }
        .get()
        let request = try #require(handle.receivedRequests.first)

        expectGETRequest(request, url: url)
        #expect(handle.attempts(for: url) == 1)
        #expect(snapshot.ehSetting.ehProfiles.first?.value == 1)
        #expect(snapshot.formFields.first(where: { $0.name == "vp" })?.value == "")
        #expect(snapshot.formFields.last == SiteProfileFormField(name: "apply", value: "Apply"))
    }

    @Test
    func submitSiteProfileFormRequestLocksOrderedBodyAndParsing() async throws {
        let host = GalleryHost.exhentai
        let url = Defaults.URL.uConfig(host: host)
        let fields = [
            SiteProfileFormField(name: "uh", value: "1"),
            SiteProfileFormField(name: "vp", value: ""),
            SiteProfileFormField(name: "xu", value: "a&b=c+d"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ]
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: makeEhSettingFixture(vpValue: ""))]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let snapshot = try await capture { () async throws(AppError) -> SiteProfileSnapshot in
            try await SubmitSiteProfileFormRequest(host: host, fields: fields, urlSession: session).response()
        }
        .get()
        let request = try #require(handle.receivedRequests.first)

        #expect(handle.attempts(for: url) == 1)
        expectOrderedFormRequest(request, url: url, expectedBody: "uh=1&vp=&xu=a%26b%3Dc%2Bd&apply=Apply")
        #expect(snapshot.ehSetting.ehProfiles.first?.name == "EhPanda")
        #expect(snapshot.formFields.first(where: { $0.name == "vp" })?.value == "")
    }

    @Test(arguments: [SiteProfileRequestKind.ehProfile, .submitForm])
    func siteProfileWriteRequestsDoNotRetryOnTransportError(kind: SiteProfileRequestKind) async {
        let host = GalleryHost.ehentai
        let url = Defaults.URL.uConfig(host: host)
        let steps: [StubStep] = [
            .transportFailure(.networkConnectionLost),
            .http(status: 200, data: makeEhSettingFixture())
        ]
        let (session, handle) = makeStubbedSession(script: StubScript([url: steps]))
        defer { cleanUp(session: session, handle: handle) }

        let result = await kind.run(host: host, session: session)
        expectFailure(result, error: .networkingFailed)
        #expect(handle.attempts(for: url) == 1)
    }

    @Test(arguments: SiteProfileRequestKind.allCases)
    func uConfigSiteProfileRequestsRejectHTTP500(kind: SiteProfileRequestKind) async {
        let host = GalleryHost.ehentai
        let url = Defaults.URL.uConfig(host: host)
        let steps: [StubStep] = [
            .http(status: 500, data: makeEhSettingFixture()),
            .http(status: 200, data: makeEhSettingFixture())
        ]
        let (session, handle) = makeStubbedSession(script: StubScript([url: steps]))
        defer { cleanUp(session: session, handle: handle) }

        let result = await kind.run(host: host, session: session)
        expectFailure(result, error: .networkingFailed)
        #expect(handle.attempts(for: url) == 1)
    }

    @Test(arguments: wrong200Cases)
    func uConfigSiteProfileRequestsRejectWrong200Pages(testCase: Wrong200Case) async {
        let host = GalleryHost.exhentai
        let url = Defaults.URL.uConfig(host: host)
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: testCase.body)]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let result = await testCase.kind.run(host: host, session: session)
        expectFailure(result, error: testCase.expectedError)
        #expect(handle.attempts(for: url) == 1)
    }
}

enum SiteProfileRequestKind: Sendable, CaseIterable {
    case ehProfile
    case snapshot
    case submitForm

    func run(host: GalleryHost, session: URLSession) async -> Result<Void, AppError> {
        switch self {
        case .ehProfile:
            let result = await capture { () async throws(AppError) -> EhSetting in
                try await EhProfileRequest(
                    host: host,
                    action: .create,
                    name: "EhPanda",
                    urlSession: session
                )
                .response()
            }
            return result.map({ _ in () })
        case .snapshot:
            let result = await capture { () async throws(AppError) -> SiteProfileSnapshot in
                try await SiteProfileSnapshotRequest(host: host, urlSession: session).response()
            }
            return result.map({ _ in () })
        case .submitForm:
            let fields = [SiteProfileFormField(name: "apply", value: "Apply")]
            let result = await capture { () async throws(AppError) -> SiteProfileSnapshot in
                try await SubmitSiteProfileFormRequest(
                    host: host,
                    fields: fields,
                    urlSession: session
                )
                .response()
            }
            return result.map({ _ in () })
        }
    }
}

struct EhProfileEncodingCase: Sendable {
    let action: EhProfileAction?
    let name: String?
    let set: Int?
    let expectedBody: String
}

private let ehProfileEncodingCases = [
    EhProfileEncodingCase(
        action: .create,
        name: "a&b=c+d",
        set: nil,
        expectedBody: "profile_action=create&profile_name=a%26b%3Dc%2Bd"
    ),
    EhProfileEncodingCase(
        action: nil,
        name: nil,
        set: 2,
        expectedBody: "profile_set=2"
    )
]

struct Wrong200Case: Sendable {
    let kind: SiteProfileRequestKind
    let body: Data
    let expectedError: AppError
}

private let wrong200Bodies: [(body: Data, expectedError: AppError)] = [
    (Data(), .parseFailed),
    (Data("<html><body><div id=\"nb\">Front Page</div></body></html>".utf8), .parseFailed),
    (Data("<html><body><img src=\"https://exhentai.org/img/kokomade.jpg\" /></body></html>".utf8), .loginRequired),
    (Data("<html><body><a href=\"https://e-hentai.org/bounce_login.php\">Login</a></body></html>".utf8),
     .loginRequired),
    (Data("<html><body><div class=\"d\"><p>You have exceeded your image viewing limits</p></div></body></html>".utf8),
     .imageLimitReached)
]

private let wrong200Cases = SiteProfileRequestKind.allCases.flatMap { kind in
    wrong200Bodies.map({ Wrong200Case(kind: kind, body: $0.body, expectedError: $0.expectedError) })
}
