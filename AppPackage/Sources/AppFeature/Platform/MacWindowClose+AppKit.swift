#if os(macOS)
import AppKit

enum MacWindowActions {
    @MainActor
    static func closeAttachedSheetIfKey() -> Bool {
        guard let keyWindow = NSApp.keyWindow,
              let sheetParent = keyWindow.sheetParent
        else {
            return false
        }
        sheetParent.endSheet(keyWindow)
        return true
    }

    @MainActor
    static func closeKeyWindow() {
        NSApp.keyWindow?.performClose(nil)
    }

    @MainActor
    static func performTextSelectAllIfEditing() -> Bool {
        guard let firstResponder = NSApp.keyWindow?.firstResponder,
              firstResponder is NSText
        else {
            return false
        }
        return NSApp.sendAction(#selector(NSText.selectAll(_:)), to: firstResponder, from: nil)
    }

    @MainActor
    static func terminateApplication() {
        NSApp.terminate(nil)
    }
}
#else
enum MacWindowActions {
    @MainActor
    static func closeAttachedSheetIfKey() -> Bool {
        false
    }

    @MainActor
    static func closeKeyWindow() {}

    @MainActor
    static func performTextSelectAllIfEditing() -> Bool {
        false
    }

    @MainActor
    static func terminateApplication() {}
}
#endif
