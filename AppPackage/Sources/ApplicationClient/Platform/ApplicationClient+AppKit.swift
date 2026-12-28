#if canImport(AppKit)
import AppKit
import AppTools
import Foundation
import OSLog

private let logger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "app.ehpanda.ApplicationClient",
    category: "ApplicationClient"
)

extension ApplicationClient {
    static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.Localization-Settings.extension"
    )

    public static let live: Self = .init(
        openURL: { url in
            NSWorkspace.shared.open(url)
        },
        openDirectory: { url in
            do {
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            } catch {
                logger.error(
                    "Failed to prepare directory for reveal: \(error.localizedDescription, privacy: .private)"
                )
            }
            NSWorkspace.shared.open(url)
        },
        hideKeyboard: {
            await MainActor.run {
                _ = NSApp.keyWindow?.makeFirstResponder(nil)
            }
        },
        alternateIconName: {
            // Alternate app icons are an iOS feature; macOS has none.
            nil
        },
        setAlternateIconName: { _ in
            // Refused because macOS has no alternate app icons; the caller surfaces its failure state.
            false
        },
        setUserInterfaceStyle: { interfaceStyle in
            NSApplication.shared.appearance = interfaceStyle.appKitAppearance
        }
    )
}

private extension InterfaceStyle {
    /// `nil` makes the application follow the system appearance, which is what `unspecified` means.
    var appKitAppearance: NSAppearance? {
        switch self {
        case .unspecified: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
#endif
