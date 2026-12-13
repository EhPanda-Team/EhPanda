import Kanna

/// On macOS, Foundation declares its own `XMLElement` class next to Kanna's protocol of the same name, so a file that
/// imports both cannot name either. The parsers always mean Kanna's element, and this module-level name wins the
/// lookup on every platform.
typealias XMLElement = Kanna.XMLElement
