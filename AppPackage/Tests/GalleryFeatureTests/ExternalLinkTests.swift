import AnalyticsClient
@testable import ApplicationClient
import AppModels
import ComposableArchitecture
import Foundation
@testable import GalleryFeature
import Testing
import TestingSupport

// T-21-54: links from page content open only through `ApplicationClient.openExternalLink`, which accepts `http` and
// `https` URLs with a host and nothing else.
@Suite(.isolatedAppStorage)
struct ExternalLinkTests {
    static let allowedLinks = [
        "http://example.com/a",
        "https://example.com/a?b=c#d",
        "HTTP://EXAMPLE.COM/A",
        "HTTPS://Example.com/A",
        "https://example.com:8443/a"
    ]

    static let refusedLinks = [
        "file:///etc/hosts",
        "smb://host/share",
        "afp://host/share",
        "javascript:alert(1)",
        "mailto:a@example.com",
        "pixiv://illusts/1",
        "x-apple.systempreferences:",
        "https:",
        "https:///path",
        "/relative/path",
        "example.com/a"
    ]

    @Test(arguments: allowedLinks)
    func allowListAcceptsHTTPAndHTTPS(link: String) throws {
        let url = try #require(URL(string: link))
        #expect(ExternalLink.isAllowed(url))
    }

    @Test(arguments: refusedLinks)
    func allowListRefusesEveryOtherLink(link: String) throws {
        let url = try #require(URL(string: link))
        #expect(!ExternalLink.isAllowed(url))
    }

    @Test
    func allowedSchemesAreHTTPAndHTTPSOnly() {
        #expect(ExternalLink.allowedSchemes == ["http", "https"])
    }

    @MainActor
    @Test(arguments: allowedLinks)
    func entryPointOpensAnAllowedLinkOnce(link: String) throws {
        let url = try #require(URL(string: link))
        let opened = LockIsolated<[URL]>([])
        let client = Self.recordingClient(opened)

        #expect(client.openExternalLink(url))
        #expect(opened.value == [url])
    }

    @MainActor
    @Test(arguments: refusedLinks)
    func entryPointNeverOpensARefusedLink(link: String) throws {
        let url = try #require(URL(string: link))
        let opened = LockIsolated<[URL]>([])
        let client = Self.recordingClient(opened)

        #expect(!client.openExternalLink(url))
        #expect(opened.value.isEmpty)
    }

    @MainActor
    @Test
    func commentLinkWithAFileSchemeOpensNothing() async throws {
        let url = try #require(URL(string: "file:///etc/hosts"))
        let opened = LockIsolated<[URL]>([])
        let store = TestStore(
            initialState: CommentsReducer.State(galleryURL: .mock),
            reducer: CommentsReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.applicationClient = Self.recordingClient(opened)
        }

        await store.send(.handleCommentLink(url))
        await store.finish()
        #expect(opened.value.isEmpty)
    }

    @MainActor
    @Test
    func commentLinkWithAnHTTPSNonGalleryURLOpensOnce() async throws {
        let url = try #require(URL(string: "https://example.com/page"))
        let opened = LockIsolated<[URL]>([])
        let store = TestStore(
            initialState: CommentsReducer.State(galleryURL: .mock),
            reducer: CommentsReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.applicationClient = Self.recordingClient(opened)
        }

        await store.send(.handleCommentLink(url))
        await store.finish()
        #expect(opened.value == [url])
    }

    private static func recordingClient(_ opened: LockIsolated<[URL]>) -> ApplicationClient {
        .init(
            openURL: { url in opened.withValue({ $0.append(url) }) },
            hideKeyboard: {},
            alternateIconName: { nil },
            setAlternateIconName: { _ in false },
            setUserInterfaceStyle: { _ in }
        )
    }
}
