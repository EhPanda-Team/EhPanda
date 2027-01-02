import Foundation

public enum GalleryPointsParser: Sendable {
    public static func parseInteger(_ text: String) -> Int? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing(",", with: "")
        guard !cleaned.isEmpty,
              cleaned.allSatisfy({ $0.isASCII && $0.isNumber })
        else {
            return nil
        }
        return Int(cleaned)
    }

    public static func parseGP(_ text: String) -> Int? {
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lowercased = trimmed.lowercased()
        if lowercased.hasSuffix("kgp") {
            return nil
        }
        if lowercased.hasSuffix("gp") {
            trimmed = String(trimmed.dropLast(2))
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return parseInteger(trimmed)
    }

    /// Parses a `kGP` string (such as `"125 kGP"`, `"12.345 kGP"`, or `"1,234.5 kGP"`) into exact
    /// integer GP (`1 kGP = 1,000 GP`) using decimal string scaling rather than floating-point math.
    public static func parseKGPToGP(_ text: String) -> Int? {
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lowercased = trimmed.lowercased()
        if lowercased.hasSuffix("kgp") {
            trimmed = String(trimmed.dropLast(3))
                .trimmingCharacters(in: .whitespacesAndNewlines)
        } else if lowercased.hasSuffix("gp") {
            return nil
        }

        let cleaned = trimmed.replacing(",", with: "")
        guard !cleaned.isEmpty else { return nil }

        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, let wholePart = parts.first else {
            return nil
        }
        guard !wholePart.isEmpty,
              wholePart.allSatisfy({ $0.isASCII && $0.isNumber }),
              let wholeKGP = Int(wholePart)
        else {
            return nil
        }

        let fractionGP: Int
        if parts.count == 2, let fractionPart = parts.dropFirst().first {
            guard !fractionPart.isEmpty,
                  fractionPart.count <= 3,
                  fractionPart.allSatisfy({ $0.isASCII && $0.isNumber })
            else {
                return nil
            }
            let paddedFraction = fractionPart + String(repeating: "0", count: 3 - fractionPart.count)
            guard let parsedFraction = Int(paddedFraction) else {
                return nil
            }
            fractionGP = parsedFraction
        } else {
            fractionGP = 0
        }

        let scaled = wholeKGP.multipliedReportingOverflow(by: 1_000)
        guard !scaled.overflow else { return nil }
        let total = scaled.partialValue.addingReportingOverflow(fractionGP)
        guard !total.overflow else { return nil }
        return total.partialValue
    }
}

public struct ImageLimitBalances: Equatable, Sendable {
    public let galleryPoints: Int
    public let credits: Int
    public let creditsPerThousandGP: Int?

    public init(
        galleryPoints: Int,
        credits: Int,
        creditsPerThousandGP: Int? = nil
    ) {
        self.galleryPoints = galleryPoints
        self.credits = credits
        self.creditsPerThousandGP = creditsPerThousandGP
    }

    public func needsCreditConversion(forCostGP costGP: Int) -> Bool {
        costGP > galleryPoints
    }

    public func canAfford(costGP: Int) -> Bool {
        if costGP <= 0 {
            return true
        }
        if galleryPoints >= costGP {
            return true
        }
        let shortfallGP = costGP - max(0, galleryPoints)
        guard credits > 0, let rate = creditsPerThousandGP, rate > 0 else {
            return false
        }
        let (quotient, remainder) = credits.quotientAndRemainder(dividingBy: rate)
        let majorGP = quotient.multipliedReportingOverflow(by: 1_000)
        if majorGP.overflow {
            return true
        }
        let minorScaled = remainder.multipliedReportingOverflow(by: 1_000)
        let minorGP: Int
        if minorScaled.overflow {
            let perThousand = Double(remainder) / Double(rate)
            minorGP = Int(perThousand * 1_000)
        } else {
            minorGP = minorScaled.partialValue / rate
        }
        let totalConvertibleGP = majorGP.partialValue.addingReportingOverflow(minorGP)
        if totalConvertibleGP.overflow {
            return true
        }
        return totalConvertibleGP.partialValue >= shortfallGP
    }
}

public struct ImageLimitPurchaseOffer: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case resetLimit
        case unlock24Hours
    }

    public let kind: Kind
    public let costGP: Int
    public let formFieldName: String
    public let formFieldValue: String
    public let isDisabledBySite: Bool

    public init(
        kind: Kind,
        costGP: Int,
        formFieldName: String,
        formFieldValue: String,
        isDisabledBySite: Bool = false
    ) {
        self.kind = kind
        self.costGP = costGP
        self.formFieldName = formFieldName
        self.formFieldValue = formFieldValue
        self.isDisabledBySite = isDisabledBySite
    }
}

public enum ImageLimitSeverity: Equatable, Sendable {
    case normal
    case nearLimit
    case limitReached
}

public enum ImageLimitMode: Equatable, Sendable {
    case accountBased(used: Int, limit: Int, resetOffer: ImageLimitPurchaseOffer?)
    case ipBased(isRestricted: Bool, unlockOffer: ImageLimitPurchaseOffer?)
    case unlimited

    public var clampedProgressFraction: Double? {
        guard case .accountBased(let used, let limit, _) = self else {
            return nil
        }
        if limit <= 0 {
            return used > 0 ? 1.0 : 0.0
        }
        return min(max(Double(used) / Double(limit), 0.0), 1.0)
    }

    public var severity: ImageLimitSeverity? {
        guard case .accountBased(let used, let limit, _) = self else {
            return nil
        }
        if limit <= 0 {
            return used > 0 ? .limitReached : .normal
        }
        if used >= limit {
            return .limitReached
        }
        if used <= 0 {
            return .normal
        }
        let lhs = used.multipliedReportingOverflow(by: 5)
        let rhs = limit.multipliedReportingOverflow(by: 4)
        if !lhs.overflow, !rhs.overflow {
            return lhs.partialValue >= rhs.partialValue ? .nearLimit : .normal
        }
        return (Double(used) / Double(limit)) >= 0.8 ? .nearLimit : .normal
    }

    public var isOverLimit: Bool {
        guard case .accountBased(let used, let limit, _) = self else {
            return false
        }
        return used > limit
    }

    public var purchaseOffer: ImageLimitPurchaseOffer? {
        switch self {
        case .accountBased(let used, _, let resetOffer):
            guard used > 0 else { return nil }
            return resetOffer
        case .ipBased(_, let unlockOffer):
            return unlockOffer
        case .unlimited:
            return nil
        }
    }
}

public struct ImageLimitStatus: Equatable, Sendable {
    public let mode: ImageLimitMode
    public let balances: ImageLimitBalances

    public init(
        mode: ImageLimitMode,
        balances: ImageLimitBalances
    ) {
        self.mode = mode
        self.balances = balances
    }

    public var isPurchaseAffordable: Bool {
        guard let offer = mode.purchaseOffer, !offer.isDisabledBySite else {
            return false
        }
        return balances.canAfford(costGP: offer.costGP)
    }

    public var hasInsufficientFunds: Bool {
        guard let offer = mode.purchaseOffer, !offer.isDisabledBySite else {
            return false
        }
        return !balances.canAfford(costGP: offer.costGP)
    }
}

public struct ImageLimitPurchaseQuote: Equatable, Sendable {
    public let status: ImageLimitStatus
    public let offer: ImageLimitPurchaseOffer

    public init(
        status: ImageLimitStatus,
        offer: ImageLimitPurchaseOffer
    ) {
        self.status = status
        self.offer = offer
    }
}

public enum ImageLimitPurchaseError: Error, Equatable, Sendable {
    case siteRefused(String)
    case appError(AppError)
}
