import Foundation

/// The text rules of the scrubber. They work on plain text and know nothing of the SDK's event model.
extension CrashReportScrubber {
    /// The most characters any free-text field keeps, so a long message that slipped past a pattern
    /// still cannot carry a whole document out of the device.
    static let freeTextLimit = 300

    private static let redactedToken = "[redacted]"

    /// Redacts one free-text value.
    ///
    /// The rules fail closed. A gallery title can hold spaces, slashes, brackets, quotes and any script,
    /// so nothing can tell where a file path, a folder name or a quoted name ends: each line is cut at the
    /// first such start, and a module-relative source location before it stays.
    ///
    /// The order matters. Paths and names go first, so that no later pattern takes the first word of one
    /// away and leaves the rest of it behind. URLs come next, so that every later pattern only ever sees
    /// what is left of a URL, which is nothing. Address patterns (e-mail, IPv4, IPv6) respect token
    /// boundaries, so a version number, a `v1.2.3.4` tag or a `12:34:56` time of day survives while a
    /// real address does not. A gid and token pair is looked for only once the URLs that hold one are
    /// gone. The cut to ``freeTextLimit`` runs last, after every pattern has seen the whole text, so a
    /// secret that straddles the limit is redacted before the cut and not half-kept by it.
    static func redact(_ text: String) -> String {
        var result = cuttingLines(of: text, at: startOfPathOrName)
        result = result.replacing(urlReference, with: redactedToken)
        result = redactingSiteHosts(in: result)
        result = result.replacing(credentialCookie, with: redactedToken)
        result = redactingEmailAddresses(in: result)
        result = redactingIPv4Addresses(in: result)
        result = redactingIPv6Addresses(in: result)
        result = redactingSigningIdentifiers(in: result)
        result = cuttingLines(of: result, at: startOfGalleryKey)
        return String(result.prefix(freeTextLimit))
    }

    /// Rewrites a path to code, as a stack frame's package and a debug image hold it.
    ///
    /// Symbolication finds an image by its debug identifier and address, so only the image's name has to
    /// stay. The system's own images keep their path, which is the same on every device. An image of an
    /// installed iOS app keeps the system folder every app is in, by which the server knows an app's own
    /// code, and its place in the bundle, but not the install's random folder. Any other folder is one
    /// that a person or an install names, so it goes.
    static func redactCodePath(_ path: String) -> String {
        let systemImage = #/^(?:\/System\/(?:Library|Cryptexes|iOSSupport)|\/usr\/lib)\//#
        let installedImage = #/
            ^(?<root>(?:\/private)?\/var\/containers\/Bundle\/Application\/)
            [^\/]+\/[^\/]+\.app\/
            (?<image>.+)$
            /#
        let climbs = path.contains("/../")
        if !climbs, path.prefixMatch(of: systemImage) != nil {
            return path
        }
        if !climbs, let installed = path.wholeMatch(of: installedImage)?.output {
            return installed.root + redactingSigningIdentifiers(in: String(installed.image))
        }
        let name = path.split(separator: "/").last.map(String.init) ?? ""
        return redactingSigningIdentifiers(in: name)
    }
}

// MARK: Patterns
/// Each pattern is built where it is used, or is a computed property, because `Regex` is not `Sendable`
/// and so cannot be a stored `static let`. Swift Regex has no lookbehind, so every "not preceded by"
/// boundary is a leading capture group named `boundary` that the replacement writes back. The regex
/// of those rules is a function-local `let` so that its capture tuple is read by name and never spelled.
extension CrashReportScrubber {
    private static func cuttingLines(of text: String, at start: (Substring) -> String.Index?) -> String {
        text.unicodeScalars
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map({ scalars in
                let line = Substring(scalars)
                guard let index = start(line) else { return String(line) }
                return String(line.unicodeScalars[..<index]) + redactedToken
            })
            .joined(separator: "\n")
    }

    /// Where the first file path, gallery folder name or quoted name of a line starts.
    ///
    /// The quotation marks are the ones Foundation puts around a name in its error texts in the app's
    /// languages, also as the `\U201c` escapes of a dictionary's description. A slash, plain,
    /// percent-encoded or JSON-escaped, starts an absolute path unless an ASCII word runs into it, which
    /// is what a source location such as `Module/File.swift` looks like. The system's root folders start
    /// one even then. Doubled slashes start one too, except after the colon of a URL's scheme.
    private static func startOfPathOrName(in line: Substring) -> String.Index? {
        let anywhere = #/
            [“„‘「『«]
            | \\[Uu](?:201[CcEe8]|300[CcEe]|00[Aa][Bb])
            | (?:\[|%(?:25)*5[Bb])(?:\d+|unknown)(?:_|%(?:25)*5[Ff])
            | (?i:file)(?::|%(?:25)*3[Aa])(?=\\?\/|%(?:25)*2[Ff])
            | (?:\\?\/|%(?:25)*2[Ff])(?:private|var|Users|Volumes)(?:\\?\/|%(?:25)*2[Ff])
            /#
            .matchingSemantics(.unicodeScalar)
        let absolutePath = #/
            (?<boundary>^|%(?:25)*[0-9A-Fa-f]{2}|[^A-Za-z0-9_.\-\/%\\])
            (?:\\?\/|%(?:25)*2[Ff])(?![\s\/])
            /#
            .matchingSemantics(.unicodeScalar)
        let doubledSlashPath = #/(?<boundary>^|[^A-Za-z0-9_.\-\/%\\:])\/{2,}(?![\s\/])/#
            .matchingSemantics(.unicodeScalar)
        return [
            line.firstMatch(of: anywhere)?.range.lowerBound,
            line.firstMatch(of: absolutePath)?.output.boundary.endIndex,
            line.firstMatch(of: doubledSlashPath)?.output.boundary.endIndex
        ]
        .compactMap({ $0 })
        .min()
    }

    /// Where the first gid and token pair of a line starts, as the site writes it in a path or a query,
    /// or as a download folder's name starts without its bracket.
    private static func startOfGalleryKey(in line: Substring) -> String.Index? {
        let galleryKey = #/
            (?<boundary>^|%(?:25)*[0-9A-Fa-f]{2}|[^A-Za-z])
            (?:
                (?:g|mpv)(?:\\?\/|%(?:25)*2[Ff])\d+(?:\\?\/|%(?:25)*2[Ff])[0-9a-f]{10}
                | s(?:\\?\/|%(?:25)*2[Ff])[0-9a-f]{10}(?:\\?\/|%(?:25)*2[Ff])\d+-\d+
                | (?i:gid)["']?\s*(?:[=:]|%(?:25)*3[Dd])\s*["']?\d
                | gidlist
                | t(?:=|%(?:25)*3[Dd])[0-9a-f]{10}
                | (?i:token)["']?\s*(?:[=:]|%(?:25)*3[Dd])\s*["']?[0-9a-f]{10}
                | \d+_[0-9a-f]{10}
            )
            /#
        return line.firstMatch(of: galleryKey)?.output.boundary.endIndex
    }

    /// A scheme, `://`, and the rest of the non-whitespace run: every URL, whatever its scheme,
    /// including `ehpanda://` references.
    private static var urlReference: Regex<Substring> {
        #/[A-Za-z][A-Za-z0-9+.\-]*:\/\/\S*/#
    }

    /// A credential cookie written as a `name=value` or JSON-style `"name": "value"` pair. The names
    /// are `Defaults.Cookie.ipbMemberId`, `.ipbPassHash` and `.igneous`, which a test keeps in step.
    private static var credentialCookie: Regex<Substring> {
        #/(?i)\b(?:ipb_member_id|ipb_pass_hash|igneous)["']?\s*[=:]\s*["']?[^;,&"'\s]*/#
    }

    /// A scheme-less reference to one of the site's hosts, with any subdomain, port and path. The hosts
    /// are the ones of `Defaults.URL`, which a test keeps in step, and `hath.network`, which serves
    /// gallery images.
    private static func redactingSiteHosts(in text: String) -> String {
        let siteHost = #/
            (?<boundary>^|%(?:25)*[0-9A-Fa-f]{2}|[^A-Za-z0-9_\-])
            (?i:
                (?:[a-z0-9\-]+\.)*
                (?:e-hentai\.org|exhentai\.org|ehgt\.org|hath\.network|api\.github\.com)
                (?::\d+)?(?:[\/?\#%\\]\S*)?
            )
            /#
        return text.replacing(siteHost, with: { "\($0.output.boundary)\(redactedToken)" })
    }

    private static func redactingEmailAddresses(in text: String) -> String {
        let emailAddress = #/(?<boundary>^|[^\w.])[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*/#
        return text.replacing(emailAddress, with: { "\($0.output.boundary)\(redactedToken)" })
    }

    /// With the port and path of an image server that a gallery image is loaded from by its address.
    private static func redactingIPv4Addresses(in text: String) -> String {
        let ipv4Address = #/(?<boundary>^|[^\w.:])\d{1,3}(?:\.\d{1,3}){3}(?!\w|\.\d)(?:(?::\d+)?\/\S*)?/#
        return text.replacing(ipv4Address, with: { "\($0.output.boundary)\(redactedToken)" })
    }

    /// Either all eight groups, or a compressed form that holds `::`, optionally ending in a dotted
    /// IPv4 tail and a `%zone`.
    private static func redactingIPv6Addresses(in text: String) -> String {
        let ipv6Address = #/
            (?<boundary>^|[^\w:])
            (?:
                (?:[0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}
                |
                (?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4}){0,6})?
                ::
                (?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4}){0,6})?
            )
            (?:\.\d{1,3}){0,3}
            (?:%[0-9A-Za-z._\-]+)?
            (?![\w:])
            /#
        return text.replacing(ipv6Address, with: { "\($0.output.boundary)\(redactedToken)" })
    }

    /// The identifiers a signing tool puts into a build. AltStore Classic and SideStore append the signer's
    /// Apple team identifier to the bundle identifier and to the app group, and the system puts it before
    /// both, so everything around the app's own identifier goes. A team identifier also goes on its own: ten
    /// capital letters and digits, either with both or in front of another identifier.
    private static func redactingSigningIdentifiers(in text: String) -> String {
        let bundleIdentifier = #/
            (?<boundary>^|[^A-Za-z0-9.\-])
            (?<prefix>[A-Za-z0-9.\-]*)
            (?<name>(?i:app\.ehpanda)(?:\.(?:beta|store)(?![A-Za-z0-9_\-]))?)
            (?<suffix>[A-Za-z0-9_.*\-]*[A-Za-z0-9*])?
            /#
        let teamIdentifier = #/
            (?<boundary>^|[^A-Za-z0-9])
            (?:[A-Z0-9]{10}(?=\.[A-Za-z*])|(?=[A-Z]*\d)(?=\d*[A-Z])[A-Z0-9]{10})
            (?![A-Za-z0-9])
            /#
        return text
            .replacing(bundleIdentifier, with: { match in
                let prefix = match.output.prefix.isEmpty ? "" : "\(redactedToken)."
                let suffix = match.output.suffix == nil ? "" : ".\(redactedToken)"
                return "\(match.output.boundary)\(prefix)\(match.output.name)\(suffix)"
            })
            .replacing(teamIdentifier, with: { "\($0.output.boundary)\(redactedToken)" })
    }
}
