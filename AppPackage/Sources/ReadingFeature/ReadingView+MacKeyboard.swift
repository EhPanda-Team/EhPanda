import AppModels
import Foundation
import SwiftUI

enum MacVerticalScrollStep: Equatable, Sendable {
    case lineUp
    case lineDown
    case pageUp
    case pageDown
}

enum ReaderReadout {
    static func compact(pages: [Int], total: Int, locale: Locale = .current) -> String {
        let style = IntegerFormatStyle<Int>.number.grouping(.never).locale(locale)
        let formattedTotal = total.formatted(style)
        if pages.count >= 2, let first = pages.first, let last = pages.last {
            return "\(first.formatted(style))-\(last.formatted(style)) / \(formattedTotal)"
        }
        return "\((pages.first ?? 1).formatted(style)) / \(formattedTotal)"
    }
}

/// Shared hardware keyboard command mapping used by both macOS and visionOS readers.
enum MacReaderKeyCommand: Equatable, Sendable {
    case turnPage(Int)
    case scrollVertical(MacVerticalScrollStep)
    case dismiss
    case copyLiveText

    static func map(
        key: KeyEquivalent,
        modifiers: EventModifiers,
        readingDirection: ReadingDirection,
        hasFocusedLiveText: Bool
    ) -> MacReaderKeyCommand? {
        if key == .escape {
            return .dismiss
        }

        if key == KeyEquivalent("c"),
           modifiers.contains(.command),
           !modifiers.contains(.shift),
           !modifiers.contains(.option),
           !modifiers.contains(.control),
           hasFocusedLiveText {
            return .copyLiveText
        }

        let disallowsNonShiftModifiers = !modifiers.contains(.command)
            && !modifiers.contains(.option)
            && !modifiers.contains(.control)
        guard disallowsNonShiftModifiers else {
            return nil
        }

        if key == .space {
            let isReverse = modifiers.contains(.shift)
            if readingDirection == .vertical {
                return .scrollVertical(isReverse ? .pageUp : .pageDown)
            }
            return .turnPage(isReverse ? -1 : 1)
        }

        guard !modifiers.contains(.shift) else {
            return nil
        }

        if readingDirection == .vertical {
            switch key {
            case .upArrow:
                return .scrollVertical(.lineUp)
            case .downArrow:
                return .scrollVertical(.lineDown)
            case .pageUp:
                return .scrollVertical(.pageUp)
            case .pageDown:
                return .scrollVertical(.pageDown)
            default:
                return nil
            }
        }

        let isRTL = readingDirection == .rightToLeft
        switch key {
        case .leftArrow:
            return .turnPage(isRTL ? 1 : -1)
        case .rightArrow:
            return .turnPage(isRTL ? -1 : 1)
        default:
            return nil
        }
    }
}

typealias VisionReaderKeyCommand = MacReaderKeyCommand
