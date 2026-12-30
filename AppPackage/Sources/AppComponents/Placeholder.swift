import AppModels
import AppTools
public import SwiftUI

public struct Placeholder: View {
    private let style: PlaceholderStyle

    public init(style: PlaceholderStyle) {
        self.style = style
    }

    public var body: some View {
        switch style {
        case .activity(let ratio, let cornerRadius, let isCompact):
            Color(system: .gray5)
                .overlay {
                    #if os(macOS)
                    if isCompact {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityHidden(true)
                    } else {
                        ProgressView()
                            .accessibilityHidden(true)
                    }
                    #else
                    ProgressView()
                        .accessibilityHidden(true)
                    #endif
                }
                .aspectRatio(ratio, contentMode: .fill)
                .clipShape(.rect(cornerRadius: cornerRadius))
        }
    }
}

public enum PlaceholderStyle {
    case activity(ratio: CGFloat, cornerRadius: CGFloat = 5, isCompact: Bool = false)
}
