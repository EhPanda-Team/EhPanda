import ComposableArchitecture
import Foundation
import ReadingSettingFeature
import Testing
import TestingSupport
import VolumeButtonClient

@Suite(.isolatedAppStorage)
struct VisionSettingsExclusionsTests {
    @Test
    func appearanceSettingHidesThemeAppIconAndPrivacyMaskOnVisionOS() throws {
        let path = "AppPackage/Sources/SettingFeature/AppearanceSetting/AppearanceSettingView.swift"
        let visionSource = try Self.appearanceMainBody(path: path, platform: .visionOS)
        let macSource = try Self.appearanceMainBody(path: path, platform: .macOS)
        let iosSource = try Self.appearanceMainBody(path: path, platform: .iOS)

        #expect(!visionSource.contains("themePicker"))
        #expect(!visionSource.contains(".appIcon"))
        #expect(!visionSource.contains("pushAppIcon"))
        #expect(!visionSource.contains(".privacyMask"))
        #expect(!visionSource.contains(".privacyMaskFooter"))
        #expect(visionSource.contains(".list"))
        #expect(visionSource.contains(".gallery"))

        #expect(macSource.contains("themePicker"))
        #expect(!macSource.contains(".appIcon"))
        #expect(!macSource.contains(".privacyMask"))

        #expect(iosSource.contains("themePicker"))
        #expect(iosSource.contains(".appIcon"))
        #expect(iosSource.contains(".privacyMask"))
        #expect(iosSource.contains(".privacyMaskFooter"))
    }

    @Test
    func downloadSettingHidesCellularAndShowsForegroundFooterOnVisionOS() throws {
        let path = "AppPackage/Sources/SettingFeature/Components/DownloadSettingView.swift"
        let visionSource = try Self.preprocessedSource(path: path, platform: .visionOS)
        let iosSource = try Self.preprocessedSource(path: path, platform: .iOS)
        let macSource = try Self.preprocessedSource(path: path, platform: .macOS)

        #expect(!visionSource.contains(".allowCellularDownloads"))
        #expect(!visionSource.contains(".network"))
        #expect(!visionSource.contains(".networkDescription"))
        #expect(!visionSource.contains(".showDownloadsFolderInFinder"))
        #expect(visionSource.contains(".downloadsForegroundOnlyFooter"))
        #expect(visionSource.contains(".simultaneousDownloads"))
        #expect(visionSource.contains(".autoRetryFailedPages"))

        #expect(iosSource.contains(".allowCellularDownloads"))
        #expect(iosSource.contains(".networkDescription"))
        #expect(!iosSource.contains(".downloadsForegroundOnlyFooter"))

        #expect(macSource.contains(".showDownloadsFolderInFinder"))
        #expect(!macSource.contains(".allowCellularDownloads"))
        #expect(!macSource.contains(".downloadsForegroundOnlyFooter"))
    }

    @Test
    func readingSettingHidesAutomaticLayoutAndUsesWindowWidthFooterOnVisionOS() throws {
        let path = "AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift"
        let visionSource = try Self.preprocessedSource(path: path, platform: .visionOS)
        let iosSource = try Self.preprocessedSource(path: path, platform: .iOS)

        #expect(!visionSource.contains(".automaticLayout"))
        #expect(!visionSource.contains(".matchScreenOrientation"))
        #expect(!visionSource.contains(".landscapeDirection"))
        #expect(!visionSource.contains(".portraitDirection"))
        #expect(visionSource.contains(".landscapePageWidthDescriptionMacos"))
        #expect(!visionSource.contains(".landscapePageWidthDescription)"))
        #expect(visionSource.contains("showsDoneButton"))
        #expect(visionSource.contains("showsVolumeButtonPaging"))

        #expect(iosSource.contains(".automaticLayout"))
        #expect(iosSource.contains(".matchScreenOrientation"))
        #expect(iosSource.contains(".landscapePageWidthDescription"))

        let storage = InMemoryStorage()
        let state = withDependencies {
            $0.defaultInMemoryStorage = storage
            $0.volumeButtonClient = .noop
        } operation: {
            ReadingSettingReducer.State()
        }
        #expect(!state.showsVolumeButtonPaging)
    }

    @Test
    func laboratoryOptionRowEnablesVisionStylingAtCompileTimeOnVisionOS() throws {
        let path = "AppPackage/Sources/SettingFeature/Components/LaboratorySettingView.swift"
        let visionSource = try Self.preprocessedSource(path: path, platform: .visionOS)
        let iosSource = try Self.preprocessedSource(path: path, platform: .iOS)

        #expect(!visionSource.contains("isiOSAppOnVision"))
        #expect(visionSource.contains("private static let isVision: Bool = {"))
        #expect(iosSource.contains("isiOSAppOnVision"))
    }

    @Test
    func aboutGeneralAndLogsMatchVisionOSSpecs() throws {
        let aboutPath = "AppPackage/Sources/SettingFeature/Components/AboutView.swift"
        let aboutVision = try Self.preprocessedSource(path: aboutPath, platform: .visionOS)
        #expect(aboutVision.contains("visionVersionHeader"))
        #expect(aboutVision.contains(".Constant.copyright"))
        #expect(aboutVision.contains("Text(version)"))
        #expect(aboutVision.contains(".navigationTitle(.ehPanda)"))
        #expect(aboutVision.contains(".withExternalLinkArrow()"))
        #expect(!aboutVision.contains("AltStore"))
        #expect(!aboutVision.contains(".largeSubtitle"))

        let generalPath = "AppPackage/Sources/SettingFeature/GeneralSetting/GeneralSettingView.swift"
        let generalVision = try Self.preprocessedSource(path: generalPath, platform: .visionOS)
        #expect(generalVision.contains(".withExternalLinkArrow()"))
        #expect(!generalVision.contains("checkForUpdates"))

        let logsPath = "AppPackage/Sources/SettingFeature/AppActivityLogs/AppActivityLogsView.swift"
        let logsVision = try Self.preprocessedSource(path: logsPath, platform: .visionOS)
        #expect(logsVision.contains(".appActivityLogsViewRuns"))
        #expect(logsVision.contains(".appActivityLogsViewOpenInFiles"))
        #expect(!logsVision.contains(".searchable("))
    }

    @Test
    func liveTextHapticsAndVolumeButtonClientsStayDisabledOnVisionOS() throws {
        let liveTextPath = "AppPackage/Sources/LiveTextTranslation/LiveTextTranslationClient.swift"
        let liveTextVision = try Self.preprocessedSource(path: liveTextPath, platform: .visionOS)
        #expect(!liveTextVision.contains("import Translation"))
        #expect(liveTextVision.contains(".unsupported"))

        let hapticsPath = "AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift"
        let hapticsVision = try Self.preprocessedSource(path: hapticsPath, platform: .visionOS)
        #expect(!hapticsVision.contains("import UIKit"))
        #expect(hapticsVision.contains("public static let live: Self = .noop"))

        let volumePath = "AppPackage/Sources/VolumeButtonClient/Platform/VolumeButtonClient+Live.swift"
        let volumeVision = try Self.preprocessedSource(path: volumePath, platform: .visionOS)
        #expect(!volumeVision.contains("import UIKit"))
        #expect(volumeVision.contains("public static let live: Self = .noop"))
    }
}

// MARK: Source Preprocessing
private extension VisionSettingsExclusionsTests {
    enum Platform: String {
        case iOS, macOS, visionOS
    }

    static func appearanceMainBody(path: String, platform: Platform) throws -> String {
        let source = try preprocessedSource(path: path, platform: platform)
        let marker = "struct AppIconView"
        let range = try #require(source.range(of: marker), "Missing \(marker) boundary in \(path).")
        return String(source[..<range.lowerBound])
    }

    static func preprocessedSource(path: String, platform: Platform) throws -> String {
        let root = try repositoryRoot()
        let url = root.appending(path: path)
        let raw = try String(contentsOf: url, encoding: .utf8)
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
    private let platform: VisionSettingsExclusionsTests.Platform
    private var cursor = 0

    init(condition: String, platform: VisionSettingsExclusionsTests.Platform) {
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
                        argument = String(chars[argStart..<cursor]).trimmingCharacters(in: .whitespaces)
                        cursor += 1
                        break
                    }
                }
                cursor += 1
            }
        }
        switch name {
        case "false":
            return false
        case "os":
            return argument == platform.rawValue
        case "canImport":
            switch argument {
            case "AppKit":
                return platform == .macOS
            case "UIKit":
                return platform != .macOS
            default:
                return true
            }
        default:
            return true
        }
    }

    private mutating func skipWhitespace() {
        while cursor < chars.count && chars[cursor].isWhitespace {
            cursor += 1
        }
    }

    private mutating func consume(_ token: String) -> Bool {
        skipWhitespace()
        let tokenChars = Array(token)
        guard cursor + tokenChars.count <= chars.count else { return false }
        for offset in 0..<tokenChars.count where chars[cursor + offset] != tokenChars[offset] {
            return false
        }
        cursor += tokenChars.count
        return true
    }
}

private extension String {
    func dropDirective(_ keyword: String) -> String? {
        guard hasPrefix(keyword) else { return nil }
        let rest = dropFirst(keyword.count)
        guard rest.first?.isWhitespace == true else { return nil }
        return String(rest).trimmingCharacters(in: .whitespaces)
    }

    func matchesDirective(_ keyword: String) -> Bool {
        guard hasPrefix(keyword) else { return false }
        let rest = dropFirst(keyword.count)
        return rest.isEmpty || rest.first?.isWhitespace == true
    }
}
