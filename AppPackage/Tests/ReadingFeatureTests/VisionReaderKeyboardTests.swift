import AppModels
import Foundation
@testable import ReadingFeature
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct VisionReaderKeyboardTests {
    struct KeyCase: Sendable {
        let character: Character
        let modifierRawValue: Int
        let direction: ReadingDirection
        let expected: MacReaderKeyCommand?

        init(
            key: KeyEquivalent,
            modifiers: EventModifiers = [],
            direction: ReadingDirection,
            expected: MacReaderKeyCommand?
        ) {
            self.character = key.character
            self.modifierRawValue = modifiers.rawValue
            self.direction = direction
            self.expected = expected
        }
    }

    static let horizontalPagingCases: [KeyCase] = [
        KeyCase(key: .leftArrow, direction: .leftToRight, expected: .turnPage(-1)),
        KeyCase(key: .rightArrow, direction: .leftToRight, expected: .turnPage(1)),
        KeyCase(key: .space, direction: .leftToRight, expected: .turnPage(1)),
        KeyCase(key: .space, modifiers: .shift, direction: .leftToRight, expected: .turnPage(-1)),
        KeyCase(key: .leftArrow, direction: .rightToLeft, expected: .turnPage(1)),
        KeyCase(key: .rightArrow, direction: .rightToLeft, expected: .turnPage(-1)),
        KeyCase(key: .space, direction: .rightToLeft, expected: .turnPage(1)),
        KeyCase(key: .space, modifiers: .shift, direction: .rightToLeft, expected: .turnPage(-1))
    ]

    static let verticalScrollCases: [KeyCase] = [
        KeyCase(key: .upArrow, direction: .vertical, expected: .scrollVertical(.lineUp)),
        KeyCase(key: .downArrow, direction: .vertical, expected: .scrollVertical(.lineDown)),
        KeyCase(key: .pageUp, direction: .vertical, expected: .scrollVertical(.pageUp)),
        KeyCase(key: .pageDown, direction: .vertical, expected: .scrollVertical(.pageDown)),
        KeyCase(key: .space, direction: .vertical, expected: .scrollVertical(.pageDown)),
        KeyCase(key: .space, modifiers: .shift, direction: .vertical, expected: .scrollVertical(.pageUp)),
        KeyCase(key: .leftArrow, direction: .vertical, expected: nil),
        KeyCase(key: .rightArrow, direction: .vertical, expected: nil)
    ]

    @Test(arguments: horizontalPagingCases)
    func horizontalPagingCommandsMapWithRTLAwareness(testCase: KeyCase) {
        let result = VisionReaderKeyCommand.map(
            key: KeyEquivalent(testCase.character),
            modifiers: EventModifiers(rawValue: testCase.modifierRawValue),
            readingDirection: testCase.direction,
            hasFocusedLiveText: false
        )
        #expect(result == testCase.expected)
    }

    @Test(arguments: verticalScrollCases)
    func verticalScrollCommandsMapArrowsPageKeysAndSpace(testCase: KeyCase) {
        let result = VisionReaderKeyCommand.map(
            key: KeyEquivalent(testCase.character),
            modifiers: EventModifiers(rawValue: testCase.modifierRawValue),
            readingDirection: testCase.direction,
            hasFocusedLiveText: false
        )
        #expect(result == testCase.expected)
    }

    @Test(arguments: ReadingDirection.allCases)
    func escapeDismissesAndCommandCIsIgnoredWithoutLiveText(direction: ReadingDirection) {
        #expect(
            VisionReaderKeyCommand.map(
                key: .escape,
                modifiers: [],
                readingDirection: direction,
                hasFocusedLiveText: false
            ) == .dismiss
        )
        #expect(
            VisionReaderKeyCommand.map(
                key: KeyEquivalent("c"),
                modifiers: .command,
                readingDirection: direction,
                hasFocusedLiveText: false
            ) == nil
        )
    }

    @Test(arguments: [
        EventModifiers.command.rawValue,
        EventModifiers.option.rawValue,
        EventModifiers.control.rawValue
    ])
    func nonShiftModifiersAreRejectedForNavigationKeys(modifierRawValue: Int) {
        let modifiers = EventModifiers(rawValue: modifierRawValue)
        let keys: [KeyEquivalent] = [.leftArrow, .rightArrow, .upArrow, .downArrow, .pageUp, .pageDown, .space]
        for direction in ReadingDirection.allCases {
            for key in keys {
                #expect(
                    VisionReaderKeyCommand.map(
                        key: key,
                        modifiers: modifiers,
                        readingDirection: direction,
                        hasFocusedLiveText: false
                    ) == nil
                )
            }
        }
    }

    @Test
    func readerReadoutFormatsSingleAndDualPages() {
        #expect(ReaderReadout.compact(pages: [6, 7], total: 80) == "6-7 / 80")
        #expect(ReaderReadout.compact(pages: [6], total: 80) == "6 / 80")
        #expect(ReaderReadout.compact(pages: [], total: 80) == "1 / 80")
    }

    @Test
    func visionReaderBodyUsesOrnamentAndOmitsSwipeCloseLiveTextAndControlPanel() throws {
        let readingViewVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/ReadingView.swift",
            platform: .visionOS
        )
        #expect(readingViewVision.contains("visionReaderBody"))
        #expect(readingViewVision.contains(".ornament("))
        #expect(readingViewVision.contains("VisionReaderOrnament("))
        #expect(readingViewVision.contains("showsDoneButton: true"))
        #expect(!readingViewVision.contains("closeSwipeGesture"))
        #expect(!readingViewVision.contains("SwipeCloseBubbleView"))
        #expect(!readingViewVision.contains("ControlPanel("))
        #expect(!readingViewVision.contains("liveTextHandler"))
        #expect(!readingViewVision.contains(".liveTextTranslations("))

        let gesturesVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift",
            platform: .visionOS
        )
        #expect(!gesturesVision.contains("closeSwipeController"))

        let readingViewIOS = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/ReadingView.swift",
            platform: .iOS
        )
        #expect(readingViewIOS.contains("iosReaderBody"))
        #expect(readingViewIOS.contains("ControlPanel("))
        #expect(readingViewIOS.contains("closeSwipeGesture"))

        let readingViewMac = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/ReadingView.swift",
            platform: .macOS
        )
        #expect(readingViewMac.contains("macReaderBody"))
    }

    @Test
    func readingToolbarAndOrnamentMatchVisionOSContract() throws {
        let toolbarVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift",
            platform: .visionOS
        )
        #expect(toolbarVision.contains(".close"))
        #expect(toolbarVision.contains(".xmark"))
        #expect(toolbarVision.contains("galleryTitle"))
        #expect(toolbarVision.contains(".dualPageMode"))
        #expect(toolbarVision.contains(".rectangleSplit2x1"))
        #expect(toolbarVision.contains(".readingSettings"))
        #expect(toolbarVision.contains(".gearshape"))
        #expect(!toolbarVision.contains(".translate"))
        #expect(!toolbarVision.contains("AutoPlayMenu"))
        #expect(!toolbarVision.contains("PlatformToolbarOverflowMenu"))
        #expect(!toolbarVision.contains("reloadAllImagesAction"))
        #expect(!toolbarVision.contains("retryAllFailedImagesAction"))

        let toolbarIOS = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift",
            platform: .iOS
        )
        #expect(toolbarIOS.contains(".translate"))
        #expect(toolbarIOS.contains("AutoPlayMenu"))

        let ornamentVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/ReadingFeature/Support/VisionReaderOrnament.swift",
            platform: .visionOS
        )
        #expect(ornamentVision.contains(".glassBackgroundEffect("))
        #expect(ornamentVision.contains("VisionSliderPreviewTray"))
        #expect(ornamentVision.contains("SliderHoverShape()"))
        #expect(ornamentVision.contains("usesOpaqueSurface"))
    }
}

private extension VisionReaderKeyboardTests {
    enum Platform: String {
        case iOS, macOS, visionOS
    }

    static func preprocessedSource(path: String, platform: Platform) throws -> String {
        let root = try repositoryRoot()
        let raw = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        let stripped = stripComments(from: raw)
        return evaluateConditionals(in: stripped, platform: platform)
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

    static func stripComments(from source: String) -> String {
        var result = ""
        result.reserveCapacity(source.count)
        let chars = Array(source)
        var index = 0
        var inString = false
        var blockDepth = 0

        while index < chars.count {
            let current = chars[index]
            let next = index + 1 < chars.count ? chars[index + 1] : nil

            if blockDepth > 0 {
                if current == "/" && next == "*" {
                    blockDepth += 1
                    index += 2
                } else if current == "*" && next == "/" {
                    blockDepth -= 1
                    index += 2
                } else {
                    if current == "\n" {
                        result.append("\n")
                    }
                    index += 1
                }
                continue
            }

            if inString {
                result.append(current)
                if current == "\\" && next != nil {
                    if let escaped = next {
                        result.append(escaped)
                    }
                    index += 2
                    continue
                }
                if current == "\"" {
                    inString = false
                }
                index += 1
                continue
            }

            if current == "/" && next == "/" {
                while index < chars.count && chars[index] != "\n" {
                    index += 1
                }
                continue
            }
            if current == "/" && next == "*" {
                blockDepth = 1
                index += 2
                continue
            }
            if current == "\"" {
                inString = true
            }
            result.append(current)
            index += 1
        }
        return result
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
    private let platform: VisionReaderKeyboardTests.Platform
    private var cursor = 0

    init(condition: String, platform: VisionReaderKeyboardTests.Platform) {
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
