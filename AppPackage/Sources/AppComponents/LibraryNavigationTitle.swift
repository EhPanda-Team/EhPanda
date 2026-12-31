import AppTools
import Resources
public import SwiftUI

/// The Library source menu belongs to the navigation root, so pushed gallery pages keep their own titles.
///
/// While the page is selecting galleries, `selectionTitle` takes the title's place, inline, and the menu and the
/// browser role are gone until it is `nil` again.
public struct LibraryNavigationTitle: ViewModifier {
    private let title: String
    private let menu: LibraryTitleMenu?
    private let selectionTitle: LocalizedStringResource?

    public init(title: String, menu: LibraryTitleMenu?, selectionTitle: LocalizedStringResource? = nil) {
        self.title = title
        self.menu = menu
        self.selectionTitle = selectionTitle
    }

    private var activeMenu: LibraryTitleMenu? {
        selectionTitle == nil ? menu : nil
    }

    private var displayedTitle: String {
        if let selectionTitle {
            return String(localized: selectionTitle)
        }
        return menu == nil ? title : String(localized: .RLocalizable.library)
    }

    public func body(content: Content) -> some View {
        content
            .navigationTitle(displayedTitle)
            // visionOS has no navigation subtitle; Phase 33 designs the Library title there.
            #if !os(visionOS)
            .navigationSubtitle(activeMenu.map({ String(localized: $0.sourceTitle) }) ?? "")
            #endif
            .toolbarTitleDisplayMode(menu == nil && selectionTitle == nil ? .platformInlineLarge : .inline)
            // The browser role and the title toolbar slot exist on iOS only; Phase 26 (macOS) and Phase 33 (visionOS)
            // design the Library title there.
            #if os(iOS)
            .toolbarRole(activeMenu == nil ? .automatic : .browser)
            #endif
            .platformNavigationBarMinimizationBehavior(menu == nil && selectionTitle == nil ? .automatic : .never)
            #if os(iOS)
            .toolbar {
                if let activeMenu {
                    ToolbarItem(placement: .title) {
                        activeMenu.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            #endif
    }
}
