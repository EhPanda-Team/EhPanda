import AppComponents
import AppTools
import AutomationIdentifiers
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// Dedicated empty-results state for reverse image search offering broadening guidance and quick recovery.
public struct ImageSearchNoHitsView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let editAction: () -> Void
    private let choosePhotoAction: () -> Void

    public init(
        editAction: @escaping () -> Void,
        choosePhotoAction: @escaping () -> Void
    ) {
        self.editAction = editAction
        self.choosePhotoAction = choosePhotoAction
    }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView {
                        content
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            } else {
                content
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchNoHitsView)
    }

    private var content: some View {
        ContentUnavailableView {
            Label {
                NoHitsTitle()
            } icon: {
                Image(systemSymbol: .photoBadgeMagnifyingglass)
            }
        } description: {
            Text(.imageSearchNoHitsDescription)
        } actions: {
            VStack(spacing: 10) {
                Button(action: editAction) {
                    Text(.imageSearchNoHitsAction)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                .interactiveHover(.highlight, in: .capsule)

                Button(action: choosePhotoAction) {
                    Text(.imageSearchChoosePhoto)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .platformGlassButtonStyle()
                .interactiveHover(.highlight, in: .capsule)
            }
            .padding()
        }
    }
}

private struct NoHitsTitle: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var availableWidth: CGFloat = 0

    private let title = String(localized: .imageSearchNoHitsTitle)

    var body: some View {
        Text(verbatim: guardedTitle)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                availableWidth = width
            }
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isHeader)
    }

    private var guardedTitle: String {
        TitleWidowGuard.guarded(
            title,
            width: availableWidth,
            textStyle: .title3,
            bold: true,
            dynamicTypeSize: dynamicTypeSize
        )
    }
}
