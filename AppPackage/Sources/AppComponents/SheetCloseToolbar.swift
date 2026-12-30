import AppTools
public import SwiftUI

/// Keeps dismissal beside the sheet's title, including when other tools use a vertical bar.
public struct SheetCloseToolbar: ToolbarContent {
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some ToolbarContent {
        // The axis behavior is an iOS 27.1 API; visionOS 27 has none of it, and Phase 33 decides its sheet toolbar.
        #if os(iOS)
        if #available(iOS 27.1, *) {
            closeItem.axisBehavior(.horizontalOnly)
        } else {
            closeItem
        }
        #else
        closeItem
        #endif
    }

    private var closeItem: some ToolbarContent {
        #if os(macOS)
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close, action: dismiss.callAsFunction)
                .keyboardShortcut(.cancelAction)
        }
        #else
        ToolbarItem(placement: .platformTopBarLeading) {
            Button(role: .close, action: dismiss.callAsFunction)
        }
        #endif
    }
}
