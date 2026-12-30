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
        case .activity(let ratio, let cornerRadius):
            Color(system: .gray5)
                .overlay {
                    ProgressView()
                        #if os(macOS)
                        .controlSize(.small)
                        #endif
                        .accessibilityHidden(true)
                }
                .aspectRatio(ratio, contentMode: .fill)
                .clipShape(.rect(cornerRadius: cornerRadius))
        }
    }
}

public enum PlaceholderStyle {
    case activity(ratio: CGFloat, cornerRadius: CGFloat = 5)
}
