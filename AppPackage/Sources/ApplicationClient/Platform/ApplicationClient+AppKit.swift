#if canImport(AppKit)
import AppKit
import AppTools

extension ApplicationClient {
    /// The Mac has no per-app page in a Settings URL the shared code can open; Phase 26 designs where the Mac app
    /// sends the user (D-13).
    static let settingsURL: URL? = nil

    public static let live: Self = .init(
        openURL: { url in
            NSWorkspace.shared.open(url)
        },
        hideKeyboard: {
            // A macOS window has no on-screen keyboard to dismiss; what ending text editing means there is decided
            // with the window and scene work of Phase 26 (D-13).
        },
        alternateIconName: {
            // Alternate app icons are an iOS feature; the Mac has none (D-12).
            nil
        },
        setAlternateIconName: { _ in
            // Refused for the same reason: the caller shows its existing icon-change failure state (D-12).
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
