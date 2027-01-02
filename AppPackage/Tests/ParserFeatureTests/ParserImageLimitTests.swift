import AppModels
import Foundation
import Kanna
import ParserFeature
import Testing
import TestingSupport

struct ParserImageLimitTests: TestHelper {
    @Test
    func parsesAccountNormalHomePage() throws {
        let doc = try htmlDocument(filename: .imageLimitsAccountNormal)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(snapshot.refusalMessage == nil)
        #expect(
            snapshot.mode == .accountBased(
                used: 1_240,
                limit: 5_000,
                resetOffer: ImageLimitPurchaseOffer(
                    kind: .resetLimit,
                    costGP: 1_240,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "Reset Quota",
                    isDisabledBySite: false
                )
            )
        )
    }

    @Test
    func parsesAccountOverLimitHomePage() throws {
        let doc = try htmlDocument(filename: .imageLimitsAccountOverLimit)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(snapshot.mode.isOverLimit)
        #expect(snapshot.mode.clampedProgressFraction == 1.0)
        #expect(snapshot.mode.severity == .limitReached)
        #expect(
            snapshot.mode == .accountBased(
                used: 5_120,
                limit: 5_000,
                resetOffer: ImageLimitPurchaseOffer(
                    kind: .resetLimit,
                    costGP: 5_120,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "Reset Quota",
                    isDisabledBySite: false
                )
            )
        )
    }

    @Test
    func parsesAccountDisabledResetHomePage() throws {
        let doc = try htmlDocument(filename: .imageLimitsAccountDisabled)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(
            snapshot.mode == .accountBased(
                used: 0,
                limit: 5_000,
                resetOffer: ImageLimitPurchaseOffer(
                    kind: .resetLimit,
                    costGP: 0,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "Reset Quota",
                    isDisabledBySite: true
                )
            )
        )
        #expect(snapshot.mode.purchaseOffer == nil)
    }

    @Test
    func parsesIPUnrestrictedHomePageWithoutNumbers() throws {
        let doc = try htmlDocument(filename: .imageLimitsIPUnrestricted)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(snapshot.mode == .ipBased(isRestricted: false, unlockOffer: nil))
        #expect(snapshot.mode.clampedProgressFraction == nil)
    }

    @Test
    func parsesIPRestrictedHomePageWithUnlockOffer() throws {
        let doc = try htmlDocument(filename: .imageLimitsIPRestricted)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(
            snapshot.mode == .ipBased(
                isRestricted: true,
                unlockOffer: ImageLimitPurchaseOffer(
                    kind: .unlock24Hours,
                    costGP: 2_000,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "24-Hour Unlock",
                    isDisabledBySite: false
                )
            )
        )
    }

    @Test
    func parsesUnlimitedHomePage() throws {
        let doc = try htmlDocument(filename: .imageLimitsUnlimited)
        let snapshot = try Parser.parseImageLimitsHome(doc: doc)

        #expect(snapshot.mode == .unlimited)
        #expect(snapshot.mode.clampedProgressFraction == nil)
        #expect(snapshot.mode.purchaseOffer == nil)
    }

    @Test
    func parsesExchangeBalancesAndLast24HoursRate() throws {
        let doc = try htmlDocument(filename: .exchangeGP)
        let balances = try Parser.parseExchangeBalances(doc: doc)

        #expect(
            balances == ImageLimitBalances(
                galleryPoints: 125_500,
                credits: 42_000,
                creditsPerThousandGP: 200
            )
        )
    }

    @Test
    func purchaseResponseThrowsSiteRefusedWithSanitizedBoundedReason() throws {
        let doc = try htmlDocument(filename: .imageLimitsPurchaseRefused)
        let error = #expect(throws: ImageLimitPurchaseError.self) {
            try Parser.parseImageLimitPurchaseResponse(doc: doc)
        }
        #expect(error == .siteRefused("Insufficient GP and Credits to complete this quota reset."))

        let longBody = String(repeating: "A", count: 240)
        let rawHTML = """
        <html><body>
          <h2>Image Limits</h2>
          <div class="homebox">
            <p class="error"><b>Refused:</b>   \(longBody)  &nbsp; extra</p>
            <p>You are currently at <strong>5,000</strong> towards your account limit of <strong>5,000</strong>.</p>
          </div>
        </body></html>
        """
        let boundedDoc = try Kanna.HTML(html: rawHTML, encoding: .utf8)
        let boundedError = #expect(throws: ImageLimitPurchaseError.self) {
            try Parser.parseImageLimitPurchaseResponse(doc: boundedDoc)
        }
        guard case .siteRefused(let message) = boundedError else {
            Issue.record("Expected .siteRefused error")
            return
        }
        #expect(message.count == 200)
        #expect(message.hasPrefix("Refused: AAA"))
    }

    @Test(arguments: [HTMLFilename.frontPageExtendedList, .galleryDetail])
    func rejectsWrongPage2xxHTML(filename: HTMLFilename) throws {
        let doc = try htmlDocument(filename: filename)

        let homeError = #expect(throws: AppError.self) {
            try Parser.parseImageLimitsHome(doc: doc)
        }
        #expect(homeError == .parseFailed)

        let exchangeError = #expect(throws: AppError.self) {
            try Parser.parseExchangeBalances(doc: doc)
        }
        #expect(exchangeError == .parseFailed)
    }

    @Test
    func rejectsLoginWallAndIPBanPages() throws {
        let kokomadeHTML = """
        <html><body><img src="https://exhentai.org/img/kokomade.jpg" /></body></html>
        """
        let kokomadeDoc = try Kanna.HTML(html: kokomadeHTML, encoding: .utf8)
        #expect(throws: AppError.loginRequired) {
            try Parser.parseImageLimitsHome(doc: kokomadeDoc)
        }
        #expect(throws: AppError.loginRequired) {
            try Parser.parseExchangeBalances(doc: kokomadeDoc)
        }

        let bounceHTML = """
        <html><body><a href="https://forums.e-hentai.org/index.php?bounce_login.php">Login</a></body></html>
        """
        let bounceDoc = try Kanna.HTML(html: bounceHTML, encoding: .utf8)
        #expect(throws: AppError.loginRequired) {
            try Parser.parseImageLimitsHome(doc: bounceDoc)
        }

        let ipBanDoc = try htmlDocument(filename: .ipBanned)
        let banError = #expect(throws: AppError.self) {
            try Parser.parseImageLimitsHome(doc: ipBanDoc)
        }
        guard case .ipBanned = banError else {
            Issue.record("Expected .ipBanned error")
            return
        }
    }
}
