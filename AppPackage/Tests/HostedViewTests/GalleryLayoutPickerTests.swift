import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Resources
import Sharing
import SwiftUI
import Testing
import UIKit

/// The bar's one menu for the layout and a page's second choice: its spoken name and value say both.
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryLayoutPickerTests {
    private static let size = CGSize(width: 402, height: 700)

    private static func joined(_ parts: [LocalizedStringResource]) -> String {
        parts.map({ String(localized: $0) }).formatted(.list(type: .and, width: .narrow))
    }

    private func withIsolatedStorage<Result>(_ body: () throws -> Result) throws -> Result {
        try withIsolatedAppStorage(named: "GalleryLayoutPickerTests") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                try body()
            }
        }
    }

    private func button(showing picker: some View) throws -> (label: String?, value: String?) {
        let host = NavigationStack {
            Color.clear
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        picker
                    }
                }
        }
        return try HostedView.withRoot(of: host, size: Self.size) { root in
            let window = try #require(root.window)
            let identifier = AccessibilityIdentifiers.galleryLayout(scope: "favorites")
            let element = try #require(
                AccessibilityElements.elements(under: window)
                    .first(where: { AccessibilityElements.identifier(of: $0) == identifier })
            )
            return (element.accessibilityLabel, element.accessibilityValue)
        }
    }

    @Test
    func theButtonSaysTheLayoutAndTheSecondChoice() throws {
        try withIsolatedStorage {
            let chosen = try button(showing: GalleryLayoutPicker(
                scope: .favorites,
                additionalTitle: .RLocalizable.favorites,
                additionalValue: .RLocalizable.read
            ) {
                EmptyView()
            })
            #expect(chosen.label == Self.joined([.RLocalizable.layout, .RLocalizable.favorites]))
            #expect(chosen.value == Self.joined([.RLocalizable.list, .RLocalizable.read]))

            // Nothing is chosen there yet: the value says the layout alone.
            let unchosen = try button(showing: GalleryLayoutPicker(
                scope: .favorites,
                additionalTitle: .RLocalizable.favorites,
                additionalValue: nil
            ) {
                EmptyView()
            })
            #expect(unchosen.value == Self.joined([.RLocalizable.list]))
        }
    }

    @Test
    func visionOSGuardsLayoutPickerRowModeAndMultiSelect() throws {
        let pickerVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift",
            platform: .visionOS
        )
        let pickerIOS = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryListComponents/GalleryLayoutPicker.swift",
            platform: .iOS
        )
        #expect(pickerVision.contains("EmptyView()"))
        #expect(!pickerVision.contains("Menu {"))
        #expect(pickerIOS.contains("Menu {"))

        let listVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryListComponents/GalleryList.swift",
            platform: .visionOS
        )
        #expect(listVision.contains("private var effectiveDisplayMode: GalleryListDisplayMode {\n        .grid\n    }"))
        #expect(listVision.contains("private var effectiveSelection: GalleryListSelection? {\n        nil\n    }"))
        #expect(listVision.contains("GalleryGridLayout.rowSpacing"))

        let downloadsVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/DownloadsFeature/DownloadsView.swift",
            platform: .visionOS
        )
        #expect(
            downloadsVision.contains("private var effectiveDisplayMode: GalleryListDisplayMode {\n        .grid\n    }")
        )
        #expect(!downloadsVision.contains("GalleryLayoutPicker("))
        #expect(!downloadsVision.contains("SelectGalleriesMenuSection("))
        #expect(downloadsVision.contains("GalleryGridLayout.rowSpacing"))

        let searchVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchView.swift",
            platform: .visionOS
        )
        #expect(searchVision.contains("private var displayMode: GalleryListDisplayMode {\n        .grid\n    }"))
        #expect(!searchVision.contains("GalleryLayoutPicker("))

        let filtersVision = try Self.preprocessedSource(
            path: "AppPackage/Sources/FiltersFeature/FiltersView.swift",
            platform: .visionOS
        )
        #expect(filtersVision.contains("idealWidth: 720"))
        #expect(filtersVision.contains("idealHeight: 640"))
    }
}

private extension GalleryLayoutPickerTests {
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
    private let platform: GalleryLayoutPickerTests.Platform
    private var cursor = 0

    init(condition: String, platform: GalleryLayoutPickerTests.Platform) {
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
