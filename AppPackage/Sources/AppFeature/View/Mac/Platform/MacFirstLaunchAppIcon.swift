#if os(macOS)
import AppKit
import AppTools
import SwiftUI

struct MacFirstLaunchAppIcon: View {
    @Environment(\.colorScheme) private var colorScheme

    private let size: CGFloat
    private let bundle: Bundle

    init(size: CGFloat = 52, bundle: Bundle = .main) {
        self.size = size
        self.bundle = bundle
    }

    var body: some View {
        if let image = resolvedImage {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(.rect(cornerRadius: size * 0.225, style: .continuous))
                .accessibilityHidden(true)
                .accessibilityIgnoresInvertColors()
        }
    }

    private var resolvedImage: NSImage? {
        let assetName = colorScheme == .dark ? "EhPanda_Assets/Dark" : "EhPanda_Assets/Light"
        if let icon = bundle.image(forResource: NSImage.Name(assetName)) {
            return icon
        }
        return PlatformImage(named: "AppIcon_Default", in: bundle)?.native
    }
}
#endif
