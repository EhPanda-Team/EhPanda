public import SwiftUI

// Toolbar and navigation symbols that exist on one platform only. Each iOS branch is the same modifier or placement
// the call sites wrote before; the other platforms take a neutral form until their phases design the look (D-16:
// Phase 26 and 27 for the Mac, Phase 33 for visionOS).

extension ToolbarItemPlacement {
    /// `.topBarLeading`; on macOS `.navigation`.
    public static var platformTopBarLeading: ToolbarItemPlacement {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }

    /// `.topBarTrailing`; on macOS `.primaryAction`.
    public static var platformTopBarTrailing: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    /// `.bottomBar`; on macOS `.automatic`.
    public static var platformBottomBar: ToolbarItemPlacement {
        #if os(macOS)
        .automatic
        #else
        .bottomBar
        #endif
    }
}

extension ToolbarTitleDisplayMode {
    /// `.large`; on macOS `.automatic`.
    public static var platformLarge: ToolbarTitleDisplayMode {
        #if os(macOS)
        .automatic
        #else
        .large
        #endif
    }

    /// `.inlineLarge`; on macOS `.automatic`.
    public static var platformInlineLarge: ToolbarTitleDisplayMode {
        #if os(macOS)
        .automatic
        #else
        .inlineLarge
        #endif
    }
}

extension SearchFieldPlacement {
    /// `.navigationBarDrawer`; on macOS `.automatic`.
    public static var platformDrawer: SearchFieldPlacement {
        #if os(macOS)
        .automatic
        #else
        .navigationBarDrawer
        #endif
    }

    /// `.navigationBarDrawer(displayMode: .always)`; on macOS `.automatic`.
    public static var platformDrawerAlwaysVisible: SearchFieldPlacement {
        #if os(macOS)
        .automatic
        #else
        .navigationBarDrawer(displayMode: .always)
        #endif
    }
}

/// How a navigation bar minimizes while its content scrolls: SwiftUI's `ToolbarMinimizationBehavior`, which only iOS
/// has.
public enum PlatformNavigationBarMinimization: Sendable {
    case automatic, onScrollDown, onScrollUp, never

    #if os(iOS)
    var swiftUIBehavior: ToolbarMinimizationBehavior {
        switch self {
        case .automatic: .automatic
        case .onScrollDown: .onScrollDown
        case .onScrollUp: .onScrollUp
        case .never: .never
        }
    }
    #endif
}

extension View {
    /// `.navigationBarBackButtonHidden(_:)`; the view unchanged on macOS, which has no back button of this kind.
    public func platformNavigationBarBackButtonHidden(_ hides: Bool = true) -> some View {
        #if os(macOS)
        self
        #else
        navigationBarBackButtonHidden(hides)
        #endif
    }

    /// `.toolbarBackground(_:for: .navigationBar)`; the view unchanged on macOS.
    public func platformNavigationBarBackground(_ visibility: Visibility) -> some View {
        #if os(macOS)
        self
        #else
        toolbarBackground(visibility, for: .navigationBar)
        #endif
    }

    /// `.toolbarBackgroundVisibility(_:for: .navigationBar)`; the view unchanged on macOS.
    public func platformNavigationBarBackgroundVisibility(_ visibility: Visibility) -> some View {
        #if os(macOS)
        self
        #else
        toolbarBackgroundVisibility(visibility, for: .navigationBar)
        #endif
    }

    /// `.toolbarVisibility(_:for: .navigationBar)`; the view unchanged on macOS.
    public func platformNavigationBarVisibility(_ visibility: Visibility) -> some View {
        #if os(macOS)
        self
        #else
        toolbarVisibility(visibility, for: .navigationBar)
        #endif
    }

    /// `.toolbarMinimizationBehavior(_:for: .navigationBar)` on iOS; the view unchanged on macOS and visionOS.
    public func platformNavigationBarMinimizationBehavior(_ behavior: PlatformNavigationBarMinimization) -> some View {
        #if os(iOS)
        toolbarMinimizationBehavior(behavior.swiftUIBehavior, for: .navigationBar)
        #else
        self
        #endif
    }

    /// `.toolbarVisibility(_:for: .statusBar)` on iOS; the view unchanged on macOS and visionOS, which have no status
    /// bar.
    public func platformStatusBarVisibility(_ visibility: Visibility) -> some View {
        #if os(iOS)
        toolbarVisibility(visibility, for: .statusBar)
        #else
        self
        #endif
    }
}

extension ToolbarContent {
    /// `.visibilityPriority(.high)`; the item unchanged on visionOS, which has no toolbar visibility priority
    /// (D-16, Phase 33).
    public func platformHighVisibilityPriority() -> some ToolbarContent {
        #if os(visionOS)
        self
        #else
        visibilityPriority(.high)
        #endif
    }

    /// `.sharedBackgroundVisibility(.hidden)`; the item unchanged on visionOS, whose toolbar items share no background
    /// (D-16, Phase 33).
    public func platformSharedBackgroundHidden() -> some ToolbarContent {
        #if os(visionOS)
        self
        #else
        sharedBackgroundVisibility(.hidden)
        #endif
    }
}
