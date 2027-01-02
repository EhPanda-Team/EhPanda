@testable import AppFeature
import AppModels
import Foundation
import Kanna
import ParserFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct UITestImageLimitStubTests {
    @Test(arguments: [
        ("normal" as String?, UITestStubURLProtocol.ImageLimitScenario.normal),
        ("over_limit", .overLimit),
        ("ip_restricted", .ipRestricted),
        ("insufficient", .insufficient),
        ("error", .error),
        ("unexpected", .normal),
        (nil, .normal)
    ])
    func resolvesImageLimitModeAndReader509Flag(
        rawMode: String?,
        expectedMode: UITestStubURLProtocol.ImageLimitScenario
    ) throws {
        var env = ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_READER_509S": "1"]
        if let rawMode {
            env["EHPANDA_UITEST_IMAGE_LIMIT_MODE"] = rawMode
        }
        let configuration = try #require(
            try UITestAutomation.resolve(environment: env, now: .now, isTesting: true)
        )
        #expect(configuration.imageLimitScenario == expectedMode)
        #expect(configuration.servesReader509)
        #expect(
            UITestStubURLProtocol.answersMultiPageViewer(
                at: try #require(URL(string: "https://e-hentai.org/mpv/3103480/0000000000/")),
                servesReaderPages: false,
                servesReader509: true
            )
        )
    }

    @Test
    func generatedHomeAndExchangeMarkupParsesCleanlyForEveryScenario() throws {
        for scenario in UITestStubURLProtocol.ImageLimitScenario.allCases {
            for purchased in [false, true] {
                let homeHTML = UITestStubURLProtocol.imageLimitsHomeHTML(
                    scenario: scenario,
                    purchased: purchased
                )
                let homeDoc = try Kanna.HTML(html: homeHTML, encoding: .utf8)
                let homeSnapshot = try Parser.parseImageLimitsHome(doc: homeDoc)
                let exchangeHTML = UITestStubURLProtocol.exchangeGPHTML(
                    scenario: scenario,
                    purchased: purchased
                )
                let exchangeDoc = try Kanna.HTML(html: exchangeHTML, encoding: .utf8)
                let balances = try Parser.parseExchangeBalances(doc: exchangeDoc)

                switch (scenario, purchased) {
                case (.ipRestricted, false):
                    #expect(homeSnapshot.mode.purchaseOffer?.kind == .unlock24Hours)
                    #expect(balances.galleryPoints == 125_000)
                case (.ipRestricted, true):
                    #expect(homeSnapshot.mode == .ipBased(isRestricted: false, unlockOffer: nil))
                    #expect(balances.galleryPoints == 123_000)
                case (.insufficient, _):
                    #expect(homeSnapshot.mode.purchaseOffer?.kind == .resetLimit || purchased)
                    #expect(balances.galleryPoints == 500)
                    #expect(balances.credits == 100)
                case (.overLimit, true):
                    #expect(balances.galleryPoints == 119_880)
                case (.normal, true), (.error, true):
                    #expect(balances.galleryPoints == 123_760)
                default:
                    #expect(balances.galleryPoints == 125_000)
                }
            }
        }
    }
}
