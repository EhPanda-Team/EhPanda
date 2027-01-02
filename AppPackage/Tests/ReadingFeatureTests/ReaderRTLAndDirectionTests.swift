import AppModels
import CoreGraphics
import Foundation
@testable import ReadingFeature
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ReaderRTLAndDirectionTests {
    // MARK: - R1: Physical Slider & Preview Order

    @Test
    func sliderThumbContainsMatchesPhysicalLeftToRightTrackGeometry() {
        let range: ClosedRange<Float> = 1...20
        let width: CGFloat = 240
        // radius = 18.5, travel = 240 - 37 = 203 -> endpoints at 18.5 and 221.5, midpoint at 120.
        let leftEnd: CGFloat = 18.5
        let midpoint: CGFloat = 120
        let rightEnd: CGFloat = 221.5

        // LTR reading (`isReversed == false`): page 1 is on physical left, page 20 on physical right.
        #expect(SliderThumb.contains(leftEnd, value: 1, range: range, trackWidth: width, isReversed: false))
        #expect(!SliderThumb.contains(rightEnd, value: 1, range: range, trackWidth: width, isReversed: false))
        #expect(SliderThumb.contains(midpoint, value: 10.5, range: range, trackWidth: width, isReversed: false))
        #expect(!SliderThumb.contains(leftEnd, value: 10.5, range: range, trackWidth: width, isReversed: false))
        #expect(SliderThumb.contains(rightEnd, value: 20, range: range, trackWidth: width, isReversed: false))
        #expect(!SliderThumb.contains(leftEnd, value: 20, range: range, trackWidth: width, isReversed: false))

        // RTL manga reading (`isReversed == true`): page 1 is on physical right, page 20 on physical left.
        #expect(SliderThumb.contains(rightEnd, value: 1, range: range, trackWidth: width, isReversed: true))
        #expect(!SliderThumb.contains(leftEnd, value: 1, range: range, trackWidth: width, isReversed: true))
        #expect(SliderThumb.contains(midpoint, value: 10.5, range: range, trackWidth: width, isReversed: true))
        #expect(!SliderThumb.contains(rightEnd, value: 10.5, range: range, trackWidth: width, isReversed: true))
        #expect(SliderThumb.contains(leftEnd, value: 20, range: range, trackWidth: width, isReversed: true))
        #expect(!SliderThumb.contains(rightEnd, value: 20, range: range, trackWidth: width, isReversed: true))
    }

    @Test
    func controlPanelPreviewPageOrderReversesWhenReadingDirectionIsRTL() {
        #expect(ControlPanel.previewPageOrder(current: 5, count: 5, isReversed: false) == [3, 4, 5, 6, 7])
        #expect(ControlPanel.previewPageOrder(current: 5, count: 5, isReversed: true) == [7, 6, 5, 4, 3])
        #expect(ControlPanel.previewPageOrder(current: 5, count: 0, isReversed: false).isEmpty)
    }

    // MARK: - R4: VoiceOver 3-Finger Swipe Invariance

    @Test(arguments: [ReadingDirection.leftToRight, .rightToLeft, .vertical])
    func voiceOverScrollStepMatchesPhysicalEdgeAcrossLTRAndRTLUI(direction: ReadingDirection) {
        let edges: [Edge] = [.leading, .trailing, .top, .bottom]
        for edge in edges {
            let ltrStep = ReaderPagesAccessibility.scrollStep(
                readingDirection: direction,
                edge: edge,
                layoutDirection: .leftToRight
            )
            // In RTL UI, SwiftUI's .leading/.trailing swap physical sides relative to LTR UI.
            let correspondingRTLEdge: Edge = switch edge {
            case .leading: .trailing
            case .trailing: .leading
            case .top: .top
            case .bottom: .bottom
            }
            let rtlStep = ReaderPagesAccessibility.scrollStep(
                readingDirection: direction,
                edge: correspondingRTLEdge,
                layoutDirection: .rightToLeft
            )
            #expect(
                ltrStep == rtlStep,
                "Physical swipe toward \(edge) for \(direction) flipped in RTL UI."
            )
        }
    }

    @Test
    func voiceOverScrollStepCoversAllSixReadingAndLayoutCombinations() {
        // LTR reading: physical right advances (+1), physical left retreats (-1).
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .leftToRight, edge: .trailing, layoutDirection: .leftToRight
        ) == 1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .leftToRight, edge: .leading, layoutDirection: .leftToRight
        ) == -1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .leftToRight, edge: .leading, layoutDirection: .rightToLeft
        ) == 1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .leftToRight, edge: .trailing, layoutDirection: .rightToLeft
        ) == -1)

        // RTL manga reading: physical left advances (+1), physical right retreats (-1).
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .rightToLeft, edge: .leading, layoutDirection: .leftToRight
        ) == 1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .rightToLeft, edge: .trailing, layoutDirection: .leftToRight
        ) == -1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .rightToLeft, edge: .trailing, layoutDirection: .rightToLeft
        ) == 1)
        #expect(ReaderPagesAccessibility.scrollStep(
            readingDirection: .rightToLeft, edge: .leading, layoutDirection: .rightToLeft
        ) == -1)

        // Vertical reading: bottom advances (+1), top retreats (-1) regardless of UI layoutDirection.
        for layoutDirection in [LayoutDirection.leftToRight, .rightToLeft] {
            #expect(ReaderPagesAccessibility.scrollStep(
                readingDirection: .vertical, edge: .bottom, layoutDirection: layoutDirection
            ) == 1)
            #expect(ReaderPagesAccessibility.scrollStep(
                readingDirection: .vertical, edge: .top, layoutDirection: layoutDirection
            ) == -1)
            #expect(ReaderPagesAccessibility.scrollStep(
                readingDirection: .vertical, edge: .leading, layoutDirection: layoutDirection
            ) == 0)
            #expect(ReaderPagesAccessibility.scrollStep(
                readingDirection: .vertical, edge: .trailing, layoutDirection: layoutDirection
            ) == 0)
        }
    }

    // MARK: - B2: Locale-Aware Reader Readout Without Grouping

    @Test(arguments: ["en_US", "ar_SA", "ur_PK", "he_IL"])
    func compactReadoutUsesLocaleNumeralsWithoutGroupingSeparators(localeIdentifier: String) {
        let locale = Locale(identifier: localeIdentifier)
        let style = IntegerFormatStyle<Int>.number.grouping(.never).locale(locale)

        let single = ReaderReadout.compact(pages: [1], total: 12, locale: locale)
        #expect(single == "\(1.formatted(style)) / \(12.formatted(style))")

        let spread = ReaderReadout.compact(pages: [2, 3], total: 12, locale: locale)
        #expect(spread == "\(2.formatted(style))-\(3.formatted(style)) / \(12.formatted(style))")

        let largeTotal = ReaderReadout.compact(pages: [1_200], total: 2_400, locale: locale)
        #expect(largeTotal == "\(1_200.formatted(style)) / \(2_400.formatted(style))")
        #expect(!largeTotal.contains(","))
        #expect(!largeTotal.contains("٬"))
    }

    // MARK: - LOCALE-09: Hardware Keyboard Parity

    @Test
    func hardwareKeyboardCommandsFollowReadingDirectionInvariantly() {
        #expect(MacReaderKeyCommand.map(
            key: .leftArrow, modifiers: [], readingDirection: .leftToRight, hasFocusedLiveText: false
        ) == .turnPage(-1))
        #expect(MacReaderKeyCommand.map(
            key: .rightArrow, modifiers: [], readingDirection: .leftToRight, hasFocusedLiveText: false
        ) == .turnPage(1))

        #expect(MacReaderKeyCommand.map(
            key: .leftArrow, modifiers: [], readingDirection: .rightToLeft, hasFocusedLiveText: false
        ) == .turnPage(1))
        #expect(MacReaderKeyCommand.map(
            key: .rightArrow, modifiers: [], readingDirection: .rightToLeft, hasFocusedLiveText: false
        ) == .turnPage(-1))

        for direction in [ReadingDirection.leftToRight, .rightToLeft] {
            #expect(MacReaderKeyCommand.map(
                key: .space, modifiers: [], readingDirection: direction, hasFocusedLiveText: false
            ) == .turnPage(1))
            #expect(MacReaderKeyCommand.map(
                key: .space, modifiers: .shift, readingDirection: direction, hasFocusedLiveText: false
            ) == .turnPage(-1))
            #expect(MacReaderKeyCommand.map(
                key: .escape, modifiers: [], readingDirection: direction, hasFocusedLiveText: false
            ) == .dismiss)
        }

        #expect(MacReaderKeyCommand.map(
            key: .space, modifiers: [], readingDirection: .vertical, hasFocusedLiveText: false
        ) == .scrollVertical(.pageDown))
        #expect(MacReaderKeyCommand.map(
            key: .space, modifiers: .shift, readingDirection: .vertical, hasFocusedLiveText: false
        ) == .scrollVertical(.pageUp))
        #expect(MacReaderKeyCommand.map(
            key: .escape, modifiers: [], readingDirection: .vertical, hasFocusedLiveText: false
        ) == .dismiss)
    }

    // MARK: - R1-R5 & B2 Source Pinning Invariants

    @Test
    func readerGeometryAndIndicatorsPinLeftToRightInSource() throws {
        let readingDir = try readingFeatureSourceDirectory()

        let controlPanel = try String(
            contentsOf: readingDir.appending(path: "Support/ControlPanel.swift"),
            encoding: .utf8
        )
        let controlPanelLTRPins = controlPanel.components(separatedBy: ".environment(\\.layoutDirection, .leftToRight)")
        #expect(controlPanelLTRPins.count >= 4)

        let visionOrnament = try String(
            contentsOf: readingDir.appending(path: "Support/VisionReaderOrnament.swift"),
            encoding: .utf8
        )
        #expect(visionOrnament.contains("VisionSliderPreviewTray"))
        #expect(visionOrnament.contains(".environment(\\.layoutDirection, .leftToRight)"))

        let macStrip = try String(
            contentsOf: readingDir.appending(path: "Support/MacReaderThumbnailStrip.swift"),
            encoding: .utf8
        )
        let macTileRange = try #require(macStrip.range(of: "private struct MacReaderThumbnailTile"))
        let macTileSection = String(macStrip[macTileRange.lowerBound...])
        #expect(macTileSection.contains("ForEach(item.visualPages"))
        #expect(macTileSection.contains(".environment(\\.layoutDirection, .leftToRight)"))

        let liveText = try String(
            contentsOf: readingDir.appending(path: "Support/LiveTextView.swift"),
            encoding: .utf8
        )
        let ltrPinRange = try #require(liveText.range(of: ".environment(\\.layoutDirection, .leftToRight)"))
        let translationRange = try #require(liveText.range(of: ".translationPresentation("))
        let uiRestoreRange = try #require(liveText.range(of: ".environment(\\.layoutDirection, uiLayoutDirection)"))
        #expect(ltrPinRange.lowerBound < translationRange.lowerBound)
        #expect(translationRange.upperBound < uiRestoreRange.lowerBound)

        let toolbar = try String(
            contentsOf: readingDir.appending(path: "Support/ReadingToolbar.swift"),
            encoding: .utf8
        )
        let toolbarLTRPins = toolbar.components(separatedBy: ".environment(\\.layoutDirection, .leftToRight)")
        #expect(toolbarLTRPins.count >= 3)

        let macChrome = try String(
            contentsOf: readingDir.appending(path: "Support/MacReaderChrome.swift"),
            encoding: .utf8
        )
        #expect(macChrome.contains(".environment(\\.layoutDirection, .leftToRight)"))
        #expect(macChrome.contains("AccessibilityIdentifiers.readingPageIndicator"))
    }

    private func readingFeatureSourceDirectory(filePath: String = #filePath) throws -> URL {
        let packageRoot = URL(filePath: filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return packageRoot.appending(path: "Sources/ReadingFeature")
    }
}
