public import AppTools
public import ComposableArchitecture
public import Foundation

public struct ApplicationClient: Sendable {
    public let openURL: @MainActor @Sendable (URL) -> Void
    public let hideKeyboard: @Sendable () async -> Void
    public let alternateIconName: @MainActor @Sendable () -> String?
    public let setAlternateIconName: @MainActor @Sendable (String?) async -> Bool
    public let setUserInterfaceStyle: @MainActor @Sendable (InterfaceStyle) -> Void
}

extension ApplicationClient {
    /// Opens the app's page in the system Settings, where the platform has one. Each `Platform` twin supplies
    /// `settingsURL`.
    @MainActor
    public func openSettings() {
        if let url = Self.settingsURL {
            return openURL(url)
        }
    }
    /// Opens the log folder in the Files app. The `shareddocuments://` scheme exists only on the iOS family, and
    /// Phase 26 decides the Mac log folder action, so on macOS this opens nothing useful until then (D-13).
    @MainActor
    public func openFileApp() {
        let dirPath = FileUtil.logsDirectoryURL.path(percentEncoded: false)
        if let dirURL = URL(string: "shareddocuments://" + dirPath) {
            return openURL(dirURL)
        }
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
        openURL: { _ in},
        hideKeyboard: {},
        alternateIconName: { nil },
        setAlternateIconName: { _ in false },
        setUserInterfaceStyle: { _ in }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        openURL: IssueReporting.unimplemented(placeholder: placeholder()),
        hideKeyboard: IssueReporting.unimplemented(placeholder: placeholder()),
        alternateIconName: IssueReporting.unimplemented(placeholder: placeholder()),
        setAlternateIconName: IssueReporting.unimplemented(placeholder: placeholder()),
        setUserInterfaceStyle: IssueReporting.unimplemented(placeholder: placeholder())
    )
}
