public import AppModels
import AppTools
public import Foundation
public import SwiftUI

extension TagSuggestion {
    public var displayKey: String {
        let namespace = tag.namespace.rawValue
        let leftSideString = leftSideString(of: keyRange, string: tag.key)
        let middleString = middleString(of: keyRange, string: tag.key)
        let rightSideString = rightSideString(of: keyRange, string: tag.key)
        return [namespace, ":", leftSideString, middleString, rightSideString].joined()
    }

    public var displayValue: String {
        tag.displayValue
    }

    /// Builds the `namespace:key` label with theme-accented match highlights and no `.link` attributes.
    public func attributedDisplayKey(highlightColor: Color = .accentColor) -> AttributedString {
        var result = AttributedString()
        result.append(highlightedSegment(tag.namespace.rawValue, highlighted: matchesNamespace, color: highlightColor))
        result.append(AttributedString(":"))
        let left = leftSideString(of: keyRange, string: tag.key)
        let middle = middleString(of: keyRange, string: tag.key)
        let right = rightSideString(of: keyRange, string: tag.key)
        if !left.isEmpty {
            result.append(AttributedString(left))
        }
        if !middle.isEmpty {
            result.append(highlightedSegment(middle, highlighted: true, color: highlightColor))
        }
        if !right.isEmpty {
            result.append(AttributedString(right))
        }
        return result
    }

    /// Builds the translated tag value label with theme-accented match highlights and no `.link` attributes.
    public func attributedDisplayValue(
        showsImages: Bool = true,
        highlightColor: Color = .accentColor
    ) -> AttributedString {
        let rawText = tag.displayValue
        let text = showsImages ? rawText : rawText.emojisRipped
        let range: Range<String.Index>?
        if let valueRange {
            range = text.range(of: String(tag.value[valueRange]), options: .caseInsensitive)
        } else {
            range = nil
        }
        let left = leftSideString(of: range, string: text)
        let middle = middleString(of: range, string: text)
        let right = rightSideString(of: range, string: text)
        var result = AttributedString()
        if !left.isEmpty {
            result.append(AttributedString(left))
        }
        if !middle.isEmpty {
            result.append(highlightedSegment(middle, highlighted: true, color: highlightColor))
        }
        if !right.isEmpty {
            result.append(AttributedString(right))
        }
        return result
    }

    private func highlightedSegment(_ text: String, highlighted: Bool, color: Color) -> AttributedString {
        var segment = AttributedString(text)
        if highlighted {
            segment.foregroundColor = color
        }
        return segment
    }

    private func leftSideString(of range: Range<String.Index>?, string: String) -> String {
        guard let range = range, string.endIndex >= range.lowerBound else { return string }
        return .init(string[string.startIndex..<range.lowerBound])
    }
    private func middleString(of range: Range<String.Index>?, string: String) -> String {
        guard let range = range,
              range.upperBound <= string.endIndex,
              range.lowerBound >= string.startIndex
        else { return .init() }
        return .init(string[range])
    }
    private func rightSideString(of range: Range<String.Index>?, string: String) -> String {
        guard let range = range, range.upperBound < string.endIndex else { return .init() }
        return .init(string[range.upperBound..<string.endIndex])
    }
}
