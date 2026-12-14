import AppTools
import Resources
public import SwiftUI

/// The Library source menu belongs to the navigation root, so pushed gallery pages keep their own titles.
public struct LibraryNavigationTitle: ViewModifier {
    private let title: String
    private let menu: LibraryTitleMenu?

    public init(title: String, menu: LibraryTitleMenu?) {
        self.title = title
        self.menu = menu
    }

    public func body(content: Content) -> some View {
        content
            .navigationTitle(menu == nil ? title : String(localized: .RLocalizable.library))
            // visionOS has no navigation subtitle; Phase 33 designs the Library title there.
            #if !os(visionOS)
            .navigationSubtitle(menu.map({ String(localized: $0.sourceTitle) }) ?? "")
            #endif
            .toolbarTitleDisplayMode(menu == nil ? .platformInlineLarge : .inline)
            // The browser role and the title toolbar slot exist on iOS only; Phase 26 (macOS) and Phase 33 (visionOS)
            // design the Library title there.
            #if os(iOS)
            .toolbarRole(menu == nil ? .automatic : .browser)
            #endif
            .platformNavigationBarMinimizationBehavior(menu == nil ? .automatic : .never)
            #if os(iOS)
            .toolbar {
                if let menu {
                    ToolbarItem(placement: .title) {
                        menu.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            #endif
    }
}
