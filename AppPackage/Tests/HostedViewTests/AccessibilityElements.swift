import Foundation
import SwiftUI
import Testing
import UIKit

/// The accessibility elements of a hosted SwiftUI view, as UIKit exposes them to assistive technologies.
@MainActor
enum AccessibilityElements {
    enum Failure: Error, CustomStringConvertible, Equatable {
        /// The accessibility runtime or the symbol that switches it on could not be loaded.
        case runtimeUnavailable(library: String, symbol: String)

        var description: String {
            switch self {
            case let .runtimeUnavailable(library, symbol):
                "The accessibility runtime could not be enabled: \(symbol) was not found in \(library)."
            }
        }
    }

    private static let libraryPath = "/usr/lib/libAccessibility.dylib"
    private static let symbolName = "_AXSApplicationAccessibilitySetEnabled"

    /// Switches the accessibility runtime on through `symbol` of `library`. This is the seam the failure test uses: a
    /// missing library or symbol throws instead of leaving the runtime off, which would make every element list empty
    /// and every pin read nothing.
    static func enable(library path: String = libraryPath, symbol name: String = symbolName) throws(Failure) {
        guard let library = dlopen(path, RTLD_NOW), let symbol = dlsym(library, name) else {
            throw .runtimeUnavailable(library: path, symbol: name)
        }
        typealias SetEnabled = @convention(c) (Bool) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(true)
    }

    /// SwiftUI builds its accessibility elements only while accessibility is on in the process, which a test process
    /// does not have unless it asks, as an assistive technology would.
    private static let enabled = Result<Void, Failure>(catching: { () throws(Failure) in try enable() })

    /// Hosts `view` in a window of `size` (``HostedView``) and hands every accessibility element under it to `body`,
    /// while the window is still up.
    static func read<Result>(
        of view: some View, size: CGSize, _ body: ([NSObject]) throws -> Result
    ) throws -> Result {
        try enabled.get()
        return try HostedView.withRoot(of: view, size: size) { root in
            try body(elements(under: root, depth: 0))
        }
    }

    /// The accessibility identifier of `element`. SwiftUI's accessibility nodes answer `accessibilityIdentifier` but
    /// do not all adopt the protocol declaring it, so it is read by key.
    static func identifier(of element: NSObject) -> String? {
        let key = "accessibilityIdentifier"
        guard element.responds(to: NSSelectorFromString(key)) else { return nil }
        return element.value(forKey: key) as? String
    }

    private static func elements(under object: NSObject, depth: Int) -> [NSObject] {
        guard depth < 40 else { return [object] }
        var children = (object.accessibilityElements ?? []).compactMap({ $0 as? NSObject })
        if children.isEmpty {
            let count = object.accessibilityElementCount()
            if count > 0, count != NSNotFound {
                children = (0..<count).compactMap({ object.accessibilityElement(at: $0) as? NSObject })
            }
        }
        if children.isEmpty, let view = object as? UIView {
            children = view.subviews
        }
        return [object] + children.flatMap({ elements(under: $0, depth: depth + 1) })
    }
}

@MainActor
struct AccessibilityRuntimeTests {
    @Test
    func aMissingLibraryThrowsAndNamesBoth() {
        let error = #expect(throws: AccessibilityElements.Failure.self) {
            try AccessibilityElements.enable(library: "/usr/lib/libNoSuchAccessibility.dylib")
        }
        #expect(
            error == .runtimeUnavailable(
                library: "/usr/lib/libNoSuchAccessibility.dylib", symbol: "_AXSApplicationAccessibilitySetEnabled"
            )
        )
    }

    @Test
    func aMissingSymbolInARealLibraryThrows() {
        #expect(throws: AccessibilityElements.Failure.self) {
            try AccessibilityElements.enable(symbol: "_AXSNoSuchSymbol")
        }
    }

    @Test
    func theRealLibraryAndSymbolEnableWithoutThrowing() throws {
        try AccessibilityElements.enable()
    }
}
