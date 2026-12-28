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
}
#else
enum MacWindowActions {
    @MainActor
    static func closeAttachedSheetIfKey() -> Bool {
        false
    }

    @MainActor
    static func closeKeyWindow() {}
}
#endif
