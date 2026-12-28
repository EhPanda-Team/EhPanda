public import AppModels
public import ComposableArchitecture
public import Foundation

public enum FileSaveResult: Equatable, Sendable {
    case saved
    case cancelled
    case failed(String)
}

public struct FileClient: Sendable {
    public var createFile: @concurrent @Sendable (String, Data?) async -> Bool
    public var saveTorrentWithPanel: @Sendable (_ fileName: String, _ data: Data) async -> FileSaveResult
    public var importTagTranslator: @Sendable (URL) async -> Result<TagTranslator, AppError>
    /// Decodes the raw downloaded DB JSON, caches the raw bytes for a launch-time rebuild, and returns
    /// the built translator carrying the asset digest. A decode failure throws a file-operation error.
    /// The raw file — not the decoded dictionary — is what persists.
    public var cacheAndBuildRemoteTagTranslator: @Sendable (
        Data, TranslatableLanguage, String
    ) throws(AppError) -> TagTranslator
    /// Rebuilds the in-memory translator from the cached raw JSON described by `info` — Application
    /// Support for a custom import, Caches for a remote download. A missing cache throws a
    /// file-operation error so the caller can choose whether to recover by downloading it again.
    public var loadCachedTagTranslator: @Sendable (TagTranslatorInfo) throws(AppError) -> TagTranslator
    /// Deletes the imported custom-translations file from Application Support. That directory is not
    /// purgeable, so a removed import must be cleaned up explicitly rather than left on disk forever.
    public var removeCustomTranslations: @Sendable () throws(AppError) -> Void
}

// Fixed name for a user-imported table, kept in Application Support because it cannot be
// re-downloaded (unlike a remote table, which lives in purgeable Caches).
private let customTranslationsFilename = "tagTranslations-custom.json"

// Decode raw DB JSON → flatten.
private func decodeTranslations(_ data: Data) throws(AppError) -> [String: TagTranslation] {
    let translations: [String: TagTranslation]
    do {
        translations = try JSONDecoder()
            .decode(EhTagTranslationDatabaseResponse.self, from: data).tagTranslations
    } catch {
        throw .fileOperationFailed("Decode tag translations")
    }
    guard !translations.isEmpty else {
        throw .fileOperationFailed("Decode tag translations")
    }
    return translations
}

private func writeTranslations(_ data: Data, to url: URL) throws(AppError) {
    do {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    } catch {
        throw .fileOperationFailed("Write tag translations")
    }
}

/// Path derivation and raw-file I/O for the cached tag-translation tables.
///
/// The two directory roots are injectable *only* so tests can scope each case to its own
/// directory rather than racing on the shared real ones; they default to the production
/// locations, so the live client writes exactly where it always has.
private struct TagTranslationStore: Sendable {
    let applicationSupportURL: URL
    let cachesURL: URL

    var customTranslationsURL: URL {
        applicationSupportURL.appending(component: customTranslationsFilename)
    }

    func remoteTranslationsURL(_ language: TranslatableLanguage) -> URL {
        cachesURL.appending(component: language.cachedTranslationsFilename)
    }

    func buildAndCacheTranslations(
        data: Data,
        language: TranslatableLanguage,
        digest: String
    ) throws(AppError) -> TagTranslator {
        let translations = try decodeTranslations(data)
        try writeTranslations(data, to: remoteTranslationsURL(language))
        return TagTranslator(language: language, digest: digest, translations: translations)
    }

    func loadCachedTranslations(info: TagTranslatorInfo) throws(AppError) -> TagTranslator {
        if info.hasCustomTranslations {
            let data: Data
            do {
                data = try Data(contentsOf: customTranslationsURL)
            } catch {
                throw .fileOperationFailed("Read imported tag translations")
            }
            let translations = try decodeTranslations(data)
            return TagTranslator(hasCustomTranslations: true, translations: translations)
        }
        guard let language = info.language else {
            throw .fileOperationFailed("Resolve cached tag translations")
        }
        let data: Data
        do {
            data = try Data(contentsOf: remoteTranslationsURL(language))
        } catch {
            throw .fileOperationFailed("Read cached tag translations")
        }
        let translations = try decodeTranslations(data)
        return TagTranslator(language: language, digest: info.digest, translations: translations)
    }

    func removeCustomTranslationsFile() throws(AppError) {
        do {
            try FileManager.default.removeItem(at: customTranslationsURL)
        } catch {
            throw .fileOperationFailed("Remove imported tag translations")
        }
    }
}

extension FileClient {
    /// The live client, rooted at the production Application Support and Caches directories.
    ///
    /// Both roots are parameters with production defaults — mirroring `DownloadStore.rootURL` —
    /// so tests can point a case at its own directory instead of serializing on the real ones.
    /// Nothing outside tests passes an argument.
    public static func live(
        applicationSupportURL: URL = .applicationSupportDirectory,
        cachesURL: URL = .cachesDirectory
    ) -> Self {
        let store = TagTranslationStore(
            applicationSupportURL: applicationSupportURL, cachesURL: cachesURL
        )
        return .init(
            createFile: { path, data in
                FileManager.default.createFile(atPath: path, contents: data, attributes: nil)
            },
            saveTorrentWithPanel: { fileName, data in
                await PlatformTorrentSaver.save(fileName: fileName, data: data)
            },
            importTagTranslator: { url in
                await withCheckedContinuation { continuation in
                    // `.fileImporter` returns a security-scoped URL to the original file, which for an
                    // iCloud item may not be downloaded yet. A coordinated read triggers the download and
                    // runs the accessor only once the bytes are local. The security scope is released
                    // inside the accessor: `coordinate(with:queue:)` returns immediately, so a `defer`
                    // in this outer closure would drop the scope before the accessor ever reads.
                    let didAccess = url.startAccessingSecurityScopedResource()
                    let intent = NSFileAccessIntent.readingIntent(with: url, options: .withoutChanges)
                    NSFileCoordinator().coordinate(with: [intent], queue: .init()) { error in
                        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
                        do throws(AppError) {
                            guard error == nil else {
                                throw .fileOperationFailed("Coordinate tag translations import")
                            }
                            let data: Data
                            do {
                                data = try Data(contentsOf: intent.url)
                            } catch {
                                throw .fileOperationFailed("Read imported tag translations")
                            }
                            let translations = try decodeTranslations(data)
                            // Persist the raw bytes so a launch-time rebuild can restore the import.
                            try writeTranslations(data, to: store.customTranslationsURL)
                            continuation.resume(
                                returning: .success(
                                    .init(hasCustomTranslations: true, translations: translations)
                                )
                            )
                        } catch {
                            continuation.resume(returning: .failure(error))
                        }
                    }
                }
            },
            cacheAndBuildRemoteTagTranslator: store.buildAndCacheTranslations,
            loadCachedTagTranslator: store.loadCachedTranslations,
            removeCustomTranslations: store.removeCustomTranslationsFile
        )
    }

    public func saveTorrent(hash: String, data: Data) async -> URL? {
        let torrentDirectory = URL.cachesDirectory.appending(path: "\(hash).torrent")
        return await createFile(torrentDirectory.path(percentEncoded: false), data) ? torrentDirectory : nil
    }

    public static func sanitizedTorrentFileName(_ rawName: String) -> String {
        let trimmed = rawName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "\\", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let stripped = String(
            trimmed.unicodeScalars.filter({ !CharacterSet.controlCharacters.contains($0) })
        )
        .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let base = stripped.isEmpty ? "download" : stripped
        if base.lowercased().hasSuffix(".torrent") {
            return base
        }
        return "\(base).torrent"
    }
}

// MARK: API
public enum FileClientKey: DependencyKey {
    public static let liveValue = FileClient.live()
    public static let previewValue = FileClient.noop
    public static let testValue = FileClient.unimplemented
}

extension DependencyValues {
    public var fileClient: FileClient {
        get { self[FileClientKey.self] }
        set { self[FileClientKey.self] = newValue }
    }
}

// MARK: Test
extension FileClient {
    public static let noop: Self = .init(
        createFile: { _, _ in false },
        saveTorrentWithPanel: { _, _ in .failed("Unavailable") },
        importTagTranslator: { _ in .success(.init()) },
        cacheAndBuildRemoteTagTranslator: { (_: Data, _: TranslatableLanguage, _: String) throws(AppError) in
            throw .fileOperationFailed("Cache tag translations")
        },
        loadCachedTagTranslator: { (_: TagTranslatorInfo) throws(AppError) -> TagTranslator in
            throw .fileOperationFailed("Load cached tag translations")
        },
        removeCustomTranslations: { () throws(AppError) in
            throw .fileOperationFailed("Remove imported tag translations")
        }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        createFile: IssueReporting.unimplemented(placeholder: placeholder()),
        saveTorrentWithPanel: IssueReporting.unimplemented(placeholder: placeholder()),
        importTagTranslator: IssueReporting.unimplemented(placeholder: placeholder()),
        cacheAndBuildRemoteTagTranslator: IssueReporting.unimplemented(placeholder: placeholder()),
        loadCachedTagTranslator: IssueReporting.unimplemented(placeholder: placeholder()),
        removeCustomTranslations: IssueReporting.unimplemented(placeholder: placeholder())
    )
}
