public import Foundation
public import SwiftUI

// MARK: Encodable
extension Encodable {
    public func toData() -> Data? {
        do {
            return try JSONEncoder().encode(self)
        } catch {
            // Not logged: this is an optional convenience API whose established failure result
            // is nil, and every caller already handles that nil.
            return nil
        }
    }
}

// MARK: Data
extension Data {
    public func toObject<O: Decodable>() -> O? {
        do {
            return try JSONDecoder().decode(O.self, from: self)
        } catch {
            // Not logged: this is an optional convenience API whose established failure result
            // is nil — callers use it to probe whether bytes hold the requested shape.
            return nil
        }
    }
    public var utf8InvalidCharactersRipped: Data {
        // Repair bytes directly, retaining content after any embedded NUL in the response.
        var repaired = Data()
        repaired.reserveCapacity(count)
        _ = transcode(makeIterator(), from: UTF8.self, to: UTF8.self, stoppingOnError: false) { repaired.append($0) }
        return repaired
    }
}

// MARK: Float
extension Float {
    public var halfRounded: Float {
        let lowerbound = Int(self)
        let upperbound = lowerbound + 1
        let decimal: Float = self - Float(lowerbound)

        if decimal < 0.25 {
            return Float(lowerbound)
        } else if decimal >= 0.25 && decimal < 0.75 {
            return Float(lowerbound) + 0.5
        } else {
            return Float(upperbound)
        }
    }
}

// MARK: String
extension String {
    public var isInteger: Bool {
        Int(self) != nil
    }
    public var isValidGID: Bool {
        !isEmpty && isInteger
    }
    public var localizedKey: LocalizedStringKey {
        .init(self)
    }
    public var emojisRipped: String {
        unicodeScalars
            .filter({ !$0.properties.isEmojiPresentation })
            .reduce("") { $0 + .init($1) }
    }

    public var urlEncoded: String {
        addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed
        ) ?? ""
    }

    public var isValidURL: Bool {
        let detector: NSDataDetector
        do {
            detector = try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        } catch {
            // Not logged: detector construction is part of a validation probe whose failure
            // deliberately classifies the string as invalid, which is this property's negative answer.
            return false
        }
        guard let match = detector.firstMatch(
            in: self, options: [], range: NSRange(location: 0, length: utf16.count)
        ) else { return false }
        return match.range.length == utf16.count
    }

    public func caseInsensitiveContains(_ other: String) -> Bool {
        range(of: other, options: .caseInsensitive) != nil
    }
    public func caseInsensitiveEqualsTo(_ other: String) -> Bool {
        caseInsensitiveContains(other) && count == other.count
    }
}

// MARK: Color
extension Color {
    public init(hex: String) {
        let hex = hex.trimmingCharacters(
            in: CharacterSet.alphanumerics.inverted
        )
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let alpha, red, green, blue: UInt64
        switch hex.count {
        case 3:
            (alpha, red, green, blue) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (alpha, red, green, blue) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (alpha, red, green, blue) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (alpha, red, green, blue) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB, red: Double(red) / 255.0, green: Double(green) / 255.0,
            blue: Double(blue) / 255.0, opacity: Double(alpha) / 255.0
        )
    }
}

// MARK: Array
extension Array {
    public func removeDuplicates(by predicate: (Element, Element) -> Bool) -> Self {
        var result = [Element]()
        for value in self where !result.contains(where: { predicate($0, value) }) {
            result.append(value)
        }
        return result
    }
    public func removeDuplicates(by keyPath: KeyPath<Element, String>) -> Self {
        var seen = Set<String>()
        return filter { seen.insert($0[keyPath: keyPath]).inserted }
    }
    public func removeDuplicates() -> Self where Element: Equatable {
        removeDuplicates(by: ==)
    }
}

// MARK: Dictionary
extension Dictionary {
    public var tuples: [(Key, Value)] {
        map({ ($0.key, $0.value) })
    }
}

// MARK: TimeInterval
extension TimeInterval {
    public static let oneYear: Self = .init(60 * 60 * 24 * 365)
    public static let oneWeek: Self = .init(60 * 60 * 24 * 7)
}
