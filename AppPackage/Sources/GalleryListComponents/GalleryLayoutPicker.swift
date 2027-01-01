public import AppModels
#if os(iOS)
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
#endif
public import SwiftUI

/// A shared picker for the presentation of one semantic gallery list. A page can put one more choice of its own in the
/// same menu, in a section under the layouts.
public struct GalleryLayoutPicker<AdditionalSection: View>: View {
    #if os(iOS)
    @Shared(.setting) private var setting: Setting
    #endif
    private let scope: GalleryListScope
    private let additionalTitle: LocalizedStringResource?
    private let additionalValue: LocalizedStringResource?
    private let additionalSection: AdditionalSection

    /// - Parameters:
    ///   - additionalTitle: What the second choice is; the button's name says it beside the layout.
    ///   - additionalValue: What is chosen there, or `nil` while nothing is; the button's value says it beside the
    ///     layout.
    ///   - additionalSection: The second choice, with its own checkmark.
    public init(
        scope: GalleryListScope,
        additionalTitle: LocalizedStringResource,
        additionalValue: LocalizedStringResource?,
        @ViewBuilder additionalSection: () -> AdditionalSection
    ) {
        self.scope = scope
        self.additionalTitle = additionalTitle
        self.additionalValue = additionalValue
        self.additionalSection = additionalSection()
    }

    public var body: some View {
        #if os(macOS) || os(visionOS)
        EmptyView()
        #else
        Menu {
            Picker(.RLocalizable.layout, selection: Binding($setting).galleryListPresentation[scope]) {
                Label(.RLocalizable.list, systemSymbol: .listBullet)
                    .tag(GalleryListDisplayMode.row)
                Label(.RLocalizable.grid, systemSymbol: .squareGrid2x2)
                    .tag(GalleryListDisplayMode.grid)
            }
            additionalSection
        } label: {
            Label(
                title,
                systemSymbol: setting.galleryListPresentation[scope] == .row ? .listBullet : .squareGrid2x2
            )
            .labelStyle(.iconOnly)
            // A bar button's own size, for the tap and the pointer.
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
        }
        // A `Menu` in the bar becomes a UIKit bar button, which drops the accessibility value. A button-styled one is
        // drawn by SwiftUI and keeps it.
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier(AccessibilityIdentifiers.galleryLayout(scope: scope.rawValue))
        #endif
    }

    #if os(iOS)
    private var title: String {
        Self.joined(.RLocalizable.layout, additionalTitle)
    }

    private var value: String {
        Self.joined(
            setting.galleryListPresentation[scope] == .row ? .RLocalizable.list : .RLocalizable.grid,
            additionalValue
        )
    }

    private static func joined(_ first: LocalizedStringResource, _ second: LocalizedStringResource?) -> String {
        [first, second]
            .compactMap({ resource in resource.map({ String(localized: $0) }) })
            .formatted(.list(type: .and, width: .narrow))
    }
    #endif
}

extension GalleryLayoutPicker where AdditionalSection == EmptyView {
    /// The layouts alone.
    public init(scope: GalleryListScope) {
        self.scope = scope
        additionalTitle = nil
        additionalValue = nil
        additionalSection = EmptyView()
    }
}
