public import Foundation

/// The locales a pin runs in, computed at run time from the catalogs (never from a committed file, so there is
/// nothing to go stale). For each key and Dynamic Type size three locales are picked:
///
/// - `widest`: the locale whose text is widest on one line;
/// - `tallest`: the locale whose line is tallest at the key's style, which selects a tall script by measurement and
///   needs no script table;
/// - `rtl`: the widest of the shipped locales written right to left, or `nil` when none is (none is today).
///
/// Picks are a total order: a tie in width or height goes to the earlier locale in shipped order (the source
/// language, then alphabetical). Every measurement is already rounded to 0.01 pt, so a pick never flips on a
/// sub-hundredth difference.
public enum CatalogText {
    public enum Failure: Error, Equatable, Sendable {
        /// A key the measurement table does not hold (not in the catalogs, or spoken).
        case unknownKey(String)
    }

    /// The three picks for one key at one size.
    public struct Picks: Equatable, Sendable {
        public let widest: String
        public let tallest: String
        public let rtl: String?

        /// The picks in the order a pin takes them: widest, tallest, then the right-to-left pick when there is one.
        var ordered: [String] {
            [widest, tallest] + (rtl.map({ [$0] }) ?? [])
        }
    }

    /// The most locales a pin runs in: `en` and up to three picks.
    public static let pinLocaleLimit = 4

    /// The picks for `key` at `size`.
    public static func picks(for key: String, size: CatalogTextMeasure.Size = .large) throws -> Picks {
        try Ranking.current().picks(for: key, size: size)
    }

    /// The locales a pin of `keys` runs in: `en`, then the picks deduplicated in the order Large widest, Large
    /// tallest, Large right-to-left, AX5 widest, AX5 tallest, AX5 right-to-left, key by key. The ranking is not
    /// size-insensitive (see the 19-34 SUMMARY), so both sizes are covered. At most `pinLocaleLimit` locales: when
    /// the picks are more than that, the locales picked by the most keys stay, ties in the order above, and the test
    /// of each pin key fails rather than let a pick drop silently.
    public static func pinLocales(for keys: [String]) throws -> [String] {
        try Ranking.current().pinLocales(for: keys)
    }

    /// Every key's picks at Large and AX5, and how many keys picked each locale.
    public static func summary() throws -> Summary {
        try Ranking.current().summary()
    }

    // MARK: Ranking

    /// The ranking over a measurement table. The table is injectable (a test builds one with a synthetic
    /// right-to-left locale); `current()` measures the repository's catalogs once per process.
    struct Ranking: Sendable {
        let table: CatalogTextMeasure.Table
        let rightToLeft: [String]

        init(table: CatalogTextMeasure.Table) {
            self.table = table
            rightToLeft = table.locales.filter({
                Locale.Language(identifier: $0).characterDirection == .rightToLeft
            })
        }

        private static let measured = Result<Ranking, any Error>(catching: {
            Ranking(table: try .measure(strings: CatalogStrings.load(), roles: CatalogTextRoles.load()))
        })

        static func current() throws -> Ranking {
            try measured.get()
        }

        func picks(for key: String, size: CatalogTextMeasure.Size) throws -> Picks {
            guard table.keys.contains(key) else { throw Failure.unknownKey(key) }
            return Picks(
                widest: best(table.locales, key: key, size: size, by: \.width) ?? "",
                tallest: best(table.locales, key: key, size: size, by: \.height) ?? "",
                rtl: best(rightToLeft, key: key, size: size, by: \.width)
            )
        }

        /// The locale with the greatest measure; the earlier one in `locales` wins a tie.
        private func best(
            _ locales: [String],
            key: String,
            size: CatalogTextMeasure.Size,
            by measure: KeyPath<CatalogTextMeasure.Metrics, Double>
        ) -> String? {
            var leader: (locale: String, value: Double)?
            for locale in locales {
                guard let metrics = table.metrics(key: key, locale: locale, size: size) else { continue }
                let value = metrics[keyPath: measure]
                if let current = leader, current.value >= value { continue }
                leader = (locale, value)
            }
            return leader?.locale
        }

        func pinLocales(for keys: [String]) throws -> [String] {
            let source = table.locales.first
            var order: [String] = []
            var counts: [String: Int] = [:]
            for key in keys {
                var seen: Set<String> = []
                for size in CatalogTextMeasure.Size.allCases {
                    for locale in try picks(for: key, size: size).ordered where locale != source {
                        if !order.contains(locale) {
                            order.append(locale)
                        }
                        if seen.insert(locale).inserted {
                            counts[locale, default: 0] += 1
                        }
                    }
                }
            }
            let room = max(CatalogText.pinLocaleLimit - (source == nil ? 0 : 1), 0)
            let kept = Set(
                order
                    .enumerated()
                    .sorted(by: { lhs, rhs in
                        let left = counts[lhs.element] ?? 0
                        let right = counts[rhs.element] ?? 0
                        return left == right ? lhs.offset < rhs.offset : left > right
                    })
                    .prefix(room)
                    .map(\.element)
            )
            return (source.map({ [$0] }) ?? []) + order.filter({ kept.contains($0) })
        }

        func summary() throws -> Summary {
            var keys: [String: [String: Picks]] = [:]
            var counts: [String: [String: [String: Int]]] = [:]
            for size in CatalogTextMeasure.Size.allCases {
                var sizeCounts: [String: [String: Int]] = [
                    "widest": Dictionary(uniqueKeysWithValues: table.locales.map({ ($0, 0) })),
                    "tallest": Dictionary(uniqueKeysWithValues: table.locales.map({ ($0, 0) })),
                    "rtl": Dictionary(uniqueKeysWithValues: table.locales.map({ ($0, 0) }))
                ]
                for key in table.keys {
                    let picks = try picks(for: key, size: size)
                    keys[key, default: [:]][size.rawValue] = picks
                    sizeCounts["widest", default: [:]][picks.widest, default: 0] += 1
                    sizeCounts["tallest", default: [:]][picks.tallest, default: 0] += 1
                    if let rtl = picks.rtl {
                        sizeCounts["rtl", default: [:]][rtl, default: 0] += 1
                    }
                }
                counts[size.rawValue] = sizeCounts
            }
            return Summary(schema: 1, locales: table.locales, keys: keys, counts: counts)
        }
    }

    // MARK: Summary

    /// The picks export (`EHPANDA_CATALOG_PICKS_OUTPUT`): `schema`, the shipped `locales`, each key's picks at
    /// `large` and `accessibility5`, and per size and pick kind an integer count of keys per locale.
    public struct Summary: Encodable, Equatable, Sendable {
        public let schema: Int
        public let locales: [String]
        public let keys: [String: [String: Picks]]
        public let counts: [String: [String: [String: Int]]]

        /// Sorted keys, so two exports of the same picks are byte-identical.
        public func json() throws -> Data {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(self)
        }
    }
}

extension CatalogText.Picks: Encodable {
    private enum CodingKeys: String, CodingKey {
        case widest, tallest, rtl
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(widest, forKey: .widest)
        try container.encode(tallest, forKey: .tallest)
        // An explicit null, so a reader can tell "no right-to-left locale ships" from a missing member.
        try container.encode(rtl, forKey: .rtl)
    }
}
