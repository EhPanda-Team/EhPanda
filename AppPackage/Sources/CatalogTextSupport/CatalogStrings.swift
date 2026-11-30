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
}

private struct CatalogStringUnit: Decodable, Sendable {
    let value: String
}
