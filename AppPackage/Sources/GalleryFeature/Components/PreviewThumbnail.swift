import AppComponents
import AppTools
import SwiftUI

/// Keeps page artwork fitted inside the same neutral tile in Detail and the full Previews grid.
struct PreviewThumbnail: View {
    @Environment(\.colorScheme) private var colorScheme
    let url: URL?

    var body: some View {
        if let url {
            Color(system: colorScheme == .dark ? .gray5 : .secondaryBackground)
                .aspectRatio(Defaults.ImageSize.previewAspect, contentMode: .fit)
                .overlay {
                    PreviewImageView(originalURL: url)
                }
                .clipShape(GalleryCover.clipShape)
        } else {
            SkeletonContainer(suppressesAccessibilityContainer: true) {
                SkeletonBlock(.rect(cornerRadius: GalleryCover.cornerRadius, style: .continuous))
                    .aspectRatio(Defaults.ImageSize.previewAspect, contentMode: .fit)
            }
        }
    }
}
