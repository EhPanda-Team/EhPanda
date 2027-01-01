import Testing
@testable import UpdaterClient

struct UpdaterClientTests {
    @Test
    func configurationRejectsTestingEmptyPlaceholderAndNonHTTPS() {
        #expect(
            UpdaterConfiguration.isValid(
                feedURL: "https://ehpanda.app/appcast.xml",
                publicEDKey: "test-public-ed-key",
                isTesting: false
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "https://ehpanda.app/appcast.xml",
                publicEDKey: "test-public-ed-key",
                isTesting: true
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "http://ehpanda.app/appcast.xml",
                publicEDKey: "test-public-ed-key",
                isTesting: false
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "   ",
                publicEDKey: "test-public-ed-key",
                isTesting: false
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "https://ehpanda.app/appcast.xml",
                publicEDKey: nil,
                isTesting: false
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "https://ehpanda.app/appcast.xml",
                publicEDKey: "   ",
                isTesting: false
            )
        )
        #expect(
            !UpdaterConfiguration.isValid(
                feedURL: "https://ehpanda.app/appcast.xml",
                publicEDKey: "$(SPARKLE_PUBLIC_ED_KEY)",
                isTesting: false
            )
        )
    }

    @MainActor
    @Test
    func noopClientRemainsDisabledAndFinishesStream() async {
        let client = UpdaterClient.noop
        #expect(!client.isConfigured())
        #expect(!client.canCheckForUpdates())
        #expect(!client.automaticallyChecksForUpdates())
        client.checkForUpdates()
        client.setAutomaticallyChecksForUpdates(true)
        #expect(!client.automaticallyChecksForUpdates())

        var emitted: [Bool] = []
        for await value in client.canCheckForUpdatesStream() {
            emitted.append(value)
        }
        #expect(emitted.isEmpty)
    }

    #if !os(macOS)
    @MainActor
    @Test
    func liveClientIsNoopOffMacOS() async {
        let client = UpdaterClient.liveValue
        #expect(!client.isConfigured())
        #expect(!client.canCheckForUpdates())
        #expect(!client.automaticallyChecksForUpdates())

        var emitted: [Bool] = []
        for await value in client.canCheckForUpdatesStream() {
            emitted.append(value)
        }
        #expect(emitted.isEmpty)
    }
    #endif
}
