#if canImport(UIKit)
import AppTools
import UIKit

extension ApplicationClient {
    static let settingsURL = URL(string: UIApplication.openSettingsURLString)

    public static let live: Self = .init(
        openURL: { url in
            UIApplication.shared.open(url, options: [:])
        },
        openDirectory: { url in
            let dirPath = url.path(percentEncoded: false)
            if let dirURL = URL(string: "shareddocuments://" + dirPath) {
                UIApplication.shared.open(dirURL, options: [:])
            }
        },
        hideKeyboard: {
            await MainActor.run {
                UIApplication.shared.endEditing()
            }
        },
        alternateIconName: {
            #if os(iOS)
            UIApplication.shared.alternateIconName
            #else
            // visionOS has no alternate app icons (D-12).
            nil
            #endif
        },
        setAlternateIconName: { iconName in
            #if os(iOS)
            do {
                try await UIApplication.shared.setAlternateIconName(iconName)
                return true
            } catch {
                // The caller presents the existing icon-change failure state.
                return false
            }
            #else
            // visionOS has no alternate app icons (D-12), so the change is refused and the caller shows its existing
            // icon-change failure state.
            return false
            #endif
        },
        setUserInterfaceStyle: { interfaceStyle in
            interfaceStyleWindow()?.overrideUserInterfaceStyle = interfaceStyle.uiKitStyle
        }
    )
}

private extension InterfaceStyle {
    var uiKitStyle: UIUserInterfaceStyle {
        switch self {
        case .unspecified: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}

@MainActor
private func interfaceStyleWindow() -> UIWindow? {
    let keyWindow = UIApplication.shared.connectedScenes
        .filter({ $0.activationState == .foregroundActive })
        .compactMap({ $0 as? UIWindowScene })
        .last?
        .windows
        .filter(\.isKeyWindow)
        .last
    let anyWindow = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .last?
        .windows
        .last
    return keyWindow ?? anyWindow
}

private extension UIApplication {
    @MainActor
    func endEditing() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
#endif
