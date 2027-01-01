import AppModels
import AppTools
import Foundation
import Testing

struct ImageLimitModelTests {
    @Test
    func parsesGPAndKGPWithExactDecimalScaling() {
        #expect(GalleryPointsParser.parseInteger("42,000") == 42_000)
        #expect(GalleryPointsParser.parseInteger(" 1,234 ") == 1_234)
        #expect(GalleryPointsParser.parseInteger("-5") == nil)
        #expect(GalleryPointsParser.parseInteger("") == nil)

        #expect(GalleryPointsParser.parseGP("5,000") == 5_000)
        #expect(GalleryPointsParser.parseGP("1,234 GP") == 1_234)
        #expect(GalleryPointsParser.parseGP("125 kGP") == nil)

        #expect(GalleryPointsParser.parseKGPToGP("125 kGP") == 125_000)
        #expect(GalleryPointsParser.parseKGPToGP("12.345 kGP") == 12_345)
        #expect(GalleryPointsParser.parseKGPToGP("1,234.5 kGP") == 1_234_500)
        #expect(GalleryPointsParser.parseKGPToGP("1.05 kGP") == 1_050)
        #expect(GalleryPointsParser.parseKGPToGP("0.001 kGP") == 1)
        #expect(GalleryPointsParser.parseKGPToGP("0 kGP") == 0)
        #expect(GalleryPointsParser.parseKGPToGP("12.3456 kGP") == nil)
        #expect(GalleryPointsParser.parseKGPToGP("-1 kGP") == nil)
        #expect(GalleryPointsParser.parseKGPToGP("125 GP") == nil)
        #expect(GalleryPointsParser.parseKGPToGP(".5 kGP") == nil)
        #expect(GalleryPointsParser.parseKGPToGP("1.") == nil)
    }

    @Test
    func clampsProgressFractionAndComputesExactSeverity() {
        let resetOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 1_240,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )

        let zero = ImageLimitMode.accountBased(used: 0, limit: 5_000, resetOffer: resetOffer)
        #expect(zero.clampedProgressFraction == 0.0)
        #expect(zero.severity == .normal)
        #expect(!zero.isOverLimit)
        #expect(zero.purchaseOffer == nil)

        let belowThreshold = ImageLimitMode.accountBased(used: 3_999, limit: 5_000, resetOffer: resetOffer)
        #expect(belowThreshold.severity == .normal)
        #expect(belowThreshold.purchaseOffer == resetOffer)

        let exact80Percent = ImageLimitMode.accountBased(used: 4_000, limit: 5_000, resetOffer: resetOffer)
        #expect(exact80Percent.clampedProgressFraction == 0.8)
        #expect(exact80Percent.severity == .nearLimit)
        #expect(!exact80Percent.isOverLimit)

        let exactLimit = ImageLimitMode.accountBased(used: 5_000, limit: 5_000, resetOffer: resetOffer)
        #expect(exactLimit.clampedProgressFraction == 1.0)
        #expect(exactLimit.severity == .limitReached)
        #expect(!exactLimit.isOverLimit)

        let overLimit = ImageLimitMode.accountBased(used: 5_120, limit: 5_000, resetOffer: resetOffer)
        #expect(overLimit.clampedProgressFraction == 1.0)
        #expect(overLimit.severity == .limitReached)
        #expect(overLimit.isOverLimit)

        let zeroLimitZeroUsed = ImageLimitMode.accountBased(used: 0, limit: 0, resetOffer: nil)
        #expect(zeroLimitZeroUsed.clampedProgressFraction == 0.0)
        #expect(zeroLimitZeroUsed.severity == .normal)

        let zeroLimitPositiveUsed = ImageLimitMode.accountBased(used: 10, limit: 0, resetOffer: nil)
        #expect(zeroLimitPositiveUsed.clampedProgressFraction == 1.0)
        #expect(zeroLimitPositiveUsed.severity == .limitReached)
        #expect(zeroLimitPositiveUsed.isOverLimit)
    }

    @Test
    func ipBasedAndUnlimitedModesHaveNilFractionAndSeverity() {
        let unlockOffer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let ipUnrestricted = ImageLimitMode.ipBased(isRestricted: false, unlockOffer: nil)
        #expect(ipUnrestricted.clampedProgressFraction == nil)
        #expect(ipUnrestricted.severity == nil)
        #expect(!ipUnrestricted.isOverLimit)
        #expect(ipUnrestricted.purchaseOffer == nil)

        let ipRestricted = ImageLimitMode.ipBased(isRestricted: true, unlockOffer: unlockOffer)
        #expect(ipRestricted.clampedProgressFraction == nil)
        #expect(ipRestricted.severity == nil)
        #expect(ipRestricted.purchaseOffer == unlockOffer)

        let unlimited = ImageLimitMode.unlimited
        #expect(unlimited.clampedProgressFraction == nil)
        #expect(unlimited.severity == nil)
        #expect(unlimited.purchaseOffer == nil)
    }

    @Test
    func computesAffordabilityAcrossGPAndCreditsAndHandlesOverflow() {
        let gpOnly = ImageLimitBalances(galleryPoints: 5_000, credits: 0, creditsPerThousandGP: 200)
        #expect(!gpOnly.needsCreditConversion(forCostGP: 5_000))
        #expect(gpOnly.canAfford(costGP: 5_000))
        #expect(gpOnly.needsCreditConversion(forCostGP: 5_001))
        #expect(!gpOnly.canAfford(costGP: 5_001))

        // Short 2,000 GP; rate is 200 Credits per 1,000 GP -> 400 Credits converts to 2,000 GP.
        let exactCredits = ImageLimitBalances(galleryPoints: 3_000, credits: 400, creditsPerThousandGP: 200)
        #expect(exactCredits.needsCreditConversion(forCostGP: 5_000))
        #expect(exactCredits.canAfford(costGP: 5_000))
        #expect(!exactCredits.canAfford(costGP: 5_001))

        // Zero credits and short GP is always unaffordable even without a rate.
        let emptyFunds = ImageLimitBalances(galleryPoints: 100, credits: 0, creditsPerThousandGP: nil)
        #expect(!emptyFunds.canAfford(costGP: 1_000))

        // Unknown exchange rate conservatively declines credit conversion when GP alone is short.
        let unknownRate = ImageLimitBalances(galleryPoints: 100, credits: 50_000, creditsPerThousandGP: nil)
        #expect(!unknownRate.canAfford(costGP: 1_000))

        // Huge Credits balance does not overflow Int during multiplication by 1,000.
        let hugeCredits = ImageLimitBalances(
            galleryPoints: 0,
            credits: Int.max / 10,
            creditsPerThousandGP: 200
        )
        #expect(hugeCredits.canAfford(costGP: 50_000))
    }

    @Test
    func statusReportsAffordabilityAndInsufficientFundsWithSiteDisabledFlag() {
        let activeOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota",
            isDisabledBySite: false
        )
        let affordableStatus = ImageLimitStatus(
            mode: .accountBased(used: 1_000, limit: 5_000, resetOffer: activeOffer),
            balances: .init(galleryPoints: 10_000, credits: 0, creditsPerThousandGP: 200)
        )
        #expect(affordableStatus.isPurchaseAffordable)
        #expect(!affordableStatus.hasInsufficientFunds)

        let shortStatus = ImageLimitStatus(
            mode: .accountBased(used: 1_000, limit: 5_000, resetOffer: activeOffer),
            balances: .init(galleryPoints: 500, credits: 0, creditsPerThousandGP: 200)
        )
        #expect(!shortStatus.isPurchaseAffordable)
        #expect(shortStatus.hasInsufficientFunds)

        let disabledOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 0,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota",
            isDisabledBySite: true
        )
        let disabledStatus = ImageLimitStatus(
            mode: .accountBased(used: 1_000, limit: 5_000, resetOffer: disabledOffer),
            balances: .init(galleryPoints: 10_000, credits: 0, creditsPerThousandGP: 200)
        )
        #expect(!disabledStatus.isPurchaseAffordable)
        #expect(!disabledStatus.hasInsufficientFunds)
    }

    @Test
    func runtimeURLsBuildHomeAndExchangeEndpoints() {
        #expect(Defaults.URL.home(host: .ehentai).absoluteString == "https://e-hentai.org/home.php")
        #expect(Defaults.URL.home(host: .exhentai).absoluteString == "https://exhentai.org/home.php")
        #expect(
            Defaults.URL.exchangeGP(host: .ehentai).absoluteString
                == "https://e-hentai.org/exchange.php?t=gp"
        )
    }
}
