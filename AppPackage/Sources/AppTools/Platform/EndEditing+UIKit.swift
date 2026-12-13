#if canImport(UIKit)
public import UIKit

// What ending text editing means on a Mac is decided with the Mac window and scene work of Phase 26 (D-13); until
// then only the UIKit platforms have it.
extension UIApplication {
    @MainActor
    public func endEditing() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
#endif
