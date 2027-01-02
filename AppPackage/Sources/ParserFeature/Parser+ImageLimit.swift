public import AppModels
import Foundation
public import Kanna

public struct ImageLimitHomeSnapshot: Equatable, Sendable {
    public let mode: ImageLimitMode
    public let refusalMessage: String?

    public init(
        mode: ImageLimitMode,
        refusalMessage: String? = nil
    ) {
        self.mode = mode
        self.refusalMessage = refusalMessage
    }
}

extension Parser {
    public static func parseImageLimitsHome(doc: any HTMLDocument) throws(AppError) -> ImageLimitHomeSnapshot {
        if let banInterval = parseBanInterval(doc: doc) {
            throw .ipBanned(banInterval)
        }
        if doc.at_xpath("//img[contains(@src, 'kokomade.jpg')]") != nil {
            throw .loginRequired
        }

        guard let homebox = imageLimitsHomebox(in: doc) else {
            if let responseError = parseResponseError(doc: doc) {
                throw responseError
            }
            throw .parseFailed
        }

        let refusalMessage = parseImageLimitRefusalMessage(doc: doc, homebox: homebox)
        let paragraphs = homeboxParagraphs(in: homebox)

        if let accountMode = parseAccountBasedMode(in: homebox, paragraphs: paragraphs) {
            return ImageLimitHomeSnapshot(mode: accountMode, refusalMessage: refusalMessage)
        }

        let combinedText = paragraphs
            .compactMap(\.text)
            .joined(separator: " ")
            .lowercased()

        if combinedText.contains("unlimited")
            || combinedText.contains("do not have an image viewing limit")
            || combinedText.contains("no image viewing limit") {
            return ImageLimitHomeSnapshot(mode: .unlimited, refusalMessage: refusalMessage)
        }

        if combinedText.contains("ip address")
            || combinedText.contains("tracked by ip")
            || combinedText.contains("24-hour unlock")
            || combinedText.contains("24 hour unlock")
            || combinedText.contains("unrestricted")
            || combinedText.contains("restricted") {
            let unlockOffer = parsePurchaseOffer(in: homebox, defaultKind: .unlock24Hours)
            let isRestrictedByText = combinedText.contains("currently restricted")
                || (combinedText.contains("restricted") && !combinedText.contains("unrestricted"))
            let isRestrictedByOffer = unlockOffer.map({ !$0.isDisabledBySite }) ?? false
            return ImageLimitHomeSnapshot(
                mode: .ipBased(
                    isRestricted: isRestrictedByText || isRestrictedByOffer,
                    unlockOffer: unlockOffer
                ),
                refusalMessage: refusalMessage
            )
        }

        throw .parseFailed
    }

    public static func parseExchangeBalances(doc: any HTMLDocument) throws(AppError) -> ImageLimitBalances {
        if let responseError = parseResponseError(doc: doc) {
            throw responseError
        }

        let outerHeadings = doc.xpath(
            "//div[contains(concat(' ', normalize-space(@class), ' '), ' outer ')]//h2"
        )
        let buyHeading = outerHeadings.first { heading in
            normalizedText(heading.text).caseInsensitiveCompare("Buy GP") == .orderedSame
        }
        let sellHeading = outerHeadings.first { heading in
            normalizedText(heading.text).caseInsensitiveCompare("Sell GP") == .orderedSame
        }

        guard let buySection = buyHeading?.parent,
              let sellSection = sellHeading?.parent,
              let credits = parseAvailableCredits(in: buySection),
              let galleryPoints = parseAvailableGP(in: sellSection)
        else {
            throw .parseFailed
        }

        let rate = parseCreditsPerThousandGP(in: doc)
        return ImageLimitBalances(
            galleryPoints: galleryPoints,
            credits: credits,
            creditsPerThousandGP: rate
        )
    }

    public static func parseImageLimitPurchaseResponse(
        doc: any HTMLDocument
    ) throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot {
        let snapshot: ImageLimitHomeSnapshot
        do throws(AppError) {
            snapshot = try parseImageLimitsHome(doc: doc)
        } catch {
            throw .appError(error)
        }
        if let refusalMessage = snapshot.refusalMessage {
            throw .siteRefused(refusalMessage)
        }
        return snapshot
    }
}

// MARK: Helpers
private extension Parser {
    static func imageLimitsHomebox(in doc: any HTMLDocument) -> (any XMLElement)? {
        guard let heading = doc.xpath("//h2").first(where: { node in
            normalizedText(node.text).caseInsensitiveCompare("Image Limits") == .orderedSame
        }) else {
            return nil
        }
        return heading.at_xpath(
            "following-sibling::div[contains(concat(' ', normalize-space(@class), ' '), ' homebox ')][1]"
        )
    }

    static func homeboxParagraphs(in homebox: any XMLElement) -> [any XMLElement] {
        homebox.xpath(".//p").filter({ $0.at_xpath(".//input") == nil })
    }

    static func parseAccountBasedMode(
        in homebox: any XMLElement,
        paragraphs: [any XMLElement]
    ) -> ImageLimitMode? {
        for paragraph in paragraphs {
            let text = normalizedText(paragraph.text).lowercased()
            guard text.contains("account limit") || text.contains("towards your") else {
                continue
            }
            let numbers = paragraph.xpath(".//strong").compactMap { node in
                GalleryPointsParser.parseInteger(normalizedText(node.text))
            }
            guard let used = numbers.first,
                  let limit = numbers.dropFirst().first
            else {
                continue
            }
            let resetOffer = parsePurchaseOffer(in: homebox, defaultKind: .resetLimit)
            return .accountBased(used: used, limit: limit, resetOffer: resetOffer)
        }
        return nil
    }

    static func parsePurchaseOffer(
        in homebox: any XMLElement,
        defaultKind: ImageLimitPurchaseOffer.Kind
    ) -> ImageLimitPurchaseOffer? {
        guard let form = homebox.xpath(".//form").first(where: { formNode in
            let method = formNode["method"]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            return method == "post" || method.isEmpty
        }),
            let submit = form.at_xpath(".//input[@type='submit']"),
            let name = submit["name"]?.trimmingCharacters(in: .whitespacesAndNewlines),
            !name.isEmpty,
            let value = submit["value"]?.trimmingCharacters(in: .whitespacesAndNewlines),
            !value.isEmpty
        else {
            return nil
        }

        let isDisabledBySite = submit["disabled"] != nil
        let lowerName = name.lowercased()
        let lowerValue = value.lowercased()
        let kind: ImageLimitPurchaseOffer.Kind
        if defaultKind == .unlock24Hours
            || lowerValue.contains("unlock")
            || lowerName.contains("unlock") {
            kind = .unlock24Hours
        } else {
            kind = .resetLimit
        }

        let costGP = parseOfferCostGP(in: homebox) ?? 0
        return ImageLimitPurchaseOffer(
            kind: kind,
            costGP: costGP,
            formFieldName: name,
            formFieldValue: value,
            isDisabledBySite: isDisabledBySite
        )
    }

    static func parseOfferCostGP(in homebox: any XMLElement) -> Int? {
        for paragraph in homeboxParagraphs(in: homebox) {
            let text = normalizedText(paragraph.text)
            let lowercased = text.lowercased()
            guard lowercased.contains("gp"),
                  lowercased.contains("spending")
                      || lowercased.contains("reset")
                      || lowercased.contains("unlock")
                      || lowercased.contains("cost")
            else {
                continue
            }
            if let strongCost = paragraph.xpath(".//strong")
                .lazy
                .compactMap({ GalleryPointsParser.parseGP(normalizedText($0.text)) })
                .first {
                return strongCost
            }
            if let range = text.range(
                of: #"[0-9][0-9,]*\s*GP\b"#,
                options: [.regularExpression, .caseInsensitive]
            ),
               let inlineCost = GalleryPointsParser.parseGP(String(text[range])) {
                return inlineCost
            }
        }
        return nil
    }

    static func parseImageLimitRefusalMessage(
        doc: any HTMLDocument,
        homebox: any XMLElement
    ) -> String? {
        let explicitNoticeNodes = homebox.xpath(
            ".//*[contains(concat(' ', normalize-space(@class), ' '), ' error ')"
                + " or contains(@style, 'color:red') or contains(@style, 'color:#')]"
        )
        let pageNoticeNodes = doc.xpath(
            "//div[contains(concat(' ', normalize-space(@class), ' '), ' d ')]//p"
        )
        for node in Array(explicitNoticeNodes) + Array(pageNoticeNodes) {
            if let sanitized = sanitizeRefusalText(node.text) {
                return sanitized
            }
        }

        let refusalKeywords = [
            "insufficient",
            "not enough",
            "cannot",
            "unable",
            "refused",
            "failed",
            "error"
        ]
        for paragraph in homeboxParagraphs(in: homebox) {
            let text = normalizedText(paragraph.text)
            let lowercased = text.lowercased()
            guard !lowercased.contains("towards your account limit"),
                  !lowercased.contains("by spending"),
                  !lowercased.contains("tracked by ip"),
                  !lowercased.contains("unrestricted"),
                  !lowercased.contains("unlimited"),
                  refusalKeywords.contains(where: lowercased.contains),
                  let sanitized = sanitizeRefusalText(text)
            else {
                continue
            }
            return sanitized
        }
        return nil
    }

    static func sanitizeRefusalText(_ raw: String?) -> String? {
        let stripped = (raw ?? "")
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacing("&nbsp;", with: " ")
        let collapsed = normalizedText(stripped)
        guard !collapsed.isEmpty else { return nil }
        return String(collapsed.prefix(200))
    }

    static func parseAvailableCredits(in buySection: any XMLElement) -> Int? {
        for candidate in sectionTextCandidates(in: buySection) {
            if let value = labeledValue(
                in: candidate,
                pattern: #"Available\s*:\s*[0-9][0-9,]*\s*Credits\b"#,
                trailingUnit: "credits"
            ),
               let parsed = GalleryPointsParser.parseInteger(value) {
                return parsed
            }
        }
        return nil
    }

    static func parseAvailableGP(in sellSection: any XMLElement) -> Int? {
        for candidate in sectionTextCandidates(in: sellSection) {
            if let value = labeledValue(
                in: candidate,
                pattern: #"Available\s*:\s*[0-9][0-9,]*(?:\.[0-9]+)?\s*kGP\b"#,
                trailingUnit: nil
            ),
               let parsed = GalleryPointsParser.parseKGPToGP(value) {
                return parsed
            }
            if let value = labeledValue(
                in: candidate,
                pattern: #"Available\s*:\s*[0-9][0-9,]*\s*GP\b"#,
                trailingUnit: nil
            ),
               let parsed = GalleryPointsParser.parseGP(value) {
                return parsed
            }
        }
        return nil
    }

    static func parseCreditsPerThousandGP(in doc: any HTMLDocument) -> Int? {
        let containers = doc.xpath(
            "//div[contains(concat(' ', normalize-space(@class), ' '), ' outer ')]//div"
        )
        let preferredPeriods = [
            "last 24 hours",
            "last 8 hours"
        ]
        for period in preferredPeriods {
            for container in containers {
                let text = normalizedText(container.text)
                guard text.lowercased().contains(period),
                      text.lowercased().contains("credits per 1000 gp")
                else {
                    continue
                }
                if let avg = labeledValue(
                    in: text,
                    pattern: #"Avg\s*:\s*[0-9][0-9,]*\s*Credits\b"#,
                    trailingUnit: "credits"
                ).flatMap(GalleryPointsParser.parseInteger),
                   avg > 0 {
                    return avg
                }
                if let high = labeledValue(
                    in: text,
                    pattern: #"High\s*:\s*[0-9][0-9,]*\s*Credits\b"#,
                    trailingUnit: "credits"
                ).flatMap(GalleryPointsParser.parseInteger),
                   high > 0 {
                    return high
                }
            }
        }
        return nil
    }

    static func sectionTextCandidates(in section: any XMLElement) -> [String] {
        var candidates = section.xpath(".//div | .//p").map({ normalizedText($0.text) })
        candidates.append(normalizedText(section.text))
        return candidates.filter({ !$0.isEmpty })
    }

    static func normalizedText(_ text: String?) -> String {
        (text ?? "")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter({ !$0.isEmpty })
            .joined(separator: " ")
    }

    static func labeledValue(
        in text: String,
        pattern: String,
        trailingUnit: String?
    ) -> String? {
        guard let range = text.range(
            of: pattern,
            options: [.regularExpression, .caseInsensitive]
        ) else {
            return nil
        }
        let segment = String(text[range])
        guard let colonIndex = segment.firstIndex(of: ":") else {
            return nil
        }
        var value = String(segment[segment.index(after: colonIndex)...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let trailingUnit, value.lowercased().hasSuffix(trailingUnit.lowercased()) {
            value = String(value.dropLast(trailingUnit.count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return value
    }
}
