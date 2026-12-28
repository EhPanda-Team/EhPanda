import SwiftUI

extension View {
    /// Applies an I-beam pointer cursor over recognized Live Text blocks on macOS.
    func liveTextIBeamCursor() -> some View {
        #if os(macOS)
        pointerStyle(.horizontalText)
        #else
        self
        #endif
    }
}
