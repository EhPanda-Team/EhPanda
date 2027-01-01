import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import Testing

@Suite
struct RequestImageLimitPlaceholderTests {
    @Test(arguments: [
        "https://ehgt.org/g/509s.gif",
        "https://exhentai.org/img/509.gif",
        "https://ehgt.org/g/509.gif",
        "https://exhentai.org/img/509s.gif"
    ])
    func mpvImageURLRequestRejectsLimitPlaceholderURLs(placeholderURL: String) async throws {
        let apiURL = try #require(URL(string: "https://e-hentai.org/api.php"))
        let payload = try JSONSerialization.data(withJSONObject: [
            "i": placeholderURL,
            "s": "42"
        ])
        let (session, handle) = makeStubbedSession(
            script: StubScript([apiURL: [.http(status: 200, data: payload)]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let result = await capture { () async throws(AppError) -> GalleryMPVImageURLResponse in
            try await GalleryMPVImageURLRequest(
                host: .ehentai,
                gid: 123,
                index: 1,
                mpvKey: "mpvkey",
                mpvImageKey: "imgkey",
                apiURL: apiURL,
                urlSession: session
            )
            .response()
        }

        #expect(result == .failure(.imageLimitReached))
    }

    @Test
    func mpvImageURLRequestAcceptsNormalCDNImageURL() async throws {
        let apiURL = try #require(URL(string: "https://e-hentai.org/api.php"))
        let expectedURL = "https://cdn.example.org/h/abc/page1.jpg"
        let payload = try JSONSerialization.data(withJSONObject: [
            "i": expectedURL,
            "s": "42"
        ])
        let (session, handle) = makeStubbedSession(
            script: StubScript([apiURL: [.http(status: 200, data: payload)]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let response = try await capture {
            () async throws(AppError) -> GalleryMPVImageURLResponse in
            try await GalleryMPVImageURLRequest(
                host: .ehentai,
                gid: 123,
                index: 1,
                mpvKey: "mpvkey",
                mpvImageKey: "imgkey",
                apiURL: apiURL,
                urlSession: session
            )
            .response()
        }
        .get()

        #expect(response.imageURL.absoluteString == expectedURL)
        #expect(response.skipServerIdentifier == "42")
    }
}

private func cleanUp(session: URLSession, handle: StubHandle) {
    session.invalidateAndCancel()
    handle.tearDown()
}

extension GalleryMPVImageURLResponse: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.imageURL == rhs.imageURL
            && lhs.originalImageURL == rhs.originalImageURL
            && lhs.skipServerIdentifier == rhs.skipServerIdentifier
    }
}
