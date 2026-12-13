/// The strength of an impact haptic, named without any platform type.
///
/// The cases are the five impact styles every call site already passes, so a call site written
/// as `.light` or `.rigid` reads the same on every platform.
public enum HapticImpact: Sendable, CaseIterable {
    case light
    case medium
    case heavy
    case soft
    case rigid
}
