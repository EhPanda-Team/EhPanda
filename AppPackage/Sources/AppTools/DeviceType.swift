public enum DeviceType: Equatable, Sendable, CaseIterable {
    // reason: mirrors UIUserInterfaceIdiom.tv; the case name is fixed by the platform enum it maps.
    // swiftlint:disable:next identifier_name
    case unspecified, phone, pad, watch, tv, carPlay, mac, vision
}
