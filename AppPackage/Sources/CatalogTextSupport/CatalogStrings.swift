public import Foundation

/// The repository's string catalogs, read from the source tree (never from a compiled bundle), so a check sees every
/// key in every shipped locale exactly as the catalogs state it.
///
/// A key is named `<Module>/<Table>/<key>`, for example `HomeFeature/Localizable/home_metadata_category`; the app's
/// own `InfoPlist` catalog is `App/InfoPlist/<key>`.
public struct CatalogStrings: Sendable {
    public enum Failure: Error, Equatable, Sendable {
        /// A catalog file that cannot be read or decoded; the associated value is its `<Module>/<Table>` name.
        case unreadableCatalog(String)
        /// Two catalogs that name different source languages.
        case mixedSourceLanguages(String, String)
        /// No catalog was found under the repository root, so there is nothing to check.
        case noCatalogs
    }

    /// The source language followed by the other localizations in alphabetical order: the shipped locales.
    public let locales: [String]
    private let entries: [String: CatalogEntry]

    /// Every key, sorted.
    public var keys: [String] {
        entries.keys.sorted()
    }

    /// The repository root, derived from this file: `AppPackage/Sources/CatalogTextSupport/CatalogStrings.swift`.
    public static let repositoryRoot = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Reads every `AppPackage/Sources/*/Resources/*.xcstrings` and `App/InfoPlist.xcstrings` under `root`.
    public static func load(root: URL = repositoryRoot) throws -> CatalogStrings {
        var entries: [String: CatalogEntry] = [:]
        var sourceLanguage: String?
        var localizations: Set<String> = []
        for (prefix, file) in try catalogFiles(root: root) {
            let catalog: CatalogFile
            do {
                catalog = try JSONDecoder().decode(CatalogFile.self, from: Data(contentsOf: file))
            } catch {
                throw Failure.unreadableCatalog(prefix)
            }
            if let known = sourceLanguage, known != catalog.sourceLanguage {
                throw Failure.mixedSourceLanguages(known, catalog.sourceLanguage)
            }
            sourceLanguage = catalog.sourceLanguage
            for (key, entry) in catalog.strings {
                entries["\(prefix)/\(key)"] = entry
                localizations.formUnion((entry.localizations ?? [:]).keys)
            }
        }
        guard let sourceLanguage else { throw Failure.noCatalogs }
        localizations.remove(sourceLanguage)
        return CatalogStrings(locales: [sourceLanguage] + localizations.sorted(), entries: entries)
    }

    /// The key's plain `stringUnit` value in `locale`; `nil` for a key or locale it does not have, or a key whose
    /// value is a plural or substitution (those are resolved to variants separately).
    public func plainValue(of key: String, locale: String) -> String? {
        entries[key]?.localizations?[locale]?.stringUnit?.value
    }

    /// Every distinct text the key can render in `locale`, in a fixed order: each plural category of the outer value
    /// (or the one value), times each category of every substitution it names, with `%arg` and every format
    /// specifier replaced by the manifest's samples so that every run resolves identically. Empty for a key or locale
    /// the catalogs do not have.
    public func variants(of key: String, locale: String, samples: CatalogTextRoles.Samples) -> [String] {
        guard let localization = entries[key]?.localizations?[locale] else { return [] }
        let templates: [String]
        if let plural = localization.variations?.plural {
            templates = Self.categoryValues(plural)
        } else {
            templates = localization.stringUnit.map({ [$0.value] }) ?? []
        }
        var results: [String] = []
        for template in templates {
            for expanded in Self.expand(template, substitutions: localization.substitutions ?? [:]) {
                let text = Self.fill(expanded, samples: samples)
                if !results.contains(text) {
                    results.append(text)
                }
            }
        }
        return results
    }

    private static let categoryOrder = ["zero", "one", "two", "few", "many", "other"]
    // `Regex` is not `Sendable`, so each pattern is built where it is used rather than shared.
    private static var specifierPattern: Regex<Substring> {
        #/
        %%
        | %arg
        | %(?:\d+\$)?[-+\ \#0]*\d*(?:\.\d+)?(?:hh|h|ll|l|q|L|z|t|j)?[@dDiuUxXoOfFeEgGcCsSp]
        /#
    }

    /// The values of a plural variation in category order (`zero` to `other`), unknown categories last by name.
    private static func categoryValues(_ plural: [String: CatalogPluralVariant]) -> [String] {
        plural
            .sorted(by: { lhs, rhs in
                let left = categoryOrder.firstIndex(of: lhs.key) ?? categoryOrder.count
                let right = categoryOrder.firstIndex(of: rhs.key) ?? categoryOrder.count
                return left == right ? lhs.key < rhs.key : left < right
            })
            .compactMap({ $0.value.stringUnit?.value })
    }

    /// The template with every `%#@name@` replaced by each of the named substitution's category values in turn.
    private static func expand(_ template: String, substitutions: [String: CatalogSubstitution]) -> [String] {
        let substitutionPattern = /%#@(\w+)@/
        var results = [""]
        var cursor = template.startIndex
        for match in template.matches(of: substitutionPattern) {
            let literal = String(template[cursor..<match.range.lowerBound])
            let options = categoryValues(substitutions[String(match.output.1)]?.variations?.plural ?? [:])
            results = results.flatMap({ prefix in
                (options.isEmpty ? [String(template[match.range])] : options).map({ prefix + literal + $0 })
            })
            cursor = match.range.upperBound
        }
        let tail = String(template[cursor...])
        return results.map({ $0 + tail })
    }

    /// `%arg` and every numeric specifier become the sample number, `%@` and the string specifiers the sample string,
    /// and `%%` a percent sign.
    private static func fill(_ text: String, samples: CatalogTextRoles.Samples) -> String {
        text.replacing(specifierPattern, with: { match in
            let token = String(match.output)
            switch token {
            case "%%":
                return "%"

            case "%arg":
                return String(samples.number)

            default:
                return token.last.map({ "@sScC".contains($0) }) == true ? samples.string : String(samples.number)
            }
        })
    }

    private static func catalogFiles(root: URL) throws -> [(prefix: String, file: URL)] {
        let fileManager = FileManager.default
        let sources = root.appending(path: "AppPackage/Sources")
        var files: [(prefix: String, file: URL)] = []
        let modules = try fileManager.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
        for module in modules.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let resources = module.appending(path: "Resources")
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: resources.path(percentEncoded: false), isDirectory: &isDirectory),
                  isDirectory.boolValue
            else { continue }
            let tables = try fileManager.contentsOfDirectory(at: resources, includingPropertiesForKeys: nil)
            for table in tables.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
            where table.pathExtension == "xcstrings" {
                let name = table.deletingPathExtension().lastPathComponent
                files.append(("\(module.lastPathComponent)/\(name)", table))
            }
        }
        files.append(("App/InfoPlist", root.appending(path: "App/InfoPlist.xcstrings")))
        return files
    }
}

// MARK: Catalog file shape

private struct CatalogFile: Decodable {
    let sourceLanguage: String
    let strings: [String: CatalogEntry]
}

private struct CatalogEntry: Decodable, Sendable {
    let localizations: [String: CatalogLocalization]?
}

private struct CatalogLocalization: Decodable, Sendable {
    let stringUnit: CatalogStringUnit?
    let variations: CatalogVariations?
    let substitutions: [String: CatalogSubstitution]?
}

private struct CatalogVariations: Decodable, Sendable {
    let plural: [String: CatalogPluralVariant]?
}

private struct CatalogPluralVariant: Decodable, Sendable {
    let stringUnit: CatalogStringUnit?
}

private struct CatalogSubstitution: Decodable, Sendable {
    let variations: CatalogVariations?
}

private struct CatalogStringUnit: Decodable, Sendable {
    let value: String
}

// MARK: Role manifest

/// `Scripts/catalog/catalog-text-roles.json`: which text style a key renders in. A key the manifest does not list
/// takes `defaultRole`; `spoken` keys are never drawn and are skipped. The manifest is read from the repository root by
/// `#filePath`, and `problems(in:)` is what stops it rotting: it names every entry that no longer matches the catalogs.
public struct CatalogTextRoles: Decodable, Sendable, Equatable {
    public struct Role: Decodable, Sendable, Equatable {
        public let style: String
        public let weight: String?

        public init(style: String, weight: String? = nil) {
            self.style = style
            self.weight = weight
        }
    }

    /// The numbers and strings that stand in for format specifiers, so that every run resolves identically.
    public struct Samples: Decodable, Sendable, Equatable {
        public let number: Int
        public let string: String

        public init(number: Int, string: String) {
            self.number = number
            self.string = string
        }
    }

    public let schema: Int
    public let defaultRole: String
    public let roles: [String: Role]
    public let keys: [String: String]
    public let spoken: [String]
    public let samples: Samples

    public init(
        schema: Int = 1,
        defaultRole: String,
        roles: [String: Role],
        keys: [String: String],
        spoken: [String],
        samples: Samples
    ) {
        self.schema = schema
        self.defaultRole = defaultRole
        self.roles = roles
        self.keys = keys
        self.spoken = spoken
        self.samples = samples
    }

    /// The repository's manifest.
    public static func load(root: URL = CatalogStrings.repositoryRoot) throws -> CatalogTextRoles {
        let url = root.appending(path: "Scripts/catalog/catalog-text-roles.json")
        return try JSONDecoder().decode(CatalogTextRoles.self, from: Data(contentsOf: url))
    }

    /// The `UIFont.TextStyle` names a role's `style` may take.
    public static let styleNames = [
        "largeTitle", "title1", "title2", "title3", "headline", "subheadline",
        "body", "callout", "footnote", "caption1", "caption2"
    ]

    /// The `UIFont.Weight` names a role's `weight` may take.
    public static let weightNames = [
        "ultraLight", "thin", "light", "regular", "medium", "semibold", "bold", "heavy", "black"
    ]

    /// The role a key renders in.
    public func roleName(for key: String) -> String {
        keys[key] ?? defaultRole
    }

    /// Every way the manifest disagrees with the catalogs or with itself; empty when it is sound.
    public func problems(in strings: CatalogStrings) -> [String] {
        var found: [String] = []
        if schema != 1 {
            found.append("schema \(schema) is not 1")
        }
        if roles[defaultRole] == nil {
            found.append("defaultRole \(defaultRole) is not a role")
        }
        for (name, role) in roles.sorted(by: { $0.key < $1.key }) {
            if !Self.styleNames.contains(role.style) {
                found.append("role \(name): style \(role.style) is not a UIFont.TextStyle name")
            }
            if let weight = role.weight, !Self.weightNames.contains(weight) {
                found.append("role \(name): weight \(weight) is not a UIFont.Weight name")
            }
        }
        let known = Set(strings.keys)
        for (key, role) in keys.sorted(by: { $0.key < $1.key }) {
            if !known.contains(key) {
                found.append("keys: \(key) is not a catalog key")
            }
            if roles[role] == nil {
                found.append("keys: \(key) names role \(role), which is not a role")
            }
        }
        for key in spoken where !known.contains(key) {
            found.append("spoken: \(key) is not a catalog key")
        }
        return found
    }
}
