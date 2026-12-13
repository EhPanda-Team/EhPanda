public import SwiftUI

extension View {
    /// `.fullScreenCover(isPresented:onDismiss:content:)` on iOS and visionOS. macOS has no full-screen cover, so it
    /// presents a sheet until the reader window of Phase 27 replaces it (D-16).
    public func platformFullScreenCover<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(macOS)
        sheet(isPresented: isPresented, onDismiss: onDismiss, content: content)
        #else
        fullScreenCover(isPresented: isPresented, onDismiss: onDismiss, content: content)
        #endif
    }

    /// `.fullScreenCover(item:onDismiss:content:)` on iOS and visionOS; a sheet on macOS until Phase 27 (D-16).
    public func platformFullScreenCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        #if os(macOS)
        sheet(item: item, onDismiss: onDismiss, content: content)
        #else
        fullScreenCover(item: item, onDismiss: onDismiss, content: content)
        #endif
    }
}
