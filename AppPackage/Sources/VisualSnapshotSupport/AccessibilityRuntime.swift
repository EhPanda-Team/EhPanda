import Foundation
import UIKit

/// The app's accessibility runtime, which assistive technologies load into a process and element walks need.
///
/// Without it UIKit's labels report no accessibility label, so a step that names its row by label finds nothing. The
/// switch is `ApplicationAccessibilityEnabled`, a setting of the whole simulator: a process launched while it is on
/// has the runtime from the start, and a simulator made for one run, as a hosted runner's is, has it off. A process
/// that turns it on loads the runtime from the main queue, so only once the main actor is free: a test that turns it
/// on and reads at once, or turns the run loop while it waits, reads an empty tree.
@MainActor
public enum AccessibilityRuntime {
    public enum Failure: Error, CustomStringConvertible, Equatable {
        /// The library or the symbol that switches the runtime on could not be loaded.
        case unavailable(library: String, symbol: String)
        /// The runtime was switched on but had not loaded when the timeout ran out.
        case notLoaded(timeout: Duration)

        public var description: String {
            switch self {
            case let .unavailable(library, symbol):
                "The accessibility runtime could not be enabled: \(symbol) was not found in \(library)."
            case let .notLoaded(timeout):
                "The accessibility runtime was enabled but had not loaded after \(timeout)."
            }
        }
    }

    public static let libraryPath = "/usr/lib/libAccessibility.dylib"
    public static let symbolName = "_AXSApplicationAccessibilitySetEnabled"

    /// Switches the runtime on through `symbol` of `library`, as an assistive technology would, and returns once this
    /// process has loaded it, suspending meanwhile so the main queue can load it. Throws
    /// ``Failure/unavailable(library:symbol:)`` when the switch cannot be found and ``Failure/notLoaded(timeout:)``
    /// when the runtime is still missing after `timeout`, so a walk never reads an empty tree as an answer.
    public static func load(
        library path: String = libraryPath, symbol name: String = symbolName, timeout: Duration = .seconds(30)
    ) async throws {
        if isLoaded { return }
        guard let library = dlopen(path, RTLD_NOW), let symbol = dlsym(library, name) else {
            throw Failure.unavailable(library: path, symbol: name)
        }
        typealias SetEnabled = @convention(c) (Bool) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(true)
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while !isLoaded {
            guard clock.now < deadline else { throw Failure.notLoaded(timeout: timeout) }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    /// Whether this process has the runtime: a UIKit label reports its text as its accessibility label only then.
    public static var isLoaded: Bool {
        let probe = UILabel()
        probe.text = "probe"
        return probe.accessibilityLabel == "probe"
    }
}
