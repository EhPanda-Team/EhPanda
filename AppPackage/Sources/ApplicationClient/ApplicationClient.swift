public import AppTools
public import ComposableArchitecture
public import Foundation

public struct ApplicationClient: Sendable {
    let openURL: @MainActor @Sendable (URL) -> Void
    let openDirectory: @MainActor @Sendable (URL) -> Void
    public let hideKeyboard: @Sendable () async -> Void
    public let alternateIconName: @MainActor @Sendable () -> String?
    public let setAlternateIconName: @MainActor @Sendable (String?) async -> Bool
    public let setUserInterfaceStyle: @MainActor @Sendable (InterfaceStyle) -> Void

    init(
        openURL: @escaping @MainActor @Sendable (URL) -> Void,
        openDirectory: @escaping @MainActor @Sendable (URL) -> Void = { _ in },
        hideKeyboard: @escaping @Sendable () async -> Void,
        alternateIconName: @escaping @MainActor @Sendable () -> String?,
        setAlternateIconName: @escaping @MainActor @Sendable (String?) async -> Bool,
        setUserInterfaceStyle: @escaping @MainActor @Sendable (InterfaceStyle) -> Void
    ) {
        self.openURL = openURL
        self.openDirectory = openDirectory
        self.hideKeyboard = hideKeyboard
        self.alternateIconName = alternateIconName
        self.setAlternateIconName = setAlternateIconName
        self.setUserInterfaceStyle = setUserInterfaceStyle
    }
}

extension ApplicationClient {
    /// Opens a link that comes from page content, such as a comment link or a tag link, only when
    /// `ExternalLink.isAllowed` accepts it, and returns whether it did. This is the one entry point features have
    /// for such links: `openURL` is internal, so the compiler enforces it.
    @MainActor
    @discardableResult
    public func openExternalLink(_ url: URL) -> Bool {
        guard ExternalLink.isAllowed(url) else { return false }
        openURL(url)
        return true
    }
    /// Opens the app's page in the system Settings, where the platform has one. Each `Platform` twin supplies
    /// `settingsURL`.
    @MainActor
    public func openSettings() {
        if let url = Self.settingsURL {
            return openURL(url)
        }
    }
    /// Opens the log folder in the platform file browser (Files on iOS/visionOS, Finder on macOS).
    @MainActor
    public func openLogDirectory() {
        openDirectory(FileUtil.logsDirectoryURL)
    }
    /// Opens the downloads folder in the platform file browser (Files on iOS/visionOS, Finder on macOS).
    @MainActor
    public func openDownloadsDirectory() {
        openDirectory(FileUtil.downloadsDirectoryURL)
    }
    /// Preserved compatibility alias that opens the log folder.
    @MainActor
    public func openFileApp() {
        openLogDirectory()
    }
}

// MARK: API
public enum ApplicationClientKey: DependencyKey {
    public static let liveValue = ApplicationClient.live
    public static let previewValue = ApplicationClient.noop
    public static let testValue = ApplicationClient.unimplemented
}

extension DependencyValues {
    public var applicationClient: ApplicationClient {
        get { self[ApplicationClientKey.self] }
        set { self[ApplicationClientKey.self] = newValue }
    }
}

// MARK: Test
extension ApplicationClient {
    public static let noop: Self = .init(
        openURL: { _ in },
        openDirectory: { _ in },
        hideKeyboard: {},
        alternateIconName: { nil },
        setAlternateIconName: { _ in false },
        setUserInterfaceStyle: { _ in }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        openURL: IssueReporting.unimplemented(placeholder: placeholder()),
        openDirectory: IssueReporting.unimplemented(placeholder: placeholder()),
        hideKeyboard: IssueReporting.unimplemented(placeholder: placeholder()),
        alternateIconName: IssueReporting.unimplemented(placeholder: placeholder()),
        setAlternateIconName: IssueReporting.unimplemented(placeholder: placeholder()),
        setUserInterfaceStyle: IssueReporting.unimplemented(placeholder: placeholder())
    )
}
