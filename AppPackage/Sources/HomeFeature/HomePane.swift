import SwiftUI

/// Physical sides of Home's two-pane layout, independent of reading direction.
public enum HomePane: Equatable, Sendable {
    case left
    case right

    var opposite: Self { self == .left ? .right : .left }
}
