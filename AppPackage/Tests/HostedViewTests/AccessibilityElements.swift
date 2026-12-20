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
        /// The runtime is not loaded in this process: it was switched on but had not loaded within `timeout`, or the
        /// suite reading elements does not have the ``Trait/accessibilityRuntime`` trait.
        case runtimeNotLoaded(timeout: Duration)

        var description: String {
            switch self {
            case let .runtimeUnavailable(library, symbol):
                "The accessibility runtime could not be enabled: \(symbol) was not found in \(library)."
            case let .runtimeNotLoaded(timeout):
                "The accessibility runtime is not loaded (waited \(timeout)); "
                    + "a suite that reads elements needs the .accessibilityRuntime trait."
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
    /// does not have unless it asks, as an assistive technology would. The switch is a setting of the whole simulator
    /// (`ApplicationAccessibilityEnabled`), off on a simulator made for one run, as a hosted runner's is. A process
    /// that turns it on loads the runtime from the main queue, so only once the main actor is free: a read in the same
    /// synchronous test found no UIKit label and no SwiftUI element inside a scroll view, however long the run loop
    /// was turned. So the switch is made in the ``Trait/accessibilityRuntime`` trait, which suspends until the runtime
    /// is loaded before the test starts, and returns at once when it already is.
    static func load(timeout: Duration = .seconds(30)) async throws {
        if runtimeIsLoaded { return }
        try enable()
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while !runtimeIsLoaded {
            guard clock.now < deadline else { throw Failure.runtimeNotLoaded(timeout: timeout) }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    /// Whether this process has the runtime: a UIKit label reports its text as its accessibility label only then.
    static var runtimeIsLoaded: Bool {
        let probe = UILabel()
        probe.text = "probe"
        return probe.accessibilityLabel == "probe"
    }

    /// Hosts `view` in a window of `size` (``HostedView``) and hands every accessibility element under it to `body`,
    /// while the window is still up. Throws ``Failure/runtimeNotLoaded(timeout:)`` rather than read an empty tree.
    static func read<Result>(
        of view: some View, size: CGSize, _ body: ([NSObject]) throws -> Result
    ) throws -> Result {
        try read(of: view, size: size, withRoot: { elements, _ in try body(elements) })
    }

    /// ``read(of:size:_:)`` that also hands `body` the hosted root view, so a test that both reads the elements and
    /// draws the view hosts it once instead of twice.
    static func read<Result>(
        of view: some View, size: CGSize, withRoot body: ([NSObject], UIView) throws -> Result
    ) throws -> Result {
        guard runtimeIsLoaded else { throw Failure.runtimeNotLoaded(timeout: .zero) }
        return try HostedView.withRoot(of: view, size: size) { root in
            try body(elements(under: root, depth: 0), root)
        }
    }

    /// The accessibility identifier of `element`. SwiftUI's accessibility nodes answer `accessibilityIdentifier` but
    /// do not all adopt the protocol declaring it, so it is read by key.
    static func identifier(of element: NSObject) -> String? {
        let key = "accessibilityIdentifier"
        guard element.responds(to: NSSelectorFromString(key)) else { return nil }
        return element.value(forKey: key) as? String
    }

    static func voiceOverCustomActions(of element: NSObject) throws -> [UIAccessibilityCustomAction] {
        let selector = NSSelectorFromString("_accessibilityCustomActions")
        try #require(element.responds(to: selector))
        return try #require(element.perform(selector)?.takeUnretainedValue() as? [UIAccessibilityCustomAction])
    }

    /// Every accessibility element under `root` as it is now: a test that changes what a hosted view shows reads the
    /// elements again through this.
    static func elements(under root: UIView) -> [NSObject] {
        elements(under: root, depth: 0)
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

/// Loads the accessibility runtime (``AccessibilityElements/load(timeout:)``) before the suite or test it is given to
/// runs: every suite that reads accessibility elements has it.
struct AccessibilityRuntimeTrait: SuiteTrait, TestTrait, TestScoping {
    @concurrent
    func provideScope(
        for test: Test, testCase: Test.Case?, performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        try await AccessibilityElements.load()
        try await function()
    }
}

extension Trait where Self == AccessibilityRuntimeTrait {
    /// The accessibility runtime is loaded before each test.
    static var accessibilityRuntime: Self { Self() }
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
