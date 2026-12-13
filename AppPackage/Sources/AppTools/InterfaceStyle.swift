/// The light or dark interface style, with no platform type in it. `unspecified` follows the system. The clients that
/// apply a style map it to the platform's own value.
public enum InterfaceStyle: Sendable, Equatable, CaseIterable {
    case unspecified, light, dark
}
