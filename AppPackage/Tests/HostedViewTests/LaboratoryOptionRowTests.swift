import Foundation
@testable import SettingFeature
import SwiftUI
import Testing
import UIKit

/// The Laboratory option is one native switch followed by two plain texts, and at accessibility sizes the switch
/// sits on the symbol tile's line with the title under it at the row's full width.
@MainActor
@Suite(.accessibilityRuntime)
struct LaboratoryOptionRowTests {
    /// What one reading of the hosted row keeps: its elements in reading order, as a label, its traits, its value
    /// and its frame in the row's own space.
    private struct Element {
        let label: String
        let traits: UIAccessibilityTraits
        let value: String?
        let frame: CGRect
    }

    private static let englishLocale = Locale(identifier: "en_US")
    private static let title = "Bypass SNI Filtering"
    /// The row's width on a 393 pt phone: the page's margins and the row's own leading and trailing insets are gone.
    private static let rowWidth: CGFloat = 313

    /// The row over a state of its own, so the test drives the real binding the page does.
    private struct Host: View {
        @State private var isOn: Bool

        init(isOn: Bool) {
            _isOn = State(initialValue: isOn)
        }

        var body: some View {
            LaboratoryOptionRow.bypassSNIFiltering(isOn: $isOn)
        }
    }

    /// The elements of the row and the frame its content area has, both in the hosted root's space.
    private struct Reading {
        let elements: [Element]
        let rowTop: CGFloat
    }

    private static func read(size: DynamicTypeSize, isOn: Bool = false) throws -> Reading {
        let content = Host(isOn: isOn)
            .frame(width: rowWidth)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .environment(\.dynamicTypeSize, size)
            .environment(\.locale, englishLocale)
        let window = CGSize(width: rowWidth + 40, height: 2000)
        return try AccessibilityElements.read(of: content, size: window) { elements, root in
            let space = try #require(root.window?.screen.coordinateSpace)
            let found = elements.compactMap { element -> Element? in
                guard let label = element.accessibilityLabel, !label.isEmpty else { return nil }
                return Element(
                    label: label, traits: element.accessibilityTraits, value: element.accessibilityValue,
                    frame: space.convert(element.accessibilityFrame, to: root)
                )
            }
            return Reading(elements: found, rowTop: root.safeAreaLayoutGuide.layoutFrame.minY)
        }
    }

    private static func switchElement(in elements: [Element]) throws -> Element {
        let switches = elements.filter({ $0.traits.contains(.toggleButton) })
        #expect(switches.count == 1, "The row has \(switches.count) switch elements, not one.")
        return try #require(switches.first)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility1, .accessibility5])
    func theRowHasOneSwitchNamedAfterTheTitleAndTwoTextsReadAfterIt(size: DynamicTypeSize) throws {
        let elements = try Self.read(size: size).elements
        let toggle = try Self.switchElement(in: elements)
        #expect(toggle.label == Self.title)
        #expect(toggle.value == "0")
        #expect(
            elements.filter({ $0.label == Self.title }).count == 1,
            "The title is read once: the switch carries it, a second text would repeat it."
        )
        let texts = elements.filter({ !$0.traits.contains(.toggleButton) })
        #expect(texts.count == 2, "The row has \(texts.count) text elements besides the switch, not two.")
        #expect(elements.first?.label == Self.title, "The switch is read first.")
    }

    @Test
    func anOnSwitchReadsOn() throws {
        let toggle = try Self.switchElement(in: Self.read(size: .large, isOn: true).elements)
        #expect(toggle.value == "1")
    }

    /// The first line is the 56 pt tile (the tile is capped at 56 pt) with the switch centred on it, the switch ends
    /// at the row's trailing edge, and the description starts 12 pt under a title of two lines at most.
    @Test
    func atTheLargestSizeTheSwitchIsOnTheTileLineAndTheTitleIsTwoLinesAtMost() throws {
        let reading = try Self.read(size: .accessibility5)
        let toggle = try Self.switchElement(in: reading.elements)
        let description = try #require(reading.elements.first(where: { !$0.traits.contains(.toggleButton) }))
        let firstLine = (toggle.frame.midY - reading.rowTop) * 2
        #expect(abs(firstLine - 56) < 1, "The tile line is \(firstLine) pt tall, not the 56 pt tile.")
        let headline = UIFont.preferredFont(
            forTextStyle: .headline,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        )
        let titleHeight = description.frame.minY - reading.rowTop - 56 - 12 - 12
        #expect(
            titleHeight > headline.lineHeight - 1 && titleHeight <= headline.lineHeight * 2 + 1,
            "The title is \(titleHeight) pt tall, not one or two lines of \(headline.lineHeight) pt."
        )
    }
}
