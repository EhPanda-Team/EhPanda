import Foundation
import SwiftUI
import Testing
import UIKit

/// Where a line sits against its container's leading edge, in the reading direction of its locale.
///
/// A pin that checked `line.minX - container.minX` would be right in every shipped locale and wrong in the first
/// right-to-left one, where text starts at the right (D-32). Every pin measures through this type with the
/// `LayoutDirection` it hosted the view in, so a right-to-left pick needs no change to the pin.
enum LeadingEdge {
    /// The direction `locale` is written in, as `Locale.Language` reports it.
    static func direction(ofLocale identifier: String) -> LayoutDirection {
        Locale.Language(identifier: identifier).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    /// How far `line` starts inside `container` from the container's leading edge: from the left edge left to right,
    /// from the right edge right to left. Negative when the line starts outside.
    static func offset(of line: CGRect, in container: CGRect, direction: LayoutDirection) -> CGFloat {
        switch direction {
        case .leftToRight: line.minX - container.minX
        case .rightToLeft: container.maxX - line.maxX
        @unknown default: line.minX - container.minX
        }
    }

    /// How far `line` stops inside `container` from the container's trailing edge. Negative when it runs past it.
    static func trailingOffset(of line: CGRect, in container: CGRect, direction: LayoutDirection) -> CGFloat {
        switch direction {
        case .leftToRight: container.maxX - line.maxX
        case .rightToLeft: line.minX - container.minX
        @unknown default: container.maxX - line.maxX
        }
    }

    /// The gap from the trailing edge of `line` to the leading edge of `next`, the next item in reading order.
    static func clearance(of line: CGRect, before next: CGRect, direction: LayoutDirection) -> CGFloat {
        switch direction {
        case .leftToRight: next.minX - line.maxX
        case .rightToLeft: line.minX - next.maxX
        @unknown default: next.minX - line.maxX
        }
    }

    /// A horizontal run of text lines, read as a rectangle one point tall.
    static func rect(of span: ClosedRange<CGFloat>) -> CGRect {
        CGRect(x: span.lowerBound, y: 0, width: span.upperBound - span.lowerBound, height: 1)
    }
}

@MainActor
@Suite(.accessibilityRuntime)
struct LeadingEdgeTests {
    private static let container = CGRect(x: 10, y: 0, width: 400, height: 100)

    @Test
    func theOffsetIsMeasuredFromTheLeadingEdgeOfASyntheticLayout() {
        let line = CGRect(x: 30, y: 0, width: 100, height: 20)
        #expect(LeadingEdge.offset(of: line, in: Self.container, direction: .leftToRight) == 20)
        #expect(LeadingEdge.offset(of: line, in: Self.container, direction: .rightToLeft) == 280)
        #expect(LeadingEdge.trailingOffset(of: line, in: Self.container, direction: .leftToRight) == 280)
        #expect(LeadingEdge.trailingOffset(of: line, in: Self.container, direction: .rightToLeft) == 20)
        let next = CGRect(x: 150, y: 0, width: 40, height: 20)
        #expect(LeadingEdge.clearance(of: line, before: next, direction: .leftToRight) == 20)
        let mirrored = CGRect(x: -20, y: 0, width: 40, height: 20)
        #expect(LeadingEdge.clearance(of: line, before: mirrored, direction: .rightToLeft) == 10)
    }

    @Test(arguments: ["en", "ja", "ar", "he"])
    func theDirectionComesFromTheLocalesLanguage(identifier: String) {
        let expected: LayoutDirection = ["ar", "he"].contains(identifier) ? .rightToLeft : .leftToRight
        #expect(LeadingEdge.direction(ofLocale: identifier) == expected)
    }

    /// A hosted `HStack` laid out right to left puts its first child at the right, and the helper reads 0 for it.
    @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
    func aHostedHStackPutsItsFirstChildOnTheLeadingEdge(direction: LayoutDirection) throws {
        let size = CGSize(width: 400, height: 100)
        let content = HStack(spacing: 0) {
            Self.probe("first", width: 100)
            Self.probe("second", width: 50)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.layoutDirection, direction)
        let frames = try AccessibilityElements.read(of: content, size: size) { elements in
            var found = [String: CGRect]()
            for element in elements {
                if let identifier = AccessibilityElements.identifier(of: element), identifier.hasPrefix("probe_") {
                    found[identifier] = element.accessibilityFrame
                }
            }
            return found
        }
        let first = try #require(frames["probe_first"], "No element was found for the first child; \(frames).")
        let second = try #require(frames["probe_second"], "No element was found for the second child; \(frames).")
        let container = CGRect(origin: .zero, size: size)
        #expect(abs(LeadingEdge.offset(of: first, in: container, direction: direction)) <= 0.5)
        #expect(abs(LeadingEdge.offset(of: second, in: container, direction: direction) - 100) <= 0.5)
        if direction == .rightToLeft {
            #expect(first.maxX > second.maxX, "Right to left, the first child is at \(first), the second at \(second).")
        }
    }

    private static func probe(_ name: String, width: CGFloat) -> some View {
        Color.clear
            .frame(width: width, height: 20)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("probe_\(name)")
    }
}
