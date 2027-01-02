import AppModels
import Foundation
@testable import GalleryFeature
import SFSafeSymbols
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ArchivesViewBalanceTests {
    @MainActor
    @Test
    func resolvedBalancesParsesValidIntegers() {
        var user = User()
        user.galleryPoints = "24680"
        user.credits = "135790"

        let resolved = ArchivesView.resolvedBalances(for: user)
        #expect(resolved?.galleryPoints == 24680)
        #expect(resolved?.credits == 135790)

        user.galleryPoints = "0"
        user.credits = "0"
        let zeroResolved = ArchivesView.resolvedBalances(for: user)
        #expect(zeroResolved?.galleryPoints == 0)
        #expect(zeroResolved?.credits == 0)
    }

    @MainActor
    @Test
    func resolvedBalancesReturnsNilForMissingOrNonNumericValues() {
        var user = User()
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        user.galleryPoints = "1250"
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        user.galleryPoints = nil
        user.credits = "480"
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        for invalid in ["", " ", "N/A", "1,250", "12.5", "abc"] {
            user.galleryPoints = invalid
            user.credits = "480"
            #expect(ArchivesView.resolvedBalances(for: user) == nil)

            user.galleryPoints = "1250"
            user.credits = invalid
            #expect(ArchivesView.resolvedBalances(for: user) == nil)
        }
    }

    @MainActor
    @Test
    func balanceSymbolsMatchPlatformContract() {
        #if os(visionOS)
        #expect(ArchivesView.galleryPointsBalanceSymbol == .gCircle)
        #expect(ArchivesView.creditsBalanceSymbol == .cCircle)
        #else
        #expect(ArchivesView.galleryPointsBalanceSymbol == .gCircleFill)
        #expect(ArchivesView.creditsBalanceSymbol == .cCircleFill)
        #endif
    }

    @Test
    func visionOSArchivesUsesOutlineBalanceSymbolsAndGlassPlatters() throws {
        let archivesVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift",
            platform: .visionOS
        )
        let archivesMac = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/Archives/ArchivesView.swift",
            platform: .macOS
        )

        #expect(archivesVision.contains(".gCircle"))
        #expect(archivesVision.contains(".cCircle"))
        #expect(!archivesVision.contains(".gCircleFill"))
        #expect(!archivesVision.contains(".cCircleFill"))
        #expect(archivesVision.contains(".regularMaterial"))
        #expect(!archivesVision.contains("0x48 / 255"))
        #expect(archivesVision.contains("GalleryInspectorView.chromeSurfaceStyle"))

        #expect(archivesMac.contains(".gCircleFill"))
        #expect(archivesMac.contains(".cCircleFill"))
    }

    @Test
    func visionOSCommentsAndInspectorTabsUseGlassChromeAndPinnedComposer() throws {
        let commentsVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/Comments/CommentsView.swift",
            platform: .visionOS
        )
        #expect(commentsVision.contains("GalleryInspectorView.chromeSurfaceStyle"))
        #expect(commentsVision.contains(".listRowBackground(Color.clear)"))
        #expect(commentsVision.contains(".listStyle(.inset)"))
        #expect(commentsVision.contains(".scrollContentBackground(.hidden)"))
        #expect(commentsVision.contains("CommentComposer("))
        #expect(commentsVision.contains(".keyboardShortcut(.return, modifiers: .command)"))

        let torrentsVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/Torrents/TorrentsView.swift",
            platform: .visionOS
        )
        #expect(torrentsVision.contains("macBody"))
        #expect(torrentsVision.contains(".listRowBackground(Color.clear)"))
        #expect(torrentsVision.contains(".listStyle(.inset)"))
        #expect(torrentsVision.contains(".scrollContentBackground(.hidden)"))

        let infoVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/GalleryInfo/GalleryInfoView.swift",
            platform: .visionOS
        )
        #expect(infoVision.contains("macBody"))
        #expect(infoVision.contains(".regularMaterial"))
        #expect(infoVision.contains("GalleryInspectorView.usesOpaqueSurface"))
    }
}

private extension ArchivesViewBalanceTests {
    enum Platform: String {
        case iOS, macOS, visionOS
    }

    static func preprocessedSource(path: String, platform: Platform) throws -> String {
        let root = try repositoryRoot()
        let raw = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        return evaluateConditionals(in: raw, platform: platform)
    }

    static func repositoryRoot(from filePath: String = #filePath) throws -> URL {
        var directory = URL(filePath: filePath).deletingLastPathComponent()
        while directory.path(percentEncoded: false) != "/" {
            let hasApp = FileManager.default.fileExists(
                atPath: directory.appending(path: "App").path(percentEncoded: false)
            )
            let hasPackage = FileManager.default.fileExists(
                atPath: directory.appending(path: "AppPackage").path(percentEncoded: false)
            )
            if hasApp && hasPackage {
                return directory
            }
            directory = directory.deletingLastPathComponent()
        }
        throw CancellationError()
    }

    static func evaluateConditionals(in source: String, platform: Platform) -> String {
        struct Frame {
            let parentActive: Bool
            var taken: Bool
            var active: Bool
        }

        var stack = [Frame]()
        var output = [String]()

        for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let condition = trimmed.dropDirective("#if") {
                let parentActive = stack.last?.active ?? true
                var evaluator = ConditionEvaluator(condition: condition, platform: platform)
                let matched = evaluator.evaluate()
                stack.append(Frame(parentActive: parentActive, taken: matched, active: parentActive && matched))
            } else if let condition = trimmed.dropDirective("#elseif") {
                if var frame = stack.popLast() {
                    if frame.taken {
                        frame.active = false
                    } else {
                        var evaluator = ConditionEvaluator(condition: condition, platform: platform)
                        let matched = evaluator.evaluate()
                        frame.active = frame.parentActive && matched
                        frame.taken = matched
                    }
                    stack.append(frame)
                }
            } else if trimmed.matchesDirective("#else") {
                if var frame = stack.popLast() {
                    frame.active = frame.parentActive && !frame.taken
                    frame.taken = true
                    stack.append(frame)
                }
            } else if trimmed.matchesDirective("#endif") {
                _ = stack.popLast()
            } else if stack.last?.active ?? true {
                output.append(String(line))
            }
        }
        return output.joined(separator: "\n")
    }
}

private struct ConditionEvaluator {
    private let chars: [Character]
    private let platform: ArchivesViewBalanceTests.Platform
    private var cursor = 0

    init(condition: String, platform: ArchivesViewBalanceTests.Platform) {
        self.chars = Array(condition)
        self.platform = platform
    }

    mutating func evaluate() -> Bool {
        parseOr()
    }

    private mutating func parseOr() -> Bool {
        var value = parseAnd()
        while consume("||") {
            let rhs = parseAnd()
            value = value || rhs
        }
        return value
    }

    private mutating func parseAnd() -> Bool {
        var value = parseUnary()
        while consume("&&") {
            let rhs = parseUnary()
            value = value && rhs
        }
        return value
    }

    private mutating func parseUnary() -> Bool {
        if consume("!") {
            return !parseUnary()
        }
        return parsePrimary()
    }

    private mutating func parsePrimary() -> Bool {
        skipWhitespace()
        if consume("(") {
            let value = parseOr()
            _ = consume(")")
            return value
        }
        let start = cursor
        while cursor < chars.count && (chars[cursor].isLetter || chars[cursor].isNumber || chars[cursor] == "_") {
            cursor += 1
        }
        let name = String(chars[start..<cursor])
        skipWhitespace()
        var argument = ""
        if cursor < chars.count && chars[cursor] == "(" {
            cursor += 1
            let argStart = cursor
            var depth = 1
            while cursor < chars.count && depth > 0 {
                if chars[cursor] == "(" {
                    depth += 1
                } else if chars[cursor] == ")" {
                    depth -= 1
                    if depth == 0 {
                        break
                    }
                }
                cursor += 1
            }
            argument = String(chars[argStart..<cursor]).trimmingCharacters(in: .whitespaces)
            if cursor < chars.count && chars[cursor] == ")" {
                cursor += 1
            }
        }
        switch (name, argument) {
        case ("os", "iOS"): return platform == .iOS
        case ("os", "macOS"): return platform == .macOS
        case ("os", "visionOS"): return platform == .visionOS
        case ("canImport", "UIKit"): return platform != .macOS
        case ("canImport", "AppKit"): return platform == .macOS
        default: return true
        }
    }

    private mutating func consume(_ token: String) -> Bool {
        skipWhitespace()
        let end = cursor + token.count
        guard end <= chars.count, String(chars[cursor..<end]) == token else { return false }
        cursor = end
        return true
    }

    private mutating func skipWhitespace() {
        while cursor < chars.count && chars[cursor].isWhitespace {
            cursor += 1
        }
    }
}

private extension String {
    func dropDirective(_ keyword: String) -> String? {
        guard matchesDirective(keyword) else { return nil }
        return String(dropFirst(keyword.count)).trimmingCharacters(in: .whitespaces)
    }

    func matchesDirective(_ keyword: String) -> Bool {
        guard hasPrefix(keyword) else { return false }
        let rest = dropFirst(keyword.count)
        return rest.first.map({ $0.isWhitespace || $0 == "(" }) ?? true
    }
}
