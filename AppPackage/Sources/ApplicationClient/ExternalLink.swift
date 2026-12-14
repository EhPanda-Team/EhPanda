public import Foundation

/// The one scheme allow-list for links that come from page content, such as a comment's `href` or a tag
/// translation's Markdown. Only `http` and `https` links with a host open; `file:`, `smb:`, `mailto:`, custom app
/// schemes and the rest are refused (T-21-54). `mailto` stays out because a link's visible text can differ from its
/// target, and opening it hands the address, and any subject or body the link carries, to the mail app.
public enum ExternalLink {
    public static let allowedSchemes: Set<String> = ["http", "https"]

    public static func isAllowed(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), allowedSchemes.contains(scheme) else { return false }
        guard let host = url.host(percentEncoded: false), !host.isEmpty else { return false }
        return true
    }
}
